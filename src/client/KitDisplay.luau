--!strict
-- HUD-09 uses a separate server token for each streak.
local rs = game.ReplicatedStorage
local p = game.Players.LocalPlayer
local input = game:GetService("UserInputService")
local inputs = require(script.Parent.Inputs)
local A = require(script.Parent.HudArt)
local kit = require(rs.shared.FieldKit)
local catalog = require(rs.shared.TrialArsenal)
local request = rs:WaitForChild("VF_Request") :: RemoteEvent
local C, W, G, M = A.cyan, A.white, A.amber, A.muted
local function button(parent: Instance, name: string, fn: () -> ())
	local b = Instance.new("TextButton")
	b.Name = name
	-- Extend upward into the empty key-hint strip on small screens.
	b.Size = UDim2.new(1, 0, 1, if name:sub(1, 8) == "Activate" then 25 else 12)
	b.AnchorPoint = Vector2.new(0, 1)
	b.Position = UDim2.fromScale(0, 1)
	b.BackgroundTransparency = 1
	b.Text = ""
	b.Selectable = false
	b.AutoButtonColor = false
	b.ZIndex = 5
	b.Parent = parent
	b.Activated:Connect(fn)
end
local function send(name: string, tier: number?)
	if not inputs.enabled() or p:GetAttribute("VFMenuOpen") or input:GetFocusedTextBox() then
		return
	end
	if name == "Cycle" then
		request:FireServer(name)
	elseif name == "Streak" then
		request:FireServer(name, tier)
	else
		request:FireServer("Gear", name, workspace.CurrentCamera.CFrame.LookVector)
	end
