--!strict
-- Pure camera and overlay handoff rules for the lobby menu, settings panel and
-- gameplay cursor lock. Roblox enum values are parameters so the rules stay
-- testable outside Studio.
local CameraPolicy = {}

-- The lobby menu owns a Scriptable camera while open. On Deploy it restores
-- the type gameplay needs; a Scriptable type seen at open time came from an
-- overlay that the menu cancels, so restore gameplay's native Custom camera.
function CameraPolicy.MenuRestoreType(current: any?, custom: any, scriptable: any): any
	if current == nil or current == scriptable then
		return custom
	end
	return current
end

export type DeskSnapshot = {
	layerVisible: boolean,
	frozenType: any?,
	frozenCamera: any?,
	camera: any?,
	cameraScriptable: boolean,
}

export type MenuOpenAction = {
	dismissPanel: boolean,
	restoreCamera: boolean,
}

-- Opening the lobby menu or pause overlay takes the screen and input from
-- gameplay. A settings panel left open from gameplay must be dismissed and its
-- Scriptable camera handed back; otherwise it stays active under the menu and
-- blocks cursor lock after the next Deploy.
function CameraPolicy.OnMenuOpen(state: DeskSnapshot): MenuOpenAction
	return {
		dismissPanel = state.layerVisible,
		restoreCamera = state.frozenType ~= nil
			and state.frozenCamera ~= nil
			and state.camera == state.frozenCamera
			and state.cameraScriptable,
	}
end

-- Gameplay may lock or hold the desktop cursor only when the input context is
-- enabled, no settings layer is active, and the mouse is the active device.
function CameraPolicy.CanLockDesktop(inputsEnabled: boolean, deskActive: boolean, keyboardAndMouse: boolean): boolean
	return inputsEnabled and not deskActive and keyboardAndMouse
end

return CameraPolicy
