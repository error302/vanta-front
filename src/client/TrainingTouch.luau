--!strict
-- Thumb zones around the stock dynamic stick and jump button.
local screen = Instance.new("ScreenGui")
screen.Name = "VF_TrainingControls"
screen.ResetOnSpawn = false
screen.Enabled = false
screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
screen.Parent = playerGui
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
	stroke.Transparency = if wide then 0.72 else 0.58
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
	a.BackgroundTransparency = 0.05
	a.BorderSizePixel = 0
	round(a, 0)
	a.Parent = p
	return a
end
-- The whole button remains touchable. Only the small etched glyph and a
-- faint contact surface are drawn at rest.
local function dial(b: TextButton, diameter: number, tint: Color3)
	local edge = shape(b, 0, 0, diameter, diameter, 0)
	edge.BackgroundTransparency = 1
	rim(edge, tint, 1.5).Transparency = 0.22
end
local view = button("View", 52, -97, 84, true)
view.TextColor3 = Color3.fromHex("76E7FD")
view.TextSize = 16
local shoulder = button("Shoulder", 64, -105, 34, true)
shoulder.TextSize = 15
-- Pause/menu parity with F2 and the gamepad Start button. MenuApp wires the
-- activation so the menu's own open guards stay in one place.
local menu = button("MENU", 54, 39, 84, true)
for j = -1, 1 do
	shape(menu, 0, j * 5, 18, 2, 0)
end
local evade = button("Evade", 53, -185, -108)
local roll = button("Roll", 56, -211, -148)
shape(evade, 9, -5, 7, 7, 0)
shape(evade, 0, 0, 16, 5, -19)
shape(evade, 12, 0, 14, 3, -23)
shape(evade, -11, 3, 13, 3, 8)
shape(evade, -12, -4, 10, 2, 0, mint)
local circle = shape(roll, 0, 0, 17, 17, 0)
circle.BackgroundTransparency = 1
rim(circle, snow, 2)
shape(roll, 8, -3, 6, 6, 45, mint)
shape(roll, 0, 0, 5, 5, 0)
local reload = button("Reload", 48, -47, -213)
for _, sign in { -1, 1 } do
	shape(reload, 0, sign * 6, 16, 2, 0)
	shape(reload, sign * 6, sign * 4, 7, 2, 42)
	shape(reload, -sign * 8, sign * 3, 2, 6, 0)
end
local sprint = button("RUN", 54, 70, -169)
local crouch = button("LOW", 56, -125, -53)
local aim = button("FOCUS", 52, -130, -180)
local pulse = button("PULSE", 72, -58, -137)
local leftFire = button("LeftFire", 60, 145, 106)
local cyan = Color3.fromHex("76E7FD")
local function trigger(b: TextButton, diameter: number, accent: Color3)
	dial(b, diameter, accent)
	shape(b, -1, 1, 18, 7, -45)
	shape(b, 7, -7, 4, 6, -45, accent)
	shape(b, -10, 10, 2, 10, -45, accent)
end
trigger(pulse, 60, mint)
trigger(leftFire, 48, cyan)
local aimRing = shape(aim, 0, 0, 18, 18, 0)
aimRing.BackgroundTransparency = 1
rim(aimRing, snow, 2)
for _, sign in { -1, 1 } do
	shape(aim, 11 * sign, 0, 7, 2, 0)
	shape(aim, 0, 11 * sign, 2, 7, 0)
	for _, y in { -4, 3 } do
		shape(sprint, 5 * sign, y, 13, 3, 36 * sign)
	end
end
shape(crouch, 5, -12, 8, 8, 0)
shape(crouch, 0, -3, 6, 16, 37)
shape(crouch, 4, -3, 14, 3, 16)
shape(crouch, 2, 5, 17, 5, -19)
shape(crouch, 6, 9, 13, 4, -49)
shape(crouch, -9, 9, 12, 4, -37)
local custom = {}
local firstPerson = true
local function update(first: boolean, side: number)
	firstPerson = first
	view.Text = if first then "TPS" else "FPS"
	shoulder.Text = if side == 1 then "◀  L" else "R  ▶"
end
local function lock(on: boolean)
	sprint.BackgroundColor3 = if on then Color3.fromHex("805317") else ink
end
local function motion(
	mode: string,
	tac: boolean,
	manual: boolean,
	queued: boolean?,
	moving: boolean,
	aiming: boolean,
	editing: boolean,
	canReload: boolean
)
	local prone = mode == "Prone"
	local slide = mode == "Slide"
	local dive = mode == "Dive"
	local canDodge = moving and not prone and not aiming
	-- Retain configured shortcuts. Show every target in the layout editor.
	view.Visible = true
	shoulder.Visible = editing or not firstPerson
	roll.Visible = editing or canDodge or prone or mode == "Roll" or custom.Roll ~= nil
	evade.Visible = editing or canDodge or dive or custom.Evade ~= nil
	sprint.Visible = editing or manual or (moving and not aiming and not prone) or custom.RUN ~= nil
	reload.Visible = editing or (aim.Visible and (canReload or custom.Reload ~= nil))
	lock(tac or manual)
	crouch.BackgroundColor3 = if slide or prone or (dive and queued) then Color3.fromHex("805317") else ink
	evade.BackgroundColor3 = if dive then Color3.fromHex("805317") else ink
	roll.BackgroundColor3 = if mode == "Roll" then Color3.fromHex("805317") else ink
