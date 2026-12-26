--!strict
-- Session-local bindings. Native PlayerScripts retain movement, jump and look.
local input = game:GetService("UserInputService")
local gui = game:GetService("GuiService")
local player = game:GetService("Players").LocalPlayer
local controls = require(script.Parent.ControlMath)
local slideTime = require(game.ReplicatedStorage.shared.MovementConfig).SlideTime
local tapWindow = 0.16
local defaults: { [string]: Enum.KeyCode } = {
	Evade = Enum.KeyCode.X,
	Prone = Enum.KeyCode.P,
	Roll = Enum.KeyCode.Z,
	Reload = Enum.KeyCode.R,
	Stow = Enum.KeyCode.H,
	View = Enum.KeyCode.V,
	Shoulder = Enum.KeyCode.Q,
	Sprint = Enum.KeyCode.LeftShift,
	Crouch = Enum.KeyCode.C,
	Aim = Enum.KeyCode.MouseRightButton,
	Pulse = Enum.KeyCode.MouseLeftButton,
}
local touch = if input.TouchEnabled or game:GetService("RunService"):IsStudio()
	then require(script.Parent:WaitForChild("TrainingTouch"))
	else nil
local gamepad: { [string]: Enum.KeyCode } = {
	Evade = Enum.KeyCode.ButtonR1,
	Prone = Enum.KeyCode.DPadDown,
	Roll = Enum.KeyCode.ButtonL1,
	Reload = Enum.KeyCode.ButtonX,
	Stow = Enum.KeyCode.ButtonY,
	View = Enum.KeyCode.DPadUp,
	Shoulder = Enum.KeyCode.DPadLeft,
	Sprint = Enum.KeyCode.ButtonL3,
	Crouch = Enum.KeyCode.ButtonB,
	Aim = Enum.KeyCode.ButtonL2,
	Pulse = Enum.KeyCode.ButtonR2,
}
local Inputs = { touch = touch }
local bindings: { [string]: InputBinding } = {}
local held: { [string]: boolean } = {}
local changed = Instance.new("BindableEvent")
Inputs.changed = changed.Event
-- Fires only for user remaps, never for applying a saved map on join.
local remapped = Instance.new("BindableEvent")
Inputs.remapped = remapped.Event
local context = Instance.new("InputContext")
context.Name = "VF_Training"
context.Sink = false
context.Enabled = false
function Inputs.enabled(): boolean
	return context.Enabled
end
local focused = true
local tracked: Model? = nil
local pendingTrigger: InputObject? = nil
local mode = "Training"
local alive = false
local crouchFinger: InputObject? = nil
local slideSequence = 0
-- Crouch keeps one hold per source so a keyboard release cannot free a touch
-- hold, or the reverse.
local actionCrouch = false
local actionTap = false
local actionStart = -1
local touchCrouch = false
local fireTouches: { [InputObject]: boolean } = {}
local physicalFire = false
local function release(name: string)
	if name == "Pulse" then
		physicalFire = false
		table.clear(fireTouches)
	end
	-- A device switch can cancel a gesture without disabling the context.
	if name == "Crouch" then
		crouchFinger = nil
		slideSequence += 1
		actionCrouch = false
		actionTap = false
		actionStart = -1
		touchCrouch = false
	end
	if name == "Sprint" and touch then
		touch.lock(false)
	end
	if held[name] then
		held[name] = nil
		changed:Fire(name, false)
	end
end
local function setCrouch()
	local nextHeld = actionCrouch or touchCrouch or actionTap
	if held.Crouch == nextHeld then
		return
	end
	if nextHeld then
		held.Crouch = true
		changed:Fire("Crouch", true)
	else
		release("Crouch")
	end
end
-- Keyboard and pad share the touch gesture. Tap to coast, tap again to
-- stand, or hold past the tap window and lift to cancel deliberately.
local function crouchEdge(pressed: boolean)
	if pressed and actionTap then
		actionTap = false
		setCrouch()
		return
	end
	if actionCrouch == pressed then
		return
	end
	actionCrouch = pressed
	if pressed then
		local character = player.Character
		local h = character and character:FindFirstChildOfClass("Humanoid")
		local modeNow = h and h:GetAttribute("VFMode")
		local running = held.Sprint or modeNow == "Sprint" or modeNow == "Tactical"
		actionStart = if running
				and not held.Aim
				and not touchCrouch
				and h
				and h.MoveDirection.Magnitude > 0.1
			then os.clock()
			else -1
	elseif actionStart >= 0 and not touchCrouch then
		local elapsed = os.clock() - actionStart
		actionStart = -1
		if elapsed < tapWindow then
			actionTap = true
			changed:Fire("SlideTap", true)
			local token = slideSequence
			task.delay(slideTime - elapsed, function()
				if token == slideSequence and actionTap then
					actionTap = false
					setCrouch()
				end
			end)
		end
	end
	setCrouch()
end
local function cancel()
	pendingTrigger = nil
	for name in bindings do
		release(name)
	end
