--!strict
-- VANTA / Quay finish. Local cosmetic geometry in the existing ARC prop's
-- coordinate space. Both the field and showroom use this same mesh datum.
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local graphite, carbon, worn, amber = "364049", "161D25", "83919A", "F2A649"

return function(model: Model, mount: CFrame, scale: number): Folder
	local folder = Instance.new("Folder")
	folder.Name = "QuayFinish"
	local function trim(name: string, size: Vector3, pose: CFrame, color: string, round: boolean?)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size * scale
		part.CFrame = mount * (pose.Rotation + pose.Position * scale)
		part.Color = Color3.fromHex(color)
		part.Material = if color == carbon then Enum.Material.SmoothPlastic else Enum.Material.Metal
		if round then
			part.Shape = Enum.PartType.Cylinder
		end
		part.Anchored, part.CastShadow = true, false
		part.CanTouch, part.CanQuery, part.CanCollide = false, false, false
		part.Parent = folder
		return part
	end
	-- A broad bevel catches the sky across the top of the dark factory paint.
	for _, s in { -1, 1 } do
		local top = cf(s * 0.122, 0.224, -0.196) * rot(0, 0, -s * 0.65)
		trim("Chamfer", v(0.075, 0.038, 1.26), top, graphite)
		trim("Wear", v(0.012, 0.016, 0.56), top * cf(0, 0.019, 0.224), worn)
		trim("Cheek", v(0.031, 0.122, 0.655), cf(0.131 * s, 0.105, 0.866), graphite)
		trim("CheekEdge", v(0.039, 0.025, 0.627), cf(0.126 * s, 0.166, 0.86), "5C6872")
		trim("Cap", v(0.038, 0.295, 0.122), cf(0.13 * s, 0.013, 1.13) * rot(-0.16, 0, 0), carbon)
		trim("Inlay", v(0.019, 0.012, 0.285), cf(0.148 * s, 0.116, 0.754), amber)
		local plate = cf(0.149 * s, 0.139, -0.52)
		trim("Cover", v(0.036, 0.168, 0.566), plate, graphite)
		trim("Gasket", v(0.022, 0.071, 0.336), plate * cf(s * 0.018, 0.014, 0.012), carbon)
		local rune = trim("Signal", v(0.016, 0.018, 0.21), plate * cf(s * 0.027, 0.014, 0.022), amber)
		rune.Material = Enum.Material.Neon
		for _, z in { -0.217, 0.217 } do
			trim("Stud", v(0.024, 0.034, 0.034), plate * cf(0.018 * s, 0.013, z), worn, true)
		end
		for i = 0, 3 do
			trim("Flute", v(0.041, 0.145, 0.034), cf(0.143 * s, 0.082, -0.86 - 0.092 * i) * rot(-0.36, 0, 0), carbon)
		end
		-- Shape the lower optic pedestal without intruding on the aim axis.
		trim("Cradle", v(0.055, 0.107, 0.234), cf(0.104 * s, 0.321, 0.129), graphite)
		trim("Dial", v(0.053, 0.089, 0.089), cf(0.145 * s, 0.323, 0.163), carbon, true)
		trim("Index", v(0.014, 0.028, 0.028), cf(0.171 * s, 0.323, 0.163), worn, true)
	end
	for i = 0, 2 do
		trim(
			"Band",
			v(0.03, 0.196, 0.196),
			cf(0, 0.067, -1.346 - 0.069 * i) * rot(0, math.pi / 2, 0),
			if i == 2 then worn else graphite,
			true
		)
	end
	folder.Parent = model
	return folder
end