end
return function(gui: ScreenGui, events: any)
	local hp, hs = A.anchor(gui, "Vitals", 0, 1, 232, 88)
	local vitals, hpEdge = A.panel(hp, 0, 0, 232, 88, 15)
	A.icon(vitals, "HP", 39, 34, C, 0.88)
	local health = A.label(vitals, 70, -1, 151, 60, 54, "", W, "l")
	local segments = {}
	for i = 1, 5 do
		local track = A.box(vitals, 18 + (i - 1) * 40, 63, 37, 12, Color3.fromHex("384855"))
		segments[i] = A.box(track, 0, 0, 37, 12, C)
	end
	local modeText = A.label(hp, 1, -26, 232, 24, 18, "", G, "l")
	local perks, ps = A.anchor(gui, "EquippedPerks", 0, 1, 249, 76)
	local badges = {}
	for i, name in kit.perks do
		local f = A.panel(perks, (i - 1) * 85, 0, 79, 76, 9, Color3.fromHex("6DB1C6"), "all")
		A.icon(f, name, 39, 26, W, 0.85)
		A.label(f, 0, 47, 79, 24, if i == 3 then 14 else 17, name)
		f.Name = name
		badges[i] = f
	end
	local ammo, ms = A.anchor(gui, "Magazine", 1, 1, 199, 90)
	local mag = A.panel(ammo, 0, 0, 199, 90, 13)
	local chargeText = A.label(mag, 7, 0, 82, 56, 53, "", W)
	local reserveText = A.label(mag, 88, 5, 108, 49, 34, "", W, "l")
	local weapon = A.label(mag, 14, 54, 171, 27, 22, "", M, "l")
	weapon.TextTruncate = Enum.TextTruncate.AtEnd
	A.box(mag, 14, 83, 168, 4, A.edge)
	local rail = A.box(mag, 14, 83, 168, 4, G)
	button(mag, "Cycle", function()
		send("Cycle")
	end)
	local gear, gs = A.anchor(gui, "Equipment", 1, 1, 212, 90)
	local slots = {}
	for i, id in { "Frag", "Smoke" } do
		local f = A.panel(gear, (i - 1) * 108, 0, 102, 90, 10)
		f.Name = id
		local icon = A.icon(f, id, 33, 32, W, 0.88)
		local n = A.label(f, 55, 10, 43, 46, 31, "", W)
		local name = A.label(f, 0, 57, 102, 26, 18, if i == 1 then "TACTICAL" else "UTILITY")
		local key = A.label(f, 2, -25, 98, 23, 17, "", W)
		button(f, "Use" .. id, function()
			send(id)
		end)
		slots[i] = { id = id, count = n, name = name, key = key, icon = icon }
	end
	local streak, ss = A.anchor(gui, "ScorestreakProgress", 0.5, 1, 582, 139)
	local meter = A.label(streak, 45, 0, 490, 29, 24, "", W, "l", true)
	local track = A.box(streak, 46, 32, 490, 9, Color3.fromHex("59636F"))
	local fill = A.box(track, 0, 0, 0, 9, G)
	local cards = {}
	for i, name in kit.names do
		local card, tint = A.panel(streak, (i - 1) * 196, 67, 188, 66, 10, nil, "all")
		card.Name = name
		local icon = A.icon(card, name, 30, 33, M, 0.93)
		local title = A.label(card, 55, 7, 130, 27, 19, name)
		local state = A.label(card, 55, 34, 130, 25, 19, "", M)
		local key = A.label(card, 0, -25, 188, 24, 17, "", G)
		button(card, "Activate" .. i, function()
			send("Streak", i)
		end)
		cards[i] = { frame = card, tint = tint, icon = icon, title = title, state = state, key = key }
	end
	local firstReady: number? = nil
	local context = Instance.new("InputContext")
	context.Name = "VF_CombatKit"
	context.Sink = false
	local function bind(key: Enum.KeyCode, fn: () -> ())
		local action = Instance.new("InputAction")
		action.Type = Enum.InputActionType.Bool
		action.Name = key.Name
		local binding = Instance.new("InputBinding")
		binding.KeyCode = key
		binding.Parent = action
		action.Pressed:Connect(function()
			if gui.Enabled and inputs.enabled() then
				fn()
			end
		end)
		action.Parent = context
	end
	bind(Enum.KeyCode.G, function()
		send("Frag")
	end)
	bind(Enum.KeyCode.B, function()
		send("Smoke")
	end)
	for i, k in { Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six } do
		bind(k, function()
			send("Streak", i)
		end)
	end
	bind(Enum.KeyCode.ButtonR3, function()
		send(if inputs.isHeld("Aim") then "Smoke" else "Frag")
	end)
	bind(Enum.KeyCode.DPadRight, function()
		if inputs.isHeld("Aim") and firstReady then
			send("Streak", firstReady)
		end
	end)
	context.Parent = rs
	gui.Destroying:Once(function()
		context:Destroy()
	end)
	local lastSize = Vector2.zero
	local lastInput: Enum.PreferredInput? = nil
	local compact = false
	local function layout(size: Vector2, touch: boolean)
		local x, y = size.X, size.Y
		compact = touch or x < 900
		local s = math.min(x / 1740, y / 832, 1.5)
		if not compact then
			perks.AnchorPoint = Vector2.new(0, 1)
			hs.Scale = s
			ps.Scale = s
			gs.Scale = s
			ms.Scale = s
			ss.Scale = s
			hp.Position = UDim2.new(0, 17 * s, 1, -30 * s)
			perks.Position = UDim2.new(0, 261 * s, 1, -39 * s)
			gear.Position = UDim2.new(1, -17 * s, 1, -29 * s)
			ammo.Position = UDim2.new(1, -232 * s, 1, -29 * s)
			streak.Position = UDim2.new(0.5, 0, 1, -24 * s)
		else
			local unit = math.clamp(math.min(x / 805, y / 370), 0.6, 1.45)
			local bar = math.min(x / 1672, 0.61)
			hs.Scale = bar * 0.86
			ps.Scale = bar * 0.93
			hp.Position = UDim2.new(0, 6, 1, -2)
			perks.Position = UDim2.new(
				0,
				8,
				0,
				math.max(58, -gui.AbsolutePosition.Y) + math.max(70, math.min(y * 0.217, x * 0.134)) * 1.25 + 3
			)
			perks.AnchorPoint = Vector2.zero
			ss.Scale = bar * 0.96
			streak.Position = UDim2.new(0.322, 0, 1, -3)
			ms.Scale = bar
			ammo.Position = UDim2.new(0.618, 0, 1, -5)
			gs.Scale = math.min(bar * 1.03, 0.52 * unit)
			gear.Position = UDim2.new(0.754, 0, 1, -5)
		end
		for _, card in cards do
			card.key.Visible = not touch
			card.title.TextSize = if compact then 21 else 19
			card.state.TextSize = if compact then 22 else 19
		end
		for _, slot in slots do
			slot.key.Visible = not touch
		end
	end
	local life: Humanoid? = nil
	local previous = {}
	local oldGear = {}
	local oldScore = -1
	local score = 0
	local nextUpdate = 0
	return function(
		h: Humanoid,
		c: Model,
		mode: string,
		charge: number,
		stowed: boolean,
		reloading: boolean,
		phase: number,
		now: number
	)
		local preferred = input.PreferredInput
		local pad = preferred == Enum.PreferredInput.Gamepad
		local touch = preferred == Enum.PreferredInput.Touch
		if gui.AbsoluteSize ~= lastSize or preferred ~= lastInput then
			lastSize = gui.AbsoluteSize
			lastInput = preferred
			layout(lastSize, touch)
			nextUpdate = 0
		end
		if life ~= h then
			life = h
			table.clear(previous)
			table.clear(oldGear)
			oldScore = -1
			nextUpdate = 0
		end
		rail.Size = UDim2.fromOffset(
			168
				* math.clamp(
					if reloading then phase else charge / math.max(1, h:GetAttribute("VFCapacity") or 24),
					0,
					1
				),
			4
		)
		if now < nextUpdate then
			return
		end
		nextUpdate = now + 0.045
		local fraction = math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1)
		local color = if fraction < 0.31 then Color3.fromHex("FF765C") else C
		health.Text = tostring(math.ceil(h.Health))
		hpEdge(if fraction < 0.31 then color else A.edge)
		for i, seg in segments do
			seg.Size = UDim2.fromScale(math.clamp(fraction * 5 - i + 1, 0, 1), 1)
			seg.BackgroundColor3 = color
		end
		local stamp = workspace:GetServerTimeNow()
		local shield = (c:GetAttribute("VFShield") or 0) - stamp
		modeText.Text = if shield > 0
			then "SHIELD  " .. math.ceil(shield) .. "s"
			elseif mode == "Tactical" then "TAC SPRINT"
			elseif mode == "Slide" or mode == "Crouch" or mode == "Dive" or mode == "Prone" then string.upper(mode)
			else ""
		for i, f in badges do
			f.Visible = h:GetAttribute("VFPerk" .. i) == kit.perks[i]
		end
		local id = h:GetAttribute("VFWeapon") or "ar_01"
		local slot = h:GetAttribute("VFSlot") or "Gun"
		local reserve = h:GetAttribute("VFReserve")
		local low = charge <= 5
		chargeText.Text = if stowed then "" else tostring(charge)
		chargeText.TextColor3 = if low then G else W
		reserveText.Text = if stowed then "" elseif reserve then "/ " .. reserve else "/ AUTO"
		rail.Visible = not stowed
		weapon.Text = if stowed
			then string.upper(slot)
			elseif reloading then "RELOADING"
			elseif charge == 0 then (if reserve == 0 then "EMPTY" else "RELOAD")
			else string.upper(catalog.get(id).name)
		weapon.TextColor3 = if low or reloading then G else M
		weapon.Position = UDim2.fromOffset(14, if stowed then 30 else 54)
		local playable = h:GetAttribute("VFFrag") ~= nil
		gear.Visible = playable
		for i, s in slots do
			local n = h:GetAttribute("VF" .. s.id) or 0
			s.count.Text = tostring(n)
			s.key.Visible = not touch and n > 0
			s.key.Text = if pad then (if i == 1 then "R3" else "LT + R3") else (if i == 1 then "[ G ]" else "[ B ]")
			local col = if n > 0 then W else A.edge
			s.count.TextColor3 = col
			s.icon(col)
			s.name.TextColor3 = col
			if oldGear[i] and n < oldGear[i] then
				events.sound("Throw")
			end
			oldGear[i] = n
		end
		streak.Visible = playable
			and p:GetAttribute("VFDeployReady") == "DeadHarbor"
			and rs:GetAttribute("VFMatchPhase") ~= "Results"
		if not streak.Visible then
			firstReady = nil
			return
		end
		score = kit.points(c)
		if score ~= oldScore then
			meter.Text = string.format("%d / %d  STREAK", score, kit.tiers[3])
			fill.Size = UDim2.fromScale(math.clamp(score / kit.tiers[3], 0, 1), 1)
			oldScore = score
		end
		firstReady = nil
		for i, card in cards do
			local expiry = h:GetAttribute("VFTier" .. i)
			local status = kit.state(score, i, expiry, stamp)
			local ready = status == "READY"
			local active = status == "ACTIVE"
			if ready and not firstReady then
				firstReady = i
			end
			if previous[i] ~= status then
				if previous[i] and (ready or active) then
					events.streak(i, status)
				end
				previous[i] = status
				card.frame:SetAttribute("Status", status)
				local col = if ready then G elseif active then C elseif status == "USED" then A.edge else M
				card.tint(if active or ready then col else A.edge)
				card.icon(col)
				card.title.TextColor3 = if status == "USED" then A.edge elseif status == "LOCKED" then M else W
				card.state.TextColor3 = col
			end
			card.state.Text = if active
				then "ACTIVE  " .. math.ceil(expiry - stamp) .. "s"
				else kit.tiers[i] .. "  " .. status
			card.key.Text = if pad
				then (if firstReady == i then "LT + RIGHT" else "")
				elseif ready then "[ " .. (i + 3) .. " ]"
				else ""
		end
	end
end
