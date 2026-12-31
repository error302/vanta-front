--!strict
-- Original ZERO. A fitted rain hood under a two-piece helmet and smoked
-- visor. The continuous underlayer also closes the gap on extreme head turns.
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local metal, rubber = Enum.Material.Metal, Enum.Material.Rubber
local fabric, ceramic = Enum.Material.Fabric, Enum.Material.SmoothPlastic

return function(parts: { BasePart }, offsets: { CFrame }, bones: { string }, body: Instance?): BasePart
	local root: BasePart? = nil
	local function shell(
		name: string,
		size: Vector3,
		pose: CFrame,
		color: string,
		material: Enum.Material,
		flat: boolean?
	): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.Material, p.Color = name, size, material, Color3.fromHex(color)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = root == nil
		if not flat then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		p.Parent = root
		table.insert(parts, p)
		table.insert(offsets, cf(0, 5.32, -0.025) * pose)
		table.insert(bones, "Head")
		return p
	end
	-- The original Cyber District face, curls and visor are a single UV-mapped mesh.
	-- The rain helmet below remains available for a missing art library.
	local source = body and body:FindFirstChild("Head", true)
	if source and source:IsA("MeshPart") and source.MeshId ~= "" and source.TextureID ~= "" then
		local face = source:Clone()
		face.Anchored, face.CanCollide, face.CanQuery, face.CanTouch = true, false, false, false
		face.Color = Color3.fromHex("805543")
		face.Material = ceramic
		face:SetAttribute("VFCyberFace", true)
		root = face
		table.insert(parts, face)
		table.insert(offsets, cf(0, 5.315, -0.032) * rot(0, math.pi, 0))
		table.insert(bones, "Head")
		shell("Neck", v(0.57, 0.54, 0.55), cf(0, -0.51, 0.052), "392820", ceramic)
		shell("Fold", v(0.79, 0.263, 0.77), cf(0, -0.55, 0.045) * rot(0.06, 0, -0.11), "161B25", fabric)
		return face
	end
	local head = shell("Head", v(0.867, 1.108, 0.983), cf(0, -0.018, 0.006), "171F27", fabric)
	root = head
	shell("Neck", v(0.689, 0.404, 0.711), cf(0, -0.505, 0.061) * rot(-0.17, 0, 0), "222B33", fabric)
	shell("Fold", v(0.732, 0.182, 0.754), cf(0, -0.509, 0.033) * rot(0.17, 0, -0.13), "131A20", fabric)
	local crown = cf(0, 0.158, 0.034) * rot(0.14, 0, 0)
	shell("Cowl", v(1.067, 0.973, 1.195), crown, "27333F", ceramic)
	shell("Nape", v(0.893, 0.533, 0.41), cf(0, 0.036, 0.417) * rot(0.19, 0, 0), "202B34", rubber)
	shell("Seal", v(1.076, 0.193, 1.253), crown * cf(0, -0.057, 0), "0F161D", rubber)
	shell("Lip", v(1.075, 0.127, 1.27), crown * cf(0, 0.023, 0), "384650", metal)
	-- Keep a continuous lens under the split crimson read line. The thin
	-- upper reflection follows the lens instead of using a flat light bar.
	local glass = cf(0, 0.029, -0.365) * rot(-0.089, 0, 0)
	shell("Gasket", v(1.009, 0.425, 0.571), glass, "0A1219", rubber)
	local visor = shell("Visor", v(0.995, 0.362, 0.566), glass * cf(0, 0, -0.027), "121E28", metal)
	visor.Reflectance = 0.094
	shell("Peak", v(1.0, 0.088, 0.589), cf(0, 0.194, -0.352) * rot(0.05, 0, 0), "313F4B", ceramic)
	local mask = cf(0, -0.257, -0.346) * rot(-0.19, 0, 0)
	shell("Jaw", v(0.821, 0.547, 0.58), mask, "1B242E", fabric)
	shell("Chin", v(0.461, 0.181, 0.304), mask * cf(0, -0.146, -0.098), "34414B", ceramic)
	shell("BridgeGuard", v(0.142, 0.292, 0.128), cf(0, -0.197, -0.578) * rot(-0.17, 0, 0), "283642", metal)
	-- Nest the strip concentrically in the lens, leaving only the front arc visible.
	shell("Crimson", v(0.946, 0.116, 0.586), cf(0, 0.024, -0.396), "441926", metal)
	shell("Signal", v(0.925, 0.037, 0.601), cf(0, 0.024, -0.394), "B32637", Enum.Material.Neon)
	for _, side in { -1, 1 } do
		local lens = cf(0.317 * side, 0.097, -0.583) * rot(0, -0.45 * side, 0.094 * side)
		shell("Glint", v(0.117, 0.012, 0.019), lens, "627580", metal)
		local jaw = cf(0.213 * side, -0.242, -0.526) * rot(0, -side * 0.602, 0) * rot(-0.19, 0, side * 0.24)
		shell("Mandible", v(0.443, 0.395, 0.175), jaw, "2C3945", metal)
		for j = -1, 1 do
			shell(
				"Intake",
				v(0.183 - math.abs(j) * 0.018, 0.024, 0.019),
				jaw * cf(side * 0.028, j * 0.046, -0.081 + math.abs(j) * 0.004),
				"0A1219",
				rubber,
				true
			)
		end
		shell(
			"Cheek",
			v(0.163, 0.297, 0.383),
			cf(side * 0.378, -0.166, -0.313) * rot(-0.18, -side * 0.367, side * 0.12),
			"23303B",
			ceramic
		)
		shell("Temple", v(0.126, 0.352, 0.401), cf(side * 0.433, -0.043, 0.061), "35434D", metal)
		shell("Fastener", v(0.058, 0.056, 0.058), cf(side * 0.394, 0.063, -0.527), "87959C", metal)
	end
	return head
end
