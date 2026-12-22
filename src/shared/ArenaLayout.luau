--!strict
-- Collision footprints shared by the server, environment kit and Play previews.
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
local surfaces: any = {
	Gridshift = { "263846", "1A2934", "152633", "Metal" },
	SectorZero = { "465055", "636C6A", "78827C", "Concrete" },
	TheGrid = { "32373D", "414755", "405062", "Metal" },
	BlackoutPier = { "413E3D", "443B36", "854735", "Metal" },
}
function layout.dimensions(id: string): (number, number)
	if id == "DeadHarbor" then
		return 100, 85
	end
	if layout.get(id).compact then
		return 44, 51
	end
	return 65, 72
end
-- Only these pieces are authoritative for movement, radar and hit tests.
function layout.solids(id: string, add: (string, number, number, number, number, number, number, string, string) -> ())
	local w, d = layout.dimensions(id)
	local colors = assert(surfaces[id], "Unknown arena")
	add("Deck", 0, -1, 0, w * 2, 2, d * 2, colors[1], if id == "Gridshift" then "Metal" else "Asphalt")
	if layout.get(id).roof then
		add("Roof", 0, 19, 0, w * 2, 2, d * 2, "172531", "Metal")
	end
	for _, s in { -1, 1 } do
		add("Wall", 0, 7, s * d, w * 2, 16, 2, colors[2], colors[4])
		add("Wall", s * w, 7, 0, 2, 16, d * 2, colors[2], colors[4])
	end
	layout.each(id, function(x, z, width, length, height)
		add("Cover", x, height / 2, z, width, height, length, colors[3], colors[4])
	end)
end
return layout
