-- DEV_ONLY: run the production input handlers with deterministic events and timers.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local vector = require("@lune/roblox").Vector3
local mathModule = require("../src/client/ControlMath")
local function signal()
	local callbacks = {}
	return {
		Connect = function(_, fn)
			table.insert(callbacks, fn)
		end,
		Fire = function(_, ...)
			for _, fn in callbacks do
				fn(...)
			end
		end,
	}
end
local actions = {}
local bindings = {}
local function new(class)
	if class == "InputAction" then
		local a = { Pressed = signal(), Released = signal(), StateChanged = signal() }
		table.insert(actions, a)
		return a
	elseif class == "InputBinding" then
		local binding = {}
		table.insert(bindings, binding)
		return binding
	elseif class == "BindableEvent" then
		local e = signal()
		e.Event = e
		return e
	end
	return { GetPropertyChangedSignal = signal }
end
local function action(name)
	for _, a in actions do
		if a.Name == name then
			return a
		end
	end
	error(name)
end
local preferred = signal()
local input = {
	TouchEnabled = true,
	InputBegan = signal(),
	InputEnded = signal(),
	InputChanged = signal(),
	WindowFocused = signal(),
	WindowFocusReleased = signal(),
	TextBoxFocused = signal(),
	TextBoxFocusReleased = signal(),
	GetFocusedTextBox = function()
		return nil
	end,
	GetPropertyChangedSignal = function()
		return preferred
	end,
}
local locked = false
local screenChanged = signal()
local touch = {
	screen = {
		Enabled = true,
		GetPropertyChangedSignal = function()
			return screenChanged
		end,
	},
	Pulse = { InputBegan = signal() },
	Aim = { InputBegan = signal() },
	LeftFire = { InputBegan = signal() },
	Sprint = { Activated = signal() },
	Crouch = { InputBegan = signal() },

	lock = function(v)
		locked = v
	end,
}
local humanoid = {
	MoveDirection = vector.zero,
	Health = 100,
	IsA = function(_, name)
		return name == "Humanoid"
	end,
	Died = signal(),
	HealthChanged = signal(),
	GetAttribute = function()
		return "Sprint"
	end,
}
humanoid.Died.Once = humanoid.Died.Connect
local menuChanged = signal()
local paused = false
local player = {
	GetAttributeChangedSignal = function()
		return menuChanged
	end,
	CharacterAdded = signal(),
	CharacterRemoving = signal(),
	GetAttribute = function(_, name)
		return name == "VFMenuOpen" and paused
	end,
}
local services =
	{ Players = { LocalPlayer = player }, UserInputService = input, GuiService = { GetPropertyChangedSignal = signal } }
local parent = {
	ControlMath = mathModule,
	WaitForChild = function()
		return touch
	end,
}
local timers, holds = {}, {}
local scheduler = {
	delay = function(delay, f)
		table.insert(if delay == 0.43 then holds else timers, f)
	end,
	defer = function(f)
		f()
	end,
}
local enum = {
	KeyCode = setmetatable({}, {
		__index = function(_, key)
			return key
		end,
	}),
	InputActionType = { Bool = true, Direction1D = "axis" },
	PreferredInput = { Gamepad = "pad" },
	UserInputType = { Touch = "touch", Keyboard = "keyboard", MouseButton1 = "primary", MouseButton2 = "secondary" },
}
local loadInputs = luau.load(
	"return function(game,Instance,script,require,task,Enum,Vector3)\n"
		.. fs.readFile("src/client/Inputs.luau")
		.. "\nend"
)()
local inputs = loadInputs({
	ReplicatedStorage = { shared = { MovementConfig = require("../src/shared/MovementConfig") } },
	GetService = function(_, key)
		return services[key]
	end,
}, { new = new }, { Parent = parent }, function(m)
	return m
end, scheduler, enum, vector)
player.Character = {
	WaitForChild = function()
		return humanoid
	end,
	FindFirstChildOfClass = function()
		return humanoid
	end,
}
player.CharacterAdded:Fire(player.Character)
local count = 0
local function check(ok, label)
	assert(ok, label)
	count += 1
