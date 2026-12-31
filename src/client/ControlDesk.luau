--!strict
local input = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer
local mathControl = require(script.Parent.ControlMath)
local cameraPolicy = require(script.Parent.CameraPolicy)
local inputs = require(script.Parent.Inputs)
local touch = inputs.touch
local gui = Instance.new("ScreenGui")
gui.Name = "VF_ControlDesk"
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.DisplayOrder = 30
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")
local white = Color3.fromHex("F6F8FE")
local gold = Color3.fromHex("FFC15C")
local ink = Color3.fromHex("101724")
local slate = Color3.fromHex("253347")
local function box(parent: Instance, name: string, x: number, y: number, w: number, h: number, color: Color3)
	local b = Instance.new("TextButton")
	b.Name = name
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.TextColor3 = if color == gold then ink else white
	b.Text = name
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Selectable = false
	b.Parent = parent
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0, 6)
	r.Parent = b
	return b
end
local launcher = box(gui, "Settings", 12, 72, 40, 36, ink)
launcher.BackgroundTransparency = 0.36
launcher.TextSize = 10
launcher.TextStrokeTransparency = 0.25
launcher.TextColor3 = white
launcher.Text = ""
launcher.AnchorPoint = Vector2.new(1, 0.5)
local launcherStroke = Instance.new("UIStroke")
launcherStroke.Color = Color3.fromHex("88DEEC")
launcherStroke.Transparency = 0.68
launcherStroke.Parent = launcher
for i = -1, 1 do
	local rule = Instance.new("Frame")
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = white
	rule.Size = UDim2.fromOffset(18, 2)
	rule.Position = UDim2.new(0.5, -9, 0.5, i * 6 - 1)
	rule.Parent = launcher
	local knob = rule:Clone()
	knob.Size = UDim2.fromOffset(4, 6)
	knob.Position = UDim2.fromOffset(if i == 0 then 11 else 3, -2)
	knob.Parent = rule
end
local layer = box(gui, "", 0, 0, 0, 0, ink)
layer.Name = "Overlay"
layer.Size = UDim2.fromScale(1, 1)
layer.Visible = false
layer.AutoButtonColor = false
layer.Modal = true
local panel = box(layer, "", 0, 0, 380, 302, ink)
panel.Name = "Settings"
panel.AutoButtonColor = false
local zoom = Instance.new("UIScale")
zoom.Parent = panel
local title = box(panel, "", 14, 8, 245, 32, ink)
local perspective = box(panel, "Perspective", 164, 8, 88, 34, slate)
local fps = false
local function refreshPerspective()
	perspective.Text = if fps then "FPS" else "TPS"
end
perspective.Activated:Connect(function()
	fps = not fps
	refreshPerspective()
end)
title.TextColor3 = gold
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextSize = 14
title.AutoButtonColor = false
local switch = box(panel, "EDIT KEYS", 260, 8, 106, 34, slate)
switch.Visible = true
local note = box(panel, "", 14, 46, 352, 19, ink)
note.TextSize = 11
note.AutoButtonColor = false
note.TextXAlignment = Enum.TextXAlignment.Left
local reset = box(panel, "RESET", 14, 249, 100, 39, slate)
local cancel = box(panel, "CANCEL", 122, 249, 105, 39, slate)
local apply = box(panel, "APPLY", 235, 249, 131, 39, gold)
local defaults = { 100, 100, 100, 0, 80, 100, 0, 0 }
local live = table.clone(defaults)
local draft = table.clone(live)
type Item = { size: number, opacity: number, x: number?, y: number? }
type Layout = { [string]: Item }
local saved: Layout = {}
local layout: Layout = {}
local names = {
	"Horizontal",
	"Vertical",
	"Focus multiplier",
	"Reduce motion",
	"Field of view",
	"Camera motion",
	"Sprint (key / pad)",
	"Focus",
}
local rows: { TextButton } = {}
local selected = 1
local editing = false
local keyMode = false
local capturing = false
local selectedKey = 1
local feedback: string? = nil
local keySnapshot: { [string]: Enum.KeyCode } = {}
local actions = { "Evade", "Prone", "Roll", "Reload", "Stow", "View", "Shoulder", "Sprint", "Crouch", "Aim", "Pulse" }
local keyLabels: { TextLabel } = {}
local keyRows: { TextButton } = {}
local chosen = "LOW"
local hits: { [TextButton]: TextButton } = {}
local drag: InputObject? = nil
local origin = Vector2.zero
local initial = Vector2.zero
local previous: Item? = nil
local side = false
local function clone(data: Layout): Layout
	local copy: Layout = {}
	for k, v in data do
		copy[k] = table.clone(v)
	end
	return copy
