--!strict
-- DEV_ONLY ZERO. Visual layers follow the existing R15 rig without new collision.
local v = Vector3.new
local dark = Color3.fromHex("10141D")
local slate = Color3.fromHex("303D52")
local red = Color3.fromHex("F12D49")
local trim = Color3.fromHex("B2BECA")
local function dress(character: Model)
	if character:GetAttribute("VFZero") then
		return
	end
	local torso = character:FindFirstChild("UpperTorso")
	local head = character:FindFirstChild("Head")
	if not torso or not head or not torso:IsA("BasePart") or not head:IsA("BasePart") then
		return
	end
	character:SetAttribute("VFZero", true)
	local function shade(item: Instance)
		if item:IsA("Accessory") then
			for _, p in item:GetDescendants() do
				if p:IsA("BasePart") then
					p.Transparency = 1
				end
			end
		elseif item:IsA("Shirt") then
			item.ShirtTemplate = ""
		elseif item:IsA("Pants") then
			item.PantsTemplate = ""
		elseif item:IsA("ShirtGraphic") then
			item.Graphic = ""
		elseif item:IsA("BasePart") then
			item.Color = dark
		end
	end
	for _, item in character:GetChildren() do
		shade(item)
	end
	character.ChildAdded:Connect(function(item)
		if item:IsA("Accessory") or item:IsA("Clothing") or item:IsA("ShirtGraphic") then
			shade(item)
		end
	end)
	local outfit = Instance.new("Model")
	outfit.Name = "ZERO"
	local function layer(
		body: BasePart,
		offset: Vector3,
		size: Vector3,
		color: Color3,
		round: boolean?,
		roll: number?,
		light: boolean?
	)
		local p = Instance.new("Part")
		p.Name = "ZERO"
		p.Size = size
		p.Massless = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Color = color
		p.Material = if light then Enum.Material.Neon else Enum.Material.SmoothPlastic
		if round then
			p.Shape = Enum.PartType.Ball
		end
		p.CFrame = body.CFrame * CFrame.new(offset) * CFrame.Angles(0, 0, roll or 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = p
		weld.Parent = p
		p.Parent = outfit
	end
	local z = torso.Size.Z / 2
	-- The client renders the authored suit. Keep a small distant silhouette
	-- instead of replicating the entire second wardrobe under that suit.
	local folder = game.ReplicatedStorage:FindFirstChild("VF_Cyber")
	local art = folder and folder:FindFirstChild("CyberZero")
	if art and art:FindFirstChild("LowerTorso", true) and art:FindFirstChild("UpperTorso", true) then
		layer(head, v(0, 0, -head.Size.Z * 0.36), v(1.02, 0.82, 0.42), dark)
		layer(head, v(0, 0.08, -head.Size.Z * 0.36 - 0.22), v(0.87, 0.067, 0.04), red, false, 0, true)
		layer(torso, v(0, torso.Size.Y * 0.46, 0), v(1.65, 0.32, 1.31), slate, true)
		outfit.Parent = character
		return
	end
	layer(head, v(0, 0.05, 0), v(1.44, 1.45, 1.43), slate, true)
	layer(head, v(0, 0, -0.16), v(1.47, 0.82, 1.34), dark, true)
	layer(head, v(0, 0.04, -0.37), v(1.37, 0.19, 1.03), red, true, 0, true)
	layer(head, v(0, -0.32, -0.23), v(1.08, 0.66, 1.09), dark, true)
	layer(torso, v(0, 0.1, 0), torso.Size + v(0.14, 0.12, 0.14), slate)
	layer(torso, v(0, torso.Size.Y * 0.46, 0), v(1.92, 0.55, 1.58), dark, true)
	layer(torso, v(0, 0, z + 0.11), v(1.15, 1.24, 0.19), dark)
	layer(torso, v(0, 0.25, z + 0.22), v(0.62, 0.095, 0.04), red, false, 0, true)
	layer(torso, v(0, 0.065, z + 0.22), v(0.34, 0.055, 0.04), trim)
	layer(torso, v(0, 0, -z - 0.095), v(0.085, 1.28, 0.045), dark)
	for _, s in { -1, 1 } do
		local prefix = if s == 1 then "Right" else "Left"
		layer(head, v(s * 0.67, -0.04, 0), v(0.22, 0.55, 0.48), dark, true)
		layer(head, v(s * 0.75, -0.04, 0), v(0.1, 0.29, 0.27), red, true)
		layer(torso, v(s * 0.46, 0.14, -z - 0.11), v(0.66, 0.09, 0.07), if s == 1 then trim else red, false, 0.34 * s)
		for _, name in { "UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot" } do
			local limb = character:FindFirstChild(prefix .. name)
			if not limb or not limb:IsA("BasePart") then
				continue
			end
			local size = limb.Size
			if name == "UpperArm" then
				layer(limb, v(0, 0.12, 0), size * v(1.23, 1.12, 1.24), slate, true)
				layer(limb, v(0, -0.23, 0), v(size.X + 0.06, 0.14, size.Z + 0.06), if s == 1 then dark else red)
			elseif name == "LowerArm" then
				layer(limb, v(0, -0.12, 0), v(size.X + 0.035, 0.39, size.Z + 0.035), slate)
				layer(limb, v(0, -0.28, 0), v(size.X + 0.045, 0.075, size.Z + 0.045), red)
			elseif name == "Hand" then
				layer(limb, v(0, 0, 0), size * v(1.15, 1.21, 1.13), dark, true)
			elseif name == "Foot" then
				layer(limb, v(0, -size.Y * 0.34, 0), v(size.X + 0.05, 0.12, size.Z + 0.05), trim)
			else
				layer(limb, v(0, 0, -size.Z * 0.46), v(size.X * 0.79, size.Y * 0.74, 0.21), slate, true)
			end
		end
	end
	outfit.Parent = character
end
return dress
