--!strict
-- ARC-7 fire cadence, recoil curve, spread and bloom checks.
local roblox = require("@lune/roblox")
local feel = require("../src/shared/WeaponFeel")
local v = roblox.Vector3.new

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

check(feel.Capacity == 24 and feel.ReloadTime == 1.45, "ARC-7 virtual capacity and reload")
check(feel.FireInterval > 0.09 and feel.FireInterval < 0.13, "ARC-7 cycle in a responsive automatic range")

-- Cadence.
check(not feel.CanFire(0, 0.05), "cannot fire before cycle")
check(feel.CanFire(0, feel.FireInterval), "can fire at interval")
check(feel.CanFire(0, feel.FireInterval - feel.Tolerance), "latency tolerance accepted")
check(not feel.CanFire(0, feel.FireInterval - feel.Tolerance - 0.005), "faster than tolerance rejected")
check(feel.CanFire(-100, 0), "first shot allowed")

-- Simulate held input on discrete render frames and replay server acceptance.
for _, fps in { 30, 45, 59, 60, 90, 120, 144 } do
	for _, scale in { 1, 60 / 72, 60 / 48 } do
		local due, server, shots = -100, -100, 0
		for frame = 0, 2 * fps - 1 do
			local now = frame / fps
			if now + feel.Tolerance >= due then
				check(now + 0.012 >= server, "server accepts paced frame")
				server = feel.NextPulse(server, now, scale)
				due = feel.NextPulse(due, now, scale)
				shots += 1
			end
		end
		check(
			shots <= math.ceil(2 / (feel.FireInterval * scale))
				and shots >= math.floor(2 / (feel.FireInterval * scale)) - 1,
			"cadence " .. fps .. " scale " .. scale .. " got " .. shots
		)
		if scale == 1 then
			check(shots == 20, "20 base shots over two seconds")
		end
	end
end
check(feel.NextPulse(0.1, 2, 1) == 2.1, "long stall clears drift")
check(feel.NextPulse(0.1, 0.09, 1) == 0.2, "early arrival cannot bank tolerance")
-- Burst index resets after a pause.
check(feel.ShotIndex(5, 0.1) == 6, "burst continues")
check(feel.ShotIndex(5, feel.BurstReset + 0.01) == 1, "burst resets after pause")

-- Recoil climb is bounded and alternates laterally.
local maxPitch = 0
local minPitch = math.huge
local signSum = 0
for shot = 1, 30 do
	local pitch, yaw = feel.Kick(shot)
	maxPitch = math.max(maxPitch, pitch)
	minPitch = math.min(minPitch, pitch)
	check(pitch > 0 and pitch <= feel.Recoil.Pitch * 1.01, "pitch climbs within bounds at shot " .. shot)
	check(math.abs(yaw) <= feel.Recoil.Yaw * 1.0, "yaw stays within bounds at shot " .. shot)
	signSum += if yaw > 0 then 1 else -1
end
check(maxPitch > minPitch and math.abs(signSum) < 30, "recoil is not constant or one-sided")
local p1, y1 = feel.Kick(7)
local p2, y2 = feel.Kick(7)
check(p1 == p2 and y1 == y2, "recoil curve is deterministic")

-- Stance spread ordering.
check(feel.BaseSpread("Idle", false, false) < feel.BaseSpread("Idle", false, true), "moving spreads more than idle")
check(feel.BaseSpread("Idle", true, true) == feel.Spread.Focus, "focus tightens moving spread")
check(feel.BaseSpread("Idle", true, true) < feel.BaseSpread("Idle", false, false), "ADS is tighter than hip")
check(feel.BaseSpread("Sprint", false, true) > feel.BaseSpread("Idle", false, true), "sprint is least accurate")
check(feel.BaseSpread("Airborne", true, true) == feel.Spread.Airborne, "airborne ignores focus")
check(feel.BaseSpread("Prone", false, false) < feel.BaseSpread("Idle", false, false), "prone is stable")
check(feel.BaseSpread("Prone", true, false) == feel.Spread.Focus, "focused prone is tightest")

-- Bloom grows per shot, caps and decays without firing.
local bloom = 0
for _ = 1, 60 do
	bloom = feel.Bloom(bloom, true, 0.108)
end
check(math.abs(bloom - feel.Spread.MaxBloom) < 1e-9, "bloom caps at max")
local before = bloom
local after = feel.Bloom(bloom, false, 0.5)
check(after < before and after >= 0, "bloom decays when the trigger pauses")
check(feel.Bloom(0, false, 10) == 0, "bloom floor is zero")
local halves = feel.Bloom(1, false, 0.1)
check(halves > 0 and halves < 1, "bloom decay is frame-rate independent and bounded")

