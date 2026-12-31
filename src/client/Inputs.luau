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
local equipment = Instance.new("BindableEvent")
Inputs.equipment = equipment.Event
local openControls = Instance.new("BindableEvent")
Inputs.openControls = openControls.Event
local aimDown = false
function Inputs.aimModifier(): boolean
	-- The pad chord uses a physical trigger even with toggle ADS enabled.
	return aimDown
end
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
local touchSequence = 0
local touchSlideCoast = false
local fireTouches: { [InputObject]: boolean } = {}
local physicalFire = false
-- Roblox's camera ignores touches consumed by buttons. Only the finger that
-- started on right fire or focus may steer here. Leave free look and left fire alone.
local lookFinger: InputObject? = nil
local lastPoint = Vector3.zero
local travel = Vector3.zero
local dragging = false
local function clearLook()
	lookFinger = nil
	travel = Vector3.zero
	dragging = false
end
function Inputs.takeDrag(): (number, number)
	local delta = travel
	travel = Vector3.zero
	return delta.X, delta.Y
end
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
		touchSequence += 1
		touchSlideCoast = false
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
-- Keyboard and pad share the touch gesture. Tap to coast; a second tap
-- cancels on release, while keeping the key down holds the crouch instead of
-- swallowing the press. Holding past the tap window and lifting cancels.
local function holdForProne(fromTouch: boolean)
	local token = slideSequence
	local touchToken = touchSequence
	local startingFinger = crouchFinger
	task.delay(0.43, function()
		if token ~= slideSequence or (fromTouch and (touchToken ~= touchSequence or crouchFinger ~= startingFinger)) or not context.Enabled or not held.Crouch then
			return
		end
		if fromTouch and not crouchFinger or not fromTouch and not actionCrouch then
			return
		end
		local character = player.Character
		local h = character and character:FindFirstChildOfClass("Humanoid")
		if not h or (not fromTouch and h.MoveDirection.Magnitude > 0.1) or h:GetAttribute("VFMode") == "Prone" then
			return
		end
		release("Crouch")
		release("Sprint")
		changed:Fire("Prone", true)
	end)
end
local function crouchEdge(pressed: boolean)
	if pressed and actionTap then
		actionTap = false
		actionCrouch = true
		actionStart = -1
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
		if h and h.MoveDirection.Magnitude <= 0.1 and modeNow ~= "Prone" then
			holdForProne(false)
		end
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
	clearLook()
	aimDown = false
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
-- Use the same input context, lifecycle and prompts as the rest of the kit.
-- Keep saved movement remaps. In a conflicting legacy profile the item moves
-- to the first free backup key and its label changes with the binding.
local kitKeys = {
	{ name = "Frag", key = Enum.KeyCode.G, text = "G", backup = Enum.KeyCode.Seven, alt = "7" },
	{ name = "Smoke", key = Enum.KeyCode.B, text = "B", backup = Enum.KeyCode.Eight, alt = "8" },
	{ name = "Sweep", key = Enum.KeyCode.Four, text = "4", tier = 1 },
	{ name = "Drone", key = Enum.KeyCode.Five, text = "5", tier = 2 },
	{ name = "Shield", key = Enum.KeyCode.Six, text = "6", tier = 3 },
}
local keyboard: { InputBinding } = {}
local labels: { string } = {}
local function bindKit(name: string, key: Enum.KeyCode, callback: () -> ()): InputBinding
	local action = Instance.new("InputAction")
	action.Name = name
	action.Type = Enum.InputActionType.Bool
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
	action.Pressed:Connect(function()
		if context.Enabled then
			callback()
		end
	end)
	action.Parent = context
	return binding
end
for slot, key in { Gun = Enum.KeyCode.One, Secondary = Enum.KeyCode.Two, Melee = Enum.KeyCode.Three } do
	bindKit("Equip" .. slot, key, function()
		changed:Fire("Equip" .. slot, true)
	end)
end
-- Fixed directions avoid skipping past the sidearm on high-resolution wheels.
local wheel = Instance.new("InputAction")
wheel.Name = "WeaponWheel"
wheel.Type = Enum.InputActionType.Direction1D
local scroll = Instance.new("InputBinding")
scroll.KeyCode = Enum.KeyCode.MouseWheel
scroll.Parent = wheel
wheel.StateChanged:Connect(function(value: number)
	if context.Enabled and value ~= 0 then
		changed:Fire(if value > 0 then "EquipGun" else "EquipSecondary", true)
	end
end)
wheel.Parent = context
for i, item in kitKeys do
	keyboard[i] = bindKit(item.name, item.key, function()
		equipment:Fire(if item.tier then "Streak" else item.name, item.tier)
	end)
	labels[i] = "[ " .. item.text .. " ]"
