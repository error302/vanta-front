--!strict
-- The split desktop panels fold into a single reserved footprint on touch.
local gold = Color3.fromHex("FFBE65")
local cyan = Color3.fromHex("88DEEC")
local muted = Color3.fromHex("B9C9D4")
local white = Color3.fromHex("F6F8FF")
local ink = Color3.fromHex("090E18")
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
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = color
	t.TextSize = size
	t.TextStrokeTransparency = 0.68
	t.Text = ""
	t.Parent = parent
	return t
end
local function panel(parent: Instance, width: number, height: number, reverse: boolean)
	local box = frame(parent, 0, 0, width, height, ink)
	box.BackgroundTransparency = 0.14
	local fade = Instance.new("UIGradient")
	fade.Rotation = if reverse then 180 else 0
	fade.Transparency = NumberSequence.new(0, 0.32)
	fade.Parent = box
	frame(box, 0, 0, width, 1, white).BackgroundTransparency = 0.77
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
	local health = panel(plate, 178, 54, false)
	health.Name = "Vitals"
	local state = label(health, 10, 5, 83, 16, 12, white)
	local count = label(health, 98, 5, 69, 16, 11, cyan)
	state.TextXAlignment = Enum.TextXAlignment.Left
	count.TextXAlignment = Enum.TextXAlignment.Right
	local cross = frame(health, 10, 33, 13, 4, white)
	frame(cross, 5, -5, 4, 14, white)
	local value = label(health, 26, 23, 38, 23, 15, white)
	local track = frame(health, 68, 31, 100, 8, Color3.fromHex("42505C"))
	local hp = frame(track, 0, 0, 100, 8, white)
	local ammo = panel(plate, 142, 54, true)
	ammo.Name = "Magazine"
	ammo.AnchorPoint = Vector2.new(1, 1)
	ammo.Position = UDim2.fromScale(1, 1)
	local title = label(ammo, 68, 6, 64, 16, 13, white)
	local capacity = label(ammo, 68, 22, 64, 16, 11, muted)
	title.TextXAlignment = Enum.TextXAlignment.Right
	capacity.TextXAlignment = Enum.TextXAlignment.Right
	local number = label(ammo, 6, 1, 56, 42, 34, white)
	local rail = frame(ammo, 10, 44, 122, 4, Color3.fromHex("42505C"))
	local bar = frame(rail, 0, 0, 122, 4, cyan)
	local warning = label(ammo, 0, -20, 142, 16, 12, gold)
	warning.TextXAlignment = Enum.TextXAlignment.Right
	local feedback = label(gui, 0, 0, 224, 22, 13, gold)
	feedback.AnchorPoint = Vector2.new(0.5, 0.5)
	feedback.Position = UDim2.fromScale(0.5, 0.64)
	local endAt = 0
	local lastHealth = -1
	local downs = 0
	local owner: Model? = nil
	local flash = frame(gui, 0, 0, 0, 3, Color3.fromHex("F35255"))
	flash.Size = UDim2.new(1, 0, 0, 3)
	local damageAt = 0
	local scale = Instance.new("UIScale")
	scale.Parent = plate
	local compact = game:GetService("UserInputService").TouchEnabled
	local lastHits = -1
	local desktop: { [GuiObject]: { UDim2 } } = {}
	for _, item in { health, ammo, track, value, cross, count, title, number, rail, warning } do
		desktop[item] = { item.Position, item.Size }
	end
	local function layout()
		local width = gui.AbsoluteSize.X
		lastHits = -1
		if compact or width < 600 then
			scale.Scale = math.clamp(width / 640, 0.76, 1.1)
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
			number.Size = UDim2.fromOffset(79, 26)
			number.TextSize = 23
			capacity.Visible = false
			rail.Size = UDim2.fromOffset(61, 4)
			warning.Position = UDim2.fromOffset(-62, -20)
		else
			for item, rect in desktop do
				item.Position = rect[1]
				item.Size = rect[2]
			end
			title.TextXAlignment = Enum.TextXAlignment.Right
			count.TextSize = 11
			number.TextSize = 34
			capacity.Visible = true
			scale.Scale = math.clamp(width / 1140, 0.95, 1.4)
			plate.AnchorPoint = Vector2.new(0.5, 1)
			plate.Position = UDim2.new(0.5, 0, 1, -18)
			plate.Size = UDim2.fromOffset((width - 40) / scale.Scale, 54)
		end
		strip.Visible = game.ReplicatedStorage:GetAttribute("VFMap") ~= "DeadHarbor"
			and width >= 630
			and (width - 212) / 2 > math.min(142, gui.AbsoluteSize.Y * 0.26) + 68
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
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
			local nextDowns = character:GetAttribute("VFPracticeDowns") or 0
			if nextDowns > downs then
				endAt = now + 1.6
			end
			downs = nextDowns
		end
		flash.BackgroundTransparency = 1 - math.clamp((damageAt - now) * 2, 0, 0.75)
		feedback.Visible = now < endAt
		if feedback.Visible then
			feedback.Text = string.format("BOT DOWN   /   %02d", downs)
			feedback.TextTransparency = math.clamp(1 - (endAt - now) * 3, 0, 1)
		end
		if charge ~= lastCharge or stowed ~= wasStowed or refilling ~= wasRefilling then
			lastCharge, wasStowed, wasRefilling = charge, stowed, refilling
			title.Text = if stowed then "FISTS" elseif refilling then "LOAD" else "ARC-7"
			capacity.Text = if stowed then "" elseif refilling then "RELOAD" else "AUTO"
			number.TextColor3 = if charge <= 5 then gold else white
			number.Text = if stowed then "" else tostring(charge)
			rail.Visible = not stowed
			warning.Text = if not stowed
					and not refilling
					and charge <= 5
				then (if charge == 0 then "RELOAD" else "LOW AMMO")
				else ""
		end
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
		if mode ~= lastMode then
			lastMode = mode
			state.Text = if mode == "Idle" then "ZERO" else string.upper(mode)
		end
		if hits ~= lastHits then
			lastHits = hits
			count.Text = string.format(if compact or gui.AbsoluteSize.X < 600 then "×%02d" else "%02d  HITS", hits)
		end
		bar.BackgroundColor3 = if refilling or charge <= 5 then gold else cyan
		bar.Size = UDim2.fromScale(math.clamp(if refilling then phase else charge / 24, 0, 1), 1)
	end
end
return build
