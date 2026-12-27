--!strict
-- Spark field and inspection prop. The original local origin and sockets
-- stay fixed so swapping sidearms never moves the hands or effects.
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local black, rubber, slate, steel, brass = "151D25", "232B32", "384650", "65727A", "C88C48"
local metal = Enum.Material.Metal

return function(parent: Instance): Model
	local body = Instance.new("Model")
	body.Name = "Proc_Spark"
	body.WorldPivot = CFrame.identity
	local function piece(name: string, size: Vector3, frame: CFrame, color: string, kind: string?)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.CFrame, p.Size = frame, size
		p.Color = Color3.fromHex(color)
		p.Material = if color == rubber then Enum.Material.Rubber else metal
		if kind == "round" then
			p.Shape = Enum.PartType.Cylinder
		elseif kind == "curve" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		p.Parent = body
	end
	local shell = cf(0, 0.171, -0.134)
	piece("Slide", v(0.248, 0.164, 0.928), shell, slate)
	piece("Crown", v(0.163, 0.054, 0.931), shell * cf(0, 0.088, 0), black)
	piece("Frame", v(0.226, 0.152, 0.676), cf(0, 0.024, -0.022), black)
	piece("Saddle", v(0.257, 0.197, 0.373), cf(0, 0.003, 0.197) * rot(-0.14, 0, 0), rubber, "curve")
	local grip = cf(0, -0.277, 0.238) * rot(-0.24, 0, 0)
	piece("Grip", v(0.201, 0.544, 0.239), grip, black)
	piece("Wrap", v(0.254, 0.637, 0.342), grip, rubber, "curve")
	piece("Heel", v(0.244, 0.087, 0.322), grip * cf(0, -0.286, 0), slate, "curve")
	local axis = rot(0, math.pi / 2, 0)
	piece("Barrel", v(0.255, 0.104, 0.104), cf(0, 0.18, -0.704) * axis, steel, "round")
	piece("Collar", v(0.111, 0.19, 0.19), cf(0, 0.18, -0.622) * axis, slate, "round")
	piece("Muzzle", v(0.088, 0.121, 0.121), cf(0, 0.18, -0.816) * axis, black, "round")
	piece("Bridge", v(0.048, 0.155, 0.047), cf(0, -0.112, -0.154) * rot(-0.27, 0, 0), slate)
	piece("Guard", v(0.047, 0.042, 0.297), cf(0, -0.177, -0.023) * rot(-0.074, 0, 0), slate)
	piece("Tab", v(0.031, 0.093, 0.036), cf(0, -0.092, -0.039) * rot(0.26, 0, 0), rubber)
	piece("Post", v(0.041, 0.057, 0.059), cf(0, 0.309, -0.497), steel)
	for _, s in { -1, 1 } do
		piece("Bevel", v(0.075, 0.045, 0.926), shell * cf(s * 0.092, 0.088, 0) * rot(0, 0, -s * 0.72), slate)
		piece("Sight", v(0.043, 0.071, 0.075), cf(s * 0.073, 0.316, 0.223), black)
		piece("Index", v(0.018, 0.017, 0.011), cf(s * 0.073, 0.333, 0.262), brass)
		piece("Pin", v(0.021, 0.053, 0.053), cf(0.124 * s, 0.012, 0.155), steel, "round")
		piece("Recess", v(0.021, 0.067, 0.416), shell * cf(s * 0.119, 0, -0.181), black, "curve")
		piece("Inlay", v(0.012, 0.015, 0.139), shell * cf(s * 0.13, 0.005, -0.251), brass)
		for i = 0, 3 do
			local cut = shell * cf(s * 0.125, 0, 0.225 + 0.052 * i) * rot(0.36, 0, 0)
			piece("Flute", v(0.018, 0.126, 0.028), cut, black, "curve")
		end
	end
	body.Parent = parent
	return body
end
