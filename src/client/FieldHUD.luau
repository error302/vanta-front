--!strict
-- One camera-relative bearing strip and one safe-area status strip.
local gold = Color3.fromHex("FFC15C")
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
	t.TextStrokeTransparency = 0.4
	t.Text = ""
	t.Parent = parent
	return t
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
	local plate = frame(gui, 0, 0, 176, 34, ink)
	plate.Name = "FieldStatus"
	plate.BackgroundTransparency = 0.28
	plate.AnchorPoint = Vector2.new(0.5, 1)
	plate.Position = UDim2.new(0.5, 0, 1, -5)
	frame(plate, 0, 0, 3, 34, gold)
	local state = label(plate, 10, 2, 74, 15, 11, white)
	local count = label(plate, 10, 16, 74, 14, 10, gold)
	state.TextXAlignment = Enum.TextXAlignment.Left
	count.TextXAlignment = Enum.TextXAlignment.Left
	frame(plate, 85, 6, 1, 22, white).BackgroundTransparency = 0.6
	local title = label(plate, 89, 1, 52, 28, 11, white)
	local number = label(plate, 139, 0, 36, 29, 20, white)
	local bar = frame(plate, 93, 28, 76, 2, gold)
	local health = frame(plate, 0, -17, 176, 16, ink)
	health.BackgroundTransparency = 0.32
	local value = label(health, 4, 0, 51, 16, 10, white)
	local track = frame(health, 52, 6, 117, 4, Color3.fromHex("42505C"))
	local hp = frame(track, 0, 0, 117, 4, white)
	local warning = label(plate, 0, -35, 176, 16, 11, gold)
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
	local function layout()
		local width = gui.AbsoluteSize.X
		scale.Scale = math.clamp(width / 640, 0.76, 1.1)
		plate.Position = UDim2.new(0.5, if width < 555 then -62 elseif width < 620 then -35 else -14, 1, -5)
		strip.Visible = width >= 630 and (width - 212) / 2 > math.min(142, gui.AbsoluteSize.Y * 0.26) + 68
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	local last = -1
	local lastMax, lastHits, lastCharge = -1, -1, -1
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
				value.Text = string.format("%d HP", math.ceil(h.Health))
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
			number.Text = if stowed then "" else tostring(charge)
			bar.Visible = not stowed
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
			count.Text = string.format("%02d  HITS", hits)
		end
		bar.Size = UDim2.fromOffset(76 * math.clamp(if refilling then phase else charge / 24, 0, 1), 2)
	end
end
return build