end
local function item(): Item
	if not layout[chosen] then
		layout[chosen] = { size = 1, opacity = 0.18 }
	end
	return layout[chosen]
end
local function position()
	local size = gui.AbsoluteSize
	local height = if keyMode then 390 else 418
	zoom.Scale = math.clamp(math.min((size.X - 16) / 380, (size.Y - 12) / height), 0.52, 1.13)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	if editing then
		zoom.Scale = math.clamp(math.min(size.Y / 305, size.X / 790), 0.65, 1)
		panel.AnchorPoint = Vector2.new(if side then 1 else 0, 0)
		panel.Position = UDim2.new(if side then 1 else 0, if side then -6 else 6, 0, 6)
	end
	local k = math.clamp(math.min(size.Y / 375, size.X / 690), 0.8, 1.12)
	local touchLayout = game:GetService("UserInputService").PreferredInput == Enum.PreferredInput.Touch
	launcher.Visible = not touchLayout and not layer.Visible
	launcher.Position = UDim2.new(1, -15 * k, 0, 34 * k)
end
game:GetService("UserInputService"):GetPropertyChangedSignal("PreferredInput"):Connect(position)
local function blocked(b: TextButton): boolean
	local size = b.AbsoluteSize
	local center = b.AbsolutePosition + size / 2
	local function overlaps(other: GuiObject)
		local d = center - other.AbsolutePosition - other.AbsoluteSize / 2
		return mathControl.intersects(d.X, d.Y, size.X + other.AbsoluteSize.X, size.Y + other.AbsoluteSize.Y)
	end
	for other in hits do
		if other ~= b and overlaps(other) then
			return true
		end
	end
	if editing and overlaps(panel) then
		return true
	end
	local pg = gui.Parent
	if pg then
		for _, key in { "JumpButton", "FieldStatus", "RangeMap" } do
			local obj = pg:FindFirstChild(key, true)
			if obj and obj:IsA("GuiObject") and overlaps(obj) then
				return true
			end
		end
	end
	local at = center - gui.AbsolutePosition
	local area = gui.AbsoluteSize
	if at.X - size.X * 0.5 < math.min(140, area.X * 0.26) and at.Y + size.Y * 0.5 > area.Y - 120 then
		return true
	end
	return launcher.Visible and overlaps(launcher)
