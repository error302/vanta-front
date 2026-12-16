--!strict
-- Normalized authored channels for ZERO. Time comes from the server action clock.
local function ramp(t: number, a: number, b: number): number
	local u = math.clamp((t - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
local function dive(t: number, hold: boolean): (number, number, number)
	local stretch = ramp(t, 0.04, 0.47)
	local land = ramp(t, 0.29, 0.72)
	local lift = ramp(t, 0, 0.26) * (1 - ramp(t, 0.26, 0.62))
	local recover = if hold then 0 else ramp(t, 0.73, 1.21)
	return stretch * (1 - recover), land * (1 - recover), lift
end
local function sprint(speed: number): number
	return ramp(speed, 14, 24)
end
return table.freeze({ dive = dive, sprint = sprint })
