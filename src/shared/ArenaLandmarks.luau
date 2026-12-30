--!strict
-- DEV_ONLY. The same local kit draws the Play thumbnails and the full arena.
-- Collision remains in HarborLayout and ArenaLayout. Y is deck-relative.
local cf, rot, v = CFrame.new, CFrame.Angles, Vector3.new
local steel, iron, white, gold, cyan = "4A5963", "12202C", "D2DCE0", "F1A338", "76EAFB"
local sides = { -1, 1 }
return function(id: string, level: number, box: any, beam: any, drum: any, lamp: any, sign: any, half: number, depth: number)
	local thumb, detail, fine = level == 0, level >= 2, level >= 3
	if id == "DeadHarbor" then
		-- Rail-mounted spreader on the cargo stacks above Quay.
		local ochre = "A45D29"
		for _, x in { 38, 73 } do
			box("CraneFoot", cf(x, 11.6, 6), 8, 1.2, 14, iron)
			for _, s in sides do
				beam(v(x, 12, 6 + s * 6), v(x, 33, 6 + s * 2), 1.6, ochre)
				if detail then
					beam(v(x, 15, 6 + s * 5), v(x, 24, 6 - s * 3), 0.39, steel)
					beam(v(x, 26, 6 + s * 3), v(x + (if x == 38 then 7 else -7), 32, 6 + s * 3), 0.88, ochre)
				end
			end
		end
		box("QuayLift", cf(55, 33, 6), 54, 3, 8, ochre)
		box("Trolley", cf(57, 30.7, 6), 14, 1.7, 7, steel)
		if not thumb then
			-- A glazed operator cabin and an open lattice above the rail.
			-- The whole silhouette is above all playable sightlines.
			box("LiftCab", cf(41, 28.7, 6), 5.1, 5.9, 6, ochre)
			box("LiftGlass", cf(41, 29, 6), 5.2, 3.1, 6.1, iron, "Glass")
			box("LiftSill", cf(41, 25.8, 6), 6, 0.4, 7, iron)
			for _, s in sides do
				local z = 6 + s * 3.35
				lamp(cf(41, 27.2, z), 3.7, "FBA04E")
				box("Girder", cf(55, 31.6, z), 54.2, 0.46, 1.62, iron)
				beam(v(31, 34, z), v(38, 42, z), 0.48, steel)
				beam(v(38, 42, z), v(54, 34, z), 0.38, steel)
				beam(v(54, 34, z), v(73, 42, z), 0.38, steel)
				beam(v(73, 42, z), v(79, 34, z), 0.48, steel)
			end
			for _, x in { 38, 73 } do
				box("LiftTower", cf(x, 38.25, 6), 1.2, 8.5, 7.5, ochre)
				lamp(cf(x, 42.6, 6), 1, "FF563F")
			end
		end
		box("SuspendedCargo", cf(57, 25.5, 6), 14, 5.8, 6, "8B3627")
		for _, s in sides do
			for _, t in sides do
				beam(v(57 + s * 6, 30, 6 + t * 2.6), v(57 + s * 6, 28.4, 6 + t * 2.6), 0.19, iron)
			end
		end
		if thumb then
			return
		end
		for _, s in sides do
			local face = cf(57, 25.5, 6) * rot(0, if s > 0 then 0 else math.pi, 0)
			for i = -6, 6 do
				box("Flute", face * cf(i, 0, 3.08), 0.24, 5.36, 0.19, "652A21")
			end
			-- Keep the hanging load legible at a distance without another sign.
			for _, d in sides do
				box("Spreader", face * cf(0, 2.65 * d, 3.14), 14.4, 0.31, 0.25, iron)
				box("Vane", face * cf(1.04 * d, 0, 3.23) * rot(0, 0, -d * 0.57), 0.82, 3.53, 0.12, white)
			end
			sign(face * cf(0, 7.5, 4.15), 13, 2.46, "QUAY   07", gold)
			lamp(face * cf(0, -3, 2.8), 7, "FFB357", 28)
			if detail then
				for j = -6, 6 do
					box("Stanchion", cf(55 + j * 4, 35.65, 6 + s * 3.8), 0.16, 2.4, 0.16, white)
				end
				box("Rail", cf(55, 36.84, 6 + s * 3.8), 50, 0.15, 0.14, white)
				for j = -3, 3 do
					lamp(cf(55 + j * 7, 31.35, 6 + s * 3.74), 1.4, gold)
				end
			end
			-- The west tunnel follows the baked WestCut header.
			local portal = cf(-79, 0, 37) * rot(0, s * math.pi / 2, 0)
			sign(portal * cf(0, 12, 6.16), 9, 2.5, "WEST CUT", gold)
			lamp(portal * cf(0, 9.8, 5.5), 8, gold, 18)
			for j = -3, 3 do
				box("Chevron", portal * cf(j * 1.18, 10.46, 6.09) * rot(0, 0, 0.4), 0.54, 0.88, 0.11, "FEC24D")
			end
		end
		for j = -3, 3 do
			for _, s in sides do
				box("DockMark", cf(55 + s * 5, 0.05, 16 + j * 6), 0.3, 0.042, 3.8, gold)
			end
		end
	elseif id == "Gridshift" then
		-- Hanging optical switch. Separate perimeter aisles lead back to this hub.
		local lilac = "B297FF"
		drum(cf(0, 16, 0), 21, 3, iron).Name = "OpticalSwitch"
		drum(cf(0, 13.8, 0), 9, 1.5, "585077")
		drum(cf(0, 12.95, 0), 6, 0.26, lilac).Material = Enum.Material.Neon
		if thumb then
			return
		end
		for _, r in { 6, 10, 13 } do
			local count = if detail then 20 else 12
			for i = 1, count do
				local frame = rot(0, i * math.pi * 2 / count, 0) * cf(0, 11.6 + r * 0.12, r)
				box(
					"OpticalArc",
					frame,
					2 * r * math.tan(math.pi / count) * 0.92,
					0.36,
					0.5,
					if r == 10 then lilac else cyan,
					"Neon"
				)
				if detail and i % 2 == 0 then
					box("Fiber", frame * cf(0, 2.3, 0), 0.29, 4.6, 0.33, "6F7892")
				end
				if fine and r == 13 then
					box("Index", rot(0, i * math.pi * 2 / count, 0) * cf(0, 0.032, r), 2.8, 0.04, 0.18, "9C8CCA")
				end
			end
		end
		for _, s in sides do
			local f = rot(0, if s > 0 then 0 else math.pi, 0)
			sign(f * cf(0, 14.2, 10.6), 12, 1.75, "CORE    /    01", white)
			lamp(f * cf(0, 11.6, 7), 3, lilac, 31)
			for _, x in { 22, 40 } do
				for _, z in { -28, 28 } do
					local p = f * cf(x, 12.8, z)
					box("Busway", p, 9, 1.3, 1.3, iron)
					lamp(p * cf(0, -0.8, 0), 8, if x == 22 then lilac else cyan, 23)
					if detail then
						sign(p * cf(0, 0, 0.7), 7, 1.3, if x == 22 then "CACHE" else "BACKUP", white)
						for _, side in sides do
							beam((p * cf(side * 3, 0, 0)).Position, (p * cf(side * 3, 5, 0)).Position, 0.14, steel)
						end
					end
				end
			end
		end
	elseif id == "SectorZero" then
		for _, s in sides do
			local f = rot(0, if s > 0 then 0 else math.pi, 0)
			local rust = "D05130"
			if thumb then
				box("SignalBunker", f * cf(40, 12, 0), 30, 2, 32, steel)
			else
				for _, t in sides do
					local wall = f * cf(40 - t * 5, 0, -16 * t) * rot(0, if t > 0 then math.pi else 0, 0)
					box("Intake", wall * cf(0, 6, 0.12), 11, 3, 0.18, iron)
					box("RescueStripe", wall * cf(-6.5, 5.5, 0.14), 1.25, 10.8, 0.13, rust)
					if detail then
						for k = -2, 2 do
							box("Louvre", wall * cf(0, 6 + k * 0.54, 0.25) * rot(-0.4, 0, 0), 10.8, 0.17, 0.34, steel)
						end
						for _, side in sides do
							box("Buttress", wall * cf(side * 7.66, 5.5, 0.09), 0.44, 11, 0.26, "939481", "Concrete")
						end
					end
					local flank = f * cf(40 + t * 15, 0, t * 6) * rot(0, t * math.pi / 2, 0)
					sign(flank * cf(0, 7, 0.1), 10, 3, if s > 0 then "E   /   02" else "W   /   01", white)
					box("Datum", flank * cf(0, 3, 0.1), 19.9, 0.83, 0.19, rust)
					if detail then
						for j = -2, 2 do
							box("Relief", flank * cf(j * 4, 5.5, 0.1), 0.16, 10.9, 0.14, steel)
						end
						for j = 1, 5 do
							box("Railing", wall * cf((j - 3) * 3, 14.3, -0.74), 0.13, 2.6, 0.13, white)
						end
						box("Handrail", wall * cf(0, 15.6, -0.74), 12, 0.17, 0.17, rust)
					end
					local opening = f * cf(40 + t * 8, 0, t * -16) * rot(0, if t > 0 then math.pi else 0, 0)
					sign(opening * cf(0, 12, 0.1), 14, 1.76, if s > 0 then "EAST   /   02" else "WEST   /   01", white)
					lamp(opening * cf(0, 10.8, -0.75), 9, "FFBD74", 27)
					box("Hazard", opening * cf(0, 0.045, -0.5), 9, 0.06, 0.65, rust)
					if detail then
						for i = -3, 3 do
							box("Hazard", opening * cf(i * 1.16, 0.085, -0.5) * rot(0, 0.4, 0), 0.58, 0.02, 0.65, iron)
						end
					end
				end
				for _, z in { -8, 0, 8 } do
					box("RoofTie", f * cf(40, 10.5, z), 26, 1, 0.7, iron)
					lamp(f * cf(40, 9.94, z), 6, "FCD8A0")
				end
				for _, t in sides do
					local m = f * cf(40 + t * 10, 13, 0)
					drum(m * cf(0, 4, 0), 0.65, 8, steel)
					lamp(m * cf(0, 8, 0), 1.4, "FF5139")
					if detail then
						for j = 1, 4 do
							box("Aerial", m * cf(0, j * 1.42, 0), 5 - j * 0.55, 0.19, 0.24, white)
						end
					end
				end
			end
			for j = 1, if thumb then 1 else 3 do
				local turbine = cf(s * (half - 16 + 29 * (j - 1)), 0, -depth - 31 + (j - 1) * 29)
				local hub = turbine * cf(0, 51 + j * 4, 0) * rot(0, -s * 0.35, 0)
				drum(turbine * cf(0, 27 + j * 2, 0), 2.4, 54 + j * 4, white).Name = "WindMast"
				box("Nacelle", hub, 4, 4, 8, white)
				for i = 1, 3 do
					local blade = hub * rot(0, 0, 2 * math.pi * i / 3 + s * 0.28)
					box("TurbineBlade", blade * cf(0, 12, 4.6), 1.65, 23, 0.56, white)
					if not thumb then
						box("BladeTip", blade * cf(0, 24, 4.6), 1.65, 3, 0.56, rust)
					end
				end
			end
		end
	elseif id == "TheGrid" then
		-- An elevated through station spans the central crossing.
		local jade = "47D0AF"
		if not thumb then
			for _, s in sides do
				local front = rot(0, if s > 0 then 0 else math.pi, 0) * cf(19, 0, 5.38)
				box("StationPanel", front * cf(0, 7, 0), 6.9, 12, 0.24, iron)
				sign(front * cf(0, 10, 0.16), 6.7, 3.2, if s > 0 then "M   01" else "M   02", jade)
				if detail then
					for i = 1, 3 do
						local line = front * cf(i - 2, 5, 0.18)
						box("TransitLine", line, 0.15, 5, 0.14, if i == 2 then jade else gold, "Neon")
						for j = -1, 1 do
							box("Stop", line * cf(0, j * 1.7 + i * 0.12, 0.09), 0.32, 0.32, 0.1, white)
						end
					end
				end
			end
		end
		box("Viaduct", cf(0, 18, 0), 2 * half + 3, 2, 13, "565867", "Concrete")
		for i = -1, 1 do
			local car = cf(i * 31, 24, 0)
			box("Metro", car, 30, 8.6, 10, "E1D8BC")
			box("Roofline", car * cf(0, 4.52, 0), 29, 0.74, 9, steel)
			for _, s in sides do
				local side = car * rot(0, if s > 0 then 0 else math.pi, 0)
				box("Ribbon", side * cf(0, -2.65, 5.05), 30, 1.3, 0.18, "14695F")
				box("Glazing", side * cf(0, 1, 5.06), 29, 3.4, 0.2, "17364B", "SmoothPlastic")
				if detail then
					for k = -3, 3 do
						box("Mullion", side * cf(k * 4, 1, 5.19), 0.25, 3.45, 0.15, white)
						lamp(side * cf(k * 4, 2.42, 5.21), 3.5, "FFE7B4")
					end
					for _, d in sides do
						box("Door", side * cf(d * 8, -0.43, 5.33), 4.1, 7.32, 0.18, "52767A")
						box("DoorGlass", side * cf(d * 8, 0.92, 5.45), 3.52, 3.2, 0.13, iron)
						box("Split", side * cf(d * 8, -0.46, 5.54), 0.12, 7.2, 0.08, white)
					end
				end
			end
		end
		if thumb then
			return
		end
		for _, s in sides do
			local f = rot(0, if s > 0 then 0 else math.pi, 0)
			box("Windshield", f * cf(46.1, 24.5, 0), 0.32, 4, 9, iron)
			sign(f * cf(0, 18, 6.64), 24, 1.96, "M   /   MERIDIAN   STATION", jade)
			for j = -3, 3 do
				lamp(f * cf(j * (half - 11) / 3, 16.86, 5.5), 13, jade, if j == 0 then 29 else nil)
			end
			if detail then
				for j = -4, 4 do
					local x = j * (half - 9) / 4
					if s > 0 then
						box("Sleeper", f * cf(x, 16.5, 0), 1.15, 0.72, 12, iron)
					end
					box("Guard", f * cf(x, 20, 6.21), 0.19, 2, 0.24, steel)
				end
				box("Handrail", f * cf(0, 21, 6.21), 2 * half + 2, 0.14, 0.24, steel)
			end
		end
	end
end
