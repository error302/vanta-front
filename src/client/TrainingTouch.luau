--!strict
-- Thumb zones around the stock dynamic stick and jump button.
local screen = Instance.new("ScreenGui")
screen.Name = "VF_TrainingControls"
screen.ResetOnSpawn = false
screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screen.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local ink = Color3.fromHex("0D1420")
local snow = Color3.fromHex("F2F7FD")
local mint = Color3.fromHex("63F7DB")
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
	b.BackgroundTransparency = 0.39
	b.AutoButtonColor = false
	b.TextSize = 11
	b.TextColor3 = snow
	b.Font = Enum.Font.GothamBold
	b.BorderSizePixel = 0
	b.Selectable = false
	round(b, 0)
	local stroke = rim(b, snow, 1.3)
	b.Parent = screen
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch then
			b.BackgroundTransparency = 0.05
			stroke.Color = mint
		end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch then
			b.BackgroundTransparency = 0.39
			stroke.Color = snow
		end
	end)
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
local view = button("View", 54, -39, 34, true)
local shoulder = button("Shoulder", 64, -105, 34, true)
local stow = button("FISTS", 66, -201, -40, true)
local evade = button("Evade", 53, -185, -108)
evade.Text = "DIVE"
local prone = button("Prone", 60, -212, -41)
prone.Text = "PRONE"
local roll = button("Roll", 56, -211, -148)
roll.Text = "ROLL"
local reload = button("Reload", 48, -47, -213)
reload.Text = "RLD"
local sprint = button("RUN", 54, 70, -169)
local crouch = button("LOW", 56, -125, -53)
local aim = button("FOCUS", 52, -130, -180)
local pulse = button("PULSE", 72, -58, -137)
ring(pulse, 62, mint)
ring(pulse, 24, snow)
shape(pulse, 0, 0, 10, 10, 0, mint)
ring(aim, 21, snow)
for _, s in { -1, 1 } do
	shape(aim, 13 * s, 0, 9, 2, 0)
	shape(aim, 0, s * 13, 2, 9, 0)
	for _, y in { -10, -3 } do
		shape(sprint, 5 * s, y, 13, 3, 36 * s, mint)
	end
end
local status = Instance.new("TextLabel")
status.Position = UDim2.new(0, 0, 0.5, 5)
status.Size = UDim2.new(1, 0, 0, 14)
status.Text = "RUN"
status.TextColor3 = snow
status.Font = Enum.Font.GothamBold
status.TextSize = 10
status.BackgroundTransparency = 1
status.Parent = sprint
shape(crouch, 5, -12, 8, 8, 0)
shape(crouch, 0, -3, 6, 16, 37)
shape(crouch, 4, -3, 14, 3, 16)
shape(crouch, 2, 5, 17, 5, -19)
shape(crouch, 6, 9, 13, 4, -49)
shape(crouch, -9, 9, 12, 4, -37)
shape(crouch, -4, 15, 27, 2, 0, mint)
local function update(first: boolean, side: number)
	view.Text = if first then "TPP" else "FPP"
	shoulder.Visible = not first
	shoulder.Text = if side == 1 then "◀  L" else "R  ▶"
end
local function lock(on: boolean)
	status.Text = if on then "AUTO" else "RUN"
	sprint.BackgroundColor3 = if on then Color3.fromHex("08775E") else ink
end
local hint = Instance.new("TextLabel")
hint.Size = UDim2.fromOffset(72, 14)
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 0, -1)
hint.BackgroundTransparency = 1
hint.Text = "LOW"
stow.Text = "FISTS"
hint.TextColor3 = mint
hint.TextStrokeTransparency = 0.18
hint.Font = Enum.Font.GothamBold
hint.TextSize = 10
hint.Parent = crouch
local function motion(mode: string, tac: boolean, manual: boolean)
	prone.Text = if mode == "Prone" then "RISE" else "PRONE"
	prone.BackgroundColor3 = if mode == "Prone" then Color3.fromHex("08775E") else ink
	local fast = tac or manual
	local sliding = mode == "Slide"
	hint.Text = if sliding then "CANCEL" elseif fast then "SLIDE" else "LOW"
	status.Text = if tac then "TAC" elseif manual then "AUTO" else "RUN"
	sprint.BackgroundColor3 = if fast then Color3.fromHex("08775E") else ink
	crouch.BackgroundColor3 = if sliding then Color3.fromHex("08775E") else ink
	evade.BackgroundColor3 = if mode == "Dive" then Color3.fromHex("08775E") else ink
	roll.BackgroundColor3 = if mode == "Roll" then Color3.fromHex("08775E") else ink
end
local function layout()
	local size = screen.AbsoluteSize
	local scale = math.clamp(math.min(size.Y / 375, size.X / 690), 0.8, 1.12)
	local function place(b: TextButton, x: number, y: number, d: number, wide: boolean?)
		local zoom = b:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		zoom.Scale = scale
		zoom.Parent = b
		b.Size = UDim2.fromOffset(d, if wide then 42 else d)
		b.Position = UDim2.new(if x < 0 then 1 else 0, x * scale, if y < 0 then 1 else 0, y * scale)
	end
	place(view, -39, 34, 54, true)
	place(shoulder, -105, 34, 62, true)
	place(stow, -179, if size.X < 635 then 84 else 34, 68, true)
	place(reload, -136, -212, 48)
	place(aim, -55, -216, 53)
	place(pulse, -55, -143, 70)
	place(evade, -143, -148, 56)
	place(prone, -212, -41, 62, true)
	place(roll, -212, -106, 55)
	place(crouch, -143, -55, 60)
	place(sprint, 74, -182, 56)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()
update(false, 1)
return {
	Evade = evade,
	Roll = roll,
	Prone = prone,
	Reload = reload,
	Stow = stow,
	Sprint = sprint,
	Crouch = crouch,
	Aim = aim,
	Pulse = pulse,
	View = view,
	Shoulder = shoulder,
	motion = motion,
	update = update,
	lock = lock,
}
