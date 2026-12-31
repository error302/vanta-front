--!strict
-- Vanta Front: menu-only performance track. No traits or movement logic.
local Performance = {}

-- Keep small changes relative to the last submitted pose. Sampling the same
-- absolute clock prevents a missed frame from stretching the gesture.
function Performance.reusePose(age: number, breathDelta: number, glanceDelta: number, inspectDelta: number): boolean
	return age >= 0
		and age < 1 / 30 - 1e-6
		and math.abs(breathDelta) < 0.018
		and math.abs(glanceDelta) < 0.005
		and math.abs(inspectDelta) < 0.002
end

local function ease01(x: number): number
	local t = math.clamp(x, 0, 1)
	return t * t * (3 - 2 * t)
end

local function blendAt(t: number, a: number, b: number, x: number, y: number): number
	return x + (y - x) * ease01((t - a) / (b - a))
end

function Performance.sample(elapsed: number, nova: boolean, animate: boolean): (number, number, number)
	if not animate then
		return 0, 0, 0
	end
	local period = if nova then 13 else 17
	local t = elapsed % period
	local pulse = (2 * math.pi / period) * t
	-- Two gentle harmonics, locked to the performance cycle for a seamless loop.
	local breath = math.sin(pulse * 4) * 0.75 + math.sin(pulse * 7) * 0.17
	-- A brief look aside, return to rest, look the other way, then settle.
	local glance = 0
	if t >= period * 0.12 and t < period * 0.24 then
		glance = blendAt(t, period * 0.12, period * 0.24, 0, -0.78)
	elseif t >= period * 0.24 and t < period * 0.32 then
		glance = -0.78
	elseif t >= period * 0.32 and t < period * 0.43 then
		glance = blendAt(t, period * 0.32, period * 0.43, -0.78, 0)
	elseif t >= period * 0.64 and t < period * 0.77 then
		glance = blendAt(t, period * 0.64, period * 0.77, 0, 0.85)
	elseif t >= period * 0.77 and t < period * 0.82 then
		glance = 0.85
	elseif t >= period * 0.82 and t < period * 0.95 then
		glance = blendAt(t, period * 0.82, period * 0.95, 0.85, 0)
	end
	-- Existing rig's relaxed look-down cue, with a pause and eased return.
	local inspect = 0
	if t >= period * 0.44 and t < period * 0.51 then
		inspect = blendAt(t, period * 0.44, period * 0.51, 0, 0.68)
	elseif t >= period * 0.51 and t < period * 0.55 then
		inspect = 0.68
	elseif t >= period * 0.55 and t < period * 0.63 then
		inspect = blendAt(t, period * 0.55, period * 0.63, 0.68, 0)
	end
	return breath, glance, inspect
end

return Performance
