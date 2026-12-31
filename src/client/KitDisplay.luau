--!strict
-- HUD-09 uses a separate server token for each streak.
local rs = game.ReplicatedStorage
local p = game.Players.LocalPlayer
local input = game:GetService("UserInputService")
local guiService = game:GetService("GuiService")
local inputs = require(script.Parent.Inputs)
local A = require(script.Parent.HudArt)
local mobile = require(rs.shared.MobileLayout)
local kit = require(rs.shared.FieldKit)
local Rewards = require(rs.shared.RewardSelection)
local utilities = require(rs.shared.UtilityCatalog)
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
	return A.box(parent, x, y, w, h)
end
return function(gui: ScreenGui, events: any)
	local hp, hs = A.anchor(gui, "Vitals", 0, 1, 232, 34)
	local healthWash = A.wash(hp, -33, -5, 321, 44, 0.08)
	local plus = A.icon(hp, "HP", 17, 17, C, 0.8)
	local barRoot = readout(hp, 40, 11, 192, 12)
	barRoot.Name = "HealthBar"
	local segments = {}
	for i = 1, 5 do
		local track = A.box(barRoot, (i - 1) * 39, 0, 36, 12, Color3.fromHex("384855"))
		segments[i] = A.box(track, 0, 0, 36, 12, C)
	end
	local modeText = A.label(hp, 1, -26, 232, 24, 18, "", G, "l")
	local perks, ps = A.anchor(gui, "EquippedPerks", 0, 1, 249, 76)
	local badges = {}
	for i, name in kit.perks do
		local f = A.box(perks, (i - 1) * 85, 0, 79, 76)
		A.icon(f, name, 39, 26, W, 0.85)
		A.label(f, 0, 47, 79, 24, if i == 3 then 14 else 17, name)
		f.Name = name
		badges[i] = f
	end
	local ammo, ms = A.anchor(gui, "Magazine", 1, 1, 199, 90)
	A.wash(ammo, -38, -3, 268, 96, 0.08)
	local mag = readout(ammo, 0, 0, 199, 90)
	local chargeText = A.label(mag, 7, 0, 82, 56, 53, "", W)
	local reserveText = A.label(mag, 88, 9, 108, 49, 31, "", M, "l")
	local weapon = A.label(mag, 14, 54, 171, 27, 22, "", M, "l")
	chargeText.TextStrokeTransparency = 0.12
	reserveText.TextStrokeTransparency = 0.16
	weapon.TextStrokeTransparency = 0.12
	weapon.TextTruncate = Enum.TextTruncate.AtEnd
	local railTrack = A.box(mag, 14, 83, 168, 4, A.edge)
	-- Flat, original class silhouettes. The server-equipped item drives the
	-- text and glyph together, so a rejected swap cannot change either.
	local iconRoot = A.box(mag, -139, 19, 132, 48)
	iconRoot.Name = "HeldClass"
	local symbols: { [string]: Frame } = {}
	-- Keep the detailed render for the replay. The always-visible class icon
	-- shares the same flat drawing pass as the other weapon silhouettes.
	local function symbol(id: string, strokes: { { number } })
		local shape = A.box(iconRoot, 0, 0, 132, 48)
		shape.Name, shape.Visible = id, false
		for _, path in strokes do
			A.line(shape, path[1], path[2] + 1.5, path[3], path[4] + 1.5, path[5] + 1, A.ink)
		end
		for _, path in strokes do
			A.line(shape, path[1], path[2], path[3], path[4], path[5], W)
		end
		symbols[id] = shape
	end
	symbol("ASSAULT", {
		{ 3, 18, 13, 18, 6 },
		{ 13, 18, 29, 18, 3 },
		{ 25, 17, 97, 17, 9 },
		{ 37, 21, 49, 21, 7 },
		{ 51, 20, 83, 20, 11 },
		{ 53, 11, 89, 11, 3 },
		{ 62, 8, 77, 8, 5 },
		{ 71, 8, 71, 12, 6 },
		{ 52, 24, 47, 36, 8 },
		{ 74, 24, 80, 37, 6 },
		{ 60, 24, 63, 30, 2 },
		{ 63, 30, 76, 30, 2 },
		{ 91, 17, 121, 20, 6 },
		{ 96, 19, 104, 25, 3 },
		{ 104, 25, 120, 29, 3 },
		{ 121, 16, 121, 31, 5 },
	})
	symbol("HANDGUN", {
		{ 45, 13, 109, 13, 11 },
		{ 57, 20, 98, 20, 5 },
		{ 91, 20, 99, 40, 12 },
		{ 72, 22, 75, 30, 3 },
		{
			74,
			30,
			96,
			30,
			3,
		},
		{
			102,
			7,
			108,
			7,
			3,
		},
	})
	symbol("Knife", {
		{ 7, 20, 81, 20, 6 },
		{ 11, 22, 39, 28, 3 },
		{ 37, 26, 80, 26, 5 },
		{ 80, 13, 80, 33, 4 },
		{ 84, 22, 121, 22, 8 },
	})
	symbol("Baton", { { 7, 22, 85, 22, 6 }, { 85, 21, 121, 21, 10 }, { 119, 14, 119, 29, 4 } })
	symbol("SNIPER", {
		{ 1, 18, 50, 18, 3 },
		{ 36, 18, 105, 18, 8 },
		{ 57, 7, 83, 7, 5 },
		{ 60, 7, 60, 17, 4 },
		{ 74, 7, 74, 17, 4 },
		{
			80,
			20,
			84,
			35,
			6,
		},
		{
			94,
			17,
			123,
			24,
			10,
		},
	})
	symbol("SMG", {
		{ 20, 14, 103, 14, 6 },
		{ 38, 19, 97, 19, 11 },
		{ 49, 22, 46, 39, 6 },
		{ 85, 22, 88, 36, 6 },
		{
			101,
			14,
			119,
			24,
			5,
		},
	})
	symbol("SHOTGUN", { { 5, 15, 101, 15, 5 }, { 18, 21, 57, 21, 6 }, { 63, 18, 94, 18, 9 }, { 90, 19, 122, 27, 11 } })
	symbol("LMG", {
		{ 4, 15, 95, 15, 6 },
		{ 27, 20, 91, 20, 8 },
		{ 54, 28, 73, 28, 17 },
		{ 84, 22, 88, 37, 7 },
		{ 95, 16, 122, 23, 9 },
	})
	local displayed: Frame? = nil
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
	A.wash(gear, -20, -3, 255, 96, 0.16)
	local slots = {}
	for i, id in { "Frag", "Smoke" } do
		local f = readout(gear, (i - 1) * 108, 0, 102, 90)
		f.Name = id
		local icon = A.icon(f, id, 33, 32, W, 0.88)
		local iconFrame = f:FindFirstChild(id)
		if iconFrame then
			iconFrame.Name = "GearIcon"
		end
		local n = A.label(f, 55, 10, 43, 46, 31, "", W)
		local name = A.label(f, 0, 57, 102, 26, 18, if i == 1 then "FRAG" else "SMOKE")
		local key = A.label(f, 2, -25, 98, 23, 17, "", W)
		local tap = button(f, "Use" .. id, function()
			send(id)
		end)
		slots[i] = { frame = f, tap = tap, id = id, count = n, name = name, key = key, icon = icon, visualId = id }
	end
	-- A single passive strip under the equipped-item readout on landscape touch.
	-- It never changes the ammo/equipment hit regions or their bindings.
	local miniVitals, vs = A.anchor(gui, "KitVitals", 0, 1, 199, 20)
	miniVitals.Visible = false
	local miniPlus = A.icon(miniVitals, "HP", 11, 10, W, 0.6)
	local miniTrack = A.box(miniVitals, 25, 6, 167, 8, A.ink, 0.32)
	miniTrack.Name = "HealthTrack"
	local miniFill = A.box(miniTrack, 0, 0, 167, 8, W)
	miniFill.Size = UDim2.fromScale(1, 1)
	miniFill.Name = "HealthFill"
	local streak, ss = A.anchor(gui, "ScorestreakProgress", 0.5, 1, 582, 139)
	local meter = A.label(streak, 45, 0, 490, 29, 22, "", W, "l")
	local track = A.box(streak, 46, 32, 490, 9, Color3.fromHex("59636F"))
	local fill = A.box(track, 0, 0, 0, 9, G)
	local cards = {}
	local order: string? = nil
	local bySlot, byReward = Rewards.Indices(nil)
	for i = 1, 3 do
		local name = Rewards.names[i]
		local card = readout(streak, (i - 1) * 196, 67, 188, 66)
		local line = A.box(card, 8, 63, 172, 3, A.edge)
		card.Name = name
		A.wash(card, 0, 1, 185, 61, 0.25)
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
	local connection = inputs.equipment:Connect(function(name: string, tier: number?)
		if not gui.Enabled then
			return
		end
		if name == "NextStreak" then
			if firstReady then
				send("Streak", firstReady)
			end
		else
			send(name, tier)
		end
	end)
	gui.Destroying:Once(function()
		connection:Disconnect()
	end)
	local lastSize = Vector2.zero
	local lastInput: Enum.PreferredInput? = nil
	local compact = false
	local compactVitals = false
	local function invalidate()
		lastSize = Vector2.zero
	end
	gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(invalidate)
	local playlist = rs:GetAttributeChangedSignal("VFPvP"):Connect(invalidate)
	local topbar = guiService:GetPropertyChangedSignal("TopbarInset"):Connect(invalidate)
	gui.Destroying:Once(function()
		topbar:Disconnect()
		playlist:Disconnect()
	end)
	local function layout(size: Vector2, touch: boolean)
		local x, y = size.X, size.Y
		compact = touch or x < 900
		compactVitals = touch and x >= y
		miniVitals.Visible = compactVitals
		healthWash.Visible = not compactVitals
		barRoot.Visible = not compactVitals
		local originalPlus = hp:FindFirstChild("HP") :: Frame
		originalPlus.Visible = not compactVitals
		-- Keep the original positions of every parent and touch button; only
		-- compact the magazine typography to make a separate lower health rail.
		chargeText.Size = UDim2.fromOffset(82, if compactVitals then 42 else 56)
		chargeText.TextSize = if compactVitals then 48 else 53
		reserveText.Position = UDim2.fromOffset(88, if compactVitals then 4 else 9)
		reserveText.Size = UDim2.fromOffset(108, if compactVitals then 37 else 49)
		local railY = if compactVitals then 65 else 83
		railTrack.Position = UDim2.fromOffset(14, railY)
		rail.Position = railTrack.Position
		swap.Position = UDim2.fromOffset(156, if compactVitals then 51 else 67)
		zoom.Scale = math.clamp(y / 670, 0.66, 1.25)
		warning.Position = UDim2.fromScale(0.5, 0.64)
		if not compact then
			perks.AnchorPoint = Vector2.new(0, 1)
			local hud = mobile.hud(x, y)
			local readScale = hud.readout
			hs.Scale = readScale
			ps.Scale = readScale
			gs.Scale = readScale
			ms.Scale = readScale
			ss.Scale = math.min(readScale, x / 1920)
			hp.Position = UDim2.new(0, hud.margin, 1, -hud.margin)
			perks.Position = UDim2.new(0, hud.margin + 240 * readScale, 1, -hud.margin)
			gear.Position = UDim2.new(1, -hud.margin, 1, -hud.margin)
			ammo.Position = UDim2.new(1, -hud.margin, 1, -hud.margin)
			streak.Position = UDim2.new(0.5, 0, 1, -hud.margin)
		else
			local fit = mobile.fit(x, y)
			local bar = fit.bar
			local portrait = x < y
			-- Stop short of the ammunition strip on narrow portrait phones.
			hs.Scale = if portrait then math.clamp((x * 0.55 - 113) / 232, 0.25, 0.45) else bar * 0.93
			ps.Scale = bar * 0.93
			hp.Position = UDim2.new(0, 6, 1, -9)
			local originY, insetY = gui.AbsolutePosition.Y, guiService:GetGuiInset().Y
			perks.AnchorPoint = Vector2.zero
			if portrait then
				-- Leave both thumb zones free. The touch row fits above
				-- the ammunition strip even when all three tiers are ready.
				local k = math.min(0.56, x / 941)
				ss.Scale = k * 0.92
				local bands = mobile.portraitBands(x, y, originY, insetY, rs:GetAttribute("VFPvP") == true)
				perks.Position = UDim2.fromOffset(8, bands.perksY)
				streak.Position = UDim2.fromOffset(bands.rewardX, bands.rewardBottom)
				ms.Scale, gs.Scale = k, k
				ammo.Position = UDim2.new(1, -222 * k - 101, 1, -4)
				gear.Position = UDim2.new(1, -101, 1, -4)
			else
				local top = math.max(58, -originY, insetY)
				perks.Position = UDim2.fromOffset(8, top + math.max(fit.radar * 1.25 + 3, fit.mapBottom + 6))
				ss.Scale = bar * 0.87
				streak.Position = UDim2.new(0.302, 0, 1, -3)
				ms.Scale = fit.kitScale
				ammo.Position = UDim2.new(0.618, 0, 1, -5)
				gs.Scale = fit.kitScale
				gear.Position = UDim2.new(0.770, 0, 1, -5)
			end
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
		for _, card in cards do
			card.title.Visible = not touch
			local glyph = card.frame:FindFirstChild(card.frame.Name)
			glyph.Position = UDim2.fromOffset(if touch then 37 else 30, 33)
			glyph.UIScale.Scale = if touch then 1.36 else 0.93
			card.state.Position = if touch then UDim2.fromOffset(70, 0) else UDim2.fromOffset(55, 34)
			card.state.Size = if touch then UDim2.fromOffset(114, 66) else UDim2.fromOffset(130, 25)
			card.key.Visible = not touch
			card.title.TextSize = math.min(19, math.floor(221 / #card.title.Text))
			card.state.TextSize = if touch then 34 else 19
		end
		for _, slot in slots do
			-- The gear icon frame is renamed to GearIcon when a utility image is
			-- swapped in. Look it up by its current identity, never assume slot.id.
			local glyph = slot.count.Parent:FindFirstChild("GearIcon") or slot.count.Parent:FindFirstChild(slot.id)
			if glyph then
				glyph.Position = UDim2.fromOffset(33, if compactVitals then 35 elseif touch then 44 else 32)
				glyph.UIScale.Scale = if touch then 1.35 else 0.88
			end
			slot.count.Position = UDim2.fromOffset(55, if compactVitals then 13 elseif touch then 22 else 10)
			slot.count.TextSize = if touch then 43 else 35
			slot.name.Visible = false
			slot.key.Position = UDim2.fromOffset(2, 54)
			slot.key.TextSize = 20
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
	local pickupUntil = { 0, 0, 0 }
	local mantling = false
	local spawnStamp: number? = nil
	local score = 0
	local nextUpdate = 0
	local railWidth, lastHealth = -1, -1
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
			firstReady = nil
			mantling = false
			summaryUntil = 0
			for i = 1, 3 do
				perkUntil[i] = if birth then now + 1.65 else 0
				spentUntil[i] = 0
				pickupUntil[i] = 0
			end
			life = h
			lastWeapon, lastCharge, warnedUntil = "", 0, 0
			table.clear(previous)
			table.clear(oldGear)
			oldScore = -1
			nextUpdate = 0
		end
		local width = math.round(
			168
				* math.clamp(
					if reloading then phase else charge / math.max(1, h:GetAttribute("VFCapacity") or 24),
					0,
					1
				)
		)
		if width ~= railWidth then
			railWidth = width
			rail.Size = UDim2.fromOffset(width, 4)
		end
		if now < nextUpdate then
			return
		end
		nextUpdate = now + 0.045
		local fraction = math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1)
		local color = if fraction < 0.31 then Color3.fromHex("FF765C") else C
		if lastHealth ~= fraction then
			lastHealth = fraction
			plus(color)
			local compactColor = if fraction < 0.31 then color else W
			miniPlus(compactColor)
			miniFill.Size = UDim2.fromScale(fraction, 1)
			miniFill.BackgroundColor3 = compactColor
			for i, seg in segments do
				seg.Size = UDim2.fromScale(math.clamp(fraction * 5 - i + 1, 0, 1), 1)
				seg.BackgroundColor3 = color
			end
		end
		local stamp = workspace:GetServerTimeNow()
		local shield = (c:GetAttribute("VFShield") or 0) - stamp
		local repairing = stamp - (h:GetAttribute("VFRepairAt") or -100) < 1.2
		modeText.Text = if shield > 0
			then "SHIELD  " .. math.ceil(shield) .. "s"
			elseif repairing then "REPAIRED"
			else ""
		local climbing = h:GetAttribute("VFMantle") ~= nil
		if climbing and not mantling then
			perkUntil[1] = now + 1.05
		end
		mantling = climbing
		local id = h:GetAttribute("VFWeapon") or "ar_01"
		local slot = h:GetAttribute("VFSlot") or "Gun"
		local reserve = h:GetAttribute("VFReserve")
		local threshold = math.max(1, math.floor((h:GetAttribute("VFCapacity") or 24) / 5))
		local low = not stowed and charge <= threshold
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
		swap.Visible = touch and playable and not reloading
		weapon.Size = UDim2.fromOffset(if swap.Visible then 138 else 171, if compactVitals then 23 else 27)
		weapon.TextSize = if compactVitals then 23 elseif compact and not reloading then 26 else 22
		local kind = catalog.get(id).kind
		local glyph = symbols[if kind == "MELEE" then id else kind]
		if displayed ~= glyph then
			if displayed then
				displayed.Visible = false
			end
			displayed = glyph
			if displayed then
				displayed.Visible = true
			end
		end
		iconRoot.Visible = not compact and (not stowed or kind == "MELEE")
		rail.BackgroundColor3 = if low and not reloading then G else C
		chargeText.Text = if stowed then "" else tostring(charge)
		chargeText.TextColor3 = if low then G else W
		reserveText.Text = if stowed then "" elseif reserve then "/ " .. reserve else "/ AUTO"
		rail.Visible = not stowed
		railTrack.Visible = rail.Visible
		weapon.Text = if stowed
			then (if touch and not playable
				then "REARM"
				elseif id == slot then string.upper(catalog.get(id).name)
				else string.upper(slot))
			elseif reloading then "RELOADING"
			elseif charge == 0 then (if reserve == 0 then "EMPTY" else "RELOAD")
			else string.upper(catalog.get(id).name)
		weapon.TextColor3 = if low or reloading then G else W
		weapon.Position = UDim2.fromOffset(14, if compactVitals then (if stowed then 24 else 39) elseif stowed then 30 else 54)
		-- The server owns counts. Keep a spent item under the same thumb,
		-- dim it until resupply and remove its invisible hit target.
		gear.Visible = playable
		for i, s in slots do
			local n = h:GetAttribute("VF" .. s.id) or 0
			local entry = if i == 2 then utilities.Get(utilities.Sanitize(h:GetAttribute("VFUtility"))) else nil
			local visualId = if entry then entry.icon else s.id
			local changed = s.visualId ~= visualId
			if changed then
				local oldIcon = s.frame:FindFirstChild("GearIcon")
				if oldIcon then
					oldIcon:Destroy()
				end
				s.icon = A.icon(s.frame, visualId, 33, if compactVitals then 35 elseif touch then 44 else 32, W, if touch then 1.35 else 0.88)
				local iconFrame = s.frame:FindFirstChild(visualId)
				if iconFrame then
					iconFrame.Name = "GearIcon"
				end
				s.visualId = visualId
				s.name.Text = if entry then entry.short else "FRAG"
			end
			s.key.Visible = not touch and n > 0
			s.key.Text = inputs.kitHint(i, pad)
			if changed or oldGear[i] ~= n then
				s.tap.Visible = n > 0
				s.count.Text = tostring(n)
				s.icon(if n > 0 then W else A.edge)
				if oldGear[i] and n < oldGear[i] then
					events.sound(if visualId == "RepairPatch" then "Activate" else "Throw")
					perkUntil[3] = now + 0.95
				elseif oldGear[i] and n > oldGear[i] then
					-- FEEL-PASS-34: resupplied gear gets a pickup cue and a bright count.
					events.sound("Pickup")
					pickupUntil[i] = now + 0.9
				end
				oldGear[i] = n
			end
			s.count.TextColor3 = if pickupUntil[i] > now then C elseif n > 0 then W else M
		end
		if not compact then
			ammo.Position = gear.Position - UDim2.fromOffset(if playable then 216 * gs.Scale else 0, 0)
		elseif lastSize.X < lastSize.Y then
			ammo.Position = UDim2.new(1, if playable then -222 * ms.Scale - 101 else -101, 1, -4)
		else
			ammo.Position = UDim2.new(if playable then 0.618 else 0.5, if playable then 0 else 99 * ms.Scale, 1, -5)
		end
		if compactVitals then
			-- magazine and equipment are anchored on their right edges. The
			-- health strip follows the actual equipped layout, including practice.
			local k = ms.Scale
			vs.Scale = k
			local span = if playable then math.round(199 + (0.770 - 0.618) * lastSize.X / k) else 199
			miniVitals.Size = UDim2.fromOffset(span, 20)
			miniVitals.Position = ammo.Position - UDim2.fromOffset(199 * k, 0)
			miniTrack.Size = UDim2.fromOffset(span - 32, 8)
		end
		local encoded = h:GetAttribute("VFRewardSlots")
		if encoded ~= order then
			order = encoded
			bySlot, byReward = Rewards.Indices(order)
			for binding, reward in bySlot do
				local card = cards[binding]
				local name = Rewards.names[reward]
				if name ~= card.frame.Name then
					card.frame:FindFirstChild(card.frame.Name):Destroy()
					card.frame.Name = name
					card.title.Text = name
					card.title.TextSize = math.min(19, math.floor(221 / #name))
					card.icon = A.icon(card.frame, name, if touch then 37 else 30, 33, M, if touch then 1.36 else 0.93)
				end
				spentUntil[binding] = 0
			end
			oldScore = -1
			table.clear(previous)
		end
		local droneExpiry = byReward[2] and h:GetAttribute("VFTier" .. byReward[2])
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
			and rs:GetAttribute("VFMatchPhase") == "Active"
			and (rs:GetAttribute("VFPvP") == true or (rs:GetAttribute("RelayIndex") or 0) > 0)
		if streak.Visible and byReward[3] and (h:GetAttribute("VFTier" .. byReward[3]) or 0) > stamp then
			modeText.Text = ""
		end
		if not streak.Visible then
			firstReady = nil
			return
		end
		score = kit.points(c)
		if score > oldScore then
			summaryUntil = now + 1.65
		end
		local target = Rewards.NextCost(score, bySlot)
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
		for binding, i in bySlot do
			local card = cards[binding]
			local expiry = h:GetAttribute("VFTier" .. binding)
			local status = Rewards.State(score, i, expiry, stamp)
			local ready = status == "READY"
			local active = status == "ACTIVE"
			if previous[i] == "ACTIVE" and status == "USED" then
				spentUntil[binding] = now + 1.4
			end
			card.frame.Visible =
				mobile.showTier(status, summary and Rewards.cost[i] == target, now < spentUntil[binding])
			card.tap.Visible = ready
			if ready and not firstReady then
				firstReady = binding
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
				card.state.TextColor3 = if active then Color3.fromHex("96F4FF") else col
			end
			card.state.Text = if touch
				then (if active
					then math.ceil(expiry - stamp) .. "s"
					elseif status == "LOCKED" then score .. "/" .. Rewards.cost[i]
					else status)
				elseif active then "ACTIVE  " .. math.ceil(expiry - stamp) .. "s"
				elseif status == "LOCKED" then score .. " / " .. Rewards.cost[i]
				else Rewards.cost[i] .. "  " .. status
			card.key.Text = if ready and (not pad or binding == firstReady)
				then inputs.kitHint(binding + 2, pad)
				else ""
		end
	end
end
