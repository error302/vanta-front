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
	part.Color = Color3.fromHex("262838")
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
	block.Color = Color3.fromHex("222632")
	prototype = block
end
local function cosmetic(p: BasePart)
	p.Anchored = true
	p.CanQuery = false
	p.CanTouch = false
	p.CanCollide = false
end
prototype.Name = "Head"
cosmetic(prototype)
local function create(parts: { BasePart }, offsets: { CFrame }, bones: { string }): BasePart
	local head = prototype:Clone()
	local function add(p: BasePart, offset: CFrame)
		table.insert(parts, p)
		table.insert(offsets, CFrame.new(0, 5.32, -0.025) * offset)
		table.insert(bones, "Head")
	end
	add(head, prototype.CFrame)
	for _, side in { -1, 1 } do
		local a, b = v(0, 0.07, -0.499), v(0.325 * side, 0.155, -0.365)
		if not ok then
			a, b = v(0, 0.07, -0.42), v(0.35 * side, 0.155, -0.42)
		end
		local rail = Instance.new("Part")
		cosmetic(rail)
		rail.CastShadow = false
		rail.Color = Color3.fromHex("090A10")
		rail.Name = "Brow"
		rail.Size = v((a - b).Magnitude + 0.025, 0.104, 0.03)
		rail.Parent = head
		local face = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
		add(rail, face)
		local visor = Instance.new("Part")
		cosmetic(visor)
		visor.CastShadow = false
		visor.Name = "Crimson"
		visor.Material = Enum.Material.Neon
		visor.Color = Color3.fromHex("FF1234")
		visor.Size = v((a - b).Magnitude + 0.014, 0.036, 0.026)
		visor.Parent = head
		add(visor, face + v(0.008 * side, 0, -0.017))
		local port = Instance.new("Part")
		cosmetic(port)
		port.Shape = Enum.PartType.Cylinder
		port.Name = "Temple"
		port.Color = Color3.fromHex("383D49")
		port.Size = v(0.066, 0.285, 0.285)
		port.Parent = head
		add(port, CFrame.new(side * 0.413, -0.008, 0.064))
	end
	return head
end
return create
