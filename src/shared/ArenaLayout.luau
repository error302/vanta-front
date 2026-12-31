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
	-- Pairs rotate 180 degrees around the middle objective.
	Gridshift = {
		color = "3498AC",
		roof = true,
		halfWidth = 85, halfDepth = 89,
		-- Staggered rack ends let players cut across the aisles.
		blocks = {
			{ 14, 21, 5, 24, 12 },
			{ 14, -16, 5, 16, 12 },
			{ 31, 0, 6, 31, 12 },
			{ 43, 29, 24, 5, 11 },
			{ 48, -7, 5, 20, 12 },
			{ 24, -43, 28, 5, 10 },
			{ 4, 33, 10, 5, 6 },
			-- Outer service aisles, cable steps and staggered backup banks.
			{ 66, 17, 6, 36, 12 },
			{ 70, -32, 12, 8, 4 },
			{ 47, -61, 29, 6, 9 },
			{ 17, 56, 14, 6, 4 },
			{ 65, 67, 8, 18, 6 },
		},
	},
	SectorZero = {
		color = "81928A",
		halfWidth = 98, halfDepth = 96,
		-- A long diagonal sightline between two protected signal stations.
		blocks = {
			{ 22, 22, 23, 6, 6 },
			{ 10, -13, 11, 6, 4 },
			{ 36, 43, 21, 6, 5 },
			{ 49, -38, 12, 12, 8 },
			{ 10, 40, 8, 5, 4 },
			-- Parallel spillways outside the plant. Step up over the weirs
			-- or pass behind the tall turbine bays.
			{ 72, 0, 10, 33, 11 },
			{ 81, 30, 18, 8, 4 },
			{ 54, 63, 36, 8, 8 },
			{ 19, 69, 10, 14, 5 },
			{ 74, -56, 8, 27, 6 },
			{ 27, -52, 14, 6, 4 },
		},
	},
	TheGrid = {
		color = "5F81AE",
		halfWidth = 92, halfDepth = 104,
		-- Tall station piers break the boulevard. The center is an open crossing.
		blocks = {
			{ 19, 0, 8, 10, 17 },
			{ 36, 26, 16, 15, 11 },
			{ 48, -10, 9, 20, 10 },
			{ 4, 26, 17, 4, 5 },
			{ 21, 46, 26, 5, 4 },
			-- Broken platform edges flank a recessed transfer concourse.
			{ 68, 29, 8, 42, 5 },
			{ 63, -31, 10, 36, 12 },
			{ 41, 73, 28, 8, 7 },
			{ 10, -66, 16, 9, 4 },
			{ 75, -71, 12, 14, 6 },
			{ 38, -51, 12, 8, 4 },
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
	local data = layout.get(id)
	return data.halfWidth or 65, data.halfDepth or 72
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
	if id == "SectorZero" then
		-- Walk-in doglegs. West and east doors face opposite approaches.
		for _, s in { -1, 1 } do
			add("Roof", 40 * s, 12, 0, 30, 2, 32, "76796C", "Concrete")
			add("Partition", 26 * s, 5.5, -6 * s, 2, 11, 20, "696E62", "Concrete")
			add("Partition", 54 * s, 5.5, 6 * s, 2, 11, 20, "696E62", "Concrete")
			add("Partition", 45 * s, 5.5, 15 * s, 16, 11, 2, "696E62", "Concrete")
			add("Partition", 35 * s, 5.5, -15 * s, 16, 11, 2, "696E62", "Concrete")
		end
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
