--!strict
-- DEV_ONLY. Three approach lanes, two arrivals and a clear quay edge.
-- All measurements are in studs. Only the local harbor package opts in.
local map = {
	seed = 302101,
	width = 200,
	depth = 170,
	spawn = { 55, 71 },
	relays = {
		{ name = "QUAY", x = 55, z = 17 },
		{ name = "EXCHANGE", x = 0, z = 0 },
		{ name = "NORTH SHED", x = 0, z = -55 },
	},
	seconds = 90,
	hold = 2,
	linkRates = table.freeze({ EXPOSED = 0.5, CLEAR = 1, SECURED = 2 }) :: { [string]: number },
	radius = 6,
	-- Four roofed work bays: x, z, width, depth. Their corner columns are collision.
	bays = {
		{ 0, -55, 57, 26 },
		{ 0, 0, 26, 18 },
		{ -74, 0, 24, 32 },
		{ 77, 68, 20, 17 },
	},
	-- x, z, width, depth, tiers, paint index
	cargo = {
		{ 38, 39, 13, 29, 2, 1 },
		{ 38, 5, 13, 29, 1, 3 },
		{ 73, 15, 14, 29, 1, 2 },
		{ 78, -19, 12, 25, 2, 1 },
		{ 62, -42, 28, 12, 1, 3 },
		{ 42, -59, 12, 28, 2, 4 },
		{ 26, -25, 12, 26, 1, 2 },
		{ 12, 31, 25, 11, 1, 4 },
		{ -16, 63, 13, 25, 2, 3 },
		{ -22, 23, 12, 26, 1, 2 },
		{ -35, -8, 12, 27, 1, 1 },
		{ -19, -39, 12, 25, 2, 3 },
		{ -54, 52, 26, 12, 1, 4 },
		{ -79, 37, 12, 26, 2, 1 },
		{ -58, -43, 26, 12, 1, 2 },
		{ -79, -62, 12, 24, 2, 4 },
		{ 21, -70, 12, 23, 1, 1 },
		{ -39, -65, 12, 24, 1, 1 },
		{ 91, 59, 12, 26, 1, 3 },
		{ -91, 6, 10, 24, 1, 4 },
	},
	crates = {
		{ 68, 45 },
		{ 48, 31 },
		{ 60, -9 },
		{ 20, 11 },
		{ 17, -44 },
		{ 26, 63 },
		{ -6, 18 },
		{ -52, 7 },
		{ -62, -28 },
		{ -10, -70 },
		{ -37, 42 },
		{ 88, -53 },
	},
}
return map