end
local sync: () -> () = function() end
local shortKeys: { [string]: string } = {
	MouseLeftButton = "LMB",
	MouseRightButton = "RMB",
	LeftShift = "L Shift",
	LeftControl = "L Ctrl",
}
local slotGuide = Instance.new("TextLabel")
slotGuide.Name = "WeaponShortcuts"
slotGuide.BackgroundTransparency = 1
slotGuide.Position = UDim2.fromOffset(193, 288)
slotGuide.Size = UDim2.fromOffset(173, 40)
slotGuide.TextSize = 12
slotGuide.TextColor3 = gold
slotGuide.Font = Enum.Font.GothamBold
slotGuide.Visible = false
slotGuide.Parent = panel
local function redraw()
	local pad = input.PreferredInput == Enum.PreferredInput.Gamepad
	local s = item()
	title.Text = if editing
		then "LAYOUT   /   " .. chosen
		elseif keyMode and pad then "CONTROLLER"
		elseif keyMode then "KEYS   /   SESSION"
		else "VANTA    /    CONTROLS"
	note.Text = if pad
		then (if keyMode
			then "R3 Gear    LT + R3 Smoke    LT + Right Streak"
			elseif editing then "A Apply   B Cancel   Y Tab   X Reset"
			else "D-pad Select   A Apply   B Cancel   Y Tab   X Reset")
		elseif editing then (if chosen == "LOW" then "Drag / tap crouch, hold prone" else "Drag a control to move it")
		elseif keyMode then (if feedback
			then feedback
			else if capturing
				then "Press a key or RMB   /   Backspace cancels"
				else "Select an action, then press a keyboard key or RMB")
		else "Camera settings"
	perspective.Visible = not editing and not keyMode
	reset.Visible = not (pad and keyMode)
	slotGuide.Visible = keyMode
	slotGuide.Text = if pad
		then "LT + Y   Swap guns\nA   Jump"
		else "1 / 2 / 3   Select slot\nWheel   Primary / Sidearm"
	switch.Text = if pad
		then (if keyMode then "Y  CAMERA" else "Y  BUTTONS")
		elseif editing then "CAMERA"
		elseif keyMode then (if touch then "LAYOUT" else "CAMERA")
		else "KEYS"
	layer.BackgroundTransparency = if editing then 0.87 else 0.34
	panel.Size = UDim2.fromOffset(if editing then 296 else 380, if editing then 218 elseif keyMode then 390 else 418)
	title.Size = UDim2.fromOffset(if editing then 164 elseif keyMode then 245 else 148, 32)
	note.Size = UDim2.fromOffset(if editing then 266 else 352, 19)
	switch.Position = UDim2.fromOffset(if editing then 182 else 260, 8)
	for i, row in rows do
		row.Visible = if keyMode then false else (not editing or i <= 2)
		row.BackgroundColor3 = if selected == i then Color3.fromHex("36465D") else slate
		row.Size = UDim2.fromOffset(if editing then 268 else 352, 34)
		local value = if editing
			then math.round(100 * (if i == 1 then s.size else s.opacity)) .. "%"
			elseif i >= 7 then (if draft[i] == 1 then "TOGGLE" else "HOLD")
			elseif i == 4 then (if draft[i] == 1 then "ON" else "OFF")
			elseif i == 5 then draft[i] .. "°"
			else draft[i] .. "%"
		local key = if editing then (if i == 1 then "Size" else "Opacity") else names[i]
		row.Text = key .. "     " .. value
	end
	for i, row in keyRows do
		row.Visible = keyMode
		if keyMode then
			local name = actions[i]
			local current = if pad then inputs.gamepadKey(name) else inputs.current(name)
			row.BackgroundColor3 = if selectedKey == i then Color3.fromHex("36465D") else slate
			local label = keyLabels[i]
			label.TextColor3 = if selectedKey == i then gold else white
			label.Text = if capturing and selectedKey == i
				then "..."
				elseif pad and current then (current.Name:gsub("^Button", ""):gsub("^DPad", "D-"))
				elseif current then shortKeys[current.Name] or current.Name
				else "?"
		end
	end
	for i, b in { reset, cancel, apply } do
		b.Position = if editing
			then UDim2.fromOffset(14 + (i - 1) * 91, 165)
			else UDim2.fromOffset(({ 14, 122, 235 })[i], if keyMode then 337 else 366)
		b.Size = UDim2.fromOffset(if editing then 86 else ({ 100, 105, 131 })[i], 39)
	end
	for b, proxy in hits do
		proxy.Visible = editing
		proxy.BackgroundTransparency = if b.Name == chosen then 0.76 else 0.96
		proxy.Text = if b.Visible then "" else b.Name
	end
	position()
	sync()
end
local function configure()
	if touch then
		touch.configure(layout)
	end
end
local function validate(b: TextButton)
	sync()
	if blocked(b) and previous then
		layout[b.Name] = previous
		configure()
		redraw()
		note.Text = "Overlap  /  Choose a clear space"
	end
end
local function nudge(x: number, y: number)
	for b in hits do
		if b.Name == chosen then
			local s = item()
			previous = table.clone(s)
			local center = b.AbsolutePosition + b.AbsoluteSize / 2 - gui.AbsolutePosition
			s.x = mathControl.center(center.X + x, b.AbsoluteSize.X, gui.AbsoluteSize.X) / gui.AbsoluteSize.X
			s.y = mathControl.center(center.Y + y, b.AbsoluteSize.Y, gui.AbsoluteSize.Y) / gui.AbsoluteSize.Y
			configure()
			redraw()
			validate(b)
		end
	end