-- Deterministic scatter inside the unit disc.
local maxR = 0
for shot = 1, 500 do
	local x, y = feel.Scatter(12345, shot)
	local r = math.sqrt(x * x + y * y)
	if r > maxR then
		maxR = r
	end
	check(r <= 1.0001, "scatter inside unit disc at shot " .. shot)
end
check(maxR > 0.7, "scatter uses the full radius")
local ax, ay = feel.Scatter(999, 3)
local bx, by = feel.Scatter(999, 3)
check(ax == bx and ay == by, "scatter is deterministic")
local cx, cy = feel.Scatter(999, 4)
check(ax ~= cx or ay ~= cy, "scatter changes per shot")
local seedA = feel.Scatter(0, 1)
local seedB = feel.Scatter(0, 1)
check(seedA == seedB, "zero seed stays deterministic")

-- Viewmodel presentation state machine. Cosmetic only: these clocks never
-- touch ammo, cadence or aim validation.
local idle = {
	ready = true,
	aim = false,
	stowed = false,
	blocked = false,
	reloading = false,
	inspect = false,
	fire = false,
	reduced = false,
}
local function clone(input: any, patch: any): any
	local copy = table.clone(input)
	for key, value in patch do
		copy[key] = value
	end
	return copy
end
local function run(state: any, input: any, seconds: number, dt: number): any
	local steps = math.max(1, math.ceil(seconds / dt))
	for _ = 1, steps do
		state = feel.StepView(state, input, seconds / steps)
	end
	return state
end

-- The same elapsed time at different frame rates gives the same pose.
local aimHeld = clone(idle, { aim = true })
local coarse = run(feel.NewView(), aimHeld, 0.2, 1 / 30)
local fine = run(feel.NewView(), aimHeld, 0.2, 1 / 240)
check(math.abs(coarse.aim - fine.aim) < 1e-9, "aim is frame-rate independent")
local equipCoarse = run(feel.NewView(), idle, 0.2, 1 / 30)
local equipFine = run(feel.NewView(), idle, 0.2, 1 / 240)
check(math.abs(equipCoarse.equip - equipFine.equip) < 1e-9, "equip is frame-rate independent")

-- Reversal mid-transition lands on the same value at any subdivision.
local mixed = { 0.1, -0.05, 0.3 }
local single = feel.NewView()
for _, span in mixed do
	single = feel.StepView(single, clone(idle, { aim = span > 0 }), math.abs(span))
end
local split = feel.NewView()
for _, span in mixed do
	split = run(split, clone(idle, { aim = span > 0 }), math.abs(span), 1 / 480)
end
check(math.abs(single.aim - split.aim) < 1e-9, "reversible aim is frame-rate independent")

check(feel.NewView().aim == 0, "aim starts at hip")
local fullAim = run(feel.NewView(), aimHeld, feel.Presentation.AimInTime, 1 / 60)
check(fullAim.aim == 1, "aim reaches exactly one after the authored time")
local back = run(fullAim, idle, feel.Presentation.AimOutTime, 1 / 60)
check(back.aim == 0, "aim returns exactly to zero")
local blockedAim = run(feel.NewView(), clone(aimHeld, { blocked = true }), 1, 1 / 60)
check(blockedAim.aim == 0, "blocked states never reach the sight pose")

local equipped = run(feel.NewView(), idle, feel.Presentation.EquipTime, 1 / 60)
check(equipped.equip == 1, "equip completes")
local stowed = run(equipped, clone(idle, { stowed = true }), 1, 1 / 60)
check(stowed.equip == 0, "stow lowers the prop")

-- Inspect starts on an edge, runs a bounded sequence and cancels on the
-- actions that need the hands.
local inspectStart = feel.StepView(feel.NewView(), clone(idle, { inspect = true }), 1 / 60)
check(inspectStart.inspecting and inspectStart.inspect > 0, "inspect starts")
local inspectMid = run(inspectStart, idle, 0.6, 1 / 60)
check(inspectMid.inspecting and inspectMid.inspect > inspectStart.inspect, "inspect progresses")
local inspectDone = run(inspectMid, idle, feel.Presentation.InspectTime, 1 / 60)
check(not inspectDone.inspecting and inspectDone.inspect == 0, "inspect ends neutral")
for _, cancel in { { fire = true }, { aim = true }, { stowed = true }, { reduced = true }, { reloading = true } } do
	local cancelled = feel.StepView(inspectMid, clone(idle, cancel), 1 / 60)
	check(not cancelled.inspecting, "inspect cancels on " .. next(cancel))
