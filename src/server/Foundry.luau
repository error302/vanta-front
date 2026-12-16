--!strict
-- DEV_ONLY. All geometry is decorative and excluded from gameplay queries.
local v = Vector3.new
local rgb = Color3.fromHex
local ink, steel, white, amber, cyan = rgb("101925"), rgb("475A6B"), rgb("C6D1D7"), rgb("FFAA3D"), rgb("47E2DF")
local metal, lit = Enum.Material.Metal, Enum.Material.Neon
local function build()
	local set = Instance.new("Model")
	set.Name = "VF_Foundry"
	set:SetAttribute("DEV_ONLY", true)
	local function panel(pos: Vector3, size: Vector3, color: Color3, material: Enum.Material?, rot: CFrame?): Part
		local p = Instance.new("Part")
		p.Name = "Cladding"
		p.Size = size
		p.Color = color
		p.Material = material or metal
		-- Keep structural shadows, skip emissive strips and thin decorative trim.
		p.CastShadow = material ~= lit and math.min(size.X, size.Y, size.Z) >= 0.25
		p.CFrame = CFrame.new(pos) * (rot or CFrame.identity)
		p.Anchored = true
		p.CanQuery = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Parent = set
		return p
	end
	local function drum(
		pos: Vector3,
		d: number,
		length: number,
		color: Color3,
		vertical: boolean,
		material: Enum.Material?
	)
		local p = panel(
			pos,
			v(length, d, d),
			color,
			material,
			CFrame.Angles(0, if vertical then 0 else math.pi / 2, if vertical then math.pi / 2 else 0)
		)
		p.Shape = Enum.PartType.Cylinder
	end
	for i = 1, 3 do
		local x, z = 5 + 10 * i, -18 - 17 * i
		local origin = v(x, 5, z)
		for _, s in { -1, 1 } do
			panel(origin + v(s * 2.45, 0, 0.38), v(0.27, 5.4, 0.45), ink)
			panel(origin + v(s * 2.45, 0, 0.62), v(0.09, 3.3, 0.06), amber, lit)
			panel(origin + v(0, s * 2.52, 0.35), v(4.7, 0.24, 0.45), steel)
		end
		drum(origin + v(0, 0, 0.55), 4.32, 0.2, steel, false)
		drum(origin + v(0, 0, 0.68), 3.98, 0.1, amber, false, lit)
		drum(origin + v(0, 0, 0.75), 3.83, 0.09, ink, false)
		drum(origin + v(0, 0, 0.81), 2.88, 0.08, white, false)
		drum(origin + v(0, 0, 0.87), 2.76, 0.08, ink, false)
		drum(origin + v(0, 0, 0.92), 1.57, 0.08, amber, false)
		drum(origin + v(0, 0, 0.98), 0.69, 0.07, ink, false)
		drum(origin + v(0, 0, 1.03), 0.38, 0.06, amber, false, lit)
		drum(v(x, 0.45, z), 4, 0.48, ink, true)
		drum(v(x, 0.76, z), 3.5, 0.18, amber, true)
		drum(v(x, 1, z), 2.9, 0.32, steel, true)
	end
	for _, s in { -1, 1 } do
		local accent = if s == 1 then amber else cyan
		for _, x in { 7, 43 } do
			local base = v(s * x, 0, -14)
			panel(base + v(0, 1.25, 0), v(2.65, 2.5, 2.55), steel)
			for k = 0, 3 do
				panel(base + v(0, 0.69 + 0.36 * k, 1.31), v(1.94, 0.17, 0.07), ink)
			end
			panel(base + v(0, 2.6, 0), v(2.46, 0.15, 2.4), accent, lit)
			panel(base + v(0, 9.5, 0), v(2.72, 1, 2.65), steel)
		end
		panel(v(s * 25, 14.3, -14), v(39, 0.6, 3.6), steel)
		panel(v(s * 25, 9.82, -14), v(31, 0.18, 1.8), accent, lit)
		for k = 0, 5 do
			local z = -81 + k * 15
			panel(v(s * 50, 16, z), v(8, 0.75, 14.85), ink, Enum.Material.DiamondPlate)
			panel(v(s * 49, 15.52, z), v(3, 0.14, 10), white, lit)
			panel(v(s * 50, 12.65, z), v(1, 9, 1), steel, metal, CFrame.Angles(0, 0, -s * 0.87))
			panel(v(s * 46, 17.85, z), v(0.22, 3.3, 0.23), steel)
			panel(v(s * 46, 19.5, z), v(0.18, 0.18, 15), accent)
			panel(v(s * 46, 18.1, z), v(0.14, 0.14, 15), steel)
			panel(v(s * 50, 0.22, z), v(6, 0.035, 14.92), ink, Enum.Material.DiamondPlate)
		end
		for i = 1, 3 do
			local x = s * (17 + 15 * i)
			local h = if i == 2 then 53 else 36
			local z = -102 - i * 5
			drum(v(x, h / 2, z), 13, h, steel, true)
			drum(v(x, h - 8, z), 13.45, 10, white, true)
			for k = 0, 2 do
				drum(v(x, h - k * 1.2, z), 14, 0.66, ink, true)
			end
			drum(v(x, h - 3.6, z), 13.6, 0.42, accent, true, lit)
			drum(v(x, h + 2, z), 11, 4, ink, true)
			drum(v(x, h + 4.3, z), 10, 0.45, accent, true, lit)
			for k = -1, 1 do
				drum(v(x + k * 2, 14, z + 6.8), 1.25, 28, ink, true)
			end
		end
		for k = 0, 6 do
			local x = s * (10 + k * 8)
			local h = 30 + ((k * 19 + 11) % 27)
			panel(v(x, h / 2, -165), v(7, h, 10), steel)
			panel(v(x, h * 0.7, -159.7), v(0.6, h * 0.33, 0.6), accent)
		end
		for _, x in { 12, 38 } do
			for k = 0, 4 do
				panel(
					v(s * x, 0.24, -13 - k * 0.54),
					v(2.4, 0.035, 0.25),
					accent,
					Enum.Material.SmoothPlastic,
					CFrame.Angles(0, s * 0.27, 0)
				)
			end
		end
	end
	for _, z in { -84, -46 } do
		panel(v(0, 26, z), v(111, 0.8, 2), ink)
		panel(v(0, 31, z), v(111, 0.8, 2), steel)
		for k = -8, 8 do
			panel(
				v(k * 6.4, 28.5, z),
				v(0.52, 8, 0.72),
				steel,
				metal,
				CFrame.Angles(0, 0, if k % 2 == 0 then 0.91 else -0.91)
			)
		end
		for _, s in { -1, 1 } do
			panel(v(s * 52, 21, z), v(2.6, 20, 3), ink)
			panel(v(s * 34, 25.45, z), v(29, 0.25, 1), white, lit)
		end
	end
	return set
end
return build
