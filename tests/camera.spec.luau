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

-- Look gain ownership: only keyboard/mouse gets scripted sensitivity. Pad and
-- touch keep the native right-stick camera through ADS and firing states.
check(CameraPolicy.LookGain(true, false, 1.5, 0.7, 1) == 1.5, "desktop hip gain unchanged")
check(math.abs(CameraPolicy.LookGain(true, true, 1.5, 0.7, 1) - 1.05) < 1e-9, "desktop ADS gain unchanged")
check(math.abs(CameraPolicy.LookGain(true, true, 1.2, 0.8, 1.25) - 1.2) < 1e-9, "desktop focus multiplier unchanged")
for _, focus in { false, true } do
	for _, menu in { 0.25, 1, 2 } do
		for _, ads in { 0.25, 1, 2 } do
			check(CameraPolicy.LookGain(false, focus, menu, ads, 1.25) == 1, "pad and touch gain is native")
		end
	end
end
-- Simulate the ControlDesk gain path with a continuous right-stick turn while
-- ADS toggles and shots fire. Pad never receives extra lead or an ADS snap.
for _, hz in { 30, 60, 120 } do
	local nativeYaw, lead = 0, 0
	for frame = 1, hz * 2 do
		local focus = frame > hz * 0.5 and frame < hz * 1.5
		local rate = 2.4
		local before = nativeYaw
		nativeYaw += rate / hz
		local gain = CameraPolicy.LookGain(false, focus, 1.75, 0.6, 1.2)
		local x = gain
		if x ~= 1 then
			-- Production skips this branch for pad; keep the math guarded here.
			local delta = (nativeYaw - before + math.pi) % (math.pi * 2) - math.pi
			lead += (gain - 1) * delta
		end
		check(lead == 0 and math.abs(nativeYaw + lead - nativeYaw) < 1e-12, "pad frame stays native at " .. hz)
	end
end
-- Cursor lock eligibility.
check(CameraPolicy.CanLockDesktop(true, false, true), "desktop gameplay lock is allowed")
check(not CameraPolicy.CanLockDesktop(false, false, true), "menu/input-disabled frame cannot lock")
check(not CameraPolicy.CanLockDesktop(true, true, true), "active settings layer cannot lock")
check(not CameraPolicy.CanLockDesktop(true, false, false), "gamepad/touch cannot take desktop lock")

for _, hz in { 30, 60, 120 } do
	local prior = 0.5
	for frame = 0, math.ceil(hz * 0.18) do
		local t = frame / (hz * 0.18)
		local blend, arm = CameraPolicy.Shoulder(t, 4.65, 4.65)
		local _, blocked = CameraPolicy.Shoulder(t, 4.65, 0.35)
		check(blocked <= 0.35, "never push through native wall clearance")
		check(arm >= prior and arm - prior <= 35 / hz, "bounded shoulder travel")
		check(math.abs(arm - 0.5 - 4.15 * blend) < 1e-5, "travel stays on a single curve")
		prior = arm
	end
	check(prior == 4.65, "third person reaches full distance")
end
local travel = 0
local lastArm = 0.5
for _, closing in { false, true } do
	for _, dt in { 0.024, 0.026, 0.071, 0.09, 0.025, 0.025, 0.032, 0.026 } do
		travel = CameraPolicy.ViewStep(travel, closing, dt)
		local _, arm = CameraPolicy.Shoulder(travel, 4.65, 4.65)
		check(math.abs(lastArm - arm) < 1.15, "bound perspective jumps during hitches")
		lastArm = arm
	end
	check(travel == (if closing then 0 else 1), "finish after a dropped frame")
end
print(`camera.spec.luau: {count} checks passed`)

local wide = CameraPolicy.Lens(80, 1251, 484)
check(math.abs(CameraPolicy.Lens(80, 1920, 1080) - 80) < 0.001, "16:9 field")
check(wide < 69 and wide > 62, "ultrawide edges")
check(CameraPolicy.Lens(59, 1251, 484) < wide, "ADS magnification")
check(CameraPolicy.Lens(86, 1251, 484) > wide, "sprint expansion")
check(CameraPolicy.Lens(90, 1000, 0) < 90, "zero height")
print("Camera framing passed")