end
local function adjust(i: number, sign: number)
	if drag then
		return
	end
	selected = i
	if editing then
		local s = item()
		previous = table.clone(s)
		if i == 1 then
			s.size = math.clamp(s.size + sign * 0.05, 0.8, 1.45)
		else
			s.opacity = math.clamp(s.opacity + sign * 0.05, 0.18, 1)
		end
		configure()
		redraw()
		if i == 1 then
			for b in hits do
				if b.Name == chosen then
					validate(b)
				end
			end
		end
	else
		draft[i] = if i == 4 or i >= 7
			then 1 - draft[i]
			elseif i == 5 then math.clamp(draft[i] + sign * 5, 65, 100)
			elseif i == 6 then math.clamp(draft[i] + sign * 10, 0, 100)
			else math.clamp(draft[i] + sign * 5, 25, 200)
		redraw()
	end
end
for i = 1, #names do
	local row = box(panel, "Setting" .. i, 14, 68 + (i - 1) * 37, 352, 34, slate)
	row.AutoButtonColor = false
	rows[i] = row
	local minus = box(row, "−", 0, 0, 44, 34, slate)
	local plus = box(row, "+", 0, 0, 44, 34, slate)
	plus.Position = UDim2.new(1, -44, 0, 0)
	minus.TextSize = 20
	plus.TextSize = 20
	plus.TextColor3 = gold
	minus.Activated:Connect(function()
		adjust(i, -1)
	end)
	plus.Activated:Connect(function()
		adjust(i, 1)
	end)
	row.Activated:Connect(function()
		if i == 4 or i >= 7 then
			adjust(i, 1)
		else
			selected = i
			redraw()
		end
	end)
end
for index, name in actions do
	local i = index
	local row = box(panel, "Key_" .. name, 14 + math.floor((i - 1) / 6) * 179, 68 + ((i - 1) % 6) * 44, 173, 40, slate)
	row.AutoButtonColor = false
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.Text = "   " .. (if name == "Stow" then "Cycle" elseif name == "Pulse" then "Fire" else name)
	local label = Instance.new("TextLabel")
	label.Name = "Binding"
	label.BackgroundColor3 = ink
	label.BorderSizePixel = 0
	label.Size = UDim2.fromOffset(61, 26)
	label.Position = UDim2.fromOffset(104, 7)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.Parent = row
	keyLabels[i] = label
	row.Visible = false
	keyRows[i] = row
	row.Activated:Connect(function()
		if keyMode and not drag then
			selectedKey = i
			capturing = true
			feedback = nil
			redraw()
		end
	end)
end
panel.ZIndex = 5
local flip = box(layer, "MOVE PANEL", 6, 0, 106, 35, slate)
flip.ZIndex = 6
flip.Activated:Connect(function()
	side = not side
	position()
	sync()
end)
sync = function()
	if not editing then
		return
	end
	for b, p in hits do
		local pos = b.AbsolutePosition - gui.AbsolutePosition
		p.Position = UDim2.fromOffset(pos.X, pos.Y)
		p.Size = UDim2.fromOffset(b.AbsoluteSize.X, b.AbsoluteSize.Y)
	end
	flip.Position = UDim2.new(if side then 1 else 0, if side then -112 else 6, 0, math.round(218 * zoom.Scale) + 11)
end
local function changeTab()
	if drag then
		return
	end
	if editing then
		editing = false
		keyMode = false
	elseif keyMode then
		keyMode = false
		editing = touch ~= nil and input.PreferredInput ~= Enum.PreferredInput.Gamepad
	else
		keyMode = true
	end
	drag = nil
	capturing = false
	feedback = nil
	flip.Visible = editing
	selected = 1
	selectedKey = 1
	redraw()
