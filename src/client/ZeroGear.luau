--!strict
-- DEV_ONLY. Local ZERO protective gear uses the existing suit pose pass.
local v, rgb = Vector3.new, Color3.fromHex
local rubber, web, shell = rgb("101A1C"), rgb("263234"), rgb("283442")
local sage, trim, alloy = rgb("394653"), rgb("626E68"), rgb("91988E")
local ember = rgb("B85A30")
local metal = Enum.Material.Metal
local woven: { [string]: boolean } = {
	Collar = true,
	Spine = true,
	Harness = true,
	Webbing = true,
	Yoke = true,
	Pouch = true,
	Keeper = true,
	Lid = true,
	ThighLoop = true,
	Forearm = true,
	HipCase = true,
	HipFlap = true,
}
local cf, rot = CFrame.new, CFrame.Angles
local dome, barrel = Enum.MeshType.Sphere, Enum.MeshType.Cylinder

local function fit(suit: Model, parts: { BasePart }, centers: { CFrame }, bones: { string })
	local bone = "UpperTorso"
	local function add(
		name: string,
		size: Vector3,
		center: CFrame,
		color: Color3,
		meshType: Enum.MeshType?,
		hard: boolean?
	)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = if woven[name]
			then Enum.Material.Fabric
			elseif color == rubber then Enum.Material.Rubber
			elseif hard and color ~= shell then metal
			else Enum.Material.SmoothPlastic
		p.Color = color
		if meshType then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = meshType
			mesh.Parent = p
		end
		p.Parent = suit
		table.insert(parts, p)
		table.insert(centers, center)
		table.insert(bones, bone)
	end
	-- A tapered frame behind four separate overlapping, rounded back plates.
	-- Keep all rear ridges below Z 0.87 to clear the holstered ARC-7.
	add("Liner", v(1.26, 1.65, 0.67), cf(0, 3.89, 0.445), rubber, dome)
	add("Spine", v(1.01, 1.23, 0.31), cf(0, 3.84, 0.536), web, dome)
	add("Handle", v(0.44, 0.14, 0.15), cf(0, 4.589, 0.53), rubber, barrel)
	add("Collar", v(1.125, 0.338, 1.125), cf(0, 4.707, 0.027) * rot(0.055, 0, 0), web, dome)
	for i = 0, 3 do
		local w = if i == 0 then 0.99 elseif i == 3 then 1.01 else 1.115
		local row = cf(0, 4.31 - i * 0.285, 0.565) * rot(-0.19, 0, 0)
		add("Lamella", v(w, 0.34, 0.495), row, if i % 2 == 0 then shell else rgb("303C3E"), barrel, true)
		add("Seam", v(w * 0.96, 0.038, 0.499), row * cf(0, -0.14, 0), rubber, barrel)
	end
	for _, s in { -1, 1 } do
		add("Harness", v(0.226, 0.25, 0.92), cf(s * 0.508, 4.433, 0.031) * rot(0.36, 0, -s * 0.36), web, dome)
		add("Yoke", v(0.15, 0.49, 0.168), cf(s * 0.46, 4.393, 0.408) * rot(-0.66, 0, s * 0.22), sage, dome)
		local strap = cf(s * 0.428, 4.083, -0.369) * rot(-0.119, -s * 0.422, -s * 0.187)
		add("Harness", v(0.148, 0.879, 0.173), strap, web, dome)
		add("Webbing", v(0.102, 0.764, 0.051), strap * cf(0, -0.019, -0.061), rubber, dome)
		add("Clip", v(0.159, 0.069, 0.074), strap * cf(0, 0.036, -0.083), trim, barrel, true)
		add("Webbing", v(0.106, 1.17, 0.056), cf(s * 0.331, 3.88, 0.777) * rot(0, s * 0.31, 0), rubber)
		add("Buckle", v(0.164, 0.148, 0.06), cf(s * 0.331, 4.146, 0.816) * rot(0, s * 0.31, 0), trim, nil, true)
		add("Slot", v(0.102, 0.057, 0.041), cf(s * 0.343, 4.146, 0.842) * rot(0, s * 0.31, 0), rubber)
		add("Clip", v(0.12, 0.048, 0.055), cf(s * 0.331, 3.503, 0.81) * rot(0, s * 0.31, 0), alloy, nil, true)
		add(
			"Chevron",
			v(0.244, 0.049, 0.024),
			cf(s * 0.095, 3.977, 0.836) * rot(0, s * 0.14, s * 0.62),
			alloy,
			nil,
			true
		)
		local pouch = cf(s * 0.553, 3.655, 0.436) * rot(-0.14, s * 0.32, s * 0.05)
		add("Pouch", v(0.291, 0.626, 0.433), pouch, web, barrel)
		add("Lid", v(0.316, 0.164, 0.466), pouch * cf(0, 0.218, 0), sage, barrel)
		add("Keeper", v(0.078, 0.288, 0.044), pouch * cf(0, 0.078, 0.224), rubber)
	end
	add("Radio", v(0.211, 0.483, 0.245), cf(-0.538, 4.243, 0.457) * rot(-0.14, 0.21, 0), rubber, nil, true)
	add("Aerial", v(0.04, 0.55, 0.04), cf(-0.614, 4.668, 0.42) * rot(-0.06, 0, 0.14), web, barrel)
	add("Band", v(0.047, 0.079, 0.047), cf(-0.64, 4.848, 0.41) * rot(-0.06, 0, 0.14), ember, barrel)
	local head = suit:FindFirstChild("Head")
	if not head or not head:GetAttribute("VFCyberFace") then
		bone = "Head"
		-- Nape guard, raised rain channels and a pivoting communications headset.
		add("Nape", v(0.81, 0.42, 0.36), cf(0, 5.22, 0.364) * rot(-0.29, 0, 0), shell, dome, true)
		add("Tensioner", v(0.463, 0.147, 0.124), cf(0, 5.315, 0.524), rubber)
		add("Adjuster", v(0.172, 0.058, 0.172), cf(0, 5.306, 0.589) * rot(math.pi / 2, 0, 0), trim, barrel, true)
		add("Dial", v(0.11, 0.062, 0.11), cf(0, 5.306, 0.61) * rot(math.pi / 2, 0, 0), web, barrel)
		-- Sit above the cowl ellipse so the recognition patch reads from the chase camera.
		local crown = cf(0, 5.788, 0.48) * rot(-0.70, 0, 0)
		add("Patch", v(0.346, 0.187, 0.052), crown, rubber)
		for i = -1, 1 do
			add("PatchBar", v(0.258, 0.022, 0.02), crown * cf(0, i * 0.048, 0.027), if i == 0 then sage else alloy)
		end
		add("Bridge", v(0.218, 0.085, 0.371), cf(0, 5.918, -0.111) * rot(-0.17, 0, 0), web, dome, true)
		for _, s in { -1, 1 } do
			add("RearBand", v(0.414, 0.103, 0.064), cf(s * 0.341, 5.311, 0.41) * rot(0, s * 0.714, 0), rubber)
			add("Bail", v(0.078, 0.301, 0.09), cf(s * 0.528, 5.367, 0.167) * rot(0.19, 0, -s * 0.193), trim, nil, true)
			add(
				"Channel",
				v(0.136, 0.105, 0.675),
				cf(s * 0.327, 5.811, 0.107) * rot(0.18, 0, s * -0.67),
				trim,
				dome,
				true
			)
			local rail = cf(s * 0.341, 5.601, 0.48) * rot(-0.21, s * 0.72, 0)
			add("NapeRail", v(0.29, 0.147, 0.078), rail, web)
			add(
				"RailFastener",
				v(0.063, 0.032, 0.063),
				rail * cf(s * 0.069, 0, 0.043) * rot(math.pi / 2, 0, 0),
				alloy,
				barrel,
				true
			)
			local ear = cf(s * 0.492, 5.216, 0.066) * rot(-0.24, 0, math.pi / 2)
			add("Cushion", v(0.485, 0.211, 0.405), ear, rubber, barrel)
			add("Receiver", v(0.449, 0.178, 0.346), ear * cf(0, -s * 0.101, 0), sage, barrel, true)
			add("Filter", v(0.261, 0.071, 0.239), ear * cf(0, -s * 0.195, 0), web, barrel, true)
			add("Bolt", v(0.086, 0.041, 0.086), ear * cf(0, -s * 0.23, 0), trim, barrel, true)
		end
	end
	for _, s in { -1, 1 } do
		local side = if s == 1 then "Right" else "Left"
		bone = side .. "UpperArm"
		local shoulder = cf(0.796 * s, 4.144, 0) * rot(0, 0, 0.22 * s)
		add("Mantle", v(0.512, 0.562, 0.635), shoulder, shell, dome, true)
		add("Scapula", v(0.519, 0.196, 0.612), shoulder * cf(0, 0.14, 0) * rot(0.09, 0, -s * 0.49), web, dome, true)
		add("ShoulderRim", v(0.532, 0.125, 0.639), shoulder * cf(0, -0.151, 0), rubber, barrel)
		add("Badge", v(0.049, 0.178, 0.264), shoulder * cf(s * 0.25, 0.043, 0), rubber)
		add("Insignia", v(0.019, 0.044, 0.159), shoulder * cf(s * 0.279, 0.043, 0) * rot(0.53, 0, 0), alloy)
		bone = side .. "LowerArm"
		local arm = cf(s * 0.932, 3.173, -0.009) * rot(0, 0, s * 0.19)
		add("Forearm", v(0.404, 0.564, 0.434), arm, web, barrel)
		add("Guard", v(0.204, 0.532, 0.397), arm * cf(s * 0.149, 0.022, 0), shell, dome, true)
		add("Cuff", v(0.428, 0.094, 0.454), arm * cf(0, -0.253, 0), rubber, barrel)
		bone = side .. "LowerLeg"
		local knee = cf(s * 0.405, 1.48, -0.227) * rot(-0.09, 0, 0)
		add("KneeShell", v(0.46, 0.54, 0.275), knee, shell, dome, true)
		add("KneeInset", v(0.27, 0.069, 0.037), knee * cf(0, 0.04, -0.133), rubber)
		bone = side .. "Foot"
		local heel = cf(s * 0.47, 0.258, 0.19)
		add("HeelCup", v(0.462, 0.25, 0.239), heel, rubber, barrel)
		add("HeelTab", v(0.21, 0.038, 0.021), heel * cf(0, 0.035, 0.119), ember)
		bone = side .. "UpperLeg"
		local hip = cf(s * 0.334, 2.343, -0.005) * rot(0, 0, s * 0.08)
		add("ThighLoop", v(0.551, 0.125, 0.628), hip, rubber, barrel)
		add("HipCase", v(0.241, 0.479, 0.48), hip * cf(s * 0.268, 0.035, 0), shell, barrel)
		add("HipFlap", v(0.259, 0.113, 0.496), hip * cf(s * 0.268, 0.207, 0), sage, barrel)
	end
end
return fit
