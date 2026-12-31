--!strict
local Motion = {}
local function smooth(t: number)
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end
-- Re-time only the existing replay. Continuity at the entry to the slow tail.
function Motion.replay(t: number): number
	local x = math.clamp(t, 0, 1)
	if x <= 0.48 then
		return x * 1.25
	end
	local u = (x - 0.48) / 0.52
	return 0.6 + 0.65 * u - 0.25 * u * u
end
-- The prediction is visual only. Never translate or turn the collision root.
function Motion.travel(phase: number, speed: number, bend: number, lateral: number): (number, number)
	local contact = math.sin(4 * math.pi * phase)
	local forward = 0.033 * contact * (1 - 0.58 * bend) * math.min(1, speed / 5)
	local reach = 1 - 0.23 * math.clamp(lateral, 0, 1) - 0.12 * math.clamp(bend, 0, 1)
	return forward, reach
end
function Motion.prepare(time: number, vertical: number): number
	return smooth((time - 0.09) / 0.13) * smooth((-vertical - 1) / 25)
end
function Motion.adapt(value: number, goal: number, dt: number): number
	local rate = if value > goal then 4.4 else 2.3
	return value + (goal - value) * (1 - math.exp(-rate * math.clamp(dt, 0, 0.12)))
end
return table.freeze(Motion)