end
if touch then
	for _, b in touch.screen:GetChildren() do
		if not b:IsA("TextButton") or b.Name == "LeftFire" then
			continue
		end
		local proxy = box(layer, "", 0, 0, 1, 1, gold)
		local corner = proxy:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(0.5, 0)
		end
		proxy.Name = "Move_" .. b.Name
		proxy.ZIndex = 2
		proxy.Visible = false
		hits[b] = proxy
		proxy.InputBegan:Connect(function(i)
			if
				not editing
				or drag
				or (i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1)
			then
				return
			end
			chosen = b.Name
			drag = i
			previous = table.clone(item())
			origin = Vector2.new(i.Position.X, i.Position.Y)
			initial = b.AbsolutePosition + b.AbsoluteSize / 2 - gui.AbsolutePosition
			redraw()
		end)
	end
end
input.InputChanged:Connect(function(i)
	if
		not drag
		or not editing
		or (
			i ~= drag
			and not (
				drag.UserInputType == Enum.UserInputType.MouseButton1
				and i.UserInputType == Enum.UserInputType.MouseMovement
			)
		)
	then
		return
	end
	local delta = Vector2.new(i.Position.X, i.Position.Y) - origin
	if delta.Magnitude < 3 then
		return
	end
	local area = gui.AbsoluteSize
	for b in hits do
		if b.Name == chosen then
			local s = item()
			s.x = mathControl.center(initial.X + delta.X, b.AbsoluteSize.X, area.X) / area.X
			s.y = mathControl.center(initial.Y + delta.Y, b.AbsoluteSize.Y, area.Y) / area.Y
			configure()
			sync()
		end
	end
end)
local function releaseDrag()
	if not drag then
		return
	end
	drag = nil
	for b in hits do
		if b.Name == chosen then
			validate(b)
		end
	end
end
input.InputEnded:Connect(function(i)
	if
		not drag
		or (
			drag ~= i
			and not (
				drag.UserInputType == Enum.UserInputType.MouseButton1
				and i.UserInputType == Enum.UserInputType.MouseButton1
			)
		)
	then
		return
	end
	releaseDrag()
end)
-- A pointer released outside the window never sends InputEnded. Clear the drag
-- so the tab switch and APPLY do not stay silently blocked.
input.WindowFocusReleased:Connect(releaseDrag)
local frozen: CFrame? = nil
local frozenType: Enum.CameraType? = nil
local frozenCamera: Camera? = nil
local function menuOpen(): boolean
	return player:GetAttribute("VFMenuOpen") == true
end
-- The lobby menu owns the screen while it is open. Hiding the whole desk keeps
-- the HUD launcher and an open settings layer from bleeding over the menu.
local function syncMenuVisibility()
	local open = menuOpen()
	gui.Enabled = not open
	local cam = workspace.CurrentCamera
	if open then
		local action = cameraPolicy.OnMenuOpen({
			layerVisible = layer.Visible,
			frozenType = frozenType,
			frozenCamera = frozenCamera,
			camera = cam,
			cameraScriptable = cam ~= nil and cam.CameraType == Enum.CameraType.Scriptable,
		})
		if action.dismissPanel then
			inputs.restore(keySnapshot)
			drag = nil
			editing = false
			keyMode = false
			capturing = false
			feedback = nil
			layer.Visible = false
			launcher.Visible = input.PreferredInput ~= Enum.PreferredInput.Touch
			if touch then
				touch.configure(saved)
			end
		end
		if action.restoreCamera and cam and frozenType then
			cam.CameraType = frozenType
		end
		frozen = nil
		frozenType = nil
		frozenCamera = nil
		return
	end
	if not layer.Visible and frozenType then
		if cam and cam == frozenCamera and cam.CameraType == Enum.CameraType.Scriptable then
			cam.CameraType = frozenType
		end
		frozenType = nil
		frozenCamera = nil
	end
end
player:GetAttributeChangedSignal("VFMenuOpen"):Connect(syncMenuVisibility)
syncMenuVisibility()
local function persistSetting(id: string)
	local remote = game.ReplicatedStorage:FindFirstChild("VF_Menu")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer("SaveSetting", { id = id, value = player:GetAttribute(id) })
	end
