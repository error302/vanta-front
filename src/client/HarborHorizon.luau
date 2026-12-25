--!strict
-- DEV_ONLY Dead Harbor landmarks. The caller offsets this static scene as a unit.
local v, rgb = Vector3.new, Color3.fromHex
local ink, iron, steel = rgb("141F29"), rgb("304352"), rgb("596A73")
local redLead, bronze, ochre = rgb("753B32"), rgb("916135"), rgb("CF8B38")
local white, warm, red, green = rgb("C7C8B7"), rgb("FFD6A0"), rgb("FF3930"), rgb("53FFAA")
local paints = { rgb("344F62"), rgb("7F4538"), rgb("365650"), rgb("9A744D"), rgb("474B53") }

return function(scene: Instance, shipOnly: boolean?)
	local scale, shift = 1.55, v(4, 0, -103 + 112 * 1.55)
	local function fit(p: BasePart, name: string, pos: Vector3, size: Vector3, color: Color3, lit: boolean?)
		p.Name = name
		p.Size = size * scale
		p.CFrame = CFrame.new(pos * scale + shift)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = if lit then Enum.Material.Neon else Enum.Material.Metal
		p.Color = color
		p.Parent = scene
		return p
	end
	local function box(name: string, pos: Vector3, size: Vector3, color: Color3, lit: boolean?)
		return fit(Instance.new("Part"), name, pos, size, color, lit)
	end
	local function beam(a: Vector3, b: Vector3, w: number, color: Color3)
		local mid = (a + b) * 0.5
		box("Girder", mid, v(w, w, (b - a).Magnitude), color).CFrame =
			CFrame.lookAt(mid * scale + shift, b * scale + shift)
	end
	local function lamp(pos: Vector3, color: Color3)
		box("Socket", pos, v(0.7, 0.4, 0.7), ink)
		box("Beacon", pos + v(0, 0.52, 0), v(0.49, 0.65, 0.49), color, true)
	end

	if shipOnly ~= true then
		-- Twin gantry planes and widely separated stays frame the main approach.
		local function crane(x: number, y: number, z: number): Vector3
			return v(x, y, z - 112)
		end
		for _, s in { -1, 1 } do
			box("Bogie", crane(17 * s, 1.3, 0), v(8, 3.5, 12), iron)
			box("Portal", crane(12 * s, 28, 0), v(4, 3, 10), bronze)
			box("Runway", crane(0, 30, 4 * s), v(104, 2.8, 1.4), iron)
			box("Flange", crane(0, 31.5, 4 * s), v(104, 0.35, 1.8), bronze)
			box("GuardRail", crane(0, 33, 4.7 * s), v(104, 0.13, 0.13), steel)
			for i = -8, 8 do
				box("Stanchion", crane(6.3 * i, 32.3, s * 4.7), v(0.11, 1.5, 0.11), steel)
			end
			for _, d in { -3.7, 3.7 } do
				beam(crane(s * 17, 2, d), crane(s * 11, 30, d), 2.4, iron)
				beam(crane(s * 13.2, 19, d), crane(s * 22.5, 30, d), 1.15, bronze)
				beam(crane(s * 11, 30, d), crane(2, 53, d), 1.38, iron)
				for i, endX in { 31, 41, 50 } do
					beam(crane(2, 54 - i * 0.46, d), crane(s * endX, 31.6, d), if i == 3 then 0.48 else 0.21, ink)
				end
			end
			box("Bumper", crane(s * 51, 31, 0), v(1.45, 4.25, 9), ink)
			lamp(crane(s * 51, 33.2, 3), red)
			for _, x in { 9, 26, 46 } do
				box("Visor", crane(x * s, 28.4, 3), v(3.6, 0.65, 3), ink)
				box("Flood", crane(x * s, 28, 3.9), v(2.8, 0.37, 1.4), warm, true)
			end
		end
		box("Track", crane(0, 30.6, 0), v(102, 0.48, 8), ink)
		for i = -6, 6 do
			box("Sleeper", crane(i * 8, 29, 0), v(0.72, 1, 8), iron)
		end
		box("Crown", crane(2, 53.4, 0), v(3, 1.8, 9), steel)
		lamp(crane(2, 54.45, 0), red)
		box("Winch", crane(-19, 34.3, 0), v(13, 5.7, 7.8), steel)
		box("Roof", crane(-19, 37.2, 0), v(13.8, 0.42, 8.6), ink)
		for i = 0, 4 do
			box("Louver", crane(-22, 33.3 + i * 0.48, 4), v(4.8, 0.25, 0.33), ink)
		end
		for _, x in { -16, -14 } do
			box("Window", crane(x, 35, 4), v(1.55, 1.7, 0.23), ink)
		end
		-- Access tower and alternating stair flights.
		for i = 0, 5 do
			local y, side = i * 4.5 + 1, if i % 2 == 0 then 1 else -1
			box("Landing", crane(-16, y, 5), v(7, 0.34, 3), steel)
			beam(crane(-16 - side * 3, y, 5.5), crane(-16 + side * 3, y + 4.5, 5.5), 0.48, ink)
			beam(crane(-16 - side * 3, y + 1, 6.4), crane(-16 + side * 3, y + 5.5, 6.4), 0.12, ochre)
		end
		for _, x in { -19, -13 } do
			box("Column", crane(x, 14, 6.4), v(0.33, 28, 0.33), steel)
		end
		box("Trolley", crane(23, 28, 0), v(9, 2, 8), bronze)
		box("Cab", crane(19, 25, 3), v(3.4, 4.5, 3.8), ochre)
		box("Windscreen", crane(19, 25.2, 3.1), v(3.54, 2.4, 3.9), ink)
		for _, s in { -1, 1 } do
			for _, d in { -2, 2 } do
				beam(crane(24 + s * 2, 27, d), crane(24 + s * 5, 15, d), 0.14, ink)
			end
		end
		box("Spreader", crane(24, 15, 0), v(13, 1.3, 5), ochre)
		for i = -3, 3 do
			box("Warning", crane(24 + i * 1.85, 15, 2.55), v(0.65, 1.41, 0.11), ink).CFrame *= CFrame.Angles(
				0,
				0,
				-0.45
			)
		end
	end
	scale, shift = 1, v(0, 0, 24)
	-- A port-side view of the feeder. Each strake narrows to a pair of horizontal wedges.
	local function strake(y: number, height: number, half: number, nose: number, color: Color3)
		box("Hull", v(67, y, -77), v(half * 2, height, 116), color)
		for _, s in { -1, 1 } do
			local p = v(67 + s * half / 2, y, (nose - 19) / 2)
			local wedge = fit(Instance.new("WedgePart"), "Bow", p, v(height, half, nose + 19), color)
			wedge.CFrame = CFrame.fromMatrix(p + shift, v(0, s, 0), v(s, 0, 0))
		end
	end
	strake(-1.5, 7, 14.5, -2, redLead)
	strake(7.75, 11.5, 15, 1, ink)
	strake(14.7, 2.4, 15.2, 2, iron)
	strake(16, 0.3, 15.45, 2.2, white)
	local function bow(t: number, y: number): Vector3
		return v(51.65 + 15.35 * t, y, -19 + 21 * t)
	end
	for _, y in { 16.9, 17.55 } do
		beam(bow(0, y), bow(1, y), 0.11, steel)
		box("Handrail", v(51.7, y, -76), v(0.12, 0.12, 114), steel)
	end
	for i = 0, 7 do
		box("BowRail", bow(i / 7, 16.82), v(0.13, 1.58, 0.13), steel)
	end
	for i = 0, 18 do
		box("Rail", v(51.7, 16.82, -19 - i * 6.25), v(0.13, 1.58, 0.13), steel)
	end
	for i = 1, 4 do
		local t = i * 0.19
		beam(bow(t - 0.033, 14.8), bow(t + 0.033, 14.8), 0.58, ink)
	end
	box("Foremast", v(66, 24, -9), v(0.47, 16, 0.47), white)
	for _, h in { 24, 28 } do
		box("Yard", v(66, h, -9), v(6.4, 0.24, 0.38), steel)
		box("Service", v(66, h, -9), v(2.2, 0.3, 2.2), white)
	end
	beam(v(66, 30, -9), v(53, 16, -22), 0.1, steel)
	beam(v(66, 30, -9), v(67, 16, 0), 0.1, steel)
	lamp(v(66, 32, -9), warm)
	lamp(v(52.2, 17.5, -20), red)
	lamp(v(65, 17.5, -1), green)
	for i = 0, 4 do
		local z = -29 - 15.5 * i
		for row = 0, if i == 0 then 0 elseif i == 2 then 2 else 1 do
			local y = 18.95 + row * 5.7
			local paint = paints[(i * 3 + row) % #paints + 1]
			box("Freight", v(67, y, z), v(25, 5.5, 15.2), paint)
			box("Seam", v(54.44, y - 2.46, z), v(0.2, 0.36, 15.2), ink)
			for j = -3, 3 do
				box("Rib", v(54.44, y, z + j * 2), v(0.24, 5.34, 0.39), paint:Lerp(ink, 0.42))
			end
		end
	end
	box("Superstructure", v(67, 26, -109), v(19, 20, 16), white)
	box("Funnel", v(67, 26, -125), v(9, 20, 8), redLead)
	box("Cap", v(67, 36, -125), v(9.4, 3, 8.4), ink)
	for i = 0, 2 do
		box("Gallery", v(67, 23 + i * 4, -109), v(21, 0.45, 18), steel)
		for j = -2, 2 do
			box("Port", v(57.4, 25 + i * 4, -109 + j * 2.6), v(0.31, 1.2, 1.44), ink)
		end
	end
	box("Bridge", v(67, 37, -109), v(28, 4, 15), white)
	box("Sunshade", v(67, 39.2, -109), v(29.6, 0.47, 16.5), steel)
	for i = -5, 5 do
		box(
			"Glass",
			v(67 + i * 2.45, 37.6, -101.36),
			v(2.15, 1.94, 0.38),
			if i == 3 or i == -4 then warm else iron,
			i == 3 or i == -4
		)
	end
	box("Aerial", v(67, 45, -109), v(0.45, 12, 0.45), steel)
	for i = 0, 2 do
		box("Radar", v(67, 42 + i * 3, -109), v(11 - i * 3, 0.24, 0.38), white)
	end
	lamp(v(67, 51, -109), red)
	for _, x in { 54, 80 } do
		lamp(v(x, 39.7, -102), warm)
	end

	if shipOnly == true then
		return
	end
	shift = v(0, 0, 0)
	-- Distant service wharf silhouettes across the channel.
	for i = 0, 6 do
		local x, h = -131 + 22 * i, 13 + (i * 17) % 15
		box("Shed", v(x, h / 2 - 3, -163), v(21.8, h, 22), iron)
		box("Clerestory", v(x, h - 6, -151.8), v(14, 0.55, 0.5), if i % 2 == 1 then warm else steel, i % 2 == 1)
		if i % 3 == 0 then
			box("Stack", v(x, h, -162), v(3, 28, 3), steel)
			lamp(v(x, h + 14, -162), red)
		end
	end
end
