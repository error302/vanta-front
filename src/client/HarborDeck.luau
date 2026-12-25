--!strict
-- DEV_ONLY local dock dressing. No per-frame work or imported textures.
local rgb, v = Color3.fromHex, Vector3.new
local tar, slate, sky = rgb("172028"), rgb("273545"), rgb("526476")
local ochre, amber, pearl = rgb("B69257"), rgb("CE9564"), rgb("FFE1AD")
local quality = require(script.Parent.HarborQuality)

return function(scene: Instance)
	local range = workspace:FindFirstChild("VF_Training")
	local deck = range and range:FindFirstChild("Deck")
	if not range or not deck or not deck:IsA("BasePart") then
		return
	end
	deck.Material = Enum.Material.Asphalt
	deck.Color = rgb("343E47")
	local floor = deck.Position.Y + deck.Size.Y / 2
	local rng = Random.new(721)
	local group = Instance.new("Model")
	group.Name = "WetApron"
	local function strip(
		name: string,
		x: number,
		y: number,
		z: number,
		w: number,
		d: number,
		yaw: number,
		color: Color3
	)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Color = color
		p.Size = v(w, 0.05, d)
		p.CFrame = CFrame.new(x, y - 0.025, z) * CFrame.Angles(0, yaw, 0)
		p.Parent = group
		return p
	end

	-- A flattened sphere mesh permits independent axes even on clients that
	-- enforce a uniform Ball size. Keep the footprint close to the surface.
	local function film(x: number, y: number, z: number, w: number, d: number, yaw: number, color: Color3, fade: number)
		local p = strip("Runoff", x, y + 0.025, z, w, d, yaw, color)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = v(1, 0.24, 1)
		mesh.Parent = p
		p.Transparency = fade
		p.Reflectance = if quality.low() then 0 else 0.17
	end

	local function pool(x: number, z: number, size: number, y: number, lit: boolean)
		local function offset()
			return rng:NextNumber(-0.55, 0.55) * size
		end
		local tilt = rng:NextNumber(-0.3, 0.3)
		film(x, y + 0.007, z, 4.6 * size, 2.2 * size, tilt, tar, 0.34)
		film(x + offset(), y + 0.011, z + offset(), 3.7 * size, 1.85 * size, -tilt, slate, 0.28)
		film(x + offset(), y + 0.015, z + offset(), 2.7 * size, 1.1 * size, tilt, sky, 0.54)
		film(x + 2 * size, y + 0.009, z + offset(), 1.6 * size, 0.63 * size, tilt, slate, 0.32)
		if lit then
			-- Interrupted crosswise highlights suggest rough water under each lamp.
			film(x, y + 0.018, z, 1.52 * size, 2.3 * size, 0, amber, 0.74)
			for i = -2, 2 do
				local w = rng:NextNumber(0.44, 1.34) * size
				local d = rng:NextNumber(0.055, 0.17) * size
				local shade = if i == 0 then pearl else amber
				film(x + offset() * 0.6, y + 0.023, z + i * 0.39 * size, w, d, tilt * 0.2, shade, 0.45)
			end
		end
	end

	for _, s in { -1, 1 } do
		pool(s * 6.9, -10 + s * 0.8, 1.23, floor, true)
		pool(s * 4.7, -7.5, 0.71, floor, true)
		pool(s * 17.8, -37.1, 1.52, floor, true)
		pool(s * 12.1, -27 + 3 * s, 1.6, floor, false)
		strip("Joint", s * 13.6, floor + 0.011, -35, 0.07, 92, 0, tar)
		for _, z in { -18, -46 } do
			strip("Bay", s * 15.5, floor + 0.016, z, 3.6, 0.18, 0, ochre)
			strip("Bay", s * 13.8, floor + 0.016, z - 1.7, 0.18, 3.2, 0, ochre)
		end
	end
	pool(0.6, -11.5, 1.08, floor, false)
	pool(-1.2, -17.4, 1.73, floor, false)
	pool(2.4, -29, 1.41, floor, false)
	local pad = workspace:FindFirstChildOfClass("SpawnLocation") or range:FindFirstChildOfClass("SpawnLocation")
	if pad and pad:IsA("BasePart") then
		local top = pad.Position.Y + pad.Size.Y / 2
		pad.Color = rgb("2D3841")
		pool(2.7, -3.8, 0.79, top, false)
		pool(-2.3, -2.1, 0.56, top, false)
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				strip("Caution", s * (4.94 - 0.49 * i), top + 0.016, -5.52, 0.22, 0.6, s * 0.54, ochre)
			end
		end
	end
	group.Parent = scene
end
