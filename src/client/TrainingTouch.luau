--!strict
-- Thumb zones around the stock dynamic stick and jump button.
local screen = Instance.new("ScreenGui")
screen.Name = "VF_TrainingControls"
screen.ResetOnSpawn = false
screen.Enabled = false
screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screen.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local mobile = require(game.ReplicatedStorage.shared.MobileLayout)
local userInput = game:GetService("UserInputService")
local ink = Color3.fromHex("0D1420")
local snow = Color3.fromHex("F2F7FD")
local mint = Color3.fromHex("FFC15C")
local function round(p: GuiObject, r: number)
	local u = Instance.new("UICorner")
	u.CornerRadius = UDim.new(0.5, r)
	u.Parent = p
end
local function rim(p: GuiObject, color: Color3, width: number)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = width
	stroke.Transparency = 0.28
	stroke.Parent = p
	return stroke
end
local function button(name: string, d: number, x: number, y: number, wide: boolean?)
	local b = Instance.new("TextButton")
	b.Name = name
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(if x < 0 then 1 else 0, x, if y < 0 then 1 else 0, y)
	b.Size = UDim2.fromOffset(d, if wide then 42 else d)
	b.Text = ""
	b.BackgroundColor3 = ink
	b.BackgroundTransparency = 0.57
	b.AutoButtonColor = false
	b.TextSize = 11
	b.TextColor3 = snow
	b.TextStrokeTransparency = 0.26
	b.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	b.BorderSizePixel = 0
	b.Selectable = false
	if wide then
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 5)
	else
		round(b, 0)
	end
	local stroke = rim(b, snow, 1)
	stroke.Transparency = if wide then 0.91 else 0.76
	b.Parent = screen
	local finger: InputObject? = nil
	local function reset()
		finger = nil
		b.BackgroundTransparency = b:GetAttribute("RestAlpha") or 0.57
		stroke.Color = snow
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch and not finger then
			finger = i
			b.BackgroundTransparency = 0.23
			stroke.Color = mint
		end
	end)
	userInput.InputEnded:Connect(function(i)
		if i == finger then
			reset()
		end
	end)
	userInput.WindowFocusReleased:Connect(reset)
	screen:GetPropertyChangedSignal("Enabled"):Connect(reset)
	return b
end
local function shape(p: GuiObject, x: number, y: number, w: number, h: number, angle: number, color: Color3?)
	local a = Instance.new("Frame")
	a.AnchorPoint = Vector2.new(0.5, 0.5)
	a.Position = UDim2.new(0.5, x, 0.5, y)
	a.Size = UDim2.fromOffset(w, h)
	a.Rotation = angle
	a.BackgroundColor3 = color or snow
	a.BorderSizePixel = 0
	round(a, 0)
	a.Parent = p
	return a
end
local function ring(p: GuiObject, d: number, color: Color3)
	local a = shape(p, 0, 0, d, d, 0)
	a.BackgroundTransparency = 1
	rim(a, color, 2)
end
local view = button("View", 52, -97, 84, true)
view.TextColor3 = Color3.fromHex("76E7FD")
view.TextSize = 13
local shoulder = button("Shoulder", 64, -105, 34, true)
-- Pause/menu parity with F2 and the gamepad Start button. MenuApp wires the
-- activation so the menu's own open guards stay in one place.
local menu = button("MENU", 54, 39, 84, true)
for j = -1, 1 do
	shape(menu, 0, j * 5, 18, 2, 0)
end
local evade = button("Evade", 53, -185, -108)
evade.Text = "DIVE"
local roll = button("Roll", 56, -211, -148)
roll.Text = "ROLL"
-- Draw movement glyphs locally so they stay legible across phone resolutions.
local function caption(b: TextButton, word: string)
	b.Text = ""
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0, 13)
	t.Position = UDim2.new(0, 0, 0.5, 6)
	t.BackgroundTransparency = 1
	t.TextStrokeTransparency = 0.22
	t.TextColor3 = snow
	t.TextSize = 9
	t.Text = word
	t.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	t.Parent = b
	return t
end
caption(evade, "DIVE")
shape(evade, 8, -10, 7, 7, 0)
shape(evade, 0, -5, 16, 5, -19)
shape(evade, 12, -5, 14, 3, -23)
shape(evade, -11, -2, 13, 3, 8)
shape(evade, -12, -9, 10, 2, 0, mint)
caption(roll, "ROLL")
local circle = shape(roll, 0, -6, 16, 16, 0)
circle.BackgroundTransparency = 1
rim(circle, snow, 2)
shape(roll, 8, -9, 6, 6, 45, mint)
shape(roll, 0, -6, 5, 5, 0)
local reload = button("Reload", 48, -47, -213)
caption(reload, "RELOAD")
-- Two chasing arrows with open corners.
for _, sign in { -1, 1 } do
	shape(reload, 0, -6 + sign * 6, 16, 2, 0)
	shape(reload, sign * 6, -6 + sign * 4, 7, 2, 42)
	shape(reload, -sign * 8, -6 + sign * 3, 2, 6, 0)
end
local sprint = button("RUN", 54, 70, -169)
local crouch = button("LOW", 56, -125, -53)
local aim = button("FOCUS", 52, -130, -180)
local pulse = button("PULSE", 72, -58, -137)
local leftFire = button("LeftFire", 60, 145, 106)
local function trigger(b: TextButton, diameter: number, main: boolean)
	local accent = if main then mint else Color3.fromHex("76E7FD")
	ring(b, diameter, accent)
	-- Split bolt, repeated on either side for a single fire action.
	shape(b, -2, 2, 21, 8, -45)
	shape(b, 8, -8, 5, 7, -45, accent)
	shape(b, -12, 12, 3, 11, -45, accent)
