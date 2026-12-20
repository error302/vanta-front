--!strict
-- DEV_ONLY original ZERO shell. Cut a single reusable solid at bootstrap.
local geometry = game:GetService("GeometryService")
local v = Vector3.new
local function sculpt(): BasePart
	local blank = Instance.new("Part")
	blank.Size = v(0.86, 1.06, 0.98)
	blank.Color = Color3.fromHex("242535")
	local tools: { BasePart } = {}
	-- Clip the solid to n dot position <= limit in head-local space.
	local function plane(n: Vector3, limit: number)
		local cutter = Instance.new("Part")
		cutter.Size = v(4, 4, 4)
		local center = n.Unit * (2 + limit / n.Magnitude)
		cutter.CFrame = CFrame.lookAt(center, Vector3.zero)
		table.insert(tools, cutter)
	end
	for _, side in { -1, 1 } do
		plane(v(0.41 * side, 0, -1), 0.49)
		plane(v(side, 0, -0.46), 0.493)
		plane(v(side, 0, 0.72), 0.59)
		plane(v(side, 0.8, 0), 0.628)
		plane(v(side, -0.52, 0), 0.483)
		plane(v(0.73 * side, 0.84, -0.65), 0.702)
		plane(v(0.63 * side, -0.79, -0.56), 0.61)
		plane(v(0.67 * side, 0.73, 0.68), 0.68)
	end
	plane(v(0, 0.84, -1), 0.677)
	plane(v(0, 0.81, 1), 0.668)
	plane(v(0, -0.32, -1), 0.517)
	plane(v(0, -0.86, 1), 0.549)
	local solids = geometry:SubtractAsync(blank, tools, { CollisionFidelity = Enum.CollisionFidelity.Box })
	blank:Destroy()
	for _, p in tools do
		p:Destroy()
	end
	local part = assert(solids[1], "ZERO shell empty")
	part.UsePartColor = true
	part.Color = Color3.fromHex("202833")
	part.Material = Enum.Material.SmoothPlastic
	return part
end
local ok, result = pcall(sculpt)
local prototype: BasePart
if ok then
	prototype = result
else
	warn("ZERO using low-detail shell", result)
	local block = Instance.new("Part")
	block.Size = v(0.79, 1, 0.81)
	block.Color = Color3.fromHex("202833")
	block.Material = Enum.Material.SmoothPlastic
	prototype = block
