--!strict
-- Breakwater. Contours follow the bevels already in the imported ARC-7.
-- The prop mount, recoil pivot and sight line stay in their original spaces.
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local slate, iron, nickel, rubber, dark = "3E4B53", "29343C", "788387", "171F25", "10171E"
local metal = Enum.Material.Metal

return function(model: Model, mount: CFrame, scale: number): Folder
	local folder = Instance.new("Folder")
	folder.Name = "QuayFinish"
	local function trim(name: string, size: Vector3, pose: CFrame, color: string, profile: string?)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size * scale
		part.CFrame = mount * (pose.Rotation + pose.Position * scale)
		part.Color = Color3.fromHex(color)
		part.Material = if color == rubber or color == dark then Enum.Material.Rubber else metal
		if profile == "round" then
			part.Shape = Enum.PartType.Cylinder
		elseif profile == "curve" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = part
		end
		part.Anchored, part.CastShadow = true, false
		part.CanTouch, part.CanQuery, part.CanCollide = false, false, false
		part.Parent = folder
	end
	-- One continuous rolled pad. The old full-length slab hid the tapered heel.
	trim("Comb", v(0.303, 0.14, 0.757), cf(0, 0.156, 0.872) * rot(0.037, 0, 0), rubber, "curve")
	trim("Heel", v(0.294, 0.491, 0.146), cf(0, -0.052, 1.202) * rot(-0.084, 0, 0), dark, "curve")
	for _, s in { -1, 1 } do
		local pad = cf(0.127 * s, 0.113, 0.907) * rot(0.02, 0, 0)
		trim("Inset", v(0.055, 0.129, 0.557), pad, iron, "curve")
		trim("Pin", v(0.021, 0.048, 0.048), pad * cf(s * 0.023, -0.004, 0.171), nickel, "round")
		local ridge = cf(s * 0.114, 0.215, -0.099) * rot(0, 0, -s * 0.67)
		trim("Chamfer", v(0.062, 0.038, 0.857), ridge, slate)
		trim("Rub", v(0.013, 0.012, 0.142), ridge * cf(0.008 * s, 0.016, 0.211), nickel, "curve")

		-- Keep the forged vents and lettering exposed. An inset enamel dash
		-- catches daylight without blooming over the serial mark at night.
		local panel = cf(0.141 * s, 0.146, -0.488) * rot(0.051, 0, 0)
		trim("Shoulder", v(0.067, 0.15, 0.482), panel, iron, "curve")
		trim("Recess", v(0.024, 0.063, 0.283), panel * cf(0.026 * s, 0, 0), dark, "curve")
		trim("Enamel", v(0.013, 0.015, 0.129), panel * cf(0.037 * s, 0.003, 0.031), "C8833F")
		for _, z in { -0.179, 0.179 } do
			trim("Stud", v(0.019, 0.034, 0.034), panel * cf(0.02 * s, 0, z), nickel, "round")
		end
		trim("LowerLip", v(0.047, 0.049, 0.702), cf(0.119 * s, -0.046, -0.875) * rot(-0.075, 0, 0), slate, "curve")
		for i = 0, 2 do
			local line = cf(0.129 * s, -0.027, -0.747 - 0.124 * i) * rot(-0.32, 0, 0)
			trim("Grip", v(0.047, 0.14, 0.053), line, rubber, "curve")
		end

		local seat = cf(0.122 * s, 0.334, 0.179)
		trim("Cradle", v(0.073, 0.141, 0.226), seat * rot(-0.18, 0, 0), iron, "curve")
		trim("Collar", v(0.032, 0.114, 0.114), seat * cf(s * 0.024, 0, 0), nickel, "round")
		trim("Dial", v(0.033, 0.092, 0.092), seat * cf(s * 0.04, 0, 0), dark, "round")
		trim("Index", v(0.012, 0.012, 0.055), seat * cf(s * 0.057, 0, 0) * rot(-0.74, 0, 0), nickel)
	end
	for i, color in { slate, rubber, iron } do
		trim(
			"Band",
			v(if i == 1 then 0.044 else 0.019, 0.199, 0.199),
			cf(0, 0.067, -1.295 - 0.069 * i) * rot(0, math.pi / 2, 0),
			color,
			"round"
		)
	end
	folder.Parent = model
	return folder
end