end
local cancelledMid = feel.StepView(inspectMid, clone(idle, { fire = true }), 1 / 60)
local returnedMid = feel.StepView(cancelledMid, idle, 1 / 60)
check(returnedMid.inspect > 0 and returnedMid.inspect < cancelledMid.inspect, "inspect returns rather than snapping")
local blockedInspect = feel.StepView(feel.NewView(), clone(idle, { inspect = true, reloading = true }), 1 / 60)
check(not blockedInspect.inspecting, "inspect cannot start during reload")
local aimingInspect = feel.StepView(feel.NewView(), clone(idle, { inspect = true, aim = true }), 1 / 60)
check(not aimingInspect.inspecting, "inspect cannot start while aiming")

-- Sight alignment contract: at full aim the eye attachment projects to the
-- optical center (x = 0, y cancels eyeY) and the prop sits in front.
local eyeY = 0.64
local sight = feel.AimMount(1, eyeY)
check(math.abs(sight.x) < 1e-12, "full aim centers the sight horizontally")
check(math.abs(sight.y + eyeY) < 1e-12, "full aim cancels the eye height")
check(sight.z + 0.19 < -1, "sight stays in front of the camera")
check(sight.pitch == 0 and sight.yaw == 0 and sight.roll == 0, "full aim has no residual angle")
local hip = feel.AimMount(0, eyeY)
check(hip.x > 0.5 and hip.y < -0.5, "hip pose keeps the prop off center")
local half = feel.AimMount(0.5, eyeY)
check(half.x < hip.x and half.x > sight.x, "aim translation is monotonic")

for _, distance in { 0, 0.001, 0.05, 2, 239, 240, 241, 400, 2000, math.huge, 0 / 0 } do
	local length, center = feel.TraceSpan(distance)
	if distance >= 0.05 and distance < math.huge then
		check(math.abs(center * distance - length * 0.5) < 1e-6, "near face remains attached")
		check(length == math.min(distance, 240), "only the far end is clipped")
	else
		check(length == 0 and center == 0, "degenerate decorative trace omitted")
	end
end
for _, height in { 0.492, 0.64 } do
	for _, hz in { 30, 60, 120 } do
		local a = 0
		for _, held in { true, false, true, true, false, false } do
			for _ = 1, math.ceil(hz * 0.075) do
				local prev = feel.AimMount(a, height)
				a = feel.NextAim(a, held, 1 / hz)
				local nextPose = feel.AimMount(a, height)
				local sign = if held then 1 else -1
				check((prev.x - nextPose.x) * sign >= -1e-8, "no lateral reversal")
				check((prev.pitch - nextPose.pitch) * sign >= -1e-8, "no pitch overshoot")
				check((nextPose.roll - prev.roll) * sign >= -1e-8, "no roll overshoot")
				check(math.abs(nextPose.z + 1.83 + 0.23 * feel.FocusWeight(a)) < 1e-7, "shared camera clock")
			end
		end
		check(a == 0, "returns to rest after rapid focus taps")
	end
end

-- Equip and inspect poses are neutral at their endpoints.
local up = feel.EquipPose(1)
check(
	up.x == 0 and up.y == 0 and up.z == 0 and up.pitch == 0 and up.yaw == 0 and up.roll == 0,
	"equipped pose is neutral"
)
local down = feel.EquipPose(0)
check(down.y < -0.3 and down.pitch < -0.3, "unequipped pose is lowered")
check(feel.InspectPose(0, false).yaw == 0 and feel.InspectPose(1, false).yaw == 0, "inspect endpoints are neutral")
local twist = feel.InspectPose(0.35, false)
local quiet = feel.InspectPose(0.35, true)
check(twist.yaw > 0.2, "inspect turns the prop")
check(quiet.yaw > 0 and quiet.yaw < twist.yaw, "reduced motion shrinks the inspect turn")

-- Reload clock and beats read from the server timestamp.
check(feel.ReloadPhase(10, 10) == 0, "reload starts at zero")
check(math.abs(feel.ReloadPhase(10, 10 + feel.ReloadTime / 2) - 0.5) < 1e-9, "reload midpoint")
check(feel.ReloadPhase(10, 999) == 1, "reload clamps at one")
check(feel.ReloadPhase(10, 9) == 0, "reload clamps below zero")
check(feel.ReloadPhase(0 / 0, 1) == 0, "reload rejects NaN start")
local start = feel.ReloadPose(0)
for _, duration in { 1, 1.45, 1.86, 2.75 } do
	for _, fps in { 30, 60, 120 } do
		local prev = 0
		for i = 0, math.ceil(duration * fps) do
			local phase = feel.ReloadPhase(0, i / fps, duration)
			local pose = feel.ReloadPose(phase)
			assert(pose.travel >= 0 and pose.travel <= 1, "magazine travel bounds")
			assert(pose.travel == 0 or pose.grasp == 1, "hand must stay on the moving magazine")
			assert(phase < 0.41 or pose.travel <= prev + 1e-6 or prev > 0.93, "single insertion")
			prev = pose.travel
		end
		assert(prev == 0 and feel.ReloadPose(1).grasp == 0, "reload returns to grip")
	end