end
local function close(commit: boolean)
	if not layer.Visible then
		return
	end
	if commit and drag then
		return
	end
	if commit then
		live = table.clone(draft)
		saved = clone(layout)
		player:SetAttribute("VFReducedMotion", live[4] == 1)
		player:SetAttribute("VFFieldView", live[5])
		player:SetAttribute("VFCameraMotion", live[6])
		player:SetAttribute("VFSprintToggle", live[7] == 1)
		player:SetAttribute("VFFocusToggle", live[8] == 1)
		-- Keep an explicit Fists choice instead of collapsing it to FPS.
		local currentPerspective = player:GetAttribute("VFMenuPerspective")
		player:SetAttribute(
			"VFMenuPerspective",
			if fps then (if currentPerspective == "Fists" then "Fists" else "FPS") else "TPS"
		)
		for _, id in { "VFReducedMotion", "VFFieldView", "VFCameraMotion", "VFMenuPerspective" } do
			persistSetting(id)
		end
	else
		inputs.restore(keySnapshot)
	end
	drag = nil
	editing = false
	keyMode = false
	capturing = false
	feedback = nil
	layer.Visible = false
	frozen = nil
	-- Restore the camera only if the menu did not take it over in the meantime.
	-- While the menu is open the saved type is kept for syncMenuVisibility.
	local cam = workspace.CurrentCamera
	if frozenType and cam and cam == frozenCamera and cam.CameraType == Enum.CameraType.Scriptable then
		if not menuOpen() then
			cam.CameraType = frozenType
			frozenType = nil
			frozenCamera = nil
		end
	else
		frozenType = nil
		frozenCamera = nil
	end
	launcher.Visible = input.PreferredInput ~= Enum.PreferredInput.Touch
	if touch then
		touch.configure(saved)
	end
	inputs.setContext("Training")
end
-- Settings live in player attributes shared with the lobby menu. Seed them
-- before cloning the draft so APPLY never writes back stale defaults.
local settingAttributes = { "VFReducedMotion", "VFFieldView", "VFCameraMotion", "VFSprintToggle", "VFFocusToggle" }
local function readSettings(target: { number })
	for offset, attribute in settingAttributes do
		local value = player:GetAttribute(attribute)
		if typeof(value) == "boolean" then
			target[offset + 3] = if value then 1 else 0
		elseif typeof(value) == "number" then
			target[offset + 3] = value
		end
	end
end
for _, attribute in settingAttributes do
	player:GetAttributeChangedSignal(attribute):Connect(function()
		local before = table.clone(live)
		readSettings(live)
		if not layer.Visible then
			return
		end
		-- Follow the change unless that row was adjusted by hand in the panel.
		local dirty = false
		for offset in settingAttributes do
			local index = offset + 3
			if draft[index] == before[index] and draft[index] ~= live[index] then
				draft[index] = live[index]
				dirty = true
			end
		end
		if dirty and not editing then
			redraw()
		end
	end)
end
local function open()
	if layer.Visible or not inputs.enabled() or menuOpen() then
		return
	end
	inputs.setContext("Menu")
	local cam = workspace.CurrentCamera
	frozen = if cam then cam.CFrame else nil
	frozenType = if cam then cam.CameraType else nil
	frozenCamera = cam
	-- Stop the native camera while the panel is open. Otherwise mouse movement
	-- over the panel keeps turning the camera and it jumps when the panel closes.
	if cam and cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	launcher.Visible = false
	fps = player:GetAttribute("VFMenuPerspective") == "FPS" or player:GetAttribute("VFMenuPerspective") == "Fists"
	refreshPerspective()
	layer.Visible = true
	selected = 1
	readSettings(live)
	draft = table.clone(live)
	layout = clone(saved)
	side = false
	flip.Visible = false
	keyMode = false
	capturing = false
	feedback = nil
	selectedKey = 1
	keySnapshot = inputs.snapshot()
	redraw()
