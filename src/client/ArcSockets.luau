--!strict
-- Cosmetic sockets, in field space. No changes to the server's ArcBuild stats.
local arc = require(game.ReplicatedStorage.shared.ArcBuild)
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local graphite, rubber, steel = "34414B", "141C22", "71808B"

return function(model: Model, mount: CFrame, scale: number, build: number, licensedArt: boolean?): Folder
	local code = if arc.valid(build) then build else 0
	local group = Instance.new("Folder")
	group.Name = "ArcSockets"
	local function part(name: string, size: Vector3, pose: CFrame, color: string, curved: boolean?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = if color == rubber then Enum.Material.Rubber else Enum.Material.Metal
		p.Color = Color3.fromHex(color)
		p.Size = size * scale
		p.CFrame = mount * (pose.Rotation + pose.Position * scale)
		if curved then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Sphere
			mesh.Parent = p
		end
		p.Parent = group
		return p
	end
	local style = arc.choice(code, 1)
	local width = if style == 2 then 0.173 else 0.122
	local tint = if style == 2 then "DBA252" else "68BDB8"
	local eye = cf(0, 0.64, 0.19)
	-- This is a visual-only imported Roblox prop. Use the existing virtual
	-- cosmetic anchor and leave all gameplay state and input unchanged.
	local variant = game.Players.LocalPlayer:GetAttribute("VFOpticArtVariant")
	local explicit = type(variant) == "number" and variant % 1 == 0 and variant >= 1 and variant <= 6
	local index = if explicit then variant else 1
	local imported = game.ReplicatedStorage:FindFirstChild(string.format("VF_Optic_Art_%02d", index))
	local cleanModel = game.ReplicatedStorage:FindFirstChild("VF_ARC7_CleanVisual")
	local cleanTemplate = if cleanModel and cleanModel:GetAttribute("ArtOnly") == true
		then cleanModel:FindFirstChildWhichIsA("MeshPart", true)
		else nil
	local original = model:FindFirstChild("ARC7") or model:FindFirstChild("TrialShell")
	local useImported = licensedArt == true
		and (style == 1 or (style == 2 and explicit))
		and imported ~= nil
		and imported:IsA("Model")
		and imported:GetAttribute("ArtOnly") == true
		and cleanTemplate ~= nil
		and original ~= nil
		and original:IsA("MeshPart")
	if
		useImported
		and imported
		and imported:IsA("Model")
		and cleanTemplate
		and cleanTemplate:IsA("MeshPart")
		and original
		and original:IsA("MeshPart")
	then
		-- The legacy ARC-7 display mesh contains baked decorative artwork.
		-- Swap its visible shell only; preserve the original game model and state.
		local clean = cleanTemplate:Clone()
		clean.Name = "CleanArcDisplay"
		clean.Anchored, clean.CanCollide, clean.CanQuery, clean.CanTouch, clean.CastShadow =
			true, false, false, false, false
		-- Bounds ratio comes from the two versions of this authored virtual mesh.
		local height = original.Size.Y * (0.245420 / 0.319760)
		clean.Size = v(original.Size.X, height, original.Size.Z)
		clean.CFrame = original.CFrame * cf(0, (height - original.Size.Y) / 2, 0)
		clean.TextureID, clean.Color, clean.Material = original.TextureID, original.Color, original.Material
		clean.Reflectance, clean.Transparency = original.Reflectance, 0
		local surface = original:FindFirstChildOfClass("SurfaceAppearance")
		if surface then
			surface:Clone().Parent = clean
		end
		clean.Parent = group
		original.Transparency = 1
		group:SetAttribute("UsesCleanDisplay", true)
		local art = imported:Clone()
		art.Name = "LicensedPrismArtwork"
		art:SetAttribute("OpticArtVariant", index)
		local _, extent = art:GetBoundingBox()
		art:ScaleTo(art:GetScale() * (0.29 * scale / math.max(0.001, extent.Y)))
		local center, _ = art:GetBoundingBox()
		local centerOffset = art:GetPivot():ToObjectSpace(center)
		-- Place the decorative overlay against the visible game-art silhouette.
		local _, artSize = art:GetBoundingBox()
		local upperEdge = mount:PointToObjectSpace(clean.Position).Y + clean.Size.Y / 2
		local artPose = mount * cf(eye.Position.X * scale, upperEdge + artSize.Y / 2, eye.Position.Z * scale)
		art:PivotTo(artPose * centerOffset:Inverse())
		for _, child in art:GetDescendants() do
			if child:IsA("BasePart") then
				child.Anchored = true
				child.CanCollide = false
				child.CanTouch = false
				child.CanQuery = false
				child.CastShadow = false
				if string.find(child.Name, "Lens", 1, true) then
					child.Name = "SightLens"
					child.Color = Color3.fromHex("B7D7D5")
					child.Material = Enum.Material.Glass
					child.Transparency = 0.85
				else
					child.Name = "Optic"
				end
			end
		end
		art.Parent = group
	else
		-- Clear center for the existing reticle. Posts land on the cast feet of
		-- the imported prop. The table preview uses exactly the same offsets.
		for _, side in { -1, 1 } do
			local x = side * width
			part("Optic", v(0.035, 0.198, 0.104), eye * cf(x, -0.043, 0), graphite)
			part("Lip", v(0.024, 0.155, 0.125), eye * cf(x + side * 0.017, -0.066, 0), rubber, true)
			part("Pivot", v(0.036, 0.036, 0.018), eye * cf(x, -0.084, 0.053), steel, true)
			part("Index", v(0.022, 0.009, 0.006), eye * cf(x, 0, 0.053), tint).Material = Enum.Material.Neon
			if style ~= 0 then
				local bevel = eye * cf(side * (width - 0.026), 0.077, 0) * rot(0, 0, side * math.pi / 4)
				part("Bevel", v(0.034, 0.099, 0.104), bevel, graphite)
			end
			if style == 2 then
				part("Foot", v(0.088, 0.049, 0.11), eye * cf(side * 0.147, -0.133, 0), graphite)
			end
		end
		if style ~= 0 then
			part("Hood", v(2 * width - 0.092, 0.032, 0.104), eye * cf(0, 0.107, 0), rubber)
			local glass = part("SightLens", v(2 * width - 0.035, 0.185, 0.012), eye * cf(0, -0.015, 0), tint)
			glass.Material, glass.Transparency = Enum.Material.Glass, 0.8
		end
	end
	model:SetAttribute("SightStyle", style)

	for slot = 2, arc.slots do
		local choice = arc.choice(code, slot)
		if choice == 0 then
			continue
		end
		local heavy = choice == 2
		local finish = if heavy then graphite else steel
		if slot == 2 or slot == 3 then
			local barrel = slot == 2
			local diameter = if heavy then 0.237 else 0.209
			local axis = cf(0, 0.067, if barrel then -1.31 else -1.49) * rot(0, math.pi / 2, 0)
			local collar = part(
				if barrel then "Barrel" else "Muzzle",
				v(if barrel then 0.133 else 0.102, diameter, diameter),
				axis,
				finish
			)
			collar.Shape = Enum.PartType.Cylinder
		elseif slot == 4 then
			local grip = cf(0, -0.182, -0.747) * rot(if heavy then -0.15 else -0.47, 0, 0)
			part("Underbarrel", v(0.167, 0.331, 0.206), grip, rubber, true)
			part("Ferrule", v(0.194, 0.088, 0.246), grip * cf(0, 0.092, 0), finish, true)
		elseif slot == 5 then
			local pad = cf(0, -0.526, -0.344) * rot(0.234, 0, 0)
			part("Magazine", v(0.257, if heavy then 0.167 else 0.106, 0.289), pad, rubber, true)
			part("Latch", v(0.259, 0.035, 0.206), pad * cf(0, 0.009, 0), finish)
		else
			local pad = cf(0, -0.058, 1.213) * rot(-0.084, 0, 0)
			part("Stock", v(0.32, 0.515, if heavy then 0.215 else 0.149), pad, rubber, true)
			part("Edge", v(0.325, 0.043, 0.159), pad * cf(0, 0.031, 0), finish, true)
		end
	end
	group.Parent = model
	return group
end