end
check(
	start.roll == 0 and start.lift == 0 and start.magOut == 0 and start.magIn == 0 and start.seat == 0,
	"reload starts neutral"
)
local finish = feel.ReloadPose(1)
check(
	finish.roll == 0 and finish.lift == 0 and finish.magOut == 0 and finish.magIn == 0 and finish.seat == 0,
	"reload ends neutral"
)
local mid = feel.ReloadPose(0.5)
check(mid.roll > 0.99 and mid.lift > 0.99, "reload tilt peaks mid sequence")
check(feel.ReloadPose(0.28).magOut > 0.9, "magazine-out beat")
check(feel.ReloadPose(0.55).magIn > 0.9, "magazine-in beat")
check(feel.ReloadPose(0.69).seat > 0.9, "seat beat")
for phase = 0, 1, 0.02 do
	local pose = feel.ReloadPose(phase)
	check(
		pose.roll >= 0 and pose.lift >= 0 and pose.magOut >= 0 and pose.magIn >= 0 and pose.seat >= 0,
		"reload components stay non-negative"
	)
end

-- MoveToward is exact under subdivision and never overshoots.
check(feel.MoveToward(0.2, 1, 0.3) == 0.5, "move toward adds distance")
check(math.abs(feel.MoveToward(0.9, 0, 0.3) - 0.6) < 1e-12, "move toward subtracts distance")
check(feel.MoveToward(0.95, 1, 0.3) == 1, "move toward clamps to target")

-- Aim cone: inside, outside, boundary and degenerate inputs.
local forward = v(0, 0, -1)
local function tilt(degrees: number): any
	local r = math.rad(degrees)
	return v(0, math.sin(r), -math.cos(r))
end
check(feel.AimWithinCone(forward, forward, math.rad(10)), "cone accepts identical aim")
check(feel.AimWithinCone(forward, tilt(9.9), math.rad(10)), "cone accepts inside the limit")
check(not feel.AimWithinCone(forward, tilt(10.1), math.rad(10)), "cone rejects outside the limit")
check(feel.AimWithinCone(forward, tilt(10), math.rad(10)), "cone accepts the boundary")
check(not feel.AimWithinCone(forward, -forward, math.rad(179)), "cone rejects the opposite direction")
check(feel.AimWithinCone(v(0, 0, -5), v(0, 0, -0.25), math.rad(1)), "cone normalizes non-unit inputs")
check(feel.AimWithinCone(v(3, 0, 0), v(0, 9, 0), math.rad(90)), "cone normalizes both axes")
check(not feel.AimWithinCone(v(0, 0, 0), forward, math.rad(10)), "cone rejects zero-length look")
check(not feel.AimWithinCone(forward, v(0, 0, 0), math.rad(10)), "cone rejects zero-length target")
check(not feel.AimWithinCone(forward, forward, -0.1), "cone rejects a negative angle")
check(not feel.AimWithinCone(v(0 / 0, 0, 0), forward, math.rad(10)), "cone rejects NaN aim")

check(not feel.Elimination(true, 1, 0, 4, 4), "practice counter precedes PvP credit")
check(feel.Elimination(true, 1, 1, 5, 4), "PvP credit")
check(not feel.Elimination(true, 2, 1, 5, 5), "practice counter follows PvP credit")
check(not feel.Elimination(true, 0, 2, 5, 5), "respawn")
check(feel.Elimination(false, 1, 0, 0, 0), "solo down")
check(not feel.Elimination(false, 0, 0, 5, 4), "ignore stale PvP credit")
for i = 1, 6 do
	local r0, z0, a0 = feel.Spark(0, i)
	local r1, z1, a1 = feel.Spark(0.5, i)
	local r2, z2, a2 = feel.Spark(1.1, i)
	check(r2 > r1 and r2 - r1 < r1 - r0, "sparks coast to a stop")
	check(z0 > 0 and z2 > z1 and z1 > z0, "sparks travel out of the surface")
	check(a0 == 1 and a1 < 1 and a1 > 0 and a2 == 0, "sparks expire")
end
local normal, alpha_start = feel.Marker(0, false, false, 1)
local big = feel.Marker(0, true, false, 1)
local calm, alpha_mid = feel.Marker(0.5, true, true, 1)
local rest, fade = feel.Marker(1.2, false, false, 1)
check(big > normal and normal > 1 and alpha_start == 0, "stronger elimination")
check(calm == 1 and alpha_mid == 0, "no motion retains contrast")
check(rest == 1 and fade > 0.999, "fully settled")
print(`weapon.spec.luau: {count} checks passed`)
