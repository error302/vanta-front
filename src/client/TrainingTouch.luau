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
sprint.Visible = false
local crouch = button("LOW", 56, -125, -53)
local aim = button("FOCUS", 52, -130, -180)
local pulse = button("PULSE", 72, -58, -137)
local leftFire = button("LeftFire", 60, 145, 106)
leftFire.Visible = false
leftFire.Active = false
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
for _, limb in crouch:GetChildren() do
	if limb:IsA("Frame") then
		limb.Position -= UDim2.fromOffset(0, 4)
	end
end
-- Right-thumb artwork is native, so the polished silhouettes work even when
-- Roblox disables the EditableImage API. Keep the established button bounds.
local rightArt: { [TextButton]: boolean } = {}
local function vectorArt(b: TextButton, name: string, alternate: boolean?): Frame
	if not alternate then
		for _, child in b:GetChildren() do
			if child:IsA("Frame") then child:Destroy() end
		end
		local border = b:FindFirstChildOfClass("UIStroke")
		if border then
			border.Thickness = if name == "Fire" then 1.5 else 1
			border.Transparency = if name == "Fire" then 0.38 else 0.70
		end
		rightArt[b] = true
	end
	local g = Instance.new("Frame")
	g.Name = if alternate then (if name == "Prone" then "VectorProne" else "VectorSlide") else "VectorGlyph"
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = UDim2.fromScale(0.5, 0.5)
	g.Size = UDim2.fromScale(0.76, 0.76)
	g.BackgroundTransparency = 1
	g.BorderSizePixel = 0
	g.Active = false
	g.ZIndex = b.ZIndex + 1
	g.Parent = b
	local function part(x: number, y: number, w: number, h: number, angle: number, alpha: number?): Frame
		local q = Instance.new("Frame")
		q.AnchorPoint = Vector2.new(0.5, 0.5)
		q.Position = UDim2.fromScale(x / 96, y / 96)
		q.Size = UDim2.fromScale(w / 96, h / 96)
		q.Rotation = angle
		q.BackgroundColor3 = snow
		q.BackgroundTransparency = alpha or 0.02
		q.BorderSizePixel = 0
		q.Active = false
		q.ZIndex = g.ZIndex
		round(q, 0)
		q.Parent = g
		return q
	end
	local function segment(x: number, y: number, xx: number, yy: number, w: number, alpha: number?)
		local dx, dy = xx - x, yy - y
		part((x + xx) / 2, (y + yy) / 2, math.sqrt(dx * dx + dy * dy) + w * 0.7, w, math.deg(math.atan2(dy, dx)), alpha)
	end
	local function path(w: number, points: { number })
		for i = 1, #points - 3, 2 do segment(points[i], points[i + 1], points[i + 2], points[i + 3], w) end
	end
	local function arc(start: number, finish: number, r: number, width: number)
		for i = 0, 7 do
			local a, z = math.rad(start + (finish - start) * i / 8), math.rad(start + (finish - start) * (i + 1) / 8)
			segment(48 + math.cos(a) * r, 48 + math.sin(a) * r, 48 + math.cos(z) * r, 48 + math.sin(z) * r, width)
		end
	end
	if name == "Low" then
		part(67, 25, 18, 18, 0)
		segment(54, 35, 37, 58, 18)
		path(9, { 52, 38, 61, 49, 79, 44 })
		path(8, { 44, 43, 49, 54, 64, 49 })
		path(10, { 37, 58, 59, 59, 70, 77, 81, 77 })
		path(10, { 34, 58, 47, 74, 22, 74, 17, 69 })
	elseif name == "Prone" then
		part(73, 39, 18, 18, 0)
		segment(32, 56, 60, 48, 17)
		path(9, { 39, 55, 21, 53, 7, 59 })
		path(8, { 37, 59, 21, 65, 10, 65 })
		path(9, { 59, 49, 69, 63, 88, 51 })
		path(8, { 58, 45, 66, 55, 81, 49 })
	elseif name == "Slide" then
		part(34, 26, 18, 18, 0)
		segment(35, 39, 47, 61, 17)
		path(8, { 31, 40, 24, 54, 12, 62 })
		path(8, { 38, 38, 51, 46, 68, 39 })
		path(10, { 46, 61, 61, 50, 80, 64, 86, 60 })
		path(10, { 47, 64, 64, 70, 83, 70 })
	elseif name == "Dive" then
		part(67, 26, 18, 18, 0)
		segment(37, 53, 56, 35, 17)
		path(9, { 38, 53, 22, 50, 10, 64 })
		path(9, { 40, 56, 27, 68, 8, 71 })
		path(9, { 56, 36, 72, 42, 88, 28 })
		path(8, { 55, 42, 68, 51, 83, 43 })
	elseif name == "Roll" then
		part(59, 35, 16, 16, 0)
		segment(39, 39, 46, 60, 17)
		path(9, { 42, 63, 62, 54, 55, 47 })
		path(8, { 45, 39, 54, 49, 70, 44 })
		arc(155, 425, 33, 5)
		path(6, { 10, 48, 17, 62, 32, 57 })
	elseif name == "Fire" then
		segment(32, 64, 65, 28, 19)
		segment(65, 28, 76, 17, 10)
		segment(23, 74, 34, 63, 12)
		segment(11, 49, 27, 31, 4, 0.22)
		segment(52, 82, 69, 62, 4, 0.22)
	elseif name == "Aim" then
		local r = part(48, 48, 55, 55, 0, 1)
		rim(r, snow, 2).Transparency = 0.10
		for _, sign in { -1, 1 } do
			segment(48 + sign * 17, 48, 48 + sign * 36, 48, 5)
			segment(48, 48 + sign * 17, 48, 48 + sign * 36, 5)
		end
		part(48, 48, 5, 5, 0)
	elseif name == "Reload" then
		segment(50, 31, 43, 65, 16)
		arc(180, 322, 32, 5)
		arc(0, 142, 32, 5)
		path(6, { 78, 15, 74, 29, 60, 30 })
		path(6, { 19, 81, 23, 67, 37, 66 })
	end
	return g
