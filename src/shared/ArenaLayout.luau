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
			{ 4, 15, 10, 5, 5 },
			{ 10, -4, 5, 8, 6 },
			{ 29, 25, 12, 5, 6 },
			{ 28, -10, 6, 7, 5 },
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
	BlackoutPier = { "233D44", "26454C", "38626B", "Metal" },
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
-- Two connected rooms per wing. Keep portal data shared with the visual kit.
function layout.dockRooms(wall: (number, number, number, number) -> (), door: (number, number, boolean, string) -> ())
	for _, s in { -1, 1 } do
		wall(s * 17, 0, 1, 24)
		for _, t in { -1, 1 } do
			local name = if s < 0
				then (if t < 0 then "COOLANT" else "MACHINE SHOP")
				else (if t < 0 then "BATTERIES" else "AUX POWER")
			wall(s * 17, t * 29, 1, 14)
			door(s * 17, t * 17, true, name)
			wall(s * 21, t * 36, 8, 1)
			wall(s * 39, t * 36, 8, 1)
			door(s * 30, t * 36, false, name)
		end
		wall(s * 23, 0, 12, 1)
		wall(s * 41, 0, 4, 1)
		door(s * 34, 0, false, if s < 0 then "WEST LINK" else "EAST LINK")
	end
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
	if id == "BlackoutPier" then
		add("Roof", 0, 40, 0, 88, 2, 102, "24323D", "Metal")
		for _, side in { -1, 1 } do
			add("Cladding", 0, 27, side * 51, 88, 24, 2, "253D48", "Metal")
			add("Cladding", side * 44, 27, 0, 2, 24, 102, "253D48", "Metal")
			add("Roof", side * 30, 14, 0, 26, 1, 73, "273A42", "Metal")
		end
		layout.dockRooms(function(x, z, width, length)
			add("Partition", x, 7, z, width, 14, length, if x < 0 then "2E5459" else "514647", "Metal")
		end, function(x, z, along)
			add("Lintel", x, 11.5, z, if along then 1 else 10, 5, if along then 10 else 1, "233741", "Metal")
		end)
	end
	layout.each(id, function(x, z, width, length, height)
		add("Cover", x, height / 2, z, width, height, length, colors[3], colors[4])
	end)
end
return layout