end
local function refresh()
	local allowed = player:GetAttribute("VFMenuOpen") ~= true
		and focused
		and alive
		and not gui.MenuIsOpen
		and not input:GetFocusedTextBox()
		and (mode == "Training" or mode == "Gameplay")
	if not allowed then
		cancel()
	end
	context.Enabled = allowed
end
player:GetAttributeChangedSignal("VFMenuOpen"):Connect(refresh)
function Inputs.setContext(nextMode: string)
	assert(table.find({ "Training", "Gameplay", "Menu", "TextEntry", "Spectator" }, nextMode), "Unknown input context")
	cancel()
	mode = nextMode
	refresh()
end
function Inputs.remap(name: string, key: Enum.KeyCode): boolean
	local binding = bindings[name]
	if not binding then
		return false
	end
	if
		not (
			key.Name:match("^[A-Z]$")
			or key == Enum.KeyCode.LeftShift
			or key == Enum.KeyCode.LeftControl
			or key == Enum.KeyCode.MouseRightButton
		) or table.find({ "W", "A", "S", "D" }, key.Name)
	then
		return false
	end
	for other, b in bindings do
		if (key == Enum.KeyCode.LeftControl and name ~= "Crouch") or (other ~= name and b.KeyCode == key) then
			return false
		end
	end
	release(name)
	binding.KeyCode = key
	remapped:Fire()
	return true
end
function Inputs.isHeld(name: string): boolean
	return held[name] == true
end
function Inputs.current(name: string): Enum.KeyCode?
	local binding = bindings[name]
	return if binding then binding.KeyCode else nil
end

function Inputs.gamepadKey(name: string): Enum.KeyCode?
	return gamepad[name]
end
function Inputs.snapshot(): { [string]: Enum.KeyCode }
	local copy: { [string]: Enum.KeyCode } = {}
	for name, binding in bindings do
		copy[name] = binding.KeyCode
	end
	return copy
end
-- Applies bindings without announcing them. Used when a saved profile arrives,
-- so the client does not echo the server's own values back as a new save.
function Inputs.apply(map: { [string]: Enum.KeyCode })
	for name, key in map do
		local binding = bindings[name]
		if binding then
			release(name)
			binding.KeyCode = key
		end
	end
end
function Inputs.restore(map: { [string]: Enum.KeyCode }, silent: boolean?)
	Inputs.apply(map)
	if not silent then
		remapped:Fire()
	end
end
function Inputs.reset()
	Inputs.restore(defaults)
end
local edges: { [string]: (boolean, boolean?) -> () } = {}
for name, key in defaults do
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
	bindings[name] = binding
	local padKey = gamepad[name]
	if name == "Crouch" then
		local ctrl = Instance.new("InputBinding")
		ctrl.Name = "Alternate"
		ctrl.KeyCode = Enum.KeyCode.LeftControl
		ctrl.Parent = action
	end
	if padKey then
		local pad = Instance.new("InputBinding")
		pad.Name = "Gamepad"
		pad.KeyCode = padKey
		pad.Parent = action
		if touch and touch[name] and name ~= "Pulse" and name ~= "Sprint" and name ~= "Crouch" and name ~= "Prone" then
			local tap = Instance.new("InputBinding")
			tap.Name = "Touch"
			tap.UIButton = touch[name]
			tap.Parent = action
		end
	end
	local function edge(pressed: boolean, fromTouch: boolean?)
		if not context.Enabled then
			return
		end
		if name == "Pulse" then
			if not fromTouch then
				physicalFire = pressed
			end
			pressed = physicalFire or next(fireTouches) ~= nil
		end
		if name == "Crouch" then
			crouchEdge(pressed)
			return
		end
		local toggle = (name == "Aim" and player:GetAttribute("VFFocusToggle") == true)
			or (name == "Sprint" and player:GetAttribute("VFSprintToggle") == true)
		local active = held[name] == true
		local nextActive = controls.nextHeld(active, pressed, toggle)
		if active == nextActive then
			return
		end
		if nextActive then
			if name == "Stow" and player:GetAttribute("VFFocusToggle") then
				release("Aim")
			end
			held[name] = true
			changed:Fire(name, true)
		else
			release(name)
		end
	end
	edges[name] = edge
	action.Pressed:Connect(function()
		edge(true)
	end)
	action.Released:Connect(function()
		edge(false)
	end)
	action.Parent = context