end
local events = {}
inputs.changed:Connect(function(name, down)
	table.insert(events, name .. tostring(down))
end)
action("Sprint").Pressed:Fire()
action("Sprint").Pressed:Fire()
check(inputs.isHeld("Sprint"), "sprinting")
input.WindowFocusReleased:Fire()
action("Sprint").Pressed:Fire()
check(not inputs.enabled() and not inputs.isHeld("Sprint"), "disabled while unfocused")
input.WindowFocused:Fire()
action("Sprint").Released:Fire()
check(inputs.enabled() and table.concat(events, ",") == "Sprinttrue,Sprintfalse", "one pair across focus change")
touch.Sprint.Activated:Fire()
check(locked, "touch sprint locked")
preferred:Fire()
check(not locked and not inputs.isHeld("Sprint"), "device switch releases sprint")
local function finger()
	return { UserInputType = "touch", Position = vector.zero }
end
local left, right = finger(), finger()
do
	local trigger, low = finger(), finger()
	local previousMode = humanoid.GetAttribute
	humanoid.GetAttribute = function() return "Walk" end
	touch.Pulse.InputBegan:Fire(trigger)
	touch.Sprint.Activated:Fire()
	touch.Crouch.InputBegan:Fire(low)
	holds[#holds]()
	check(events[#events] == "Pronetrue" and not inputs.isHeld("Crouch"), "one stance hold goes prone")
	check(inputs.isHeld("Pulse") and not inputs.isHeld("Sprint") and not locked, "prone keeps fire and releases run lock")
	input.InputEnded:Fire(low)
	check(events[#events] == "Pronetrue", "stale crouch release cannot cancel prone")
	input.InputEnded:Fire(trigger)
	input.WindowFocusReleased:Fire()
	local before = #events
	touch.Crouch.InputBegan:Fire(low)
	check(#events == before, "ignore background stance presses")
	input.WindowFocused:Fire()
	humanoid.GetAttribute = previousMode
end
local function move(i, x, y)
	i.Position = vector.new(x, y, 0)
	input.InputChanged:Fire(i)
end
for _, button in { touch.Pulse, touch.Aim } do
	local f = finger()
	button.InputBegan:Fire(f)
	move(f, 2, 0)
	check(inputs.takeDrag() == 0, "tap jitter ignored")
	move(f, 6, 0)
	move(f, 9, 4)
	move(left, 60, 11)
	local dx, dy = inputs.takeDrag()
	check(dx == 6 and dy == 4, "only owning finger contributes once")
	check(inputs.takeDrag() == 0, "stationary finger cannot drift")
	move(f, 12, 6)
	input.InputEnded:Fire(f)
	move(f, 18, 9)
	check(inputs.takeDrag() == 3, "release preserves only pre-release movement")
	button.InputBegan:Fire(f)
	move(f, 36, 9)
	preferred:Fire()
	check(inputs.takeDrag() == 0 and not inputs.isHeld("Pulse"), "device change cancels pending drag")
end
move(left, 0, 0)
touch.LeftFire.InputBegan:Fire(left)
move(left, 12, 9)
check(inputs.takeDrag() == 0, "left fire leaves right thumb free")
check(inputs.isHeld("Pulse"), "left fire starts shooting")
touch.Pulse.InputBegan:Fire(right)
input.InputEnded:Fire(left)
check(inputs.isHeld("Pulse"), "right trigger survives releasing left")
input.InputEnded:Fire(right)
check(not inputs.isHeld("Pulse"), "last release stops shooting")
touch.Pulse.InputBegan:Fire(right)
action("Pulse").Pressed:Fire()
input.InputEnded:Fire(right)
check(inputs.isHeld("Pulse"), "physical trigger keeps ownership")
action("Pulse").Released:Fire()
check(not inputs.isHeld("Pulse"), "physical trigger releases")
touch.LeftFire.InputBegan:Fire(left)
touch.screen.Enabled = false
screenChanged:Fire()
check(not inputs.isHeld("Pulse"), "hidden UI cancels fire")
touch.screen.Enabled = true
local tap = finger()
touch.Crouch.InputBegan:Fire(tap)
input.InputEnded:Fire(tap)
check(events[#events] == "SlideTaptrue", "touch tap marks a coasting exit")
check(#timers == 1 and inputs.isHeld("Crouch"), "short tap extends slide")
preferred:Fire()
action("Crouch").Pressed:Fire()
timers[1]()
check(inputs.isHeld("Crouch"), "old slide timer must not release a new keyboard crouch")
action("Crouch").Released:Fire()
local old = finger()
touch.Crouch.InputBegan:Fire(old)
preferred:Fire()
local fresh = finger()
touch.Crouch.InputBegan:Fire(fresh)
check(inputs.isHeld("Crouch"), "lost touch end must not block next gesture")
input.InputEnded:Fire(old)
check(#timers == 1, "ignore old finger")
input.InputEnded:Fire(fresh)
timers[2]()
check(not inputs.isHeld("Crouch"), "current slide expires normally")
-- Mixed touch and keyboard holds are tracked per source.
local mixed = finger()
touch.Crouch.InputBegan:Fire(mixed)
check(inputs.isHeld("Crouch"), "touch starts crouch")
action("Crouch").Pressed:Fire()
action("Crouch").Released:Fire()
check(inputs.isHeld("Crouch"), "keyboard release keeps the touch hold")
input.InputEnded:Fire(mixed)
timers[3]()
check(not inputs.isHeld("Crouch"), "touch slide ends after the keyboard release")
action("Crouch").Pressed:Fire()
local second = finger()
touch.Crouch.InputBegan:Fire(second)
check(inputs.isHeld("Crouch"), "touch press joins the keyboard hold")
action("Crouch").Released:Fire()
check(inputs.isHeld("Crouch"), "touch hold survives the keyboard release")
input.InputEnded:Fire(second)
timers[4]()
check(not inputs.isHeld("Crouch"), "touch release ends the mixed hold")
humanoid.MoveDirection = vector.zAxis
action("Crouch").Pressed:Fire()
check(events[#events] == "Crouchtrue", "press alone is a hold")
action("Crouch").Released:Fire()
check(events[#events] == "SlideTaptrue", "digital tap marks a coasting exit")
action("Aim").Pressed:Fire()
action("Pulse").Pressed:Fire()
check(inputs.isHeld("Crouch") and inputs.isHeld("Aim") and inputs.isHeld("Pulse"), "tap plus aim and fire")
action("Pulse").Released:Fire()
timers[5]()
check(not inputs.isHeld("Crouch") and inputs.isHeld("Aim"), "slide ends with aim held")
action("Aim").Released:Fire()
action("Crouch").Pressed:Fire()
action("Crouch").Released:Fire()
action("Crouch").Pressed:Fire()
action("Crouch").Released:Fire()
check(not inputs.isHeld("Crouch"), "second tap cancels")
action("Crouch").Pressed:Fire()
action("Crouch").Released:Fire()
timers[6]()
check(inputs.isHeld("Crouch"), "old tap cannot clear next slide")
input.WindowFocusReleased:Fire()
timers[7]()
check(not inputs.isHeld("Crouch"), "focus loss cancels a slide")
input.WindowFocused:Fire()
local mode = "Walk"
humanoid.GetAttribute = function()
	return mode
end
do
	humanoid.MoveDirection = vector.zero
	action("Crouch").Pressed:Fire()
	local hold = holds[#holds]
	action("Crouch").Released:Fire()
	local n = #events
	hold()
	check(n == #events, "early release cancels prone timer")
	action("Crouch").Pressed:Fire()
	holds[#holds]()
	check(events[#events] == "Pronetrue" and not inputs.isHeld("Crouch"), "stationary C or B hold goes prone")
	action("Crouch").Released:Fire()
	local f = finger()
	touch.Crouch.InputBegan:Fire(f)
	holds[#holds]()
	check(events[#events] == "Pronetrue" and not inputs.isHeld("Crouch"), "stationary LOW hold goes prone")
	input.InputEnded:Fire(f)
	humanoid.MoveDirection = vector.zAxis
end
local low = finger()
touch.Crouch.InputBegan:Fire(low)
local other = finger()
other.Position = vector.new(0, 32, 0)
input.InputChanged:Fire(other)
check(inputs.isHeld("Crouch"), "second finger ignored")
low.Position = other.Position
input.InputChanged:Fire(low)
local sent = #events
input.InputChanged:Fire(low)
input.InputEnded:Fire(low)
check(
	events[sent] == "Pronetrue" and sent == #events and not inputs.isHeld("Crouch"),
	"swipe releases crouch and requests prone once"
)
for _, current in { "Prone", "Dive" } do
	mode = current
	local before = #events
	touch.Crouch.InputBegan:Fire(low)
	input.InputEnded:Fire(low)
	check(#events == before + 1 and events[#events] == "Pronetrue", "stance tap during " .. current)
end
-- A single button in normal travel can toggle crouch, hold from crouch
-- into prone, and rise. No stale timer can accidentally lie down again.
mode = "Walk"
humanoid.MoveDirection = vector.zero
local f = finger()
touch.Crouch.InputBegan:Fire(f)
local abandonedHold = holds[#holds]
input.InputEnded:Fire(f)
check(inputs.isHeld("Crouch"), "tap latches crouch after lift")
mode = "Crouch"
local secondTap = finger()
touch.Crouch.InputBegan:Fire(secondTap)
local beforeHold = #events
abandonedHold()
check(inputs.isHeld("Crouch") and #events == beforeHold, "old timer cannot affect second tap")
input.InputEnded:Fire(secondTap)
check(not inputs.isHeld("Crouch"), "second tap stands")
mode = "Walk"
touch.Crouch.InputBegan:Fire(f)
input.InputEnded:Fire(f)
mode = "Crouch"
humanoid.MoveDirection = vector.zAxis
local holdFromCrouch = finger()
touch.Crouch.InputBegan:Fire(holdFromCrouch)
check(inputs.isHeld("Crouch"), "hold from crouched never stands before deadline")
holds[#holds]()
check(events[#events] == "Pronetrue" and not inputs.isHeld("Crouch"), "moving crouch hold lies prone")
local proneEvent = #events
input.InputEnded:Fire(holdFromCrouch)
check(#events == proneEvent, "prone hold release sends no duplicate")
mode = "Prone"
touch.Crouch.InputBegan:Fire(f)
input.InputEnded:Fire(f)
check(#events == proneEvent + 1 and events[#events] == "Pronetrue", "same stance tap rises")
mode = "Walk"
touch.Crouch.InputBegan:Fire(f)
input.InputEnded:Fire(f)
check(inputs.isHeld("Crouch"), "moving tap latches")
touch.screen.Enabled = false
screenChanged:Fire()
check(not inputs.isHeld("Crouch"), "hidden touch UI cancels stance latch")
touch.screen.Enabled = true
mode = "Sprint"
local coast = finger()
touch.Crouch.InputBegan:Fire(coast)
input.InputEnded:Fire(coast)
check(inputs.isHeld("Crouch"), "sprint tap still sends slide")
local oldCoast = timers[#timers]
local cancelCoast = finger()
touch.Crouch.InputBegan:Fire(cancelCoast)
input.InputEnded:Fire(cancelCoast)
check(not inputs.isHeld("Crouch"), "second tap cancels slide coast")
mode = "Walk"
touch.Crouch.InputBegan:Fire(f)
input.InputEnded:Fire(f)
oldCoast()
check(inputs.isHeld("Crouch"), "stale slide timer never releases fresh crouch")
preferred:Fire()
check(not inputs.isHeld("Crouch"), "device change clears stance")
local oldCharacter = player.Character
local oldBody = humanoid
oldCharacter.FindFirstChildOfClass = function()
	return oldBody
end
local replacement = table.clone(humanoid)
replacement.Health = 0
replacement.HealthChanged = signal()
replacement.Died = signal()
replacement.Died.Once = replacement.Died.Connect
local nextCharacter = {
	WaitForChild = function()
		return replacement
	end,
	FindFirstChildOfClass = function()
		return replacement
	end,
}
action("Pulse").Pressed:Fire()
player.Character = nextCharacter
player.CharacterAdded:Fire(nextCharacter)
check(not inputs.enabled() and not inputs.isHeld("Pulse"), "cancel hold on replacement")
input.InputBegan:Fire({ UserInputType = "primary" }, false)
check(not inputs.isHeld("Pulse"), "no shot before ready")
replacement.Health = 100
replacement.HealthChanged:Fire(100)
check(inputs.enabled(), "late replicated health restores ready character")
check(inputs.isHeld("Pulse"), "live trigger survives late humanoid")
input.InputEnded:Fire({ UserInputType = "primary" })
check(not inputs.isHeld("Pulse"), "release recovered trigger")
player.CharacterRemoving:Fire(oldCharacter)
oldBody.Died:Fire()
check(inputs.enabled(), "stale removal and death cannot detach replacement")
input.WindowFocusReleased:Fire()
input.InputBegan:Fire({ UserInputType = "keyboard", KeyCode = "V" }, true)
check(not inputs.enabled(), "processed event cannot restore controls")
input.InputBegan:Fire({ UserInputType = "primary" }, false)
check(inputs.enabled() and inputs.isHeld("Pulse"), "first genuine click recovers missed focus")
input.InputEnded:Fire({ UserInputType = "primary" })
check(not inputs.isHeld("Pulse"), "recovered shot ends")
inputs.setContext("Menu")
input.WindowFocusReleased:Fire()
input.InputBegan:Fire({ UserInputType = "touch" }, false)
check(not inputs.enabled(), "no focus bypass of menu")
inputs.setContext("Training")
replacement.Health = 0
replacement.Died:Fire()
check(not inputs.enabled(), "current death disables controls")
player.CharacterAdded:Fire(nextCharacter)
input.InputBegan:Fire({ UserInputType = "primary" }, false)
input.InputEnded:Fire({ UserInputType = "primary" })
replacement.Health = 100
replacement.HealthChanged:Fire(100)
check(inputs.enabled() and not inputs.isHeld("Pulse"), "released tap never replays")
paused = true
menuChanged:Fire()
check(not inputs.enabled(), "pause blocks gameplay even if another controller still requests training")
replacement.Health = 0
replacement.Died:Fire()
player.CharacterAdded:Fire(nextCharacter)
inputs.setContext("Training")
input.InputBegan:Fire({ UserInputType = "primary" }, false)
replacement.Health = 100
replacement.HealthChanged:Fire(100)
check(not inputs.enabled() and not inputs.isHeld("Pulse"), "respawn under pause cannot fire")
paused = false
menuChanged:Fire()
check(inputs.enabled() and not inputs.isHeld("Pulse"), "resume does not replay paused clicks")
local commands, desk = {}, 0
inputs.openControls:Connect(function()
	desk += 1
end)
inputs.equipment:Connect(function(id, tier)
	table.insert(commands, id .. (if tier then tostring(tier) else ""))
end)
local kitKeys = {
	Frag = "G",
	Smoke = "B",
	Sweep = "Four",
	Drone = "Five",
	Shield = "Six",
	UseEquipment = "ButtonR3",
	UseStreak = "DPadRight",
}
for _, binding in bindings do
	local key = kitKeys[binding.Parent.Name]
	if key then
		check(binding.KeyCode == key, binding.Parent.Name .. " key")
		kitKeys[binding.Parent.Name] = nil
	end
end
check(next(kitKeys) == nil, "all equipment and streak controls present")
for _, name in { "Frag", "Smoke", "Sweep", "Drone", "Shield" } do
	action(name).Pressed:Fire()
end
check(table.concat(commands, ",") == "Frag,Smoke,Streak1,Streak2,Streak3", "all five keyboard requests")
table.clear(commands)
action("UseEquipment").Pressed:Fire()
action("Aim").Pressed:Fire()
action("UseEquipment").Pressed:Fire()
action("UseStreak").Pressed:Fire()
check(table.concat(commands, ",") == "Frag,Smoke,NextStreak" and desk == 0, "modifier keeps options closed")
action("Aim").Released:Fire()
action("UseStreak").Pressed:Fire()
check(desk == 1 and #commands == 3, "unmodified D-pad opens controls only")
inputs.setContext("Menu")
action("UseEquipment").Pressed:Fire()
action("UseStreak").Pressed:Fire()
check(desk == 1 and #commands == 3, "no equipment or options from a disabled context")
inputs.setContext("Training")
local expected = {
	ButtonR1 = "Evade",
	DPadDown = "Prone",
	ButtonL1 = "Roll",
	ButtonX = "Reload",
	ButtonY = "Stow",
	DPadUp = "View",
	DPadLeft = "Shoulder",
	ButtonL3 = "Sprint",
	ButtonB = "Crouch",
	ButtonL2 = "Aim",
	ButtonR2 = "Pulse",
}
for _, binding in bindings do
	if binding.Name == "Gamepad" then
		local name = expected[binding.KeyCode]
		check(name and binding.Parent == action(name), "unique pad binding " .. binding.KeyCode)
		expected[binding.KeyCode] = nil
		binding.Parent.Pressed:Fire()
		check(inputs.isHeld(name), "pad press " .. name)
		binding.Parent.Released:Fire()
		check(not inputs.isHeld(name), "pad release " .. name)
	end
end
check(next(expected) == nil, "full pad mapping")
input.PreferredInput = "pad"
action("Aim").Pressed:Fire()
action("Stow").Pressed:Fire()
check(events[#events] == "Swaptrue" and inputs.isHeld("Aim"), "LT + Y skips melee without losing ADS")
action("Stow").Released:Fire()
action("Aim").Released:Fire()
input.PreferredInput = "keyboard"
local wheel = action("WeaponWheel")
wheel.StateChanged:Fire(-3)
check(events[#events] == "EquipSecondarytrue", "wheel down selects sidearm")
wheel.StateChanged:Fire(1)
check(events[#events] == "EquipGuntrue", "wheel up selects primary")
for slot, key in { Gun = "One", Secondary = "Two", Melee = "Three" } do
	local equip = action("Equip" .. slot)
	local found = false
	for _, binding in bindings do
		if binding.Parent == equip and binding.KeyCode == key then
			found = true
		end
	end
	equip.Pressed:Fire()
	check(found and events[#events] == "Equip" .. slot .. "true", "direct slot " .. key)
end
-- Lobby13 reproduction: hold fire, then VF_Pause and VFMenuOpen before respawn.
action("Pulse").Pressed:Fire()
check(inputs.isHeld("Pulse"), "pulse held before death")
paused = true
menuChanged:Fire()
check(not inputs.enabled(), "pause with menu open disables input")
local n = #events
action("EquipSecondary").Pressed:Fire()
wheel.StateChanged:Fire(-1)
check(#events == n, "menu shortcuts cannot change weapons")
action("Sprint").Pressed:Fire()
action("Pulse").Pressed:Fire()
check(not inputs.isHeld("Sprint"), "no movement while paused")
check(not inputs.isHeld("Pulse"), "no shots while paused")
paused = false
menuChanged:Fire()
check(inputs.enabled(), "input restored after stay")
check(not inputs.isHeld("Pulse"), "no held shot replay after stay")
action("Pulse").Pressed:Fire()
check(inputs.isHeld("Pulse"), "fire once after stay")
action("Sprint").Pressed:Fire()
check(inputs.isHeld("Sprint"), "sprint after stay")
print("inputs.spec.luau:", count, "checks passed")
