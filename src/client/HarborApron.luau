--!strict
-- DEV_ONLY. Paint, drainage and rain films on the Dead Harbor quay.
local v, rgb = Vector3.new, Color3.fromHex
local tar, iron, chalk, gold = rgb("151F26"), rgb("43515A"), rgb("BAB9AA"), rgb("BF903D")
local wet, frost = rgb("1D2933"), rgb("869CAC")

return function(scene: Instance)
	local function patch(
		name: string,
		x: number,
		z: number,
		w: number,
		d: number,
		y: number,
		angle: number,
		tint: Color3,
		fade: number
	)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = tint
		p.Transparency = fade
		p.Size = v(w, 0.05, d)
		p.CFrame = CFrame.new(x, y - 0.025, z) * CFrame.Angles(0, angle, 0)
		p.Parent = scene
		return p
	end

	-- Transverse joints, crane rails and lane paint wear independently.
	for x = -90, 90, 15 do
		patch("Seal", x, 0, 0.085, 170, 0.008, 0, tar, 0.17)
	end
	for z = -78, 78, 13 do
		patch("Seal", 0, z, 200, 0.081, 0.009, 0, tar, 0.24)
	end
	for _, x in { -66, 46, 64, 94 } do
		patch("Gutter", x, 0, 0.46, 168, 0.012, 0, tar, 0.06)
		patch("Rail", x + 0.05, 0, 0.21, 168, 0.014, 0, iron, 0).Material = Enum.Material.Metal
		for i = 0, 8 do
			local z = 75 - 18 * i
			patch(
				"Lane",
				x + 0.74,
				z,
				0.23,
				12 + i % 4,
				0.015,
				0,
				if x == 64 then chalk else gold,
				0.14 + (i % 3) * 0.11
			)
		end
	end
	for _, x in { 48, 62 } do
		for _, z in { 39, 58 } do
			patch("Drain", x, z, 1.34, 3.06, 0.014, 0, tar, 0)
			for i = -3, 3 do
				patch("Slat", x, z + i * 0.39, 1.26, 0.15, 0.018, 0, iron, 0).Material = Enum.Material.Metal
			end
		end
		for i = 0, 5 do
			patch(
				"Hatch",
				x + (if x == 48 then -3 else 3),
				67 - i * 1.08,
				2.14,
				0.36,
				0.02,
				if x == 48 then -0.42 else 0.42,
				gold,
				0.28
			)
		end
	end

	-- Broken seams and overlapping pools. The specular highlights are camera-dependent.
	for _, lane in { { 54, 69 }, { 59, 59 }, { 52, 47 }, { 58, 36 }, { 48, 23 }, { 8, 18 }, { 0, -42 }, { -10, 7 } } do
		for i = 1, 6 do
			local x, z = lane[1] + math.sin(i * 4.53 + lane[2]) * 1.4, lane[2] - i * 0.87
			local width = 2.8 + math.cos(i * 7.73) * 1.2
			local film = patch("Runoff", x, z, width, 1.74, 0.014 + i * 0.002, 0.15 * math.sin(i), wet, 0.31)
			film.Reflectance = 0.23
			patch("Sheen", x + 0.5, z, width * 0.86, 0.27, 0.029, -0.07, frost, 0.8).Reflectance = 0.34
		end
	end

	-- The collision fence is invisible, so every edge needs a readable barrier.
	local function solid(
		name: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		color: Color3,
		material: Enum.Material?
	)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = material or Enum.Material.Metal
		p.Color = color
		p.Size = v(w, h, d)
		p.CFrame = CFrame.new(x, y, z)
		p.Parent = scene
		return p
	end
	-- Follow the real deck instead of assuming the harbor's 200 x 170 quay.
	local range = scene.Parent and scene.Parent:FindFirstChild("VF_Training")
	local deck = range and range:FindFirstChild("Deck")
	local halfX, halfZ = 100, 85
	if deck and deck:IsA("BasePart") then
		halfX, halfZ = deck.Size.X / 2, deck.Size.Z / 2
	end
	local edgeX, edgeZ = halfX - 0.4, halfZ - 0.4
	local function bollard(x: number, z: number)
		solid("Bollard", x, 0.45, z, 0.72, 0.9, 0.72, iron, Enum.Material.CorrodedMetal)
		solid("BollardCap", x, 0.98, z, 1.02, 0.24, 1.02, chalk)
	end
	for _, s in { -1, 1 } do
		for i = -math.floor((edgeZ - 2) / 13), math.floor((edgeZ - 2) / 13) do
			solid("Stanchion", edgeX * s, 4.6, i * 13, 0.14, 2.6, 0.14, iron)
			solid("Stanchion", i * 13, 4.6, edgeZ * s, 0.14, 2.6, 0.14, iron)
			solid("Edge", (edgeX - 0.6) * s, 0.11, i * 13, 0.5, 0.23, 2.6, gold)
			solid("Edge", i * 13, 0.11, (edgeZ - 0.6) * s, 2.6, 0.23, 0.5, gold)
		end
		for _, corner in { -1, 1 } do
			solid("Stanchion", edgeX * s, 4.6, edgeZ * corner, 0.14, 2.6, 0.14, iron)
		end
		for _, y in { 4.3, 5.85 } do
			solid("Handrail", edgeX * s, y, 0, 0.16, 0.14, edgeZ * 2 - 0.2, iron)
			solid("Handrail", 0, y, edgeZ * s, edgeX * 2 - 0.2, 0.14, 0.16, iron)
		end
		-- Mooring furniture follows the same bounds so it never floats off a smaller deck.
		for i = -3, 3 do
			local along = i * (edgeZ - 8) / 3
			bollard((edgeX - 1.6) * s, along)
			solid("Cleat", (edgeX - 1.6) * s, 0.2, along + 4.6, 0.42, 0.32, 2.1, iron)
			bollard(i * (edgeX - 8) / 3, (edgeZ - 2.2) * s)
		end
	end
end
