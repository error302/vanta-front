--!strict
-- HUD-09 uses a separate server token for each streak.
local rs = game.ReplicatedStorage
local p = game.Players.LocalPlayer
local input = game:GetService("UserInputService")
local inputs = require(script.Parent.Inputs)
local A = require(script.Parent.HudArt)
local mobile = require(rs.shared.MobileLayout)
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
	return b
end
local function send(name: string, tier: number?)
	if not inputs.enabled() or p:GetAttribute("VFMenuOpen") or input:GetFocusedTextBox() then
		return
	end
	if name == "Cycle" then
		local body = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if body and body:GetAttribute("VFFrag") ~= nil then
			request:FireServer(name)
		elseif body and body:GetAttribute("VFStowed") then
			request:FireServer("Stow", false)
		elseif body then
			request:FireServer("Reload", true)
		end
	elseif name == "Streak" then
		request:FireServer(name, tier)
	else
		request:FireServer("Gear", name, workspace.CurrentCamera.CFrame.LookVector)
	end
end
-- Drop the hard outlines on persistent readouts. A short feathered
-- shadow keeps the numerals readable over both sky and dark cargo.
local function readout(parent: Instance, x: number, y: number, w: number, h: number)
	local box = A.box(parent, x, y, w, h)
	local wash = A.box(box, -5, 0, w + 10, h, A.ink, 0.36)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.36, 0.4),
		NumberSequenceKeypoint.new(0.9, 0.22),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = wash
	return box
