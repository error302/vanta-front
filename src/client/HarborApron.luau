--!strict
-- DEV_ONLY. Paint, drainage and rain films on the Dead Harbor quay.
local v, rgb = Vector3.new, Color3.fromHex
local tar, iron, chalk, gold = rgb("151F26"), rgb("43515A"), rgb("BAB9AA"), rgb("BF903D")
local wet, frost, copper, glint = rgb("1D2933"), rgb("869CAC"), rgb("CC8951"), rgb("FFC483")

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

	-- Interrupted glints follow the two mast lights toward the entry. Each thin
	-- run has its own width and pitch in plan so the edges break up in perspective.
	local function reflection(x: number, z: number, direction: number)
		for i = 1, 8 do
			local dx = math.sin(i * 9.7) * 1.16
			local posX, posZ = x + direction * i * 0.36 + dx, z + i * 2.25
			local skew = direction * math.cos(i * 4.1) * 0.14
			local width = 2.7 + math.sin(i * 2.4) * 1.32
			local film = patch("Runoff", posX, posZ, width + 0.68, 1.49, 0.021, skew, wet, 0.42)
			film.Reflectance = 0.18
			patch("Sheen", posX + dx, posZ + 0.55, width, 0.72, 0.024, -skew, frost, 0.8).Reflectance = 0.24
			patch("LightWash", posX - dx * 0.4, posZ, width * 0.68, 0.63, 0.027, skew, copper, 0.7)
			local stripe = patch(
				"Glimmer",
				posX - dx * 0.56,
				posZ + 0.05,
				width * 0.43,
				0.12 + i % 3 * 0.05,
				0.03,
				skew,
				glint,
				0.57 + i * 0.039
			)
			stripe.Material = Enum.Material.Neon
			if i % 2 == 1 then
				patch("Ripple", posX - dx * 0.3, posZ - 0.46, 0.66, 0.078, 0.03, -skew, glint, 0.63).Material =
					Enum.Material.Neon
			end
		end
	end
	reflection(65, 48, -1)
	reflection(49, 34, 1)
end
