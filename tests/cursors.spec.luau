-- DEV_ONLY: run the production MouseLook handlers with deterministic services.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local controls = require("../src/client/ControlMath")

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

local enum = {
	PreferredInput = { Gamepad = "Gamepad", Touch = "Touch", KeyboardAndMouse = "KeyboardAndMouse" },
	RotationType = { CameraRelative = "CameraRelative", MovementRelative = "MovementRelative" },
	CameraMode = { LockFirstPerson = "LockFirstPerson", Classic = "Classic" },
	MouseBehavior = { LockCenter = "LockCenter", Default = "Default" },
	CameraType = { Custom = "Custom", Scriptable = "Scriptable" },
}
local settings = { RotationType = enum.RotationType.MovementRelative }
local user = {
	TouchEnabled = false,
	MouseIconEnabled = true,
	MouseBehavior = enum.MouseBehavior.Default,
	MouseDeltaSensitivity = 1,
	PreferredInput = enum.PreferredInput.KeyboardAndMouse,
	TextBoxFocused = signal(),
	TextBoxFocusReleased = signal(),
	WindowFocused = signal(),
	WindowFocusReleased = signal(),
}
local player = {
	CameraMode = enum.CameraMode.Classic,
	CameraMinZoomDistance = 4.65,
	CameraMaxZoomDistance = 4.65,
}
local services = {
	Players = { LocalPlayer = player },
	UserInputService = user,
}
local loadMouseLook = luau.load(
	"return function(game, UserSettings, script, require, Enum, CFrame, Vector3)\n"
		.. fs.readFile("src/client/MouseLook.luau")
		.. "\nend"
)()
local MouseLook = loadMouseLook({
	GetService = function(_, key)
		return services[key]
	end,
}, function()
	return {
		GetService = function(_, key)
			assert(key == "UserGameSettings", "unexpected settings service")
			return settings
		end,
	}
end, { Parent = {} }, function()
	return controls
end, enum, rb.CFrame, rb.Vector3)

local root = { CFrame = rb.CFrame.new(0, 0, 0) }
local humanoid = {
	Parent = {},
	Health = 100,
	AutoRotate = true,
	RootPart = root,
	GetAttribute = function()
		return nil
	end,
}
local cam = { CameraType = enum.CameraType.Custom, CFrame = rb.CFrame.new(0, 0, 0) }

local count = 0
local function check(ok: boolean, label: string)
	assert(ok, label)
	count += 1
end
local function locked()
	return user.MouseBehavior == enum.MouseBehavior.LockCenter
		and user.MouseIconEnabled == false
		and settings.RotationType == enum.RotationType.CameraRelative
end
local function released()
	return user.MouseBehavior == enum.MouseBehavior.Default
		and user.MouseIconEnabled == true
		and settings.RotationType == enum.RotationType.MovementRelative
end

-- Third-person gameplay locks the desktop cursor and turns the operator.
MouseLook.update(cam, humanoid, true, true, false)
check(locked(), "TPS gameplay locks cursor")
check(not humanoid.AutoRotate, "TPS gameplay turns the operator with the view")
-- Menu opens, then Deploy closes it: the first live frame locks again.
MouseLook.release()
check(released() and humanoid.AutoRotate, "menu releases cursor and restores auto-rotate")
check(player.CameraMode == enum.CameraMode.Classic, "menu leaves native first-person mode")
MouseLook.update(cam, humanoid, true, true, false)
check(locked(), "TPS re-locks after menu closes")
-- A settings layer blocks gameplay lock; clearing it allows lock again.
MouseLook.update(cam, humanoid, false, false, false)
check(released(), "blocked TPS frame releases cursor")
MouseLook.update(cam, humanoid, true, true, false)
check(locked(), "TPS re-locks after settings closes")

-- First person owns the native lock while the camera is Custom.
MouseLook.update(cam, humanoid, false, true, true)
check(
	locked() and player.CameraMode == enum.CameraMode.LockFirstPerson,
	"FPS gameplay uses native LockFirstPerson and centering"
)
-- A non-live first-person frame releases instead of holding the cursor.
MouseLook.update(cam, humanoid, false, false, true)
check(
	released() and player.CameraMode == enum.CameraMode.Classic,
	"FPS non-live frame releases native first-person lock"
)
check(player.CameraMinZoomDistance == 0.5 and player.CameraMaxZoomDistance == 0.5, "FPS release keeps the near zoom")
MouseLook.update(cam, humanoid, false, true, true)
check(locked() and player.CameraMode == enum.CameraMode.LockFirstPerson, "FPS re-locks on the next live frame")
-- A Scriptable camera cannot hold native first-person lock.
cam.CameraType = enum.CameraType.Scriptable
MouseLook.update(cam, humanoid, false, true, true)
check(released() and player.CameraMode == enum.CameraMode.Classic, "Scriptable camera frame releases FPS lock")
cam.CameraType = enum.CameraType.Custom
-- Device switch releases desktop lock.
user.PreferredInput = enum.PreferredInput.Gamepad
MouseLook.update(cam, humanoid, true, true, false)
check(released(), "gamepad releases desktop lock")
for _, device in { enum.PreferredInput.Touch, enum.PreferredInput.Gamepad } do
	user.PreferredInput = device
	for _, first in { true, false } do
		cam.CFrame = rb.CFrame.Angles(0, if first then 1.6 else -1.6, 0)
		MouseLook.update(cam, humanoid, false, true, first)
		check(
			root.CFrame.LookVector:Dot(cam.CFrame.LookVector) > 0.999 and not humanoid.AutoRotate,
			"operator tracks camera yaw"
		)
		check(released(), "no desktop lock on touch or pad")
		MouseLook.update(cam, humanoid, false, false, first)
		check(humanoid.AutoRotate, "restore native rotation outside combat")
	end
end
user.PreferredInput = enum.PreferredInput.KeyboardAndMouse
MouseLook.update(cam, humanoid, true, true, false)
check(locked(), "keyboard/mouse relocks after device switch")

-- Lock transitions suppress native mouse delta for three frames.
check(user.MouseDeltaSensitivity == 0, "lock transition silences native mouse delta")
for _ = 1, 3 do
	MouseLook.update(cam, humanoid, true, true, nil)
end
check(user.MouseDeltaSensitivity == 1, "mouse delta returns after three frames")
MouseLook.beforeViewChange()
check(user.MouseDeltaSensitivity == 1, "a locked shoulder change keeps mouse look live")

print(`cursors.spec.luau: {count} checks passed`)