end
launcher.Activated:Connect(open)
local padControls = inputs.openControls:Connect(open)
launcher.Destroying:Once(function()
	padControls:Disconnect()
end)
switch.Activated:Connect(changeTab)
apply.Activated:Connect(function()
	close(true)
end)
cancel.Activated:Connect(function()
	close(false)
end)
local function resetTab()
	if drag then
		return
	end
	if editing then
		layout = {}
		configure()
	elseif keyMode then
		if input.PreferredInput == Enum.PreferredInput.Gamepad then
			return
		end
		inputs.reset()
		capturing = false
		feedback = "Keyboard bindings reset"
	else
		draft = table.clone(defaults)
	end
	redraw()
end
reset.Activated:Connect(resetTab)
local function attemptKey(k: Enum.KeyCode)
	local key = Enum.KeyCode
	local name = actions[selectedKey]
	local reason: string? = nil
	if not (k.Name:match("^[A-Z]$") or k == key.LeftShift or k == key.LeftControl or k == key.MouseRightButton) then
		reason = "Use A-Z, Shift, Ctrl or right mouse"
	elseif table.find({ "W", "A", "S", "D" }, k.Name) then
		reason = "Reserved  /  WASD moves"
	elseif k == key.LeftControl and name ~= "Crouch" then
		reason = "Conflict  /  LeftCtrl is Crouch"
	else
		for _, other in actions do
			if other ~= name and inputs.current(other) == k then
				reason = "Conflict  /  " .. k.Name .. " is " .. other
				break
			end
		end
	end
	if reason then
		feedback = reason
	elseif inputs.remap(name, k) then
		capturing = false
		feedback = name .. "  /  " .. k.Name
	else
		feedback = "Conflict  /  Choose another key"
	end
	redraw()
end
input.InputBegan:Connect(function(i, processed)
	if input:GetFocusedTextBox() then
		return
	end
	local k = i.KeyCode
	local key = Enum.KeyCode
	if not layer.Visible then
		if not processed and k == key.F4 then
			open()
		end
		return
	end
	-- A new press means the previous drag lost its release; recover it first so
	-- the press is handled normally instead of being swallowed.
	if drag and i ~= drag then
		releaseDrag()
	end
	if k == key.F4 or k == key.ButtonB then
		close(false)
		return
	end
	if keyMode and i.UserInputType == Enum.UserInputType.MouseButton2 then
		attemptKey(key.MouseRightButton)
		return
	end
	if k == key.Unknown then
		return
	end
	if keyMode and capturing then
		if k == key.Backspace then
			capturing = false
			feedback = "Remap cancelled"
			redraw()
		else
			attemptKey(k)
		end
		return
	end
	if k == key.Backspace then
		close(false)
	elseif keyMode then
		if k == key.Return or k == key.ButtonA then
			close(true)
		elseif k == key.Up or k == key.DPadUp or k == key.Down or k == key.DPadDown then
			selectedKey = (selectedKey - 1 + (if k == key.Up or k == key.DPadUp then -1 else 1)) % #actions + 1
			feedback = nil
			redraw()
		elseif k == key.Delete or k == key.ButtonX then
			resetTab()
		elseif k == key.Tab or k == key.ButtonY then
			changeTab()
		else
			attemptKey(k)
		end
	elseif k == key.Return or k == key.ButtonA then
		close(true)
	elseif k == key.Up or k == key.DPadUp or k == key.Down or k == key.DPadDown then
		selected = (selected - 1 + (if k == key.Up or k == key.DPadUp then -1 else 1)) % (if editing then 2 else #names)
			+ 1
		redraw()
	elseif k == key.Left or k == key.DPadLeft then
		adjust(selected, -1)
	elseif k == key.Right or k == key.DPadRight then
		adjust(selected, 1)
	elseif editing and k == key.I then
		nudge(0, -6)
	elseif editing and k == key.K then
		nudge(0, 6)
	elseif editing and k == key.J then
		nudge(-6, 0)
	elseif editing and k == key.L then
		nudge(6, 0)
	elseif editing and k == key.N then
		local list = { "LOW", "Roll", "Evade", "RUN", "FOCUS", "PULSE", "Reload", "Shoulder", "View" }
		chosen = list[(table.find(list, chosen) or 0) % #list + 1]
		redraw()
	elseif k == key.Delete or k == key.ButtonX then
		resetTab()
	elseif k == key.Tab or k == key.ButtonY then
		changeTab()
	end
end)
input:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	if layer.Visible then
		if input.PreferredInput == Enum.PreferredInput.Gamepad then
			capturing = false
			editing = false
			flip.Visible = false
		end
		redraw()
	end
end)
player.CharacterRemoving:Connect(function()
	close(false)
end)
gui:GetPropertyChangedSignal("AbsolutePosition"):Connect(position)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	position()
	if not touch then
		return
	end
	task.defer(function()
		if layer.Visible then
			sync()
		end
		local specs = if layer.Visible then layout else saved
		for b in hits do
			if specs[b.Name] and blocked(b) then
				touch.configure({})
				if layer.Visible then
					layout = {}
					redraw()
					note.Text = "Layout reset for this screen"
				else
					saved = {}
				end
				break
			end
		end
	end)
end)
position()
local before: CFrame? = nil
local function clear()
	before = nil