end
vectorArt(pulse, "Fire")
vectorArt(aim, "Aim")
local nativeLow = vectorArt(crouch, "Low")
local nativeSlide = vectorArt(crouch, "Slide", true)
nativeSlide.Visible = false
local nativeProne = vectorArt(crouch, "Prone", true)
nativeProne.Visible = false
vectorArt(evade, "Dive")
vectorArt(roll, "Roll")
vectorArt(reload, "Reload")
local function legend(b: TextButton, text: string)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 1)
	t.Position = UDim2.fromScale(0.5, 0.96)
	t.Size = UDim2.new(1, 0, 0, 12)
	t.FontFace = b.FontFace
	t.TextStrokeTransparency = 0.12
	t.TextSize = 11
	t.TextColor3 = snow
	t.Text = text
	t.Parent = b
	return t
end
local runText = legend(sprint, "RUN")
local lowText = legend(crouch, "CROUCH")
local reloadText = legend(reload, "RELOAD")
-- Keep the original hit region and accessibility fallback. The glyphs share
-- one 288 px sheet. If the device refuses memory the original drawings stay.
local lowIcon: ImageLabel? = nil
-- The idle HUD uses centered pictograms, but active states and the editor
-- retain their labels. The original drawn silhouettes also qualify as art;
-- keep the idle label only if neither artwork nor a visible drawing exists.
local function presentLegend(b: TextButton, title: TextLabel, text: string, showState: boolean, editing: boolean)
	local glyph = b:FindFirstChild("ActionGlyph")
	local image = if glyph and glyph:IsA("ImageLabel") then glyph else nil
	local drawing = b:FindFirstChild("VectorGlyph") or b:FindFirstChildWhichIsA("Frame")
	local hasDrawing = drawing and drawing:IsA("Frame") and drawing.Visible
	local show = editing or showState or (image == nil and not hasDrawing)
	if title.Text ~= text then
		title.Text = text
	end
	if title.Visible ~= show then
		title.Visible = show
	end
	for _, name in { "VectorGlyph", "VectorSlide", "VectorProne" } do
		local native = b:FindFirstChild(name)
		if native and native:IsA("Frame") then
			local position = UDim2.fromScale(0.5, if show then 0.39 else 0.5)
			local size = UDim2.fromScale(if show then 0.65 else 0.76, if show then 0.65 else 0.76)
			if native.Position ~= position then native.Position = position end
			if native.Size ~= size then native.Size = size end
		end
	end
	if image then
		local position = UDim2.fromScale(0.5, if show then 0.39 else 0.5)
		local size = UDim2.fromScale(if show then 0.66 else 0.72, if show then 0.66 else 0.72)
		if image.Position ~= position then
			image.Position = position
		end
		if image.Size ~= size then
			image.Size = size
		end
	end
