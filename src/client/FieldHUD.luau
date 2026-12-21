--!strict
-- The split desktop panels fold into a single reserved footprint on touch.
local gold = Color3.fromHex("FFBE65")
local cyan = Color3.fromHex("88DEEC")
local muted = Color3.fromHex("B9C9D4")
local white = Color3.fromHex("F6F8FF")
local ink = Color3.fromHex("090E18")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local localTestBuild = game:GetService("RunService"):IsStudio() and game.PlaceId == 0
local function frame(parent: Instance, x: number, y: number, w: number, h: number, color: Color3)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Size = UDim2.fromOffset(w, h)
	f.Position = UDim2.fromOffset(x, y)
	f.Parent = parent
	return f
end
local function label(parent: Instance, x: number, y: number, w: number, h: number, size: number, color: Color3)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromOffset(w, h)
	t.Position = UDim2.fromOffset(x, y)
	t.BackgroundTransparency = 1
	t.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	t.TextColor3 = color
	t.TextSize = size
	t.TextStrokeTransparency = 0.28
	t.Text = ""
	t.Parent = parent
	return t
end
local function overlay(parent: Instance, width: number, height: number)
	local box = frame(parent, 0, 0, width, height, ink)
	box.BackgroundTransparency = 1
	return box
end
local function build(gui: ScreenGui)
	local player = game.Players.LocalPlayer
	-- FieldStatus already shows health. Leave the other Roblox controls untouched.
	local starter = game:GetService("StarterGui")
	task.spawn(function()
		for _ = 1, 8 do
			if pcall(function()
				starter:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
			end) then
				return
			end
			task.wait(0.25)
		end
	end)
	local map = require(script.Parent.RangeMap)(gui)
	local radar = gui:FindFirstChild("RangeMap") :: ViewportFrame
	radar.BackgroundColor3 = Color3.fromHex("0A2026")
	for i = 0, 11 do
		local a = math.rad(30 * i)
		local major = i % 3 == 0
		local tick = frame(radar, 0, 0, if major then 2 else 1, if major then 7 else 4, white)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = UDim2.fromScale(0.5 + math.sin(a) * 0.49, 0.5 - math.cos(a) * 0.49)
		tick.Rotation = 30 * i
		tick.BackgroundTransparency = if major then 0.18 else 0.52
	end
	for i = -1, 1 do
		local line = frame(radar, 0, 0, 1, 1, cyan)
		line.BackgroundTransparency = 0.87
		line.Position = UDim2.fromScale(0.5 + i * 0.24, 0.1)
		line.Size = UDim2.new(0, 1, 0.8, 0)
		local cross = line:Clone()
		cross.Position = UDim2.fromScale(0.1, 0.5 + i * 0.24)
		cross.Size = UDim2.new(0.8, 0, 0, 1)
		cross.Parent = radar
	end
	local strip = frame(gui, 0, 0, 212, 32, ink)
	strip.Name = "Bearing"
	strip.AnchorPoint = Vector2.new(0.5, 0)
	strip.Position = UDim2.new(0.5, 0, 0, 6)
	strip.BackgroundTransparency = 1
	strip.ClipsDescendants = true
	local ticks: { Frame } = {}
	local marks: { TextLabel } = {}
	local points = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
	for i = 1, 25 do
		local tick = frame(strip, 0, 19, 1, 5, white)
		ticks[i] = tick
		marks[i] = label(tick, -14, -17, 29, 15, 10, white)
	end
	local pin = frame(strip, 105, 18, 3, 12, gold)
	pin.ZIndex = 3
	local plate = frame(gui, 0, 0, 180, 54, ink)
	plate.Name = "FieldStatus"
	plate.BackgroundTransparency = 1
	local health = overlay(plate, 178, 54)
	health.Name = "Vitals"
	local state = label(health, 10, 5, 83, 16, 12, white)
	local count = label(health, 98, 5, 69, 16, 11, cyan)
	state.TextXAlignment = Enum.TextXAlignment.Left
	count.TextXAlignment = Enum.TextXAlignment.Right
	local cross = frame(health, 10, 33, 13, 4, white)
	frame(cross, 5, -5, 4, 14, white)
	local value = label(health, 26, 23, 38, 23, 15, white)
	local track = frame(health, 68, 33, 100, 4, Color3.fromHex("42505C"))
	local hp = frame(track, 0, 0, 100, 8, white)
	local ammo = overlay(plate, 180, 54)
	ammo.BackgroundTransparency = 1
	ammo.Name = "Magazine"
	ammo.AnchorPoint = Vector2.new(1, 1)
	ammo.Position = UDim2.fromScale(1, 1)
	local title = label(ammo, 62, 0, 108, 15, 12, white)
	local capacity = label(ammo, 120, 19, 50, 23, 15, muted)
	title.TextXAlignment = Enum.TextXAlignment.Right
	capacity.TextXAlignment = Enum.TextXAlignment.Right
	local number = label(ammo, 61, 12, 56, 32, 29, white)
	number.TextXAlignment = Enum.TextXAlignment.Right
	local rail = frame(ammo, 10, 46, 160, 2, Color3.fromHex("42505C"))
	local bar = frame(rail, 0, 0, 122, 4, cyan)
	local warning = label(ammo, 0, -20, 142, 16, 12, gold)
	warning.TextXAlignment = Enum.TextXAlignment.Right
	local feedback = label(gui, 0, 0, 266, 22, 13, gold)
	feedback.AnchorPoint = Vector2.new(0.5, 0.5)
	feedback.Position = UDim2.fromScale(0.5, 0.64)
	local match = frame(gui, 0, 0, 108, 68, ink)
	match.Name = "Match"
	match.BackgroundTransparency = 1
	match.Visible = false
	local left = label(match, 5, 18, 50, 13, 10, cyan)
	local right = label(match, 5, 42, 50, 13, 10, gold)
	local leftScore = label(match, 55, 15, 49, 16, 15, white)
	local rightScore = label(match, 55, 39, 49, 16, 15, white)
	local timer = label(match, 58, 1, 46, 14, 12, white)
	local phaseLabel = label(match, 5, 1, 53, 14, 10, white)
	for _, item in { left, right, phaseLabel } do
		item.TextXAlignment = Enum.TextXAlignment.Left
	end
	for _, item in { leftScore, rightScore, timer } do
		item.TextXAlignment = Enum.TextXAlignment.Right
	end
	local matchScale = Instance.new("UIScale")
	matchScale.Parent = match
	local lumenTrack = frame(match, 5, 33, 98, 3, Color3.fromHex("354551"))
	local vantaTrack = frame(match, 5, 57, 98, 3, Color3.fromHex("354551"))
	local lumenBar = frame(lumenTrack, 0, 0, 0, 3, cyan)
	local vantaBar = frame(vantaTrack, 0, 0, 0, 3, gold)
	local streak = overlay(gui, 114, 23)
	streak.Name = "ScorestreakProgress"
	streak.AnchorPoint = Vector2.new(1, 1)
	streak.Visible = false
	local streakScale = Instance.new("UIScale")
	streakScale.Parent = streak
	local streakPoints = label(streak, 0, 0, 114, 16, 11, white)
	local kit = require(ReplicatedStorage.shared.FieldKit)
	local tiers = kit.tiers
	local badges = {}
	for i, name in kit.names do
		local item = frame(streak, 0, -(4 - i) * 26, 114, 23, ink)
		item.Name = name
		item.BackgroundTransparency = 0.32
		local edge = Instance.new("UIStroke")
		edge.Color = muted
		edge.Transparency = 0.7
		edge.Parent = item
		local caption = label(item, 8, 0, 68, 21, 11, white)
		caption.Text = name
		caption.TextXAlignment = Enum.TextXAlignment.Left
		local status = label(item, 74, 0, 36, 21, 10, muted)
		badges[i] = { item = item, edge = edge, status = status, caption = caption }
	end
	local updateKit = require(script.Parent.KitDisplay)(ammo, title, streak, streakPoints)
	local tierFill: { Frame } = {}
	for index in tiers do
		local offset = (index - 1) * 39
		local tierTrack = frame(streak, offset, 18, 36, 3, Color3.fromHex("354551"))
		tierFill[index] = frame(tierTrack, 0, 0, 0, 3, gold)
	end
	local endAt = 0
	local lastHealth = -1
	local bonuses, bonusUntil = 0, 0
	local lastReserve = -1
	local downs = 0
	local owner: Model? = nil
	local flash = frame(gui, 0, 0, 0, 3, Color3.fromHex("F35255"))
	flash.Size = UDim2.new(1, 0, 0, 3)
	local vignette: { Frame } = {}
	local function edge(name: string, position: UDim2, size: UDim2, anchor: Vector2, rotation: number)
		local v = frame(gui, 0, 0, 0, 0, Color3.fromHex("D21F28"))
		v.Name = name
		v.AnchorPoint = anchor
		v.Position = position
		v.Size = size
		v.BackgroundTransparency = 1
		v.BorderSizePixel = 0
		v.ZIndex = 0
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = rotation
		gradient.Transparency = NumberSequence.new(0, 1)
		gradient.Parent = v
		table.insert(vignette, v)
	end
	edge("DamageTop", UDim2.fromScale(0.5, 0), UDim2.new(1, 0, 0, 96), Vector2.new(0.5, 0), 90)
	edge("DamageBottom", UDim2.fromScale(0.5, 1), UDim2.new(1, 0, 0, 96), Vector2.new(0.5, 1), 270)
	edge("DamageLeft", UDim2.fromScale(0, 0.5), UDim2.new(0, 84, 1, 0), Vector2.new(0, 0.5), 0)
	edge("DamageRight", UDim2.fromScale(1, 0.5), UDim2.new(0, 84, 1, 0), Vector2.new(1, 0.5), 180)
	local damageAt = 0
	local scale = Instance.new("UIScale")
	scale.Parent = plate
	local compact = false
	local lastHits = -1
	local lastMatch = ""
	local lastOperator = ""
	local canShowBearing = false
	local desktop: { [GuiObject]: { UDim2 } } = {}
	for _, item in { health, ammo, track, value, cross, count, title, number, capacity, rail, warning } do
		desktop[item] = { item.Position, item.Size }
	end
	local function dockScore()
		-- The map already accounts for device insets and the Roblox top bar.
		match.Position = radar.Position + UDim2.fromOffset(0, radar.Size.Y.Offset + 4)
	end
	radar:GetPropertyChangedSignal("Position"):Connect(dockScore)
	radar:GetPropertyChangedSignal("Size"):Connect(dockScore)
	local function layout()
		local width = gui.AbsoluteSize.X
		local height = gui.AbsoluteSize.Y
		compact = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local narrow = compact or width < 600
		scale.Scale = if narrow then math.clamp(width / 710, 0.8, 0.96) else math.clamp(height / 800, 0.85, 1.2)
		matchScale.Scale = if narrow then 0.9 else math.clamp(height / 720, 0.96, 1.15)
		dockScore()
		streakScale.Scale = if narrow then 0.95 else math.clamp(height / 720, 1, 1.2)
		streak.AnchorPoint = Vector2.new(if narrow then 0.5 else 1, 1)
		streak.Position = if narrow
			then UDim2.new(0.5, if width < 555 then -62 elseif width < 620 then -35 else -14, 1, -57)
			else UDim2.new(1, -25, 1, -19 - 74 * scale.Scale)
		feedback.Position = UDim2.fromScale(0.5, if narrow then 0.60 else 0.579)
		local damageSize = math.clamp(height * 0.16, 32, 96)
		vignette[1].Size = UDim2.new(1, 0, 0, damageSize)
		vignette[2].Size = vignette[1].Size
		lastHits = -1
		if narrow then
			plate.Size = UDim2.fromOffset(180, 54)
			plate.AnchorPoint = Vector2.new(0.5, 1)
			plate.Position = UDim2.new(0.5, if width < 555 then -62 elseif width < 620 then -35 else -14, 1, -5)
			health.Size = UDim2.fromOffset(97, 54)
			ammo.Size = UDim2.fromOffset(81, 54)
			track.Position = UDim2.fromOffset(8, 44)
			track.Size = UDim2.fromOffset(81, 4)
			value.Position = UDim2.fromOffset(25, 19)
			cross.Position = UDim2.fromOffset(9, 28)
			count.Position = UDim2.fromOffset(63, 22)
			count.Size = UDim2.fromOffset(26, 16)
			count.TextSize = 10
			title.Position = UDim2.fromOffset(1, 4)
			title.Size = UDim2.fromOffset(79, 15)
			title.TextXAlignment = Enum.TextXAlignment.Center
			number.Position = UDim2.fromOffset(1, 17)
			number.Size = UDim2.fromOffset(39, 26)
			capacity.Position = UDim2.fromOffset(39, 22)
			capacity.Size = UDim2.fromOffset(39, 16)
			capacity.TextSize = 11
			number.TextSize = 21
			capacity.Visible = true
			rail.Size = UDim2.fromOffset(61, 4)
			warning.Position = UDim2.fromOffset(-62, 4)
		else
			for item, rect in desktop do
				item.Position = rect[1]
				item.Size = rect[2]
			end
			title.TextXAlignment = Enum.TextXAlignment.Right
			count.TextSize = 11
			capacity.TextSize = 15
			number.TextSize = 29
			capacity.Visible = true
			plate.AnchorPoint = Vector2.new(0.5, 1)
			plate.Position = UDim2.new(0.5, 0, 1, -18)
			plate.Size = UDim2.fromOffset((width - 40) / scale.Scale, 54)
		end
		canShowBearing = not compact and width >= 630 and (width - 212) / 2 > math.min(142, height * 0.26) + 68
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
	layout()
	local last = -1
	local lastMax, lastCharge = -1, -1
	local lastMode = ""
	local wasStowed, wasRefilling = false, false
	return function(
		cam: Camera,
		mode: string,
		hits: number,
		charge: number,
		stowed: boolean,
		refilling: boolean,
		phase: number
	)
		map(cam)
		local character = player.Character
		local h = character and character:FindFirstChildOfClass("Humanoid")
		local now = os.clock()
		if character ~= owner then
			owner = character
			lastHealth = -1
			downs = 0
			bonuses, bonusUntil = 0, 0
			endAt = 0
			damageAt = 0
		end
		if h and character then
			if h.Health ~= lastHealth or h.MaxHealth ~= lastMax then
				lastMax = h.MaxHealth
				local fraction = math.clamp(h.Health / math.max(1, lastMax), 0, 1)
				if h.Health < lastHealth then
					damageAt = now + 0.38
				end
				lastHealth = h.Health
				hp.Size = UDim2.fromScale(fraction, 1)
				hp.BackgroundColor3 = if fraction < 0.3 then flash.BackgroundColor3 else white
				value.Text = tostring(math.ceil(h.Health))
			end
			local b = character:GetAttribute("VFHeadBonuses") or 0
			if b > bonuses then
				bonusUntil = now + 1.6
			end
			bonuses = b
			local nextDowns = character:GetAttribute("VFPracticeDowns") or 0
			if nextDowns > downs then
				if bonusUntil < now + 1.48 then
					bonusUntil = 0
				end
				endAt = now + 1.6
			end
			downs = nextDowns
		end
		local reduced = player:GetAttribute("VFReducedMotion") == true
		flash.BackgroundTransparency = if reduced then 1 else 1 - math.clamp((damageAt - now) * 2, 0, 0.75)
		local hurt = math.clamp((damageAt - now) / 0.38, 0, 1)
		local life = if h then math.clamp(h.Health / math.max(1, h.MaxHealth), 0, 1) else 1
		local pulse = if reduced then 0 else 0.06 * math.sin(now * 6)
		local low = if life < 0.32 then (0.18 + pulse) * (1 - life / 0.32) else 0
		local veil = math.max(if reduced then hurt * 0.23 else hurt * 0.42, low)
		for _, edgeFrame in vignette do
			edgeFrame.BackgroundTransparency = 1 - veil
		end
		feedback.Visible = now < endAt
		if feedback.Visible then
			feedback.Text = if now < bonusUntil then "+100 ELIMINATION   +50 HEADSHOT" else "+100 ELIMINATION"
			feedback.TextTransparency = math.clamp(1 - (endAt - now) * 3, 0, 1)
		end
		local reserve = if h then h:GetAttribute("VFReserve") else nil
		if reserve ~= lastReserve or charge ~= lastCharge or stowed ~= wasStowed or refilling ~= wasRefilling then
			lastCharge, wasStowed, wasRefilling = charge, stowed, refilling
			lastReserve = reserve
			capacity.Text = if stowed
				then ""
				elseif refilling then "RELOAD"
				elseif reserve then "/  " .. reserve
				else "AUTO"
			number.TextColor3 = if charge <= 5 then gold else white
			number.Text = if stowed then "" else tostring(charge)
			rail.Visible = not stowed
			warning.Text = if not stowed
					and not refilling
					and charge <= 5
				then (if charge == 0 then (if reserve == 0 then "EMPTY" else "RELOAD") else "LOW AMMO")
				else ""
		end
		title.Visible = not ((compact or gui.AbsoluteSize.X < 600) and warning.Text ~= "")
		local rs = ReplicatedStorage
		local active = player:GetAttribute("VFDeployReady") == "DeadHarbor" and rs:GetAttribute("VFPvP") == true
		strip.Visible = canShowBearing
			and (
				active
				or rs:GetAttribute("VFMap") ~= "DeadHarbor"
				or player:GetAttribute("VFDeployReady") == "TrainingFacility"
			)
		local look = cam.CFrame.LookVector
		local heading = math.round(math.deg(math.atan2(look.X, -look.Z)) * 2) / 2 % 360
		if strip.Visible and heading ~= last then
			last = heading
			for i, tick in ticks do
				local step = math.floor(heading / 5) + i - 13
				local x = (step * 5 - heading) * 1.85
				local major = step % 9 == 0
				local mark = marks[i]
				tick.Position = UDim2.fromOffset(106 + x, 19)
				tick.Size = UDim2.fromOffset(1, if major then 9 elseif step % 3 == 0 then 6 else 3)
				tick.BackgroundTransparency = 0.15 + 0.7 * math.abs(x) / 110
				mark.Text = if major
					then points[(step / 9) % 8 + 1]
					elseif step % 3 == 0 then tostring(step * 5 % 360)
					else ""
				mark.TextColor3 = if major then gold else white
				mark.TextTransparency = math.clamp((math.abs(x) - 70) / 35, 0, 1)
			end
		end
		local operator = player.DisplayName
		if mode ~= lastMode or operator ~= lastOperator then
			lastOperator = operator
			lastMode = mode
			state.Text = if mode == "Idle" then operator else string.upper(mode)
			state.TextTruncate = Enum.TextTruncate.AtEnd
		end
		if hits ~= lastHits then
			lastHits = hits
			count.Text = string.format(if compact or gui.AbsoluteSize.X < 600 then "×%02d" else "%02d  HITS", hits)
		end
		bar.BackgroundColor3 = if refilling or charge <= 5 then gold else cyan
		bar.Size = UDim2.fromScale(
			math.clamp(
				if refilling then phase else charge / math.max(1, if h then h:GetAttribute("VFCapacity") or 24 else 24),
				0,
				1
			),
			1
		)
		local matchPhase = rs:GetAttribute("VFMatchPhase")
		if match.Visible ~= active then
			match.Visible = active
		end
		streak.Visible = localTestBuild and active and matchPhase == "Active"
		updateKit(h, compact or gui.AbsoluteSize.X < 600, downs + 0.5 * bonuses, refilling)
		local earned = downs * 100 + bonuses * 50
		local used = if h then h:GetAttribute("VFUsed") or 0 else 0
		local ready = kit.ready(earned, used)
		if streak.Visible then
			local previous = 0
			for i, threshold in tiers do
				local badge = badges[i]
				badge.item.Visible = not compact and gui.AbsoluteSize.X >= 600
				badge.status.Text = if i <= used then "USED" elseif ready == i then "READY" else tostring(threshold)
				local tint = if ready == i then gold elseif i <= used then cyan else muted
				badge.caption.TextColor3 = tint
				badge.status.TextColor3 = tint
				badge.edge.Color = tint
				badge.edge.Transparency = if i == ready then 0.1 else 0.77
				tierFill[i].Size = UDim2.fromScale(math.clamp((earned - previous) / (threshold - previous), 0, 1), 1)
				previous = threshold
			end
		end
		if not active then
			return
		end
		local clock = tonumber(rs:GetAttribute("VFMatchClock")) or 0
		local l = tonumber(rs:GetAttribute("VFScoreLumen")) or 0
		local v = tonumber(rs:GetAttribute("VFScoreVanta")) or 0
		local team = player:GetAttribute("VFTeam")
		local winner = rs:GetAttribute("VFMatchWinner") or ""
		local limit = math.max(1, tonumber(rs:GetAttribute("VFScoreLimit")) or 50)
		local accessible = player:GetAttribute("VFColorblind") == true
		local key = string.format(
			"%s/%s/%s/%d/%d/%d/%d/%d/%s",
			tostring(matchPhase),
			tostring(team),
			winner,
			clock,
			l,
			v,
			limit,
			downs,
			tostring(accessible)
		)
		if lastMatch == key then
			return
		end
		lastMatch = key
		left.Text = if team == "Lumen" then "LUMEN •" else "LUMEN"
		right.Text = if team == "Vanta" then "• VANTA" else "VANTA"
		local hostile = if accessible then gold else Color3.fromHex("FF7669")
		left.TextColor3 = if team == "Vanta" then hostile else cyan
		right.TextColor3 = if team == "Vanta" then cyan else hostile
		leftScore.TextColor3 = left.TextColor3
		rightScore.TextColor3 = right.TextColor3
		lumenBar.BackgroundColor3 = left.TextColor3
		vantaBar.BackgroundColor3 = right.TextColor3
		leftScore.Text, rightScore.Text = tostring(l), tostring(v)
		lumenBar.Size = UDim2.fromScale(math.clamp(l / limit, 0, 1), 1)
		vantaBar.Size = UDim2.fromScale(math.clamp(v / limit, 0, 1), 1)
		timer.Text = string.format("%02d:%02d", clock // 60, clock % 60)
		phaseLabel.Text = if matchPhase == "Results"
			then (if winner == "Draw" then "DRAW" elseif winner == team then "VICTORY" else "DEFEAT")
			elseif matchPhase == "Countdown" then "READY"
			else "TDM"
	end
end
return build