end
trigger(pulse, 58, true)
trigger(leftFire, 48, false)
caption(aim, "AIM")
local aimRing = shape(aim, 0, -6, 16, 16, 0)
aimRing.BackgroundTransparency = 1
rim(aimRing, snow, 2)
for _, s in { -1, 1 } do
	shape(aim, 12 * s, -6, 7, 2, 0)
	for _, y in { -10, -3 } do
		shape(sprint, 5 * s, y, 13, 3, 36 * s, mint)
	end
end
local status = Instance.new("TextLabel")
status.Position = UDim2.new(0, 0, 0.5, 5)
status.Size = UDim2.new(1, 0, 0, 14)
status.Text = "RUN"
status.TextColor3 = snow
status.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
status.TextSize = 10
status.BackgroundTransparency = 1
status.Parent = sprint
shape(crouch, 5, -12, 8, 8, 0)
shape(crouch, 0, -3, 6, 16, 37)
shape(crouch, 4, -3, 14, 3, 16)
shape(crouch, 2, 5, 17, 5, -19)
shape(crouch, 6, 9, 13, 4, -49)
shape(crouch, -9, 9, 12, 4, -37)
for _, side in { -1, 1 } do
	shape(crouch, side * 3, 20, 9, 2, -side * 35, mint)
end
local function update(first: boolean, side: number)
	view.Text = if first then "TPS" else "FPS"
	shoulder.Visible = not first
	shoulder.Text = if side == 1 then "◀  L" else "R  ▶"
end
local function lock(on: boolean)
	status.Text = if on then "AUTO" else "RUN"
	sprint.BackgroundColor3 = if on then Color3.fromHex("805317") else ink
end
local hint = Instance.new("TextLabel")
hint.Size = UDim2.fromOffset(72, 14)
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 0, -1)
hint.BackgroundTransparency = 1
hint.Text = "LOW"
hint.TextColor3 = mint
hint.TextStrokeTransparency = 0.18
hint.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
hint.TextSize = 10
hint.Parent = crouch
local proneHint = caption(crouch, "PRONE")
proneHint.Position = UDim2.new(0, 0, 1, -1)
local function motion(mode: string, tac: boolean, manual: boolean, queued: boolean?)
	local diving = mode == "Dive"
	local fast = (tac or manual) and mode ~= "Prone"
	local sliding = mode == "Slide"
	hint.Text = if diving
		then (if queued then "UNDO" else "STAY LOW")
		elseif mode == "Prone" then "RISE"
		elseif sliding then "CANCEL"
		elseif fast then "SLIDE"
		else "LOW"
	proneHint.Visible = hint.Text == "LOW" and screen.AbsoluteSize.Y >= 320
	status.Text = if tac then "TAC" elseif manual then "AUTO" else "RUN"
	sprint.BackgroundColor3 = if fast then Color3.fromHex("805317") else ink
	crouch.BackgroundColor3 = if sliding then Color3.fromHex("805317") else ink
	evade.BackgroundColor3 = if mode == "Dive" then Color3.fromHex("805317") else ink
	roll.BackgroundColor3 = if mode == "Roll" then Color3.fromHex("805317") else ink
end
local custom = {}
local function layout()
	local size = screen.AbsoluteSize
	local fit = mobile.fit(size.X, size.Y)
	local scale = fit.scale
	screen:SetAttribute("TouchScale", scale)
	local function place(b: TextButton, x: number, y: number, d: number, wide: boolean?)
		local zoom = b:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		local spec = custom[b.Name]
		zoom.Scale = scale * (if spec then spec.size else 1)
		zoom.Parent = b
		b.Size = UDim2.fromOffset(d, if wide then 42 else d)
		b.Position = UDim2.new(if x < 0 then 1 else 0, x * scale, if y < 0 then 1 else 0, y * scale)
		local opacity = if spec
			then spec.opacity
			elseif b == pulse or b == leftFire then 0.54
			elseif wide then 0.32
			else 0.36
		b:SetAttribute("RestAlpha", 1 - opacity)
		b.BackgroundTransparency = 1 - opacity
		if spec and spec.x then
			local half = b.Size.X.Offset * zoom.Scale * 0.5 + 4
			local high = b.Size.Y.Offset * zoom.Scale * 0.5 + 4
			if size.X >= half * 2 and size.Y >= high * 2 then
				b.Position = UDim2.fromOffset(
					math.clamp(spec.x * size.X, half, size.X - half),
					math.clamp(spec.y * size.Y, high, size.Y - high)
				)
			end
		end
	end
	for _, b in { menu, view, shoulder, reload, aim, pulse, leftFire, evade, roll, crouch, sprint } do
		local p = fit.controls[b.Name]
		place(b, p[1], p[2], p[3], p[4])
	end
end
game.ReplicatedStorage:GetAttributeChangedSignal("VFPvP"):Connect(layout)
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
update(false, 1)
return {
	screen = screen,
	configure = function(specs)
		custom = specs
		layout()
	end,
	Evade = evade,
	Roll = roll,
	Reload = reload,
	Sprint = sprint,
	Crouch = crouch,
	Aim = aim,
	Pulse = pulse,
	LeftFire = leftFire,
	View = view,
	Shoulder = shoulder,
	Menu = menu,
	motion = motion,
	update = update,
	lock = lock,
}