end
if touch then
	-- Mobile triggers share a hold. Releasing aim, dragging off the button,
	-- or lifting just one of two shooting fingers must not lose the other.
	local function lift(i: InputObject)
		if fireTouches[i] then
			fireTouches[i] = nil
			edges.Pulse(false, true)
		end
	end
	for _, triggerButton in { touch.Pulse, touch.LeftFire } do
		triggerButton.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch and context.Enabled and not fireTouches[i] then
				fireTouches[i] = true
				edges.Pulse(true, true)
			end
		end)
	end
	input.InputEnded:Connect(lift)
	touch.screen:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not touch.screen.Enabled and next(fireTouches) then
			table.clear(fireTouches)
			edges.Pulse(false, true)
		end
	end)
	local lowOrigin = Vector3.zero
	-- A brief tap completes a slide. Hold and lift, or tap again, to cancel early.
	local pressedAt = 0
	touch.Crouch.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch or crouchFinger or not context.Enabled then
			return
		end
		if touchCrouch then
			touchCrouch = false
			setCrouch()
			return
		end
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local movement = h and h:GetAttribute("VFMode")
		if movement == "Prone" or movement == "Dive" then
			changed:Fire("Prone", true)
			return
		end
		lowOrigin = i.Position
		crouchFinger = i
		pressedAt = if movement == "Sprint" or movement == "Tactical" then os.clock() else -1
		touchCrouch = true
		setCrouch()
	end)
	input.InputChanged:Connect(function(i)
		if crouchFinger ~= i or pressedAt >= 0 or not context.Enabled then
			return
		end
		local delta = i.Position - lowOrigin
		if controls.proneSwipe(delta.X, delta.Y) then
			crouchFinger = nil
			touchCrouch = false
			setCrouch()
			changed:Fire("Prone", true)
		end
	end)
	input.InputEnded:Connect(function(i)
		if crouchFinger ~= i then
			return
		end
		crouchFinger = nil
		local token = slideSequence
		local elapsed = os.clock() - pressedAt
		if elapsed < tapWindow then
			if not actionCrouch then
				changed:Fire("SlideTap", true)
			end
			task.delay(slideTime - elapsed, function()
				if token == slideSequence and touchCrouch then
					touchCrouch = false
					setCrouch()
				end
			end)
		else
			touchCrouch = false
			setCrouch()
		end
	end)
	touch.Sprint.Activated:Connect(function()
		if not context.Enabled then
			return
		end
		if held.Sprint then
			release("Sprint")
		else
			held.Sprint = true
			touch.lock(true)
			changed:Fire("Sprint", true)
		end
	end)
end
context.Parent = game:GetService("ReplicatedStorage")
input.WindowFocusReleased:Connect(function()
	focused = false
	pendingTrigger = nil
	refresh()
end)
input.WindowFocused:Connect(function()
	focused = true
	refresh()
end)
input:GetPropertyChangedSignal("PreferredInput"):Connect(cancel)
input.TextBoxFocused:Connect(refresh)
input.TextBoxFocusReleased:Connect(function()
	task.defer(refresh)
end)
gui:GetPropertyChangedSignal("MenuIsOpen"):Connect(refresh)
-- A new character can exist for several frames before its Humanoid.
-- Recover only a trigger still down from this spawn, never a queued tap.
local function trigger(event: InputObject)
	local kind = event.UserInputType
	local key = if kind == Enum.UserInputType.MouseButton1
		then Enum.KeyCode.MouseLeftButton
		elseif kind == Enum.UserInputType.MouseButton2 then Enum.KeyCode.MouseRightButton
		else event.KeyCode
	return key ~= nil and (key == Inputs.current("Pulse") or key == gamepad.Pulse)
end
input.InputBegan:Connect(function(event, processed)
	if
		processed
		or context.Enabled
		or player:GetAttribute("VFMenuOpen")
		or gui.MenuIsOpen
		or input:GetFocusedTextBox()
	then
		return
	end
	local kind = event.UserInputType
	if
		not focused
		and (
			kind == Enum.UserInputType.Keyboard
			or kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.MouseButton2
			or kind == Enum.UserInputType.Touch
		)
	then
		focused = true
		refresh()
	end
	if
		focused
		and tracked
		and tracked == player.Character
		and (mode == "Training" or mode == "Gameplay")
		and trigger(event)
	then
		pendingTrigger = event
		if context.Enabled then
			edges.Pulse(true)
		end
	end
end)
input.InputEnded:Connect(function(event)
	local pending = pendingTrigger
	if pending and pending.UserInputType == event.UserInputType and pending.KeyCode == event.KeyCode then
		pendingTrigger = nil
		edges.Pulse(false)
	end
end)

local death: RBXScriptConnection? = nil
local health: RBXScriptConnection? = nil
local function detach(character: Model?)
	if character ~= tracked then
		return
	end
	tracked = nil
	if death then
		death:Disconnect()
		death = nil
	end
	if health then
		health:Disconnect()
		health = nil
	end
	alive = false
	pendingTrigger = nil
	refresh()
end
local function attach(character: Model)
	if character ~= player.Character or character == tracked then
		return
	end
	detach(tracked)
	tracked = character
	local h = character:WaitForChild("Humanoid", 10)
	if not h or not h:IsA("Humanoid") or character ~= tracked or character ~= player.Character then
		return
	end
	death = h.Died:Once(function()
		detach(character)
	end)
	local function syncLife()
		if character ~= tracked or player.Character ~= character then
			return
		end
		local ready = h.Health > 0
		if ready ~= alive then
			alive = ready
			refresh()
			if context.Enabled and pendingTrigger and trigger(pendingTrigger) then
				edges.Pulse(true)
			end
		end
	end
	health = h.HealthChanged:Connect(syncLife)
	syncLife()
end
player.CharacterRemoving:Connect(detach)
player.CharacterAdded:Connect(attach)
if player.Character then
	task.spawn(attach, player.Character)
end
return Inputs