end
return function(gui: ScreenGui, events: any)
	local hp, hs = A.anchor(gui, "Vitals", 0, 1, 232, 88)
	local vitals = readout(hp, 0, 0, 232, 88)
	A.icon(vitals, "HP", 39, 34, C, 0.88)
	local health = A.label(vitals, 70, -1, 151, 60, 54, "", W, "l")
	local segments = {}
	for i = 1, 5 do
		local track = A.box(vitals, 18 + (i - 1) * 40, 63, 37, 7, Color3.fromHex("384855"))
		segments[i] = A.box(track, 0, 0, 37, 7, C)
	end
	health.TextStrokeTransparency = 0.16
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
	local mag = readout(ammo, 0, 0, 199, 90)
	local chargeText = A.label(mag, 7, 0, 82, 56, 53, "", W)
	local reserveText = A.label(mag, 88, 5, 108, 49, 34, "", W, "l")
	local weapon = A.label(mag, 14, 54, 171, 27, 22, "", M, "l")
	chargeText.TextStrokeTransparency = 0.12
	reserveText.TextStrokeTransparency = 0.16
	weapon.TextStrokeTransparency = 0.12
	weapon.TextTruncate = Enum.TextTruncate.AtEnd
	A.box(mag, 14, 83, 168, 4, A.edge)
	local rail = A.box(mag, 14, 83, 168, 4, G)
	local swap = A.box(mag, 156, 67, 1, 1, C)
	swap.BackgroundTransparency = 1
	for x = 0, 10, 10 do
		A.line(swap, x, -8, x + 7, 0, 3, C)
		A.line(swap, x, 8, x + 7, 0, 3, C)
	end
	local warning, zoom = A.anchor(gui, "LowAmmo", 0.5, 0.5, 148, 26)
	warning.Visible = false
	local notice = A.label(warning, 0, 0, 148, 26, 21, "LOW AMMO", G)
	local points = gui:FindFirstChild("PersonalScore") :: Frame?
	local warnedUntil = 0
	local lastWeapon, lastCharge = "", 0
	button(mag, "Cycle", function()
		send("Cycle")
	end)
	local gear, gs = A.anchor(gui, "Equipment", 1, 1, 212, 90)
	local slots = {}
	for i, id in { "Frag", "Smoke" } do
		local f = readout(gear, (i - 1) * 108, 0, 102, 90)
		f.Name = id
		local icon = A.icon(f, id, 33, 32, W, 0.88)
		local n = A.label(f, 55, 10, 43, 46, 31, "", W)
		local name = A.label(f, 0, 57, 102, 26, 18, if i == 1 then "TACTICAL" else "UTILITY")
		local key = A.label(f, 2, -25, 98, 23, 17, "", W)
		button(f, "Use" .. id, function()
			send(id)
		end)
		slots[i] = { frame = f, id = id, count = n, name = name, key = key, icon = icon }
	end
	local streak, ss = A.anchor(gui, "ScorestreakProgress", 0.5, 1, 582, 139)
	local meter = A.label(streak, 45, 0, 490, 29, 24, "", W, "l", true)
	local track = A.box(streak, 46, 32, 490, 9, Color3.fromHex("59636F"))
	local fill = A.box(track, 0, 0, 0, 9, G)
	local cards = {}
	for i, name in kit.names do
		local card = readout(streak, (i - 1) * 196, 67, 188, 66)
		local line = A.box(card, 8, 63, 172, 3, A.edge)
		card.Name = name
		local icon = A.icon(card, name, 30, 33, M, 0.93)
		local title = A.label(card, 55, 7, 130, 27, 19, name)
		local state = A.label(card, 55, 34, 130, 25, 19, "", M)
		local key = A.label(card, 0, -25, 188, 24, 17, "", G)
		local tap = button(card, "Activate" .. i, function()
			send("Streak", i)
		end)
		cards[i] = { frame = card, tap = tap, line = line, icon = icon, title = title, state = state, key = key }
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
		zoom.Scale = math.clamp(y / 670, 0.66, 1.25)
		warning.Position = UDim2.fromScale(0.5, 0.64)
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
			local fit = mobile.fit(x, y)
			local bar = fit.bar
			hs.Scale = bar * 0.86
			ps.Scale = bar * 0.93
			hp.Position = UDim2.new(0, 6, 1, -2)
			perks.Position = UDim2.fromOffset(8, math.max(58, -gui.AbsolutePosition.Y) + fit.radar * 1.25 + 3)
			perks.AnchorPoint = Vector2.zero
			ss.Scale = bar * 0.87
			streak.Position = UDim2.new(0.302, 0, 1, -3)
			ms.Scale = fit.kitScale
			ammo.Position = UDim2.new(0.618, 0, 1, -5)
			gs.Scale = fit.kitScale
			gear.Position = UDim2.new(0.770, 0, 1, -5)
		end
		-- At phone size, keep the icon plus one readable status. The callout
		-- carries the full name on unlock and activation.
		for i, badge in badges do
			local glyph = badge:FindFirstChild(kit.perks[i]) :: Frame
			glyph.Position = UDim2.fromOffset(39, if touch then 38 else 26)
			local zoomIcon = glyph:FindFirstChildOfClass("UIScale")
			if zoomIcon then
				zoomIcon.Scale = if touch then 1.32 else 0.85
			end
			local caption = badge:FindFirstChildOfClass("TextLabel")
			if caption then
				caption.Visible = not touch
			end
		end
		meter.TextSize = if compact then 31 else 28
		for i, card in cards do
			card.title.Visible = not touch
			local glyph = card.frame:FindFirstChild(kit.names[i])
			glyph.Position = UDim2.fromOffset(if touch then 37 else 30, 33)
			glyph.UIScale.Scale = if touch then 1.16 else 0.93
			card.state.Position = if touch then UDim2.fromOffset(65, 0) else UDim2.fromOffset(55, 34)
			card.state.Size = if touch then UDim2.fromOffset(118, 66) else UDim2.fromOffset(130, 25)
			card.key.Visible = not touch
			card.title.TextSize = 19
			card.state.TextSize = if touch then 34 else 19
		end
		for _, slot in slots do
			local glyph = slot.count.Parent:FindFirstChild(slot.id)
			glyph.Position = UDim2.fromOffset(33, if touch then 44 else 32)
			glyph.UIScale.Scale = if touch then 1.35 else 0.88
			slot.count.Position = UDim2.fromOffset(55, if touch then 22 else 10)
			slot.count.TextSize = if touch then 43 else 35
			slot.name.Visible = not touch
			slot.key.Visible = not touch
		end
	end
	local life: Humanoid? = nil
	local previous = {}
	local oldGear = {}
	local oldScore = -1
	local summaryUntil = 0
	local perkUntil = { 0, 0, 0 }
	local spentUntil = { 0, 0, 0 }
	local mantling = false
	local spawnStamp: number? = nil
	local score = 0
	local nextUpdate = 0
	return function(
		h: Humanoid,
		c: Model,
		_mode: string,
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
		local birth = h:GetAttribute("VFSpawnAt")
		if life ~= h or spawnStamp ~= birth then
			spawnStamp = birth
			mantling = false
			summaryUntil = 0
			for i = 1, 3 do
				perkUntil[i] = if birth then now + 1.65 else 0
				spentUntil[i] = 0
			end
			life = h
			lastWeapon, lastCharge, warnedUntil = "", 0, 0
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
		health.TextColor3 = if fraction < 0.31 then color else W
		for i, seg in segments do
			seg.Size = UDim2.fromScale(math.clamp(fraction * 5 - i + 1, 0, 1), 1)
			seg.BackgroundColor3 = color
		end
		local stamp = workspace:GetServerTimeNow()
		local shield = (c:GetAttribute("VFShield") or 0) - stamp
		modeText.Text = if shield > 0 then "SHIELD  " .. math.ceil(shield) .. "s" else ""
		local climbing = h:GetAttribute("VFMantle") ~= nil
		if climbing and not mantling then
			perkUntil[1] = now + 1.05
		end
		mantling = climbing
		local id = h:GetAttribute("VFWeapon") or "ar_01"
		local slot = h:GetAttribute("VFSlot") or "Gun"
		local reserve = h:GetAttribute("VFReserve")
		local threshold = math.max(1, math.floor((h:GetAttribute("VFCapacity") or 24) / 5))
		local low = charge <= threshold
		if stowed or reloading or not low or h.Health <= 0 or lastWeapon ~= id or (points and points.Visible) then
			warnedUntil = 0
		elseif lastCharge > threshold then
			warnedUntil = now + 0.92
		end
		lastWeapon, lastCharge = id, charge
		warning.Visible = now < warnedUntil
		if warning.Visible then
			notice.Text = if charge > 0 then "LOW AMMO" elseif reserve == 0 then "EMPTY" else "RELOAD"
			local alpha = math.clamp(1 - (warnedUntil - now) / 0.24, 0, 1)
			notice.TextTransparency = alpha
			notice.TextStrokeTransparency = 0.25 + 0.75 * alpha
		end
		local playable = h:GetAttribute("VFFrag") ~= nil
		swap.Visible = touch and playable and not reloading and not stowed
		weapon.Size = UDim2.fromOffset(if swap.Visible then 138 else 171, 27)
		weapon.TextSize = if compact and not reloading then 26 else 22
		if compact then
			ammo.Position = UDim2.new(if playable then 0.618 else 0.5, if playable then 0 else 99 * ms.Scale, 1, -5)
		end
		rail.BackgroundColor3 = if reloading then C else G
		chargeText.Text = if stowed then "" else tostring(charge)
		chargeText.TextColor3 = if low then G else W
		reserveText.Text = if stowed then "" elseif reserve then "/ " .. reserve else "/ AUTO"
		rail.Visible = not stowed
		weapon.Text = if stowed
			then (if touch and not playable then "REARM" else string.upper(slot))
			elseif reloading then "RELOADING"
			elseif charge == 0 then (if reserve == 0 then "EMPTY" else "RELOAD")
			else string.upper(catalog.get(id).name)
		weapon.TextColor3 = if low or reloading then G else W
		weapon.Position = UDim2.fromOffset(14, if stowed then 30 else 54)
		local stocked = false
		for i, s in slots do
			local n = h:GetAttribute("VF" .. s.id) or 0
			s.frame.Visible = n > 0
			stocked = stocked or n > 0
			s.count.Text = tostring(n)
			s.key.Visible = not touch and n > 0
			s.key.Text = if pad then (if i == 1 then "R3" else "LT + R3") else (if i == 1 then "[ G ]" else "[ B ]")
			local col = if n > 0 then W else A.edge
			s.count.TextColor3 = col
			s.icon(col)
			s.name.TextColor3 = col
			if oldGear[i] and n < oldGear[i] then
				events.sound("Throw")
				perkUntil[3] = now + 0.95
			end
			oldGear[i] = n
		end
		gear.Visible = playable and stocked
		local droneExpiry = h:GetAttribute("VFTier2")
		if droneExpiry and droneExpiry > stamp and previous[2] ~= "ACTIVE" then
			perkUntil[2] = now + 1.15
		end
		local equipped = false
		for i, f in badges do
			f.Visible = now < perkUntil[i] and h:GetAttribute("VFPerk" .. i) == kit.perks[i]
			equipped = equipped or f.Visible
		end
		perks.Visible = equipped
		streak.Visible = playable
			and p:GetAttribute("VFDeployReady") == "DeadHarbor"
			and rs:GetAttribute("VFMatchPhase") ~= "Results"
		if not streak.Visible then
			firstReady = nil
			return
		end
		score = kit.points(c)
		if score > oldScore and oldScore >= 0 then
			summaryUntil = now + 1.65
		end
		local target = mobile.nextTarget(score, kit.tiers)
		local summary = target ~= nil and now < summaryUntil
		meter.Visible = summary
		track.Visible = summary
		if target and (score ~= oldScore or meter:GetAttribute("Compact") ~= touch) then
			meter:SetAttribute("Compact", touch)
			meter.Text = string.format("%d / %d", score, target) .. (if touch then "" else "  STREAK")
			fill.Size = UDim2.fromScale(math.clamp(score / target, 0, 1), 1)
		end
		oldScore = score
		firstReady = nil
		for i, card in cards do
			local expiry = h:GetAttribute("VFTier" .. i)
			local status = kit.state(score, i, expiry, stamp)
			local ready = status == "READY"
			local active = status == "ACTIVE"
			if previous[i] == "ACTIVE" and status == "USED" then
				spentUntil[i] = now + 1.4
			end
			card.frame.Visible = mobile.showTier(status, summary and kit.tiers[i] == target, now < spentUntil[i])
			card.tap.Visible = ready
			if ready and not firstReady then
				firstReady = i
			end
			if previous[i] ~= status then
				if previous[i] and (ready or active) then
					events.streak(i, status)
				end
				previous[i] = status
				card.frame:SetAttribute("Status", status)
				local col = if ready then G elseif active then C elseif status == "USED" then M else W
				card.line.BackgroundColor3 = col
				card.line.Visible = active or ready
				card.icon(col)
				card.title.TextColor3 = if status == "USED" then A.edge elseif status == "LOCKED" then M else W
				card.state.TextColor3 = col
			end
			card.state.Text = if touch
				then (if active
					then math.ceil(expiry - stamp) .. "s"
					elseif status == "LOCKED" then tostring(kit.tiers[i])
					else status)
				elseif active then "ACTIVE  " .. math.ceil(expiry - stamp) .. "s"
				else kit.tiers[i] .. "  " .. status
			card.key.Text = if pad
				then (if firstReady == i then "LT + RIGHT" else "")
				elseif ready then "[ " .. (i + 3) .. " ]"
				else ""
		end
	end
end
