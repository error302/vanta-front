--!strict
-- Local blockouts. Each footprint drives the server arena and its Play miniature.
local layouts: any = {
	DeadHarbor = {
		color = "9B5940",
		blocks = {
			{ -36, 0, 11, 32, 10 },
			{ 28, 20, 12, 32, 10 },
			{ -13, 24, 12, 26, 7 },
			{ 35, -27, 14, 30, 8 },
			{
				0,
				-23,
				16,
				12,
				6,
			},
		},
	},
	Gridshift = {
		color = "3498AC",
		roof = true,
		blocks = {
			{ 18, 24, 7, 24, 11 },
			{ 38, 5, 7, 34, 11 },
			{ 14, -6, 12, 6, 10 },
			{ 44, 40, 18, 5, 9 },
			{
				29,
				-38,
				24,
				6,
				9,
			},
			{
				4,
				32,
				8,
				6,
				5,
			},
		},
	},
	SectorZero = {
		color = "81928A",
		blocks = {
			{ 21, 23, 24, 12, 9 },
			{ 42, -9, 16, 18, 7 },
			{ 10, -15, 12, 5, 5 },
			{ 44, 39, 18, 7, 6 },
			{
				18,
				45,
				10,
				5,
				4,
			},
		},
	},
	TheGrid = {
		color = "5F81AE",
		blocks = {
			{ 31, 30, 18, 18, 14 },
			{ 42, -20, 14, 20, 15 },
			{ 17, -5, 6, 22, 5 },
			{ 0, 23, 14, 5, 4 },
			{ 18, 48, 22, 4, 4 },
		},
	},
	BlackoutPier = {
		color = "C57E37",
		compact = true,
		blocks = {
			{ 19, 15, 9, 23, 8 },
			{ 32, -9, 10, 20, 7 },
			{ 9, -18, 9, 6, 5 },
			{ 26, 30, 23, 5, 7 },
			{
				6,
				21,
				4,
				7,
				5,
			},
		},
	},
}
local layout = {}
function layout.get(id: string): any
	return layouts[id] or layouts.DeadHarbor
end
function layout.each(id: string, callback: (number, number, number, number, number) -> ())
	for _, b in layout.get(id).blocks do
		callback(b[1], b[2], b[3], b[4], b[5])
		if id ~= "DeadHarbor" then
			callback(-b[1], -b[2], b[3], b[4], b[5])
		end
	end
end
return layout
