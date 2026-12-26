--!strict
-- Entries face down a clear exit, including on the north approach.
local arrivals = {}
export type Entry = { x: number, z: number, side: number, name: string }
arrivals.entries = {
	{ x = 55, z = 71, side = 1, name = "QUAY ROAD" },
	{ x = 12, z = 58, side = 1, name = "SOUTH RAMP" },
	{ x = -34, z = 70, side = 1, name = "DRY DOCK" },
	{ x = -70, z = 69, side = 1, name = "WEST CUT" },
	{ x = 81, z = 50, side = 1, name = "BREAKWATER" },
	{ x = -52, z = 35, side = 1, name = "FREIGHT" },
	{ x = 1, z = -78, side = -1, name = "NORTH SHED" },
	{ x = -23, z = -74, side = -1, name = "CUSTOMS" },
	{ x = -60, z = -72, side = -1, name = "SLIPWAY" },
	{ x = 55, z = -75, side = -1, name = "EAST RAMP" },
	{ x = 84, z = -72, side = -1, name = "SEA WALL" },
	{ x = 7, z = -32, side = -1, name = "TRANSFER" },
}
-- Threats near the entry and direct sight take precedence over variety.
function arrivals.score(nearest: number, exposed: number, previous: number, older: number): number
	return math.min(nearest, 90)
		- 320 * exposed
		- (if nearest < 28 then 1000 + (28 - nearest) * 20 else 0)
		- (if previous < 18 then 145 else 0)
		- (if older < 18 then 48 else 0)
end
return table.freeze(arrivals)