end
-- Roblox owns the dynamic touch region, drag trail and all gestures. Its
-- initial two concentric images use the native frame's padded coordinates.
local function placeHint()
	local native = playerGui:FindFirstChild("TouchGui")
	local frame = native and native:FindFirstChild("DynamicThumbstickFrame", true)
	if not screen.Enabled or not frame or not frame:IsA("GuiObject") then
		return
	end
	local ring = frame:FindFirstChild("ThumbstickStart", true)
	local dot = frame:FindFirstChild("ThumbstickEnd", true)
	if not ring or not ring:IsA("ImageLabel") or not dot or not dot:IsA("ImageLabel") then
		return
	end
	-- Never recenter an active or fading drag, or touch a fixed joystick.
	local parent = ring.Parent
	if
		not parent
		or not parent:IsA("GuiObject")
		or dot.Parent ~= parent
		or ring.Position ~= dot.Position
		or ring.ImageTransparency > 0
		or dot.ImageTransparency > 0
		or ring.AbsoluteSize.X <= dot.AbsoluteSize.X
	then
		return
	end
	local size = screen.AbsoluteSize
	local r = ring.AbsoluteSize.X / 2
	local lo = frame.AbsolutePosition:Max(screen.AbsolutePosition) + Vector2.one * r
	local hi = (frame.AbsolutePosition + frame.AbsoluteSize):Min(screen.AbsolutePosition + size) - Vector2.one * r
	if hi.X < lo.X or hi.Y < lo.Y then
		return
	end
	local x, y = mobile.stickHint(size.X, size.Y, r)
	local center = (screen.AbsolutePosition + Vector2.new(x, y)):Max(lo):Min(hi)
	local point = center - parent.AbsolutePosition
	ring.Position = UDim2.fromOffset(point.X, point.Y)
	dot.Position = ring.Position
end
screen:GetPropertyChangedSignal("Enabled"):Connect(function()
	task.defer(placeHint)
end)
local guiService = game:GetService("GuiService")
local layout: () -> ()
local function watchJump(child: Instance?)
	if child and child:IsA("GuiObject") then
		child:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			task.defer(layout)
		end)
		task.defer(layout)
	end
end
local watchedStick: GuiObject? = nil
local stickPosition: RBXScriptConnection? = nil
local stickSize: RBXScriptConnection? = nil
local function watchStick(child: Instance?)
	if not child or not child:IsA("GuiObject") or child == watchedStick then
		return
	end
	if stickPosition then
		stickPosition:Disconnect()
	end
	if stickSize then
		stickSize:Disconnect()
	end
	watchedStick = child
	stickPosition = child:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		task.defer(layout)
	end)
	stickSize = child:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(layout)
	end)
	task.defer(layout)
end
local function watchNative(gui: Instance)
	if gui.Name ~= "TouchGui" then
		return
	end
	gui.DescendantAdded:Connect(function(child)
		if child.Name == "ThumbstickEnd" or child.Name == "ThumbstickStart" then
			task.defer(placeHint)
		elseif child.Name == "JumpButton" then
			watchJump(child)
		elseif child.Name == "DynamicThumbstickFrame" then
			watchStick(child)
		end
	end)
	watchJump(gui:FindFirstChild("JumpButton", true))
	watchStick(gui:FindFirstChild("DynamicThumbstickFrame", true))
	task.defer(placeHint)
end
layout = function()
	local size = screen.AbsoluteSize
	local native = playerGui:FindFirstChild("TouchGui")
	local jump = native and native:FindFirstChild("JumpButton", true)
	local large = jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X >= 100
	local top = math.max(58, -screen.AbsolutePosition.Y, guiService:GetGuiInset().Y)
	local fit = mobile.fit(size.X, size.Y, large, top)
	local stick = native and native:FindFirstChild("DynamicThumbstickFrame", true)
	if stick and stick:IsA("GuiObject") and stick.AbsoluteSize.Y > 0 then
		local nativeTop = stick.AbsolutePosition.Y - screen.AbsolutePosition.Y
		mobile.leftRail(fit, size.X, size.Y, top, nativeTop)
	end
	task.defer(placeHint)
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
			elseif b == pulse or b == leftFire then 0.36
			elseif b == view or b == shoulder then 0.54
			elseif wide then 0.34
			else 0.33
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
playerGui.ChildAdded:Connect(watchNative)
local current = playerGui:FindFirstChild("TouchGui")
if current then
	watchNative(current)
end
screen:GetPropertyChangedSignal("AbsolutePosition"):Connect(layout)
guiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout)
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
