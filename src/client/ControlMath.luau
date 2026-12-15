--!strict
local M = {}
function M.look(before: number, after: number, gain: number): number
	local delta = (after - before + math.pi) % (math.pi * 2) - math.pi
	return if math.abs(delta) > 0.6 then after else after + delta * (gain - 1)
end
function M.center(x: number, width: number, extent: number): number
	local edge = math.min(extent * 0.5, width * 0.5 + 4)
	return math.clamp(x, edge, extent - edge)
end
function M.intersects(dx: number, dy: number, w: number, h: number): boolean
	return math.abs(dx) < w * 0.5 + 2 and math.abs(dy) < h * 0.5 + 2
end
function M.impact(speed: number, elapsed: number): number
	local u = math.clamp(elapsed / 0.34, 0, 1)
	return math.clamp((speed - 10) / 44, 0, 1) * 0.34 * math.sin(math.pi * u) ^ 2 * (1 - u) * 1.65
end
return M
