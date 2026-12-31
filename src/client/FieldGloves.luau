--!strict
-- Wrist-space detail. Keep the original palm pivot for reload, sprint and inspect.
local v, cf, rot = Vector3.new, CFrame.new, CFrame.Angles
local leather, rubber = Enum.Material.Leather, Enum.Material.Rubber
local glove = {}

local function curve(p: BasePart)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
end

local function pad(model: Model, name: string, size: Vector3, pose: CFrame, color: string, surface: Enum.Material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, pose, Color3.fromHex(color)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = surface
	curve(p)
	p.Parent = model
	return p
end

function glove.make(side: number): Model
	local hand = Instance.new("Model")
	hand.Name = "VF_Glove"
	hand.PrimaryPart = pad(hand, "Palm", v(0.355, 0.281, 0.421), cf(), "1C242B", leather)
	pad(
		hand,
		"Gauntlet",
		v(0.33, 0.295, 0.58),
		cf(0, -0.072, 0.231) * rot(0.18, 0, 0),
		"27323A",
		Enum.Material.SmoothPlastic
	)
	pad(hand, "Cuff", v(0.365, 0.305, 0.14), cf(0, -0.095, 0.42), "141C22", rubber)
	pad(hand, "Knuckle", v(0.317, 0.116, 0.198), cf(0, 0.104, -0.052), "36414A", rubber)
	for i, reach in { 0.96, 1.04, 1, 0.84 } do
		local x = side * (i - 2.5) * 0.076
		local base = cf(x, 0.061 - (i - 2.3) ^ 2 * 0.011, -0.129 * reach) * rot(-0.44, 0, -x * 1.67)
		pad(hand, "Glove", v(0.093, 0.148, 0.224 * reach), base, "303C43", leather)
		pad(
			hand,
			"Tip",
			v(0.089, 0.14, 0.149),
			base * cf(0, -0.015, -0.102 * reach) * rot(-0.58, 0, 0),
			"182127",
			rubber
		)
	end
	pad(
		hand,
		"Thumb",
		v(0.142, 0.144, 0.264),
		cf(-side * 0.137, 0.01, -0.031) * rot(0.16, 0, side * 0.48),
		"202A31",
		leather
	)
	pad(
		hand,
		"Tip",
		v(0.117, 0.128, 0.188),
		cf(-side * 0.15, 0.043, -0.143) * rot(0.34, -side * 0.27, 0),
		"344048",
		rubber
	)
	return hand
end

function glove.finishSleeve(sleeve: Model)
	-- Replace the three long, straight sections with overlapping anatomical volumes.
	-- X runs along the forearm in the source band frame. Keep the cuff and watch rigid.
	for _, part in sleeve:GetChildren() do
		if part:IsA("Part") and part.Name == "Cuff" and part.Size.X > 0.8 then
			local z = part.Position.Z
			local forearm = z < 1.4
			part.Size = if forearm
				then v(1.94, 0.439, 0.407)
				elseif z < 2 then v(1.80, 0.497, 0.465)
				else v(2.35, 0.539, 0.514)
			part.CFrame *= rot(0, if forearm then 0.028 else -0.022, if forearm then -0.036 else 0.018)
			part.Material = Enum.Material.Fabric
			curve(part)
		end
	end
	local guard = sleeve:FindFirstChild("ForearmPlate")
	if guard and guard:IsA("BasePart") then
		guard.Size = v(0.165, 0.055, 0.66)
		guard.CFrame = cf(0, 0.19, 0.74) * rot(-0.04, 0, 0)
		guard.Material = Enum.Material.SmoothPlastic
		curve(guard)
	end
	-- Subtle tapered cuff gathers that read cleanly on mobile screens without
	-- ballooning across the bottom-left quadrant.
	for i, z in { 0.48, 0.72, 1.12, 1.48 } do
		local pose = cf(-0.008, 0, z) * rot(0.08 - 0.03 * i, if i % 2 == 0 then 0.12 else -0.09, 0)
		local width = 0.39 + 0.016 * i
		pad(
			sleeve,
			"Fold",
			v(width, width + 0.012, 0.18),
			pose,
			if i % 2 == 0 then "2C3740" else "222C34",
			Enum.Material.SmoothPlastic
		)
	end
end
return glove
