--!strict
-- Pure helpers for the DEV_ONLY training practice bot.
local PracticeMath = {}

function PracticeMath.laneX(elapsed: number, minX: number, maxX: number, speed: number): number
	local center = (minX + maxX) * 0.5
	local half = (maxX - minX) * 0.5
	if half <= 0 or speed <= 0 then
		return center
	end
	return center + half * math.sin(elapsed * speed / half)
end

function PracticeMath.health(current: number, damage: number): number
	return math.clamp(current - math.max(0, damage), 0, 100)
end

return PracticeMath
