--!strict
-- DEV_ONLY. Local visual shell only. Tier 0 is the isolated lobby diorama.
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local dark, steel, silver, amber, ice, white = "14202A", "344651", "899AA1", "FFB457", "90E5FF", "E1E8E5"
local sides = { -1, 1 }
local function build(
	id: string,
	layout: any,
	harbor: any,
	level: number,
	parent: Instance,
	origin: Vector3,
	landmarks: any?
)
	local thumb, detail, fine = level == 0, level >= 2, level >= 3
	local half, depth = layout.dimensions(id)
	local data = id == "Gridshift"
	local pier = id == "BlackoutPier"
	local plaza = id == "TheGrid"
	local port = id == "DeadHarbor"
	local accent = if data
		then "57DEF8"
		elseif plaza then "F5CD86"
		elseif pier then "69E3DB"
		elseif port then "EFA237"
		else "E66B34"
	local proto = Instance.new("Part")
	proto.Anchored = true
	proto.CanCollide = false
	proto.CanTouch = false
	proto.CanQuery = false
	proto.CastShadow = false
	local function box(name: string, frame: CFrame, w: number, h: number, d: number, color: string, mat: string?): Part
		local p = proto:Clone()
		p.Name = name
		p.Size = v(w, h, d)
		p.CFrame = frame + origin
		p.Material = (Enum.Material :: any)[mat or "Metal"]
		p.Color = Color3.fromHex(color)
		if pier and level == 1 and p.Material == Enum.Material.Metal then
			p.Material = Enum.Material.SmoothPlastic
			p.Color = p.Color:Lerp(Color3.fromHex("83A7AE"), 0.16)
		end
		p.CastShadow = not thumb and w * h * d > 60 and level > 1
		p.Parent = parent
		return p
	end
	local function beam(a: Vector3, b: Vector3, size: number, tint: string)
		local delta = b - a
		box(
			"Truss",
			CFrame.lookAt((a + b) * 0.5, b, if math.abs(delta.Unit.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis),
			size,
			size,
			delta.Magnitude,
			tint
		)
	end
	local function drum(frame: CFrame, dia: number, h: number, color: string)
		local p = box("Drum", frame * rot(0, 0, math.pi / 2), h, dia, dia, color)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function lamp(frame: CFrame, w: number, color: string, reach: number?)
		local p = box("Luminaire", frame, w, 0.22, 0.46, color, "Neon")
		if reach and detail then
			local light = Instance.new("PointLight")
			light.Color = p.Color
			light.Range = reach
			light.Brightness = if pier then 1.2 else 1.65
			light.Shadows = false
			light.Parent = p
		end
	end
	-- Frames face local +Z. Surface lettering is on the outward (Back) face.
	local function sign(frame: CFrame, w: number, h: number, text: string, color: string)
		local p = box("Wayfinding", frame, w, h, 0.09, dark)
		if thumb then
			return
		end
		p:SetAttribute("Inscription", text)
		p:SetAttribute("Ink", color)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.CanvasSize = Vector2.new(math.floor(64 * w), math.floor(64 * h))
		gui.LightInfluence = 0.2
		gui.MaxDistance = 115
		gui.Parent = p
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(0.96, 0.9)
		label.Position = UDim2.fromScale(0.02, 0.05)
		label.Font = Enum.Font.GothamBold
		label.TextScaled = true
		label.TextColor3 = Color3.fromHex(color)
		label.Text = text
		label.BackgroundTransparency = 1
		label.Parent = gui
	end
	local dress = landmarks or require(script.Parent.ArenaLandmarks)
	dress(id, level, box, beam, drum, lamp, sign, half, depth)
	if thumb then
		if port then
			box("Quay", cf(0, -1, 0), 200, 2, 170, "384854")
			for _, c in harbor.cargo do
				box(
					"Cargo",
					cf(c[1], c[5] * 5.5, c[2]),
					c[3],
					c[5] * 11,
					c[4],
					({ "315677", "984A35", "447367", "A88B58" })[c[6]]
				)
			end
		else
			layout.solids(id, function(name, x, y, z, w, h, d, c, m)
				if name ~= "Roof" and name ~= "Cladding" and not (name == "Wall" and (z > 0 or x > 0)) then
					box(name, cf(x, y, z), w, h, d, c, m)
				end
			end)
		end
	end
	-- Cable stayed loading bridges. The legs and hook sit outside the playable volume.
	local function gantry(x: number, z: number, k: number)
		local function at(a: number, b: number, c: number): Vector3
			return v(x + a * k, b * k, z + c * k)
		end
		for _, s in sides do
			local px = 13 * s
			beam(at(px, 0, 0), at(px * 0.7, 34, 0), 2.3 * k, "A04B2E")
			beam(at(px, 0, -10), at(px * 0.7, 34, -10), 2.3 * k, "A04B2E")
			if not thumb then
				beam(at(px, 2, -10), at(px * 0.72, 29, 0), 0.8 * k, steel)
				beam(at(px, 2, 0), at(px * 0.72, 29, -10), 0.8 * k, steel)
			end
		end
		box("Boom", cf(at(10, 34, -5)), 77 * k, 3 * k, 11 * k, "D57831")
		box("Headstock", cf(at(-7, 44, -5)), 2 * k, 22 * k, 6 * k, "AB502C")
		for _, a in { -27, 24, 48 } do
			beam(at(-7, 55, -4), at(a, 35, -4), 0.38 * k, dark)
		end
		lamp(cf(at(-7, 55, -5)), 1.4 * k, "FF482E")
		box("Cab", cf(at(6, 30, -1)), 7 * k, 5 * k, 5 * k, steel)
		lamp(cf(at(6, 31, 1.6)), 5 * k, amber)
		for _, a in { 28, 34 } do
			beam(at(a, 33, 0), at(a, 21, 0), 0.25 * k, dark)
		end
		box("Spreader", cf(at(31, 21, 0)), 10 * k, 1.7 * k, 3 * k, amber)
		if detail then
			for j = -4, 7 do
				beam(at(j * 6, 32.6, 1), at(j * 6 + 3, 35.4, 1), 0.35 * k, "593934")
				beam(at(j * 6 + 3, 35.4, 1), at(j * 6 + 6, 32.6, 1), 0.35 * k, "593934")
			end
			for _, a in { -21, -6, 9, 24, 39 } do
				lamp(cf(at(a, 32.3, 0.8)), 2.3 * k, white)
			end
		end
	end
	local function radar(x: number, z: number)
		local hub = cf(x, 39, z) * rot(-0.72, -0.38, 0)
		drum(cf(x, 9, z), 23, 24, "56646A")
		drum(cf(x, 21, z), 26, 2, "A55132")
		drum(cf(x, 29, z), 7, 16, steel)
		local count = if thumb then 10 else 22
		local function rim(i: number): Vector3
			local a = 2 * math.pi * i / count
			return hub:PointToWorldSpace(v(19 * math.cos(a), 19 * math.sin(a), 6))
		end
		for i = 1, count do
			local pt = rim(i)
			beam(rim(i - 1), pt, 0.85, white)
			beam(hub.Position, pt, 1.1, "B3BFC1")
			if not thumb then
				local a = math.pi * 2 * i / count
				for j = 1, 3 do
					local r = (j - 0.5) * 6.2
					box(
						"Reflector",
						hub * rot(0, 0, a) * cf(r, 0, r * r / 60) * rot(0, -math.atan(r / 30), 0),
						6.65,
						r * 0.31,
						0.44,
						if i % 3 == 0 then "8499A4" else "C0CDD1"
					)
				end
				if i % 5 == 0 then
					beam(pt, hub:PointToWorldSpace(v(0, 0, 15)), 0.34, dark)
				end
			end
		end
		box("Receiver", hub * cf(0, 0, 15), 3, 3, 4, accent)
		lamp(hub * cf(0, 0, 17), 2, "FF6340")
	end
	local function tower(x: number, z: number, w: number, h: number, index: number)
		local glass = ({ "22394A", "344654", "28394A", "324F61" })[index % 4 + 1]
		box("Tower", cf(x, h / 2, z), w, h, w, glass, "SmoothPlastic")
		box("Crown", cf(x, h + 2, z), w * 0.72, 4, w * 0.76, steel)
		lamp(cf(x, h, z), w, if index % 3 == 0 then amber else ice)
		local stride = if detail then 8 elseif thumb then 28 else 30
		for y = 18, h - 2, stride do
			local lit = (y + index * 13) % 7
			box(
				"Spandrel",
				cf(x, y, z),
				w + 0.22,
				1.15,
				w + 0.22,
				if lit == 0 then "947553" else "627987",
				if lit == 0 then "Neon" else "Metal"
			)
			if detail then
				local side = if math.abs(x) > math.abs(z)
					then (if x > 0 then -math.pi / 2 else math.pi / 2)
					else (if z > 0 then math.pi else 0)
				local frame = cf(x, y, z) * rot(0, side, 0)
				box(
					"Office",
					frame * cf((lit - 3) * w * 0.086, 1.4, w * 0.5 + 0.04),
					w * 0.25,
					1.68,
					0.15,
					if lit % 2 == 0 then "967954" else "506A78",
					"Neon"
				)
			end
		end
		if not thumb then
			for _, a in if detail then { -0.41, 0, 0.41 } else { 0 } do
				box("Fin", cf(x + w * a, h * 0.5, z), 0.6, h, w + 0.48, dark)
				box("Fin", cf(x, h * 0.5, z + w * a), w + 0.48, h, 0.6, dark)
			end
		end
	end

	-- Skyline and a unique navigation landmark beyond each boundary.
	if port then
		gantry(-54, -102, 1.35)
		if not thumb then
			gantry(56, 111, 1.08)
			for i, bay in harbor.bays do
				local x, z, w, d = bay[1], bay[2], bay[3], bay[4]
				for _, s in sides do
					local side = cf(x, 0, z + s * d * 0.5) * rot(0, if s == 1 then 0 else math.pi, 0)
					local zone = ({ "D9563D", "139E9F", "416490", "EDA62D" })[i]
					box("Fascia", side * cf(0, 13.2, 0), w, 1.55, 0.38, zone)
					if i <= 2 then
						-- Twin tide gauges over North Shed and a signal crown on Exchange.
						local xEdge = w * 0.37
						for _, e in sides do
							box("TideGauge", side * cf(e * xEdge, 16, -1.5), 2.7, 5.2, 2.7, zone)
							lamp(side * cf(e * xEdge, 18.7, -1.5), 2.7, if i == 1 then amber else ice)
						end
						if i == 2 then
							box("ExchangeRoof", side * cf(0, 16, -1.5), 17, 3, 1.8, zone)
							sign(side * cf(0, 16, -0.54), 14, 2.5, "02    EXCHANGE", white)
						else
							sign(side * cf(0, 15.6, -1.5), 23, 3.25, "03    NORTH SHED", white)
							box("Header", side * cf(0, 15.55, -1.8), w * 0.75, 3.4, 0.38, zone)
						end
					end
					sign(
						side * cf(0, 13.2, 0.27),
						math.min(15, w * 0.8),
						1.55,
						({ "TIDE STATION", "SWITCHING HALL", "WEST BAY", "QUAY 07" })[i],
						amber
					)
					lamp(side * cf(0, 12.3, -1), w * 0.42, white, if s == 1 then 27 else nil)
					for _, e in sides do
						local column = side * cf((w * 0.5 - 1) * e, 0, -1)
						box("KickPlate", column * cf(0, 1.7, 0), 1.1, 3.4, 1.1, dark)
						for j = 1, 2 do
							box("SafetyBand", column * cf(0, 1.16 + j * 0.71, 0), 1.12, 0.38, 1.12, "DC902F")
						end
						if detail then
							box("Plinth", column * cf(0, 0.42, 0), 1.4, 0.84, 1.4, "424954", "Concrete")
							box("Channel", column * cf(0, 8.54, 0), 0.54, 10.2, 1.025, steel)
							box("RivetPlate", column * cf(0, 10, 0), 1.15, 1.24, 1.15, dark)
							box("Strip", column * cf(0, 9.94, 0), 1.16, 0.18, 1.16, amber, "Neon")
						end
					end
					if detail then
						for j = -2, 2 do
							box("Purlin", side * cf(j * w * 0.19, 13.45, -d * 0.25), 0.28, 0.5, d * 0.5, steel)
						end
					end
				end
			end
			-- Manifest plates face across the lanes. Use actual container widths and stack heights.
			for _, c in harbor.cargo do
				local w, d = c[3], c[4]
				local base = cf(c[1], 0, c[2]) * rot(0, if d > w then math.pi / 2 else 0, 0)
				for _, s in sides do
					local f = base * rot(0, if s == 1 then 0 else math.pi, 0) * cf(0, 0, math.min(w, d) * 0.5 + 0.28)
					-- One painted lane identifier per approach, not a wall of repeated plates.
					if math.max(w, d) > 20 and (c[5] == 1 or s == 1) then
						sign(
							f * cf(-math.max(w, d) * 0.19, 7.7, 0),
							8.5,
							1.45,
							if c[2] < -30
								then "NORTH    /    03"
								elseif c[1] > 30 then "QUAY    /    01"
								elseif c[1] < -40 then "WEST    /    CUT"
								else "EXCHANGE    /    02",
							white
						)
					end
					if detail and math.max(w, d) > 20 then
						for j = 1, 3 do
							box("Seal", f * cf(7 + j * 0.78, 1.65, 0) * rot(0, 0, -0.42), 0.38, 1.05, 0.08, "ECB352")
						end
						local length = math.max(w, d)
						box("ScuffRail", f * cf(0, 0.46, -0.18), length - 0.35, 0.42, 0.18, "44362D", "CorrodedMetal")
						if c[5] == 2 then
							box(
								"ScuffRail",
								f * cf(0, 11.23, -0.18),
								length - 0.35,
								0.25,
								0.18,
								"503D36",
								"CorrodedMetal"
							)
						end
					end
				end
			end
			if detail then
				for _, p in harbor.crates do
					for _, t in sides do
						box("Band", cf(p[1] + t * 1.6, 1.77, p[2]), 0.22, 3.57, 4.57, "222C33")
					end
					box("CrateLid", cf(p[1], 3.39, p[2]), 5.14, 0.24, 4.68, "655540", "WoodPlanks")
					box("CrateFoot", cf(p[1], 0.15, p[2]), 5.1, 0.3, 4.63, dark)
				end
			end
			-- Lighthouse across the channel and a breakwater.
			drum(cf(-127, 14, 24), 13, 32, "C3BBA3")
			for y = 10, 28, 9 do
				drum(cf(-127, y, 24), 13.2, 4, "95362C")
			end
			drum(cf(-127, 31, 24), 17, 2, dark)
			drum(cf(-127, 35, 24), 9, 6, amber).Material = Enum.Material.Neon
			drum(cf(-127, 39, 24), 13, 2, steel)
			box("Jetty", cf(-127, -1, 24), 20, 5, 74, "37434C", "Rock")
		end
	elseif plaza then
		for i = -2, 2 do
			for _, s in sides do
				if thumb and s == 1 then
					continue
				end
				tower(i * 39, s * (depth + 25 + 8 * (i % 2)), 34, 49 + (i * 59 + s * 21) % 83, i + s)
				if not thumb then
					tower(s * (half + 26 + i % 2 * 9), i * 41, 32, 41 + (i * 37 + s * 28) % 82, i - s)
				end
			end
		end
	elseif pier then
		-- Repair dock 09. The stern faces the southern approach. Keep the
		-- entire cradle above the navigation volume, including on Low.
		local rescue, signal, ceramic = "FF4833", "72F5E5", "B8CECA"
		local function shaft(z: number, r: number, length: number, tint: string)
			return drum(cf(0, 21, z) * rot(math.pi / 2, 0, 0), r * 2, length, tint)
		end
		shaft(-19, 7.6, 30, "254A50").Name = "Bathyscaphe"
		for i = 1, 6 do
			shaft(-33 - i * 1.65, 7.65 * (1 - (i / 6.3) ^ 2) ^ 0.5, 1.72, "385C63")
			shaft(-5 + i * 2, 7.6 - i * 0.84, 2.1, if i == 2 then ceramic else "1B343E")
		end
		box("Sail", cf(0, 30, -27), 3.9, 8, 10, "22444B")
		box("SailCap", cf(0, 34, -27), 4, 0.65, 10.2, rescue)
		box("DivePlanes", cf(0, 21, -1), 24, 0.72, 5, ceramic)
		box("Rudder", cf(0, 26, 1), 1, 10, 5, "365063")
		shaft(8, 1.45, 3.6, "C88A41")
		shaft(9.9, 0.8, 0.6, silver)
		for i = 0, 6 do
			local pivot = cf(0, 21, 8.9) * rot(0, 0, i * math.pi * 2 / 7)
			box("Impeller", pivot * cf(0.25, 3.3, 0) * rot(0.24, 0.18, -0.2), 1.45, 4.6, 0.45, "CB8C44")
			if detail then
				box("BladeTip", pivot * cf(1.21, 5.28, 0.42) * rot(0.09, 0.26, -0.81), 1.45, 2.32, 0.35, "DCAC62")
				drum(pivot * cf(0, 1, 0.97) * rot(math.pi / 2, 0, 0), 0.27, 0.2, dark)
			end
		end
		for _, z in { -31, -10 } do
			box("TravelLift", cf(0, 36, z), 51, 2.6, 3.4, "B44832")
			shaft(z, 7.84, 1.3, "CD542E")
			for _, side in sides do
				box("LiftLine", cf(side * 7.55, 28, z), 0.64, 14, 1.2, "E48B42")
				box("LiftTower", cf(side * 19, 29, z), 2, 13, 3, "853732")
				if not thumb then
					beam(v(side * 19, 23, z), v(side * 10, 35, z), 0.7, steel)
					box("Trolley", cf(side * 7.55, 35, z), 4, 3, 4, dark)
					lamp(cf(side * 7.55, 33.3, z), 2.8, rescue)
				end
			end
		end
		if not thumb then
			for _, side in sides do
				box("OverheadRail", cf(side * 19, 23, 0), 2, 1.6, 101, "506974")
				for _, z in { -37, -24, -16, -6 } do
					lamp(cf(side * 6.64, 17.25, z) * rot(0, math.pi / 2, 0), 3.8, signal)
				end
				-- Pipe racks wind down the open end of the shed.
				for k = 1, 3 do
					drum(
						cf(side * (18 + k * 1.2), 19, 27) * rot(math.pi / 2, 0, 0),
						0.85,
						45,
						if k == 1 then rescue else silver
					)
				end
				for i = 0, 3 do
					local z = 6 + i * 13
					beam(v(side * 19, 23, z), v(side * 4, 31, z), 1.1, steel)
					box("RoofTie", cf(0, 31, z), 8.5, 1.1, 1.1, steel)
					lamp(cf(side * 7.6, 28.35, z) * rot(0, 0, side * -0.49), 6, signal)
				end
			end
			for _, z in { -15, -2, 15, 35 } do
				lamp(cf(0, if z < 0 then 13.25 else 30.32, z), 4, signal, if z < 0 then 24 else 37)
			end
			for _, side in sides do
				local gate = cf(0, 0, side * 51) * rot(0, if side < 0 then 0 else math.pi, 0)
				box("LockGate", gate * cf(0, 21.4, -0.55), 38, 13, 1.2, "215059")
				sign(
					gate * cf(0, 19, 0.25),
					26,
					4.2,
					if side < 0 then "09    /    BOW" else "09    /    STERN",
					ceramic
				)
				lamp(gate * cf(0, 22, 0.4), 25, rescue)
				for i = -3, 3 do
					box("Vent", gate * cf(i * 5, 25, 0.2), 4.3, 3, 0.6, dark)
					lamp(gate * cf(i * 5, 25, 0.57), 3, signal)
				end
			end
			do
				for i = 0, 23 do
					local angle = i * math.pi / 12
					local pivot = cf(0, 21, 8.8) * rot(0, 0, angle)
					box("Shroud", pivot * cf(0, 6.74, 0), 1.85, 0.38, 2.9, "5A7073")
					if i % 3 == 0 then
						lamp(pivot * cf(0, 6.74, 1.5), 1.3, rescue)
					end
				end
				for _, z in { -28, -23, -19, -15 } do
					shaft(z, 7.65, 0.22, "728F94")
				end
			end
		end
	elseif not data then
		radar(-12, -depth - 27)
		if not thumb then
			for _, s in sides do
				for i = -4, 4 do
					local height = 16 + (i * 7 + s * 12) % 24
					box(
						"Cape",
						cf(s * (half + 44), height * 0.3, i * 27) * rot(0.28, i * 0.31, s * 0.34),
						37,
						height,
						36,
						"485862",
						"Rock"
					)
				end
				for j = 1, 3 do
					local x, z = s * (13 + 19 * j), s * (depth + 21)
					local h = 36 + 7 * j
					for _, k in sides do
						beam(v(x + 3 * k, 0, z), v(x, h, z), 0.75, silver)
					end
					for y = 15, h - 3, 7 do
						box("Antenna", cf(x, y, z), 6, 0.38, 0.6, steel)
					end
					lamp(cf(x, h, z), 1, "FF4C33")
				end
			end
		end
	end
	if thumb and not data then
		proto:Destroy()
		return
	end

	-- Frame convention for walls and longitudinal cover panels.
	local function facade(frame: CFrame, span: number, sector: number)
		local bays = math.floor(span / 18)
		local width = span / bays
		local trim = if pier then "306169" elseif plaza then "908878" elseif data then "254560" else "A5997B"
		for i = 1, bays do
			local base = frame * cf((i - 0.5) * width - span / 2, 0, 0)
			local mid = i == math.ceil(bays / 2)
			box("Pilaster", base * cf(-width / 2 + 0.65, 7.5, 0.1), 1.18, 15, 0.32, trim)
			box("Plinth", base * cf(0, 0.8, 0.08), width, 1.5, 0.23, steel)
			if mid or (pier and i % 2 == 0) then
				box("Bulkhead", base * cf(0, 5.2, 0.1), width * 0.78, 10.4, 0.28, dark)
				box("Shutter", base * cf(0, 4.9, 0.25), width * 0.69, 9.8, 0.14, steel)
				sign(
					base * cf(0, 11.9, 0.25),
					width * 0.78,
					2.1,
					if pier and not mid
						then string.format("BAY   %02d", (sector - 1) * 5 + i)
						elseif data then "NEXUS  //  0" .. sector
						elseif pier then ({ "DRY DOCK", "LOCK   02", "BALLAST", "TURBINE" })[sector]
						elseif plaza then "MERIDIAN"
						else ({ "STATION   00", "UPLINK", "SOUTH   02", "COAST" })[sector],
					accent
				)
				if detail then
					for j = 1, 9 do
						box("Slat", base * cf(0, j, 0.34), width * 0.69, 0.095, 0.09, dark)
					end
					for _, s in sides do
						lamp(base * cf(s * width * 0.36, 9.8, 0.31), 0.47, accent)
					end
				end
			elseif plaza then
				box("CurtainWall", base * cf(0, 8, 0.14), width - 1, 12, 0.14, "203448", "SmoothPlastic")
				box(
					"Lobby",
					base * cf(0, 7, 0.25),
					width - 2,
					4,
					0.04,
					if i % 3 == 0 then "9E8063" else "547686",
					"Neon"
				)
				for j = -1, 1 do
					box("Mullion", base * cf(j * width * 0.24, 8, 0.31), 0.31, 12, 0.22, dark)
				end
			elseif data or pier then
				box("Service", base * cf(0, 8, 0.07), width - 2, 11, 0.1, dark)
				box(
					"Clerestory",
					base * cf(0, 11.2, 0.2),
					width - 2,
					2.4,
					0.08,
					if pier then "AE663C" else "437D94",
					"Neon"
				)
				if detail then
					for j = -2, 2 do
						box("GlazingBar", base * cf(j * width * 0.16, 8, 0.29), 0.21, 11, 0.09, steel)
					end
					for j = 1, 3 do
						box(
							"Supply",
							base * cf(0, 2 + j * 1.6, 0.27),
							width - 1,
							0.47,
							0.38,
							if j == 2 then trim else steel
						)
					end
				end
			else
				box("Embrasure", base * cf(0, 9, 0.15), width * 0.8, 2, 0.3, dark)
				box("Cap", base * cf(0, 10.25, 0.4), width * 0.9, 0.55, 0.8, "9B9E91", "Concrete")
				if detail then
					for j = -1, 1 do
						box("Vent", base * cf(j * width * 0.24, 9, 0.32), 0.25, 2, 0.12, silver)
					end
					box("Stripe", base * cf(0, 3.5, 0.13), width - 1, 0.78, 0.09, "BA542C")
				end
			end
			if i % 2 == 1 then
				lamp(base * cf(0, 13.7, 0.5), 5, if pier then "FF6450" else ice, if mid or i == 1 then 33 else nil)
			end
		end
		box("Coping", frame * cf(0, 14.65, 0.2), span, 0.71, 0.85, dark)
	end
	if not port and not thumb then
		for _, s in sides do
			local a = if s < 0 then 0 else math.pi
			facade(cf(0, 0, s * (depth - 1)) * rot(0, a, 0), 2 * half - 2, if s < 0 then 1 else 3)
			facade(cf(s * (half - 1), 0, 0) * rot(0, a + math.pi / 2, 0), 2 * depth - 2, if s < 0 then 2 else 4)
		end
	end
	if data then
		-- Suspension rails, cooling loop and luminous service spine.
		for i = -3, 3 do
			local z = i * (depth - 12) / 3
			box("Bridge", cf(0, 17, z), half * 2 - 2, 1.45, 2.6, dark)
			for _, s in sides do
				lamp(cf(15 * s, 16, z), 24, ice, if i % 2 == 0 then 35 else nil)
				if detail and i == 0 then
					for j = 1, 3 do
						box(
							"Conduit",
							cf(s * (6 + j * 0.85), 15.5, 0),
							0.65,
							0.65,
							depth * 2 - 3,
							if j == 1 then "974C2E" else steel
						)
					end
				end
			end
		end
	elseif pier and not thumb then
		-- Working space below the hoists. Only ArenaLayout owns collision.
		local function way(x: number, z: number, along: boolean, name: string)
			local base = cf(x, 0, z) * rot(0, if along then math.pi / 2 else 0, 0)
			local strip = if x < 0 then "77E7DD" else "FF7655"
			for _, dir in sides do
				local face = base * rot(0, if dir < 0 then math.pi else 0, 0)
				sign(face * cf(0, 10.9, 0.58), 9.7, 2, name, white)
				lamp(face * cf(0, 9.38, 0.67), 9.9, strip)
				if fine then
					for _, edge in sides do
						box("Jamb", face * cf(edge * 5.25, 4.5, 0.62), 0.5, 9, 0.25, strip)
						box("Bumper", face * cf(edge * 5.25, 1.42, 0.76), 0.55, 2.84, 0.28, dark)
					end
					box("Threshold", face * cf(0, 0.032, 0.66), 10, 0.04, 0.31, strip)
				end
			end
		end
		layout.dockRooms(function(x, z, w, d)
			if not detail then
				return
			end
			local span = math.max(w, d)
			for _, dir in sides do
				local face = cf(x, 0, z)
					* rot(0, (if d > w then math.pi / 2 else 0) + (if dir < 0 then math.pi else 0), 0)
				box("Wainscot", face * cf(0, 1, 0.54), span, 2, 0.12, dark)
				box("Stripe", face * cf(0, 4, 0.54), span, 0.58, 0.1, if x < 0 then "3BBAAF" else "D95939")
				for j = 1, if fine then math.floor(span / 4) else 0 do
					box("Seam", face * cf(-span / 2 + j * 4 - 2, 7, 0.56), 0.16, 13, 0.12, steel)
				end
			end
		end, way)
		for _, s in sides do
			local tint = if s < 0 then "87F6EA" else "FF8863"
			for _, t in sides do
				local z = t * 18
				lamp(cf(s * 31, 12.9, z), 11, tint, 29)
				if detail then
					for _, dz in { -10, 10 } do
						box("LightTray", cf(s * 31, 13.2, z + dz), 15, 0.48, 1.6, dark)
						lamp(cf(s * 31, 12.88, z + dz), 13, white)
					end
					-- Each workshop has its own recessed wall treatment.
					local frame = cf(s * 42.48, 0, z) * rot(0, -s * math.pi / 2, 0)
					box("Recess", frame * cf(0, 5, 0.02), 23, 10, 0.25, dark)
					for j = -2, 2, if fine then 1 else 2 do
						local unit = frame * cf(j * 4.4, 0, 0.24)
						if s < 0 and t < 0 then
							drum(unit * cf(0, 5, 0), 1.46, 9, "438E90")
							for _, y in { 2, 7 } do
								drum(unit * cf(0, y, 0), 1.63, 0.34, silver)
							end
						elseif s > 0 and t < 0 then
							box("Cell", unit * cf(0, 5, 0), 4, 9, 0.47, "624E46")
							for k = 1, 4 do
								box("CellDoor", unit * cf(0, k * 2, 0.27), 3.45, 1.65, 0.21, steel)
								lamp(unit * cf(-1, k * 2, 0.41), 0.63, tint)
							end
						elseif s < 0 then
							for y = 2, 8, 3 do
								box("ToolShelf", unit * cf(0, y, 0), 4.35, 0.22, 1.16, silver)
								box(
									"ToolCase",
									unit * cf(0.4, y + 0.71, 0),
									2.65,
									1.2,
									0.86,
									if j % 2 == 0 then "297675" else "B6793B"
								)
							end
						else
							box("Breaker", unit * cf(0, 5, 0.05), 4, 9, 0.5, "70443C")
							box("Meter", unit * cf(0, 6, 0.36), 3, 2, 0.25, dark)
							lamp(unit * cf(0, 6.2, 0.56), 2, tint)
							box("Handle", unit * cf(0.4, 3.9, 0.55) * rot(0, 0, 0.52), 0.32, 1.36, 0.46, silver)
						end
					end
				end
			end
			for j = -3, 3 do
				if s < 0 then
					box("RoofRib", cf(0, 38, j * 15), 86, 1.1, 0.68, steel)
				end
				lamp(cf(s * 12, 37.35, j * 15), 10, "B5E6F3")
			end
		end
		for _, s in sides do
			for i = -2, 2 do
				local z = i * 21
				local a, b = v(s * 43, 15, z), v(s * 19, 23, z)
				beam(a, b, 1.15, "773625")
				beam(v(s * 43, 13, z), v(s * 19, 21, z), 0.58, steel)
				box("Awning", cf((a + b) / 2) * rot(0, 0, -s * 0.322), 25.3, 0.58, 20.95, "403F42", "Metal").CastShadow =
					true
				if fine then
					for j = 0, 5 do
						beam(a:Lerp(b, j / 6), a:Lerp(b, (j + 1) / 6) - v(0, 2, 0), 0.25, "B4532B")
					end
				end
				if fine then
					for j = -2, 2 do
						box(
							"Rafter",
							cf((a + b) / 2 + v(0, -0.46, j * 4.15)) * rot(0, 0, -s * 0.322),
							25.2,
							0.32,
							0.24,
							steel
						)
					end
				end
				lamp(cf(s * 14, 14.5, z), 4, if s < 0 then "9CEDE6" else "FF6450", 32)
			end
		end
	end

	if not port then
		-- Ground language reinforces the theme without introducing extra cover.
		if not thumb then
			if data then
				for j = -10, 10 do
					box("PanelGap", cf(j * (half - 5) / 10, 0.011, 0), 0.048, 0.021, depth * 2 - 3, "0A121D")
					box("PanelGap", cf(0, 0.012, j * (depth - 8) / 10), half * 2 - 3, 0.021, 0.048, "0A121D")
				end
				for _, s in sides do
					for i = -3, 3 do
						local spacing = (depth - 2) / 3.5
						box("Guide", cf(s * 5, 0.025, i * spacing), 0.16, 0.045, spacing - 3, if i < 0 then ice else amber, "Neon")
					end
					for i = -2, 2 do
						local frame = cf(s * 24, 13.8, i * (depth - 12) / 3) * rot(0, if s == 1 then 0 else math.pi, 0)
						sign(
							frame,
							9,
							1.75,
							if s == 1 then "CORE    /    01" else "BYPASS    /    02",
							if s == 1 then ice else amber
						)
					end
				end
			elseif plaza then
				for _, s in sides do
					for j = 1, 9 do
						box("Crossing", cf((j - 5) * 2.65, 0.025, s * 38), 1.6, 0.041, 6.2, "BCB7A7", "Concrete")
					end
					for j = -5, 5 do
						local spacing = (depth - 3) / 5.5
						box("Divider", cf(s * 0.48, 0.022, j * spacing), 0.21, 0.039, spacing - 4, "DDB666")
					end
					if detail then
						-- Clocks and structural steel on the perimeter transit gallery.
						for i = -2, 2 do
							local gallery = cf(i * 24, 0, (depth - 1) * s) * rot(0, if s == 1 then math.pi else 0, 0)
							box("Terrace", gallery * cf(0, 16, 0), 23.98, 2, 4, steel)
							box("Skylight", gallery * cf(0, 19, -1), 23.97, 5, 1, "47758C")
							for j = -2, 2 do
								box("Frame", gallery * cf(j * 4.75, 19, 0), 0.28, 6, 1.3, dark)
							end
							lamp(gallery * cf(0, 16, 2), 20, amber)
						end
					end
				end
				-- Split landmark rising between the office towers.
				for _, s in sides do
					local top = cf(s * 6, 36, -depth - 4) * rot(0, 0, -s * 0.12)
					box("Exchange", top, 9, 50, 7, "20313B")
					box("CrownLine", top * cf(s * 4.3, 0, 3.6), 0.54, 50, 0.24, amber, "Neon")
				end
				sign(cf(0, 21, 1 - depth), 26, 4, "MERIDIAN   //   22", amber)
			elseif pier then
				for _, s in sides do
					for _, x in { 12, 17 } do
						box("Rail", cf(x * s, 0.032, 0), 0.31, 0.06, 99, "8B8175")
					end
					for j = -9, 9 do
						box("Timber", cf(14.5 * s, 0.013, j * 5), 7, 0.024, 0.63, "322824", "WoodPlanks")
					end
				end
				for i = -1, 1 do
					local z = i * 23
					for _, s in sides do
						beam(v(s * 24, 19, z), v(s * 16, 19, z), 0.25, dark)
						beam(v(s * 16, 19, z), v(s * 16, 15, z), 0.12, steel)
						lamp(cf(s * 16, 15, z), 2.7, white)
					end
				end
			else
				for _, s in sides do
					local top = cf(s * 44, 0, -depth - 8)
					box("Lookout", top * cf(0, 12, 0), 16, 28, 13, "626D70", "Concrete")
					box("Window", top * cf(0, 25, 0), 18, 3, 15, "1B3445")
					box("Overhang", top * cf(0, 27, 0), 20, 1, 16, "A0AAAA", "Concrete")
					for j = -2, 2 do
						box("Inset", top * cf(j * 4, 25, 7.6), 0.38, 3, 0.32, steel)
					end
					lamp(top * cf(0, 23, 7.8), 13, amber)
					for i = -3, 3 do
						local spacing = (depth - 3) / 3.5
						box("Aisle", cf(s * 5, 0.026, i * spacing), 0.33, 0.043, spacing - 5, "D3AB66")
					end
					if detail then
						for i = -4, 4 do
							local span = half * 2 / 9
							box("Parapet", cf(i * span, 16, s * depth), span - 0.1, 2.05, 2, "646F70", "Concrete")
							box("Railing", cf(i * span, 18.5, s * depth), span, 0.12, 0.17, steel)
							for _, k in sides do
								box("Post", cf(i * span + span * 0.25 * k, 17.7, s * depth), 0.22, 2, 0.22, dark)
							end
						end
					end
				end
			end
		end
		-- Occlusion stays identical between graphics tiers. Catwalks and dishes
		-- live outside the collision envelope or well above the floor.
		if not thumb and id == "SectorZero" then
			for _, s in sides do
				local frame = cf(s * 30, 0, -depth - 3)
				for j = -2, 2 do
					local base = frame * cf(j * 6, 0, 0)
					box("Gantry", base * cf(0, 16.5, 0), 6, 1.1, 4, steel)
					box("Handrail", base * cf(0, 19.6, 1.9), 6, 0.13, 0.13, "D59641")
					box("Upright", base * cf(2.95, 18.3, 1.9), 0.15, 2.8, 0.15, dark)
				end
				if detail then
					local mast = cf(28 * s, 0, -depth - 3)
					box("Comms", mast * cf(0, 25, 0), 0.61, 17, 0.61, dark)
					for j = 0, 2 do
						box("Yagi", mast * cf(0, 29 + j * 1.8, 0), 6 - j, 0.18, 0.21, silver)
					end
					lamp(mast * cf(0, 34, 0), 0.6, "FF6037")
					for i = 0, 7 do
						box("Stair", frame * cf(-s * (3 - i) * 1.24, 17 + i, 0), 1.38, 0.28, 2.7, steel)
					end
				end
			end
		end
		if fine and not port and not data then
			-- Service drains and reflective lane studs.
			for _, s in sides do
				for i = -2, 2 do
					local base = cf((if data then 7 else 11) * s, 0.03, i * depth * 0.36)
					box("Sump", base, 1.2, 0.052, 4.2, dark)
					for j = -4, 4 do
						box("Grate", base * cf(0, 0.034, j * 0.4), 1.18, 0.03, 0.12, steel)
					end
					box("Stud", base * cf(-s, 0, 0), 0.32, 0.072, 0.21, accent, "Neon")
				end
			end
		end
		if detail and (plaza or id == "SectorZero") then
			-- Soft reflected light on the central routes, independent of the optional window detail.
			for _, s in sides do
				for _, z in { -42, 0, 42 } do
					local bounce = box("Bounce", cf(14 * s, 12, z), 0.1, 0.1, 0.1, white)
					bounce.Transparency = 1
					local fill = Instance.new("PointLight")
					fill.Range = 36
					fill.Brightness = if plaza then 1.5 else 0.84
					fill.Color = Color3.fromHex(if s < 0 then "FFE3AF" else "A8D9FF")
					fill.Parent = bounce
				end
			end
		end
		local serial = 0
		layout.each(id, function(x, z, w, d, h)
			serial += 1
			local center = cf(x, 0, z) * rot(0, if d > w then math.pi / 2 else 0, 0)
			local span, thick = math.max(w, d), math.min(w, d)
			local shell = if data
				then dark
				elseif pier then (if serial % 2 == 1 then "32646C" else "56696A")
				elseif plaza then "333B42"
				else "737970"
			box(
				"Casing",
				center * cf(0, h * 0.5, 0),
				span + 0.045,
				h,
				thick + 0.045,
				shell,
				if plaza or (not pier and not data) then "Concrete" else "Metal"
			)
			if thumb then
				return
			end
			-- A continuous bright cap identifies vaultable shoulders from either
			-- approach. Use a simpler treatment outside the original center.
			local outer = math.abs(x) > 56 or math.abs(z) > 49 or (data and math.abs(x) >= 43) or (id == "SectorZero" and math.abs(x) >= 36) or (plaza and (math.abs(x) >= 34 or math.abs(z) > 40))
			if outer then
				local color = if h <= 6 then amber else accent
				box("LaneCap", center * cf(0, h - 0.16, 0), span + 0.1, 0.32, thick + 0.1, color)
				if not detail then return end
				for _, side in sides do
					local face = center * rot(0, if side == 1 then 0 else math.pi, 0) * cf(0, 0, thick * 0.5)
					box("Base", face * cf(0, 0.48, 0.04), span, 0.8, 0.12, dark)
					if fine then
						for _, edge in sides do
							box("Trim", face * cf(edge * (span / 2 - 0.36), h/2, 0.07), 0.46, h - 0.4, 0.16, steel)
						end
						for i = 0, 2 do
							box("RouteStripe", face * cf(i * 0.75 - 0.75, h * 0.55, 0.08) * rot(0,0,0.42), 0.32, 1.35, 0.1, color)
						end
					end
				end
				return
			end
			box("Lip", center * cf(0, h - 0.24, 0), span + 0.18, 0.49, thick + 0.18, if plaza then "9D9788" else steel)
			for _, s in sides do
				local face = center * rot(0, if s == 1 then 0 else math.pi, 0) * cf(0, 0, thick * 0.5)
				local endcap = center * rot(0, s * math.pi * 0.5, 0) * cf(0, 0, span * 0.5)
				if data then
					if thumb and s < 0 then
						continue
					end
					lamp(face * cf(0, h - 0.65, 0.077), span - 0.24, accent)
					if thumb then
						continue
					end
					local n = math.ceil(span / 6)
					for j = 1, n do
						local rack = face * cf((j - 0.5) * span / n - span / 2, 0, 0)
						box("Rail", rack * cf(-span / n * 0.46, h * 0.5, 0.1), 0.19, h - 0.5, 0.1, steel)
						box(
							"Telemetry",
							rack * cf(span / n * 0.31, h * 0.52, 0.078),
							0.087,
							h * 0.67,
							0.075,
							if j % 4 == 0 then amber else ice,
							"Neon"
						)
						if detail then
							for k = 1, if fine then 4 else 2 do
								local y = 0.2 + k * (h - 1.4) / (if fine then 7 else 4)
								box("Blade", rack * cf(-0.28, y, 0.08), span / n * 0.67, 0.43, 0.13, "314657")
								if k % 2 == 0 then
									box(
										"Signal",
										rack * cf(-0.84, y, 0.16),
										0.34,
										0.085,
										0.07,
										if k % 4 == 0 then amber else ice,
										"Neon"
									)
								end
							end
						end
					end
				elseif pier then
					-- Pump housings use the original authoritative cover bounds.
					if span >= 12 then
						local tint = if x > 0 then "DA543A" else "58B9AE"
						box("ServiceWell", face * cf(0, h * 0.49, 0.065), span - 1, h - 0.95, 0.12, dark)
						for i = -2, 2, if detail then 1 else 2 do
							local section = face * cf(i * span * 0.177, h * 0.49, 0.16)
							if x > 0 then
								box("Battery", section, span * 0.145, h - 1.52, 0.23, "526575")
								box("Band", section * cf(0, h * 0.19, 0.13), span * 0.145, 0.72, 0.08, tint)
								if detail then
									for j = 1, 4 do
										box("Slot", section * cf(0, -j * 0.35, 0.125), span * 0.095, 0.14, 0.06, dark)
									end
								end
							else
								box("Coolant", section, span * 0.10, h - 1.24, 0.26, tint)
								for _, dy in sides do
									box("Clamp", section * cf(0, dy * h * 0.24, 0.13), span * 0.126, 0.34, 0.09, silver)
								end
							end
						end
						sign(
							face * cf(0, h * 0.55, 0.38),
							span * 0.4,
							1.68,
							if x > 0 then "AUX POWER" else "COOLANT",
							white
						)
					else
						local radius = math.min(h * 0.34, span * 0.21)
						local pump = face * cf(-span * 0.19, h * 0.49, 0.11)
						drum(pump * rot(math.pi / 2, 0, 0), radius * 2, 0.22, silver)
						drum(pump * cf(0, 0, 0.12) * rot(math.pi / 2, 0, 0), radius * 1.69, 0.24, dark)
						box("Intake", face * cf(span * 0.25, h * 0.5, 0.06), span * 0.35, h * 0.62, 0.15, "102129")
						lamp(
							face * cf(span * 0.25, h * 0.78, 0.18),
							span * 0.29,
							if serial % 2 == 0 then "FF4938" else "71E8DA"
						)
						if detail then
							for j = 0, 5 do
								local axis = pump * rot(0, 0, j * math.pi / 3)
								box(
									"Rotor",
									axis * cf(0, radius * 0.43, 0.19) * rot(0, 0, 0.34),
									radius * 0.31,
									radius * 0.77,
									0.16,
									"658087"
								)
								box(
									"VentSlat",
									face * cf(span * 0.25, h * (0.24 + j * 0.084), 0.17),
									span * 0.32,
									0.11,
									0.09,
									steel
								)
							end
							drum(pump * cf(0, 0, 0.25) * rot(math.pi / 2, 0, 0), radius * 0.55, 0.22, "CF5938")
						end
					end
					box("Sill", face * cf(0, 0.3, 0.09), span, 0.46, 0.2, steel)
				elseif plaza then
					if h > 6 then
						box("Kiosk", face * cf(0, h * 0.49, 0.06), span - 0.8, h - 2, 0.095, "152839", "SmoothPlastic")
						lamp(face * cf(0, h - 0.87, 0.17), span - 0.9, accent)
						for j = -1, 1 do
							box("Flute", face * cf(j * span * 0.27, h * 0.49, 0.15), 0.28, h - 2, 0.12, "867057")
						end
					else
						box("Barricade", face * cf(0, h * 0.6, 0.07), span, 0.55, 0.07, "E0C589")
						if detail then
							for j = -4, 4 do
								box(
									"Hazard",
									face * cf(j * span / 10, h * 0.6, 0.12) * rot(0, 0, -0.45),
									0.61,
									0.61,
									0.075,
									dark
								)
							end
						end
					end
				else
					box("Blind", face * cf(0, h * 0.68, 0.072), span - 0.7, h * 0.19, 0.15, dark)
					box("SurveyStripe", face * cf(-span * 0.32, h * 0.5, 0.17), 1.3, h - 0.55, 0.08, "C55D37")
					if detail then
						for j = -2, 2 do
							box("Seam", face * cf(j * span * 0.19, h * 0.5, 0.04), 0.075, h - 0.52, 0.05, "404A4C")
							for _, t in sides do
								box(
									"Tie",
									face * cf(j * span * 0.19 + 0.35, h * 0.45 + t * h * 0.28, 0.08),
									0.14,
									0.14,
									0.09,
									steel
								)
							end
						end
					end
				end
				if fine and not thumb then
					if id == "SectorZero" then
						box("Apron", face * cf(0, 0.45, 0.09), span, 0.9, 0.14, "50585B", "Concrete")
						for _, k in sides do
							local plate = face * cf(k * (span * 0.5 - 0.6), h * 0.32, 0.13)
							box("Strike", plate, 0.81, 0.94, 0.13, "9B9B8E")
							for j = -1, 1 do
								box("Louvre", plate * cf(0, j * 0.22, 0.081), 0.7, 0.083, 0.069, dark)
							end
						end
					elseif pier then
						for _, k in sides do
							box("Cleat", face * cf(k * (span * 0.5 - 0.4), h - 0.54, 0.19), 0.62, 0.42, 0.17, amber)
						end
					elseif plaza and h > 6 then
						sign(face * cf(0, h * 0.52, 0.25), span * 0.63, 1.9, "MERIDIAN", white)
						lamp(face * cf(0, 0.51, 0.24), span * 0.75, amber, 17)
					end
				end
				if not thumb then
					box("Foot", endcap * cf(0, 0.4, 0.09), thick, 0.8, 0.14, steel)
					local text = if data
						then "RACK"
						elseif pier and span >= 12 then (if x > 0 then "PWR" else "CL")
						elseif pier then "PUMP"
						elseif plaza then "M"
						else "S"
					sign(
						endcap * cf(0, h * 0.65, 0.12),
						math.min(6, thick * 0.8),
						math.min(2, h * 0.27),
						text .. string.format("  %02d", serial),
						accent
					)
					if detail then
						if pier then
							for _, t in sides do
								box(
									"LockBar",
									endcap * cf(t * thick * 0.37, h * 0.5, 0.17),
									0.12,
									h - 0.36,
									0.18,
									silver
								)
								box(
									"Latch",
									endcap * cf(t * thick * 0.30, h * 0.36, 0.22),
									thick * 0.16,
									0.17,
									0.16,
									silver
								)
							end
						end
						for _, j in sides do
							box(
								"Corner",
								endcap * cf(j * (thick * 0.5 - 0.28), h * 0.5, 0.1),
								0.35,
								h - 0.4,
								0.19,
								steel
							)
						end
						for j = 1, 3 do
							box("Intake", endcap * cf(0, 1 + j * 0.27, 0.1), thick * 0.61, 0.1, 0.13, dark)
						end
					end
				end
			end
		end)
	end
	if not thumb then
		for _, s in sides do
			local x = if port then s * 54 else s * (half - 9)
			local length = depth * 2 - 5
			box(
				"Lane",
				cf(x, 0.025, 0),
				0.24,
				0.04,
				length,
				if data then ice else "DCAC53",
				if data then "Neon" else "SmoothPlastic"
			)
			if detail then
				box("Edge", cf(x + 0.46, 0.022, 0), 0.095, 0.035, length, white)
				for j = -6, 6 do
					box("Dash", cf(x - 2, 0.03, j * depth / 7), 0.35, 0.04, 3, white)
					local a = cf(s * half * 0.4, 0.02, j * depth / 7)
					box("Joint", a, half * 0.77, 0.028, 0.064, dark)
					if fine and not data then
						local patch = drum(a * cf(3, 0, 2), 3, 0.035, "485665")
						patch.Reflectance = 0.27
						patch.Transparency = 0.42
						patch.Size = v(0.035, 7, 2.4)
					end
				end
			end
		end
	end
	proto:Destroy()
end
return build