end

local function rotate(cam: Camera, pitch: number, yaw: number, roll: number)
	local rot = CFrame.fromOrientation(math.clamp(pitch, -math.rad(80), math.rad(80)), yaw, roll)
	local delta = rot * cam.CFrame.Rotation:Inverse()
	local pivot = cam.Focus.Position
	cam.CFrame = CFrame.new(pivot + delta:VectorToWorldSpace(cam.CFrame.Position - pivot)) * rot
end

-- Sample after the previous cosmetic motion has been removed. Button touches
-- are consumed by UI, so give only their own displacement to the native orbit
-- before it resolves occlusion. Never replay a cancelled or hidden gesture.
local function start(cam: Camera, focus: boolean)
	before = nil
	sync()
	local dx, dy = inputs.takeDrag()
	if
		layer.Visible
		or not inputs.enabled()
		or cam.CameraType ~= Enum.CameraType.Custom
		or player:GetAttribute("VFOut")
	then
		return
	end
	if
		input.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		or input.PreferredInput == Enum.PreferredInput.Gamepad
	then
		before = cam.CFrame
	elseif input.PreferredInput == Enum.PreferredInput.Touch and (dx ~= 0 or dy ~= 0) then
		local pitch, yaw, roll = cam.CFrame:ToOrientation()
		local size = cam.ViewportSize
		local scale = cameraPolicy.DragScale(size.X, size.Y, cam.FieldOfView)
		if focus then
			scale *= live[3] / 100 * (player:GetAttribute("VFAdsSensitivity") or 100) / 100
		end
		rotate(cam, pitch - dy * scale * live[2] / 100, yaw - dx * scale * live[1] / 100, roll)
	end
end
local function finish(cam: Camera, focus: boolean)
	if layer.Visible and frozen then
		cam.CFrame = frozen
		return
	end
	local cf = before
	if not cf or layer.Visible or not inputs.enabled() or cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local pad = input.PreferredInput == Enum.PreferredInput.Gamepad
	if not pad and input.PreferredInput ~= Enum.PreferredInput.KeyboardAndMouse then
		return
	end
	-- Preserve the native stick curve/dead zone. Only non-default control
	-- desk axes or focus options opt the pad into delta scaling.
	local x, y = cameraPolicy.AxisGains(
		pad,
		focus,
		live[1],
		live[2],
		live[3],
		if pad then 100 else player:GetAttribute("VFSensitivity") or 100,
		if pad then 100 else player:GetAttribute("VFAdsSensitivity") or 100
	)
	if x == 1 and y == 1 then
		return
	end
	local p0, y0 = cf:ToOrientation()
	local p1, y1, r = cam.CFrame:ToOrientation()
	-- The native camera already inherits the last rotation. Applying only this
	-- frame's delta avoids accumulated drift and a snap when gain returns to 1.
	rotate(cam, mathControl.look(p0, p1, y), mathControl.look(y0, y1, x), r)
end
return {
	open = open,
	start = start,
	finish = finish,
	reset = clear,
	active = function()
		return layer.Visible
	end,
	editing = function()
		return layer.Visible and editing
	end,
}