end
bindKit("UseEquipment", Enum.KeyCode.ButtonR3, function()
	equipment:Fire(if aimDown then "Smoke" else "Frag")
end)
bindKit("UseStreak", Enum.KeyCode.DPadRight, function()
	-- The same action chooses exactly one destination. A second raw
	-- D-pad listener could open settings mid-chord and disable the kit.
	if aimDown then
		equipment:Fire("NextStreak")
	else
		openControls:Fire()
	end
end)
function Inputs.kitHint(index: number, pad: boolean): string
	if pad then
		return if index == 1 then "R3" elseif index == 2 then "LT + R3" else "LT + RIGHT"
	end
	return labels[index]
end
local function refreshKitKeys()
	for i, item in kitKeys do
		local conflict = false
		if item.backup then
			for _, binding in bindings do
				if binding.KeyCode == item.key then
					conflict = true
					break
				end
			end
		end
		keyboard[i].KeyCode = if conflict and item.backup then item.backup else item.key
		labels[i] = "[ " .. (if conflict and item.alt then item.alt else item.text) .. " ]"
	end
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
	refreshKitKeys()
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
	refreshKitKeys()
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
		if name == "Aim" then
			aimDown = pressed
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
			if name == "Stow" and aimDown and input.PreferredInput == Enum.PreferredInput.Gamepad then
				changed:Fire("Swap", true)
				return
			end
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
	local function steer(i: InputObject)
		if i.UserInputType == Enum.UserInputType.Touch and context.Enabled and not lookFinger then
			lookFinger = i
			lastPoint = i.Position
			dragging = false
		end
	end
	touch.Pulse.InputBegan:Connect(steer)
	touch.Aim.InputBegan:Connect(steer)
	input.InputChanged:Connect(function(i)
		if i ~= lookFinger then
			return
		end
		local delta = i.Position - lastPoint
		if not dragging then
			-- Suppress tap jitter without paying the threshold on every event.
			if delta.Magnitude <= 3 then
				return
			end
			delta -= delta.Unit * 3
			dragging = true
		end
		lastPoint = i.Position
		travel += delta
	end)
	-- Mobile triggers share a hold. Releasing aim, dragging off the button,
	-- or lifting just one of two shooting fingers must not lose the other.
	local function lift(i: InputObject)
		if lookFinger == i then
			lookFinger = nil
		end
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
		if not touch.screen.Enabled then
			clearLook()
			if crouchFinger or touchCrouch then
				crouchFinger = nil
				touchSequence += 1
				touchCrouch = false
				touchSlideCoast = false
				setCrouch()
			end
		end
		if not touch.screen.Enabled and next(fireTouches) then
			table.clear(fireTouches)
			edges.Pulse(false, true)
		end
	end)
	local lowOrigin = Vector3.zero
	local pressedAt = -1
	local startedCrouched = false
	-- One mobile stance control: tap toggles crouch, hold or downward
	-- swipe lies prone. Tap from prone rises. Running retains slide timing.
	touch.Crouch.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch or crouchFinger or not context.Enabled then
			return
		end
		touchSequence += 1
		if touchSlideCoast then
			touchSlideCoast = false
			touchCrouch = false
			setCrouch()
			return
		end
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local movement = h and h:GetAttribute("VFMode")
		if movement == "Prone" or movement == "Dive" then
			release("Crouch")
			changed:Fire("Prone", true)
			return
		end
		startedCrouched = touchCrouch
		lowOrigin = i.Position
		crouchFinger = i
		local running = not startedCrouched and (movement == "Sprint"
			or movement == "Tactical"
			or (held.Sprint and h and h.MoveDirection.Magnitude > 0.1))
		pressedAt = if running then os.clock() else -1
		touchCrouch = true
		setCrouch()
		if not running and h then
			holdForProne(true)
		end
	end)
	input.InputChanged:Connect(function(i)
		if crouchFinger ~= i or pressedAt >= 0 or not context.Enabled then
			return
		end
		local delta = i.Position - lowOrigin
		if controls.proneSwipe(delta.X, delta.Y) then
			release("Crouch")
			release("Sprint")
			changed:Fire("Prone", true)
		end
	end)
	input.InputEnded:Connect(function(i)
		if crouchFinger ~= i then
			return
		end
		crouchFinger = nil
		touchSequence += 1
		local token = touchSequence
		local elapsed = os.clock() - pressedAt
		if pressedAt >= 0 then
			if elapsed < tapWindow then
				if not actionCrouch then
					changed:Fire("SlideTap", true)
				end
				touchSlideCoast = true
				task.delay(slideTime - elapsed, function()
					if token == touchSequence and touchSlideCoast then
						touchSlideCoast = false
						touchCrouch = false
						setCrouch()
					end
				end)
			else
				touchCrouch = false
				setCrouch()
			end
		elseif startedCrouched then
			-- Do not stand on press: the same press may become a prone hold.
			touchCrouch = false
			setCrouch()
		end
	end)
	touch.Sprint.Activated:Connect(function()
		if not context.Enabled then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local low = humanoid and humanoid:GetAttribute("VFMode") == "Prone"
		if held.Sprint then
			release("Sprint")
			if not low then
				return
			end
		end
		release("Crouch")
		held.Sprint = true
		touch.lock(true)
		changed:Fire("Sprint", true)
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
