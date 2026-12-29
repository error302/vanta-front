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

-- Mouse menu sensitivity never modifies native gamepad or free touch look.
function CameraPolicy.LookGain(
	keyboardAndMouse: boolean,
	focus: boolean,
	menu: number,
	ads: number,
	focusMultiplier: number?
): number
	if not keyboardAndMouse then
		return 1
	end
	local focusScale = if focus then (focusMultiplier or 1) * ads else 1
	return focusScale * menu
end

-- All desk values are percentages. Pad defaults are exactly native even
-- with custom mouse settings. Change only fresh input, never accumulated yaw.
function CameraPolicy.AxisGains(
	pad: boolean,
	focus: boolean,
	horizontal: number,
	vertical: number,
	zoom: number,
	mouse: number,
	ads: number
): (number, number)
	local factor = if pad
		then (if focus then zoom / 100 else 1)
		else CameraPolicy.LookGain(true, focus, mouse / 100, ads / 100, zoom / 100)
	return horizontal * factor / 100, vertical * factor / 100
end

-- A slow frame must not consume most of the shoulder move at once.
-- Only this visual transition slows down below 30 Hz, never input or physics.
function CameraPolicy.ViewStep(t: number, closing: boolean, dt: number): number
	local step = math.clamp(dt, 0, 1 / 30) / 0.18
	return math.clamp(t + (if closing then -step else step), 0, 1)
end

-- The native camera can lag behind a requested zoom for several frames.
-- Shorten its collision-tested arm while switching, never extend it.
function CameraPolicy.Shoulder(t: number, distance: number, native: number): (number, number)
	local x = math.clamp(t, 0, 1)
	local ease = x * x * (3 - 2 * x)
	return ease, math.min(native, 0.5 + (distance - 0.5) * ease)
end

-- Preserve 16:9 framing. On ultrawide, share the extra width between a
-- modest horizontal expansion and a narrower vertical cone.
function CameraPolicy.Lens(vertical: number, width: number, height: number): number
	local ratio = math.clamp(width / math.max(1, height) / (16 / 9), 1, 1.68)
	return math.deg(2 * math.atan(math.tan(math.rad(vertical) * 0.5) / ratio ^ 0.68))
end

-- Screen travel, not elapsed time. Short-edge scaling keeps a swipe usable on
-- tablets while the narrower ADS lens reduces angular speed for fine tracking.
function CameraPolicy.DragScale(width: number, height: number, fov: number): number
	local edge = math.clamp(math.min(width, height), 320, 720)
	return math.rad(180) / edge * math.clamp(fov / 80, 0.35, 1.15)
end
-- Reserve enough height below the reticle for the standing operator.
-- Use the resting lens, so sprint FOV and ADS do not pump the camera arm.
function CameraPolicy.HipDistance(vertical: number, width: number, height: number): number
	local lens = CameraPolicy.Lens(vertical, width, height)
	return math.clamp(4.94 / math.tan(math.rad(lens) * 0.5), 5.45, 7.65)
end
return CameraPolicy