end
local function cosmetic(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
end
prototype.Name = "Head"
cosmetic(prototype)
local function create(parts: { BasePart }, offsets: { CFrame }, bones: { string }): BasePart
	local head = prototype:Clone()
	local metal, plastic = Enum.Material.Metal, Enum.Material.SmoothPlastic
	local function add(p: BasePart, offset: CFrame)
		table.insert(parts, p)
		table.insert(offsets, CFrame.new(0, 5.32, -0.025) * offset)
		table.insert(bones, "Head")
	end
	add(head, prototype.CFrame)
	-- A continuous rain shell over the angular mask. Each axis follows the
	-- authored helmet dimensions, including on clients that enforce round Balls.
	local function cap(
		name: string,
		size: Vector3,
		center: CFrame,
		color: string,
		kind: Enum.MeshType,
		material: Enum.Material?
	)
		local p = Instance.new("Part")
		cosmetic(p)
		p.Name = name
		p.Size = size
		p.CastShadow = false
		p.Color = Color3.fromHex(color)
		p.Material = material or metal
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = kind
		mesh.Parent = p
		p.Parent = head
		add(p, center)
	end
	-- Flat plates carry the silhouette; matte shell sits against metal hardware.
	local function plate(name: string, size: Vector3, center: CFrame, color: string, material: Enum.Material)
		local p = Instance.new("Part")
		cosmetic(p)
		p.Name = name
		p.Size = size
		p.CastShadow = false
		p.Color = Color3.fromHex(color)
		p.Material = material
		p.Parent = head
		add(p, center)
	end
	local tilt = CFrame.Angles(0.12, 0, 0)
	cap("Cowl", v(1.075, 0.955, 1.205), CFrame.new(0, 0.161, 0.02) * tilt, "202833", Enum.MeshType.Sphere, plastic)
	cap("Seal", v(1.09, 0.088, 1.22), CFrame.new(0, 0.122, 0.021) * tilt, "0C1016", Enum.MeshType.Cylinder, plastic)
	cap("Lip", v(1.096, 0.033, 1.224), CFrame.new(0, 0.163, 0.023) * tilt, "3B4652", Enum.MeshType.Cylinder)
	-- Jaw guard, chin stop, crown crest, nape plate and neck seal.
	plate("Jaw", v(0.37, 0.26, 0.44), CFrame.new(0, -0.24, -0.31) * CFrame.Angles(0.08, 0, 0), "202833", plastic)
	plate("Chin", v(0.3, 0.12, 0.2), CFrame.new(0, -0.4, -0.46) * CFrame.Angles(0.16, 0, 0), "3B4652", metal)
	plate("Crest", v(0.1, 0.07, 0.7), CFrame.new(0, 0.63, 0.08) * CFrame.Angles(-0.12, 0, 0), "0C1016", plastic)
	plate("Nape", v(0.58, 0.32, 0.14), CFrame.new(0, 0.03, 0.59) * CFrame.Angles(0.18, 0, 0), "202833", plastic)
	plate("Neck", v(0.56, 0.14, 0.56), CFrame.new(0, -0.56, 0.03), "0C1016", plastic)
	plate(
		"BridgeGuard",
		v(0.125, 0.215, 0.075),
		CFrame.new(0, -0.173, -0.603) * CFrame.Angles(-0.21, 0, 0),
		"141C23",
		plastic
	)
	plate(
		"Forehead",
		v(0.224, 0.168, 0.119),
		CFrame.new(0, 0.339, -0.523) * CFrame.Angles(-0.38, 0, 0),
		"111921",
		plastic
	)
	plate("Latch", v(0.132, 0.071, 0.044), CFrame.new(0, 0.343, -0.591) * CFrame.Angles(-0.38, 0, 0), "52606B", metal)
	for _, side in { -1, 1 } do
		-- Sloped mask panels leave a narrow breathing channel at the centre.
		local jaw = CFrame.new(0.177 * side, -0.238, -0.509)
			* CFrame.Angles(0, -side * 0.46, 0)
			* CFrame.Angles(-0.19, 0, side * 0.22)
		plate("Mandible", v(0.344, 0.237, 0.064), jaw, "354350", metal)
		for j = -1, 1 do
			plate(
				"Intake",
				v(0.163, 0.024, 0.016),
				jaw * CFrame.new(side * 0.025, j * 0.049, -0.036),
				"080E14",
				plastic
			)
		end
		local brow = CFrame.new(side * 0.183, 0.236, -0.526) * CFrame.Angles(0, -side * 0.34, side * 0.1)
		plate("Peak", v(0.398, 0.054, 0.163), brow, "354350", metal)
		local a, b = v(0, 0.02, -0.572), v(0.387 * side, 0.058, -0.431)
		local face = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
		local rail = Instance.new("Part")
		cosmetic(rail)
		rail.CastShadow = false
		rail.Color = Color3.fromHex("0C1016")
		rail.Name = "Brow"
		rail.Size = v((a - b).Magnitude + 0.025, 0.218, 0.088)
		rail.Parent = head
		add(rail, face)
		local visor = Instance.new("Part")
		cosmetic(visor)
		visor.CastShadow = false
		visor.Name = "Crimson"
		visor.Material = plastic
		visor.Color = Color3.fromHex("591E2B")
		visor.Size = v((a - b).Magnitude - 0.029, 0.102, 0.025)
		visor.Parent = head
		add(visor, face + v(0.016 * side, 0, -0.05))
		-- A single thin emissive read line, not a glowing whole mask.
		local signal = Instance.new("Part")
		cosmetic(signal)
		signal.CastShadow = false
		signal.Name = "Signal"
		signal.Material = Enum.Material.Neon
		signal.Color = Color3.fromHex("E53946")
		signal.Size = v((a - b).Magnitude - 0.155, 0.014, 0.018)
		signal.Parent = head
		add(signal, face + v(0.016 * side, 0, -0.066))
		local port = Instance.new("Part")
		cosmetic(port)
		port.Shape = Enum.PartType.Cylinder
		port.Name = "Temple"
		port.Material = metal
		port.Color = Color3.fromHex("3B4652")
		port.Size = v(0.066, 0.285, 0.285)
		port.Parent = head
		add(port, CFrame.new(side * 0.413, -0.008, 0.064))
		-- Cheek plate, twin side vents and a brow fastener.
		plate(
			"Cheek",
			v(0.1, 0.24, 0.3),
			CFrame.new(side * 0.4, -0.17, -0.3) * CFrame.Angles(0, side * 0.32, 0),
			"3B4652",
			metal
		)
		for i = 0, 1 do
			plate(
				"Vent",
				v(0.025, 0.07, 0.2),
				CFrame.new(side * 0.44, 0.02 - i * 0.11, 0.15) * CFrame.Angles(0, side * 0.12, 0),
				"0C1016",
				plastic
			)
		end
		plate("Fastener", v(0.05, 0.05, 0.04), CFrame.new(side * 0.36, 0.07, -0.46), "D9DFE7", metal)
	end
	return head
end
return create
