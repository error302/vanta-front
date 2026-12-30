--!strict
local gait = require("../src/shared/ZeroMotion")
local movement = require("../src/server/Motion")
local checks = 0
local function check(pass: boolean)
	checks += 1
	assert(pass, tostring(checks))
end

for _, fps in { 30, 60, 120 } do
	local x, v = 0, 0
	for i = 1, fps do
		x, v = gait.absorb(x, v, if i <= fps / 10 then 0.3 else 0, 1 / fps, false)
		check(x >= 0 and x <= 0.9)
		if i == fps / 10 then
			check(x > 0.74 and x < 0.79)
		end
	end
	check(x == 0 and v == 0)
end
check(gait.absorb(1, 4, 1, 1 / 60, true) == 0)
check(gait.absorb(1, 4, 1, 0.2, false) == 0)

for _, mode in { "Idle", "Walk", "Focus", "Sprint", "Tactical" } do
	check(gait.presentation(mode, false, true, true) == "Airborne")
	check(gait.presentation(mode, true, false, false) == mode)
	check(gait.presentation(mode, false, false, false) == mode)
end
for _, mode in { "Slide", "Dive", "Mantle", "Prone", "Crouch", "Roll" } do
	check(gait.presentation(mode, false, true, true) == mode)
	check(gait.presentation(mode, true, false, true) == mode)
end
check(gait.presentation("Airborne", true, false, false) == "Idle")
check(gait.presentation("Airborne", true, false, true) == "Walk")
check(gait.presentation("Airborne", false, true, true) == "Airborne")

for _, state in { "Running", "Freefall", "Landed" } do
	check(movement.canProbeProne(true, false, state, 0.25))
	check(not movement.canProbeProne(false, false, state, 0.25))
	check(not movement.canProbeProne(true, true, state, 0.25))
	check(not movement.canProbeProne(true, false, state, -0.01))
end
for _, state in { "Jumping", "Climbing", "Swimming", "Seated", "Dead" } do
	check(not movement.canProbeProne(true, false, state, 0.25))
end
check(not movement.onSameFloor(-7, 1, -0.4))
check(not movement.onSameFloor(-20, 1, 0))
check(not movement.onSameFloor(4, 1, 0))
check(movement.onSameFloor(1.61, 1, 0, true))
check(not movement.onSameFloor(1.61, 1, 0, false))
check(not movement.onSameFloor(4, 1, 0, true))
check(not movement.onSameFloor(1.61, 1, -0.4, true))
local stance = movement.new()
movement.input(stance, "Prone", true, 1, true, false)
local function anchored(now: number): boolean
	return movement.canProbeProne(true, false, "Running", 1.62 - now)
		and movement.onSameFloor(1.61, 1, 0, true)
end
check(movement.sample(stance, 1.3, anchored(1.3), false) == "Prone")
movement.input(stance, "Prone", true, 1.32, anchored(1.32), false)
check(movement.sample(stance, 1.34, anchored(1.34), false) == "Idle")
check(movement.sample(stance, 1.8, anchored(1.8), false) == "Airborne")
for _, key in { "Evade", "Roll" } do
	local buffered = movement.new()
	movement.input(buffered, key, true, 2, false, true)
	local before = buffered.dodgeEnd
	check(movement.sample(buffered, 2.04, false, true) == "Airborne" and buffered.dodgeEnd == before)
	check(movement.sample(buffered, 2.12, true, true) == (if key == "Evade" then "Dive" else "Roll"))
	local started = buffered.dodgeEnd
	check(started > before)
	movement.sample(buffered, 2.18, true, true)
	check(buffered.dodgeEnd == started)
end
check(not movement.onSameFloor(-7, 0.4, 0))

for _, fps in { 20, 30, 60, 90, 120, 144 } do
	for _, speed in { 6, 11, 13, 18, 26, 31 } do
		local pair = gait.stride(speed)
		local phase, travelled, contacts = 0, 0, 0
		for frame = 1, fps * 2 do
			-- Physics may advance more on one frame and less on another.
			local delta = speed / fps * (if frame % 2 == 1 then 1.25 else 0.75)
			travelled += delta
			local nextPhase, contact = gait.advance(phase, speed, 1 / fps, delta)
			phase = nextPhase
			if contact then
				contacts += 1
			end
			check(math.abs(phase - (travelled / pair) % 1) < 0.00001)
		end
		check(contacts == math.floor(2 * travelled / pair))
		check(gait.advance(phase, speed, 1 / fps, 0) == phase)
		check(gait.advance(phase, speed, 1 / fps, 200) == gait.advance(phase, speed, 1 / fps))
		for _, lateral in { 0, 0.25, 0.5, 0.75, 1 } do
			local support, clearance = gait.support(pair, lateral)
			check(support > 0 and support <= 0.52 and support * pair <= 2.181)
			check(clearance >= -0.181 and clearance <= 0.16)
			if lateral == 1 then
				-- Leading foot can travel the full support interval past the hip.
				check(0.6 - support * pair * 0.5 > clearance)
			end
		end
	end
end
for _, u in { 0, 0.25, 0.5, 0.75, 1 } do
	local toe, roll = gait.ankle(u, 0.45, 1, 0)
	local reverse = gait.ankle(u, 0.45, -1, 0)
	local flat, right = gait.ankle(u, 0.45, 0, 1)
	local _, left = gait.ankle(u, 0.45, 0, -1)
	check(reverse == -toe and flat == 0 and roll == 0)
	check(left == -right and math.abs(right) <= 0.12)
	check(if u == 0 or u == 1 then toe == 0 and right == 0 else toe == 0.45 and right > 0)
end
check(gait.takeoff(0) == 1 and gait.takeoff(0.49) == 1 and gait.takeoff(0.5) == -1)
check(gait.takeoff(0.99) == -1 and gait.takeoff(1) == 1)
for _, speed in { 0, 12, 24, 32 } do
	local a, b, c = gait.jumpLeg(0, true, speed)
	check(a == 0 and b == 0 and c == 0)
	local thigh, knee, ankle = gait.jumpLeg(1, true, speed)
	local trail, fold, toe = gait.jumpLeg(1, false, speed)
	check(thigh > trail and trail > 0 and ankle > toe)
	check(knee < 0 and knee > -0.8 and fold < 0 and fold > -0.8)
end
print("Stride, foot clearance and local contact checks", checks)
