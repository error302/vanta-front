--!strict
-- Regression checks for camera/overlay handoff and post-Deploy cursor lock.
local CameraPolicy = require("../src/client/CameraPolicy")

local Custom, Scriptable, Follow = "Custom", "Scriptable", "Follow"
local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

-- Menu restore type: Deploy always returns gameplay to its native camera.
check(CameraPolicy.MenuRestoreType(nil, Custom, Scriptable) == Custom, "missing camera type restores Custom")
check(CameraPolicy.MenuRestoreType(Custom, Custom, Scriptable) == Custom, "Custom camera type is kept")
check(
	CameraPolicy.MenuRestoreType(Scriptable, Custom, Scriptable) == Custom,
	"Scriptable overlay camera restores gameplay Custom after Deploy"
)
check(CameraPolicy.MenuRestoreType(Follow, Custom, Scriptable) == Follow, "other camera types are preserved")

-- Settings open across the lobby menu / pause overlay and the next Deploy.
local camera = "camera"
local desk = {
	layerVisible = true,
	frozenType = Custom,
	frozenCamera = camera,
	camera = camera,
	cameraScriptable = true,
}
local action = CameraPolicy.OnMenuOpen(desk)
check(action.dismissPanel, "menu open dismisses a settings panel left open in gameplay")
check(action.restoreCamera, "dismissed settings panel hands its Scriptable camera back")
-- Apply the action in the same order as ControlDesk: hide layer, restore type.
local layerVisible = not action.dismissPanel
local cameraType = if action.restoreCamera then desk.frozenType else Scriptable
check(not layerVisible and cameraType == Custom, "after menu open the settings layer is gone and camera is Custom")
-- Menu open then observes either Custom or (if deferred) still Scriptable;
-- both must restore Custom when Deploy closes the menu.
check(CameraPolicy.MenuRestoreType(cameraType, Custom, Scriptable) == Custom, "captured Custom is restored")
check(CameraPolicy.MenuRestoreType(Scriptable, Custom, Scriptable) == Custom, "captured Scriptable is sanitised")
check(CameraPolicy.CanLockDesktop(true, layerVisible, true), "cursor locks on the first live post-Deploy frame")

-- Idle / mismatched settings snapshots do not touch the camera.
local idle = CameraPolicy.OnMenuOpen({
	layerVisible = false,
	frozenType = nil,
	frozenCamera = nil,
	camera = camera,
	cameraScriptable = false,
})
check(not idle.dismissPanel and not idle.restoreCamera, "closed settings panel is left alone")
local foreign = CameraPolicy.OnMenuOpen({
	layerVisible = true,
	frozenType = Custom,
	frozenCamera = "old-camera",
	camera = camera,
	cameraScriptable = true,
})
check(foreign.dismissPanel and not foreign.restoreCamera, "camera owned by the menu is not overwritten")
local notScriptable = CameraPolicy.OnMenuOpen({
	layerVisible = true,
	frozenType = Custom,
	frozenCamera = camera,
	camera = camera,
	cameraScriptable = false,
})
check(notScriptable.dismissPanel and not notScriptable.restoreCamera, "already restored camera is not written twice")

-- Cursor lock eligibility.
check(CameraPolicy.CanLockDesktop(true, false, true), "desktop gameplay lock is allowed")
check(not CameraPolicy.CanLockDesktop(false, false, true), "menu/input-disabled frame cannot lock")
check(not CameraPolicy.CanLockDesktop(true, true, true), "active settings layer cannot lock")
check(not CameraPolicy.CanLockDesktop(true, false, false), "gamepad/touch cannot take desktop lock")

print(`camera.spec.luau: {count} checks passed`)