end
local function installArt()
	local encoding = game:GetService("EncodingService")
	local bytes = encoding:DecompressBuffer(
		encoding:Base64Decode(buffer.fromstring(require(script.Parent.TouchPixels))),
		Enum.CompressionAlgorithm.Zstd
	)
	assert(buffer.len(bytes) == 288 * 288 * 4, "Invalid touch art")
	local sheet = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(288, 288) })
	if not sheet then
		return
	end
	sheet:WritePixelsBuffer(Vector2.zero, Vector2.new(288, 288), bytes)
	local source = Content.fromObject(sheet)
	local function glyph(b: TextButton, index: number, titled: boolean?)
		local image = Instance.new("ImageLabel")
		image.Name = "ActionGlyph"
		image.ImageContent = source
		image.ImageRectSize = Vector2.new(96, 96)
		image.ImageRectOffset = Vector2.new(index % 3, math.floor(index / 3)) * 96
		image.AnchorPoint = Vector2.new(0.5, 0.5)
		image.Position = UDim2.fromScale(0.5, if titled then 0.39 else 0.5)
		image.Size = if titled then UDim2.fromScale(0.66, 0.66) else UDim2.fromScale(0.64, 0.64)
		image.BackgroundTransparency = 1
		for _, child in b:GetChildren() do
			if child:IsA("Frame") then
				child.Visible = false
			end
		end
		image.Parent = b
		return image
	end
	glyph(sprint, 0, true)
	lowIcon = glyph(crouch, 1, true)
	glyph(evade, 4)
	glyph(roll, 5)
	glyph(pulse, 6)
	glyph(leftFire, 6)
	glyph(aim, 7)
	glyph(reload, 8)
end
local artConnection: RBXScriptConnection?
artConnection = screen:GetPropertyChangedSignal("Enabled"):Connect(function()
	if screen.Enabled then
		if artConnection then
			artConnection:Disconnect()
		end
		pcall(installArt)
	end
end)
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
	-- Forward auto-sprint is the default. A player can opt into the manual
	-- sprint shortcut by customizing it in the HUD editor.
	sprint.Visible = editing or custom.RUN ~= nil
	presentLegend(sprint, runText, if tac then "TAC" elseif manual then "ON" else "RUN", tac or manual, editing)
	local showProne = prone or (dive and queued == true)
	local showSlide = not showProne and (slide or tac or mode == "Sprint")
	if not lowIcon then
		local showLow = not showSlide and not showProne
		if nativeLow.Visible ~= showLow then nativeLow.Visible = showLow end
		if nativeSlide.Visible ~= showSlide then nativeSlide.Visible = showSlide end
		if nativeProne.Visible ~= showProne then nativeProne.Visible = showProne end
	end
	if lowIcon then
		local offset = if showProne then Vector2.new(192, 0) elseif showSlide then Vector2.new(0, 96) else Vector2.new(96, 0)
		if lowIcon.ImageRectOffset ~= offset then
			lowIcon.ImageRectOffset = offset
		end
	end
	local text = if prone then "RISE" elseif dive and queued then "QUEUED" elseif slide then "EXIT" elseif showSlide then "SLIDE" elseif mode == "Crouch" then "CROUCH" elseif editing then "STANCE" else "CROUCH"
	presentLegend(crouch, lowText, text, true, editing)
	-- Keep the action discoverable even at full ammo; existing reload logic handles no-op.
	reload.Visible = true
	presentLegend(reload, reloadText, "RELOAD", true, editing)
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
		local height = if wide then mobile.wideHeight(size.Y, scale) else d
		b.Size = UDim2.fromOffset(d, height)
		local textSize = math.clamp(math.round(11 / scale), 11, 14)
		b.TextSize = if wide then math.max(14, math.round(14 / scale)) else textSize
		local title = b:FindFirstChildOfClass("TextLabel")
		if title then
			title.TextSize = textSize
			title.Size = UDim2.new(1, 0, 0, textSize + 1)
		end
		b.Position = UDim2.new(if x < 0 then 1 else 0, x * scale, if y < 0 then 1 else 0, y * scale)
		local opacity = if spec
			then spec.opacity
			elseif b == pulse then 0.28
			elseif rightArt[b] then 0.21
			elseif b == leftFire then 0.36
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
		if p then
			place(b, p[1], p[2], p[3], p[4])
		end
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
