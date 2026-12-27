--!strict
-- MENU-04 isolated 3D weapon preview. Uses an original procedural silhouette
-- until the approved ARC-7 mesh is available. Never touches gameplay state.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MenuTheme = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("MenuTheme"))

local WeaponPreview = {}

export type Preview = {
	frame: ViewportFrame,
	model: Model,
	setWeapon: (weaponId: string) -> (),
	rotate: (deltaX: number, deltaY: number) -> (),
	setZoom: (delta: number) -> (),
	focusSlot: (slotName: string?) -> (),
	setLow: (low: boolean) -> (),
	tick: (dt: number) -> (),
}

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local function part(parent: Instance, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- Procedural ARC-7 style shell: compact stock, receiver, barrel shroud, optic.
-- All parts are anchored and few enough for a menu ViewportFrame.
local function buildArc(parent: Instance)
	local body = Instance.new("Model")
	local art = ReplicatedStorage:FindFirstChild("VF_Cyber")
	local folder = art and art:FindFirstChild("CyberArc")
	local mesh = folder and folder:FindFirstChild("ARC7", true)
	if mesh and mesh:IsA("MeshPart") then
		local copy = mesh:Clone()
		copy.Anchored = true
		copy.CanCollide = false
		copy.CanTouch = false
		copy.CanQuery = false
		copy.CastShadow = false
		copy.Size *= 1.32
		copy.CFrame = CFrame.Angles(0, math.pi, 0)
		copy.Parent = body
		body.Name = "ARC7"
		body.WorldPivot = CFrame.identity
		body.Parent = parent
		return body
	end
	body.Name = "Proc_Arc7"
	local dark = hex("161C26")
	local graphite = hex("2B3543")
	local steel = hex("5B6B7E")
	local polymer = hex("232830")
	local accent = hex("4FD8E8")
	local amber = hex("FFB454")
	local silver = hex("C6D0DA")
	local metal, plastic, neon = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon

	local function block(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, label: string?)
		local p = part(body, size, color, material)
		p.CFrame = at
		if label then
			p.Name = label
		end
		return p
	end
	local function tube(
		diameter: number,
		length: number,
		at: CFrame,
		color: Color3,
		material: Enum.Material?,
		label: string?
	)
		local p = part(body, Vector3.new(length, diameter, diameter), color, material)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = at * CFrame.Angles(0, math.pi / 2, 0)
		if label then
			p.Name = label
		end
		return p
	end

	-- Receiver, lower and handguard.
	block(Vector3.new(0.3, 0.24, 1.02), CFrame.new(0, 0.04, 0.02), graphite, metal)
	block(Vector3.new(0.29, 0.2, 0.58), CFrame.new(0, -0.14, 0.2), dark, metal)
	block(Vector3.new(0.26, 0.22, 0.9), CFrame.new(0, 0.02, -1.02), dark, metal, "Barrel")
	block(Vector3.new(0.13, 0.05, 0.92), CFrame.new(0, 0.17, -1.02), steel, metal)
	block(Vector3.new(0.2, 0.06, 0.5), CFrame.new(0, -0.1, -0.62), graphite, metal)
	-- Barrel, shroud, muzzle and front sight.
	tube(0.11, 0.72, CFrame.new(0, 0.04, -1.72), steel, metal, "Barrel")
	block(Vector3.new(0.2, 0.2, 0.5), CFrame.new(0, 0.04, -1.45), graphite, metal)
	tube(0.16, 0.2, CFrame.new(0, 0.04, -2.12), dark, metal, "Muzzle")
	block(Vector3.new(0.1, 0.12, 0.1), CFrame.new(0, 0.06, -1.6), steel, metal)
	block(Vector3.new(0.05, 0.14, 0.06), CFrame.new(0, 0.2, -1.55), dark, metal)
	-- Top rail teeth.
	for i = 0, 2 do
		block(Vector3.new(0.14, 0.035, 0.1), CFrame.new(0, 0.2, -0.52 - i * 0.15), steel, metal)
	end
	-- Optic with one restrained emissive lens.
	block(Vector3.new(0.14, 0.08, 0.34), CFrame.new(0, 0.23, -0.08), dark, metal, "Optic")
	tube(0.15, 0.36, CFrame.new(0, 0.33, -0.1), graphite, metal, "Optic")
	tube(0.12, 0.02, CFrame.new(0, 0.33, -0.29), accent, neon)
	tube(0.1, 0.02, CFrame.new(0, 0.33, 0.09), dark, plastic)
	-- Charging handle and ejection port.
	block(Vector3.new(0.1, 0.06, 0.22), CFrame.new(0.17, 0.1, 0.5), steel, metal)
	block(Vector3.new(0.02, 0.09, 0.22), CFrame.new(0.155, 0.05, 0.05), dark, plastic)
	-- Curved magazine, grip and trigger guard.
	local mag = CFrame.new(0, -0.36, 0.24) * CFrame.Angles(-0.18, 0, 0)
	block(Vector3.new(0.2, 0.44, 0.26), mag, polymer, plastic, "Magazine")
	block(
		Vector3.new(0.19, 0.3, 0.25),
		mag * CFrame.new(0, -0.34, 0.06) * CFrame.Angles(-0.28, 0, 0),
		polymer,
		plastic,
		"Magazine"
	)
	block(Vector3.new(0.21, 0.05, 0.28), mag * CFrame.new(0, -0.52, 0.12) * CFrame.Angles(-0.28, 0, 0), steel, metal)
	local grip = CFrame.new(0, -0.34, 0.5) * CFrame.Angles(-0.32, 0, 0)
	block(Vector3.new(0.18, 0.44, 0.22), grip, polymer, plastic)
	block(Vector3.new(0.19, 0.05, 0.23), grip * CFrame.new(0, -0.24, 0), steel, metal)
	block(Vector3.new(0.04, 0.16, 0.05), CFrame.new(0, -0.3, 0.08), steel, metal)
	block(Vector3.new(0.04, 0.04, 0.3), CFrame.new(0, -0.37, 0.2), steel, metal)
	block(Vector3.new(0.04, 0.1, 0.05), CFrame.new(0, -0.32, 0.34), steel, metal)
	block(Vector3.new(0.035, 0.1, 0.04), CFrame.new(0, -0.28, 0.18) * CFrame.Angles(0.2, 0, 0), dark, metal)
	-- Stock tube, cheek rest, butt pad and sling loop.
	tube(0.1, 0.5, CFrame.new(0, 0.02, 0.78), steel, metal, "Stock")
	block(Vector3.new(0.26, 0.3, 0.5), CFrame.new(0, -0.02, 1.02), polymer, plastic, "Stock")
	block(Vector3.new(0.2, 0.08, 0.4), CFrame.new(0, 0.16, 0.96), polymer, plastic)
	block(Vector3.new(0.24, 0.34, 0.08), CFrame.new(0, -0.02, 1.3), dark, plastic, "Stock")
	block(Vector3.new(0.05, 0.12, 0.05), CFrame.new(-0.15, -0.1, 1.24), silver, metal)
	-- Asymmetric cyan seam and a small amber status dot.
	block(Vector3.new(0.02, 0.09, 0.46), CFrame.new(-0.16, 0.04, -0.5), accent, neon)
	block(Vector3.new(0.04, 0.04, 0.04), CFrame.new(0.15, -0.08, 0.42), amber, neon)
	-- Canted foregrip and handguard vents.
	block(
		Vector3.new(0.12, 0.28, 0.16),
		CFrame.new(0, -0.24, -0.9) * CFrame.Angles(0.14, 0, 0),
		polymer,
		plastic,
		"Underbarrel"
	)
	for _, side in { -1, 1 } do
		block(Vector3.new(0.02, 0.06, 0.18), CFrame.new(side * 0.13, 0.03, -0.82), dark, plastic)
	end
	body.Parent = parent
	return body
end

-- Procedural marksman rifle: long fluted barrel, large optic, bolt handle,
-- bipod and a skeleton stock. Named parts match the Gunsmith slot focus so the
-- inspection sheet can highlight Optic, Muzzle, Barrel, Underbarrel, Magazine
-- and Stock. Every part is anchored and menu-only.
local function buildSniper(parent: Instance)
	local body = Instance.new("Model")
	body.Name = "Proc_Zenith"
	local dark = hex("151B23")
	local graphite = hex("2A3440")
	local steel = hex("586A7C")
	local polymer = hex("222831")
	local accent = hex("4FD8E8")
	local amber = hex("FFB454")
	local silver = hex("C4CED8")
	local metal, plastic, neon = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon

	local function block(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, label: string?)
		local p = part(body, size, color, material)
		p.CFrame = at
		if label then
			p.Name = label
		end
		return p
	end
	local function tube(
		diameter: number,
		length: number,
		at: CFrame,
		color: Color3,
		material: Enum.Material?,
		label: string?
	)
		local p = part(body, Vector3.new(length, diameter, diameter), color, material)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = at * CFrame.Angles(0, math.pi / 2, 0)
		if label then
			p.Name = label
		end
		return p
	end

	-- Receiver and chassis.
	block(Vector3.new(0.28, 0.26, 1.16), CFrame.new(0, 0.03, 0.04), graphite, metal)
	block(Vector3.new(0.25, 0.17, 0.86), CFrame.new(0, -0.16, 0.14), dark, metal)
	block(Vector3.new(0.22, 0.06, 1.0), CFrame.new(0, 0.18, -0.02), steel, metal)
	-- Fluted barrel and handguard.
	block(Vector3.new(0.24, 0.2, 0.78), CFrame.new(0, 0.0, -0.9), dark, metal, "Barrel")
	for _, side in { -1, 1 } do
		block(Vector3.new(0.02, 0.07, 0.62), CFrame.new(side * 0.125, 0.02, -0.9), steel, metal)
	end
	tube(0.095, 1.35, CFrame.new(0, 0.045, -1.62), steel, metal, "Barrel")
	tube(0.12, 0.3, CFrame.new(0, 0.045, -1.35), graphite, metal)
	tube(0.155, 0.24, CFrame.new(0, 0.045, -2.32), dark, metal, "Muzzle")
	for i = -1, 1 do
		block(Vector3.new(0.2, 0.035, 0.05), CFrame.new(0, 0.045 + i * 0.045, -2.35), steel, metal)
	end
	-- Bipod.
	for _, side in { -1, 1 } do
		block(
			Vector3.new(0.035, 0.5, 0.04),
			CFrame.new(side * 0.12, -0.34, -1.02) * CFrame.Angles(0, 0, side * 0.38),
			steel,
			metal,
			"Underbarrel"
		)
		block(Vector3.new(0.08, 0.035, 0.12), CFrame.new(side * 0.21, -0.57, -1.02), dark, plastic)
	end
	block(Vector3.new(0.1, 0.08, 0.16), CFrame.new(0, -0.16, -1.0), graphite, metal, "Underbarrel")
	-- Large optic: rings, tube, turrets and a single emissive lens.
	block(Vector3.new(0.16, 0.1, 0.86), CFrame.new(0, 0.25, -0.04), dark, metal, "Optic")
	for _, z in { -0.34, 0.24 } do
		block(Vector3.new(0.21, 0.2, 0.07), CFrame.new(0, 0.34, z), graphite, metal, "Optic")
	end
	tube(0.19, 0.82, CFrame.new(0, 0.35, -0.05), graphite, metal, "Optic")
	tube(0.22, 0.1, CFrame.new(0, 0.35, -0.48), dark, metal, "Optic")
	tube(0.175, 0.03, CFrame.new(0, 0.35, -0.53), accent, neon)
	tube(0.16, 0.03, CFrame.new(0, 0.35, 0.38), dark, plastic)
	block(Vector3.new(0.07, 0.09, 0.09), CFrame.new(0, 0.48, -0.05), steel, metal)
	block(Vector3.new(0.09, 0.07, 0.07), CFrame.new(0.12, 0.35, -0.05), steel, metal)
	-- Bolt handle and ejection port.
	block(Vector3.new(0.05, 0.05, 0.2), CFrame.new(0.19, 0.09, 0.26) * CFrame.Angles(0, 0.35, 0), silver, metal)
	tube(0.04, 0.08, CFrame.new(0.19, 0.09, 0.37), dark, plastic)
	block(Vector3.new(0.02, 0.1, 0.28), CFrame.new(0.145, 0.03, 0.2), dark, plastic)
	-- Magazine, grip and trigger.
	local mag = CFrame.new(0, -0.38, 0.2) * CFrame.Angles(-0.1, 0, 0)
	block(Vector3.new(0.2, 0.4, 0.28), mag, polymer, plastic, "Magazine")
	block(Vector3.new(0.22, 0.05, 0.3), mag * CFrame.new(0, -0.22, 0.02), steel, metal)
	local grip = CFrame.new(0, -0.35, 0.56) * CFrame.Angles(-0.3, 0, 0)
	block(Vector3.new(0.17, 0.42, 0.22), grip, polymer, plastic)
	block(Vector3.new(0.18, 0.05, 0.23), grip * CFrame.new(0, -0.23, 0), steel, metal)
	block(Vector3.new(0.04, 0.04, 0.28), CFrame.new(0, -0.29, 0.2), steel, metal)
	block(Vector3.new(0.035, 0.09, 0.045), CFrame.new(0, -0.24, 0.24) * CFrame.Angles(0.2, 0, 0), dark, metal)
	-- Skeleton stock: cheek riser, rails, butt pad and monopod.
	tube(0.09, 0.46, CFrame.new(0, 0.03, 0.78), steel, metal, "Stock")
	block(Vector3.new(0.24, 0.08, 0.5), CFrame.new(0, 0.16, 0.86), polymer, plastic, "Stock")
	block(Vector3.new(0.05, 0.26, 0.62), CFrame.new(-0.1, -0.02, 0.95), graphite, metal, "Stock")
	block(Vector3.new(0.05, 0.26, 0.62), CFrame.new(0.1, -0.02, 0.95), graphite, metal, "Stock")
	block(Vector3.new(0.24, 0.4, 0.1), CFrame.new(0, -0.06, 1.34), dark, plastic, "Stock")
	block(Vector3.new(0.18, 0.06, 0.34), CFrame.new(0, -0.22, 1.18), polymer, plastic)
	block(Vector3.new(0.05, 0.14, 0.05), CFrame.new(0, -0.32, 1.28), silver, metal)
	-- Restrained team accents.
	block(Vector3.new(0.02, 0.08, 0.5), CFrame.new(-0.15, 0.03, -0.44), accent, neon)
	block(Vector3.new(0.04, 0.04, 0.04), CFrame.new(0.14, -0.1, 0.42), amber, neon)
	body.Parent = parent
	return body
end

-- Procedural Spark sidearm shell. Clearly marked as a placeholder.
local function buildSpark(parent: Instance)
	local body = Instance.new("Model")
	body.Name = "Proc_Spark"
	local dark = hex("161C26")
	local graphite = hex("2B3543")
	local steel = hex("5B6B7E")
	local polymer = hex("232830")
	local accent = hex("4FD8E8")
	local amber = hex("FFB454")
	local metal, plastic, neon = Enum.Material.Metal, Enum.Material.SmoothPlastic, Enum.Material.Neon

	local function block(size: Vector3, at: CFrame, color: Color3, material: Enum.Material?)
		part(body, size, color, material).CFrame = at
	end
	local function tube(diameter: number, length: number, at: CFrame, color: Color3, material: Enum.Material?)
		local p = part(body, Vector3.new(length, diameter, diameter), color, material)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = at * CFrame.Angles(0, math.pi / 2, 0)
	end

	block(Vector3.new(0.26, 0.22, 0.95), CFrame.new(0, 0.18, -0.15), graphite, metal)
	block(Vector3.new(0.22, 0.16, 0.7), CFrame.new(0, 0.02, 0), dark, metal)
	local grip = CFrame.new(0, -0.28, 0.24) * CFrame.Angles(-0.24, 0, 0)
	block(Vector3.new(0.22, 0.55, 0.3), grip, polymer, plastic)
	block(Vector3.new(0.23, 0.06, 0.31), grip * CFrame.new(0, -0.3, 0), steel, metal)
	tube(0.07, 0.26, CFrame.new(0, 0.18, -0.7), steel, metal)
	tube(0.09, 0.08, CFrame.new(0, 0.18, -0.82), dark, metal)
	-- Trigger guard and trigger.
	block(Vector3.new(0.04, 0.14, 0.05), CFrame.new(0, -0.12, -0.16), steel, metal)
	block(Vector3.new(0.04, 0.04, 0.26), CFrame.new(0, -0.18, -0.04), steel, metal)
	block(Vector3.new(0.035, 0.08, 0.04), CFrame.new(0, -0.12, -0.06) * CFrame.Angles(0.2, 0, 0), dark, metal)
	-- Sights and a single status accent.
	block(Vector3.new(0.04, 0.06, 0.05), CFrame.new(0, 0.31, -0.5), steel, metal)
	for _, side in { -1, 1 } do
		block(Vector3.new(0.04, 0.05, 0.04), CFrame.new(side * 0.07, 0.31, 0.18), steel, metal)
	end
	block(Vector3.new(0.02, 0.04, 0.36), CFrame.new(0.13, 0.18, -0.2), accent, neon)
	block(Vector3.new(0.05, 0.05, 0.05), CFrame.new(0, 0.28, 0.26), amber, neon)
	body.Parent = parent
	return body
end

-- Choose an original procedural shell for a kit id. Sniper ids share the
-- marksman model, sidearm ids the sidearm, everything else the ARC-7 pattern.
local function buildWeapon(id: string, parent: Instance): Model
	if id == "side_01" or id == "side_02" then
		return buildSpark(parent)
	elseif string.sub(id, 1, 3) == "sr_" then
		return buildSniper(parent)
	end
	return buildArc(parent)
end

-- The lobby and bench share the same cosmetic primary. Never clone gameplay tools.
local catalog = require(ReplicatedStorage.shared.TrialArsenal)
local arc = require(ReplicatedStorage.shared.ArcBuild)
function WeaponPreview.primary(parent: Instance, id: string, code: number): Model
	local body = buildWeapon(id, parent)
	local kind = catalog.get(id).kind
	body.Name = "PrimaryPreview"
	body:SetAttribute("WeaponId", id)
	body:SetAttribute("Build", if id == "ar_01" then code else 0)
	local function trim(name: string, size: Vector3, at: CFrame, color: string)
		local p = part(body, size, hex(color), Enum.Material.Metal)
		p.Name = name
		p.CFrame = at
		return p
	end
	local v, cf = Vector3.new, CFrame.new
	local mesh = body:FindFirstChild("ARC7")
	if mesh and mesh:IsA("MeshPart") then
		if kind == "SMG" then
			mesh.Size *= v(1, 1, 0.76)
		elseif kind == "LMG" then
			trim("Drum", v(0.53, 0.68, 0.68), cf(0, -0.37, -0.34), "354048").Shape = Enum.PartType.Cylinder
		elseif kind == "SHOTGUN" then
			for i = 1, 6 do
				trim("Rib", v(0.35, 0.33, 0.068), cf(0, -0.11, -0.85 - i * 0.1), "394047")
			end
		end
		if catalog.get(id).quiet then
			trim(
				"Shroud",
				v(0.46, 0.2, 0.2),
				cf(0, 0.09, -mesh.Size.Z / 2 - 0.2) * CFrame.Angles(0, math.pi / 2, 0),
				"273039"
			).Shape =
				Enum.PartType.Cylinder
		end
	end
	if id == "ar_01" then
		if mesh and mesh:IsA("MeshPart") then
			-- buildArc scales the imported mesh around its center.
			require(script.Parent.Parent.ArcFinish)(body, cf(v(0, 0.02, 0.1627) * 1.32), 1.32)
		end
		local optic = arc.choice(code, 1)
		if optic ~= 0 then
			local width = if optic == 1 then 0.34 else 0.51
			local glass =
				trim("Sight", v(width, 0.25, 0.04), cf(0, 0.47, 0.19), if optic == 1 then "61CCE0" else "FBB565")
			glass.Material = Enum.Material.Glass
			glass.Transparency = 0.25
			for _, side in { -1, 1 } do
				trim("Frame", v(0.048, 0.34, 0.21), cf(side * width / 2, 0.435, 0.19), "3B464C")
			end
			trim("Hood", v(width + 0.046, 0.05, 0.21), cf(0, 0.62, 0.19), "75848B")
		end
		local offsets = {
			[2] = cf(0, 0.07, -1.41),
			[3] = cf(0, 0.07, -1.94),
			[4] = cf(0, -0.32, -1.03),
			[5] = cf(0, -0.59, -0.32),
			[6] = cf(0, 0, 1.82),
		}
		local sizes = {
			[2] = v(0.32, 0.3, 0.44),
			[3] = v(0.27, 0.27, 0.36),
			[4] = v(0.16, 0.41, 0.2),
			[5] = v(0.26, 0.16, 0.37),
			[6] = v(0.27, 0.52, 0.13),
		}
		for slot, at in offsets do
			local choice = arc.choice(code, slot)
			if choice > 0 then
				trim(
					arc.nodes[slot],
					sizes[slot] * (if choice == 1 then 1 else 1.18),
					at,
					if choice == 1 then "6D797E" else "313C46"
				)
			end
		end
	end
	return body
end

WeaponPreview.buildArc = buildArc
WeaponPreview.buildSpark = buildSpark
WeaponPreview.buildSniper = buildSniper
WeaponPreview.buildWeapon = buildWeapon
function WeaponPreview.New(parent: Instance, size: UDim2): Preview
	local frame = Instance.new("ViewportFrame")
	frame.Name = "WeaponPreview"
	frame.Size = size
	frame.BackgroundColor3 = hex(MenuTheme.Color.Backdrop)
	frame.BorderSizePixel = 0
	frame.Ambient = Color3.fromRGB(118, 128, 142)
	frame.LightColor = Color3.fromRGB(255, 236, 210)
	frame.LightDirection = Vector3.new(-0.4, -0.8, -0.6)
	frame.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, MenuTheme.Radius.Tile)
	corner.Parent = frame
	local world = Instance.new("WorldModel")
	world.Name = "PreviewWorld"
	world.Parent = frame
	local camera = Instance.new("Camera")
	camera.Name = "PreviewCamera"
	camera.FieldOfView = 36
	camera.Parent = frame
	frame.CurrentCamera = camera
	local rig = Instance.new("Model")
	rig.Name = "Rig"
	rig.Parent = world
	local current: Model? = buildWeapon("ar_01", rig)
	local yaw, pitch, distance = 1.22, -0.12, 4.2
	local targetDistance = 4.2
	local focusOffset = Vector3.zero
	local targetFocus = Vector3.zero
	local highlight = Instance.new("Highlight")
	highlight.Name = "VF_AttachmentHighlight"
	highlight.FillColor = Color3.fromRGB(255, 165, 45)
	highlight.FillTransparency = 0.85
	highlight.OutlineColor = Color3.fromRGB(255, 165, 45)
	highlight.OutlineTransparency = 0.1
	highlight.Enabled = false
	highlight.Parent = rig
	local slotPresets: { [string]: { offset: Vector3, distance: number, partName: string } } = {
		OPTIC = { offset = Vector3.new(0, 0.28, 0), distance = 3.0, partName = "Optic" },
		MUZZLE = { offset = Vector3.new(-0.95, 0.06, 0), distance = 3.1, partName = "Muzzle" },
		BARREL = { offset = Vector3.new(-0.55, 0.06, 0), distance = 3.3, partName = "Barrel" },
		UNDERBARREL = { offset = Vector3.new(-0.42, -0.22, 0), distance = 3.2, partName = "Underbarrel" },
		MAGAZINE = { offset = Vector3.new(0.14, -0.34, 0), distance = 3.2, partName = "Magazine" },
		STOCK = { offset = Vector3.new(0.65, 0.02, 0), distance = 3.4, partName = "Stock" },
	}
	local auto = 0
	local low = false
	local length = 4.4

	local function apply()
		if not current then
			return
		end
		local pivot = CFrame.Angles(pitch, yaw, 0)
		current:PivotTo(pivot)
		local bounds = frame.AbsoluteSize
		local aspect = math.max(0.45, bounds.X / math.max(1, bounds.Y))
		local fit = length / (2 * aspect * math.tan(math.rad(camera.FieldOfView * 0.5)))
		local eye = distance * math.max(1, fit / 3.5)
		local target = Vector3.new(0, -0.02, 0) + focusOffset
		camera.CFrame = CFrame.lookAt(Vector3.new(focusOffset.X * 0.65, 0.3 + focusOffset.Y * 0.65, eye), target)
	end

	local preview: Preview
	preview = {
		frame = frame,
		model = current :: Model,
		tick = function(_dt: number) end,
		setWeapon = function(weaponId: string)
			if current then
				current:Destroy()
			end
			current = buildWeapon(weaponId, rig)
			preview.model = current
			length = current:GetExtentsSize().Z * 1.13
			distance = if weaponId == "side_01" or weaponId == "side_02"
				then 3.3
				elseif string.sub(weaponId, 1, 3) == "sr_" then 5.2
				else 4.2
			targetDistance = distance
			focusOffset = Vector3.zero
			targetFocus = Vector3.zero
			highlight.Adornee = nil
			highlight.Enabled = false
			auto = 0
			apply()
		end,
		rotate = function(deltaX: number, deltaY: number)
			yaw += deltaX * 0.012
			pitch = math.clamp(pitch + deltaY * 0.008, -0.75, 0.75)
			auto = 0
			apply()
		end,
		setZoom = function(delta: number)
			targetDistance = math.clamp(targetDistance + delta * 0.01, 2.4, 6.5)
			distance = targetDistance
			apply()
		end,
		focusSlot = function(slotName: string?)
			local spec = if slotName then slotPresets[string.upper(slotName)] else nil
			if not spec then
				targetFocus = Vector3.zero
				targetDistance = 4.2
				highlight.Adornee = nil
				highlight.Enabled = false
				return
			end
			targetFocus = spec.offset
			targetDistance = spec.distance
			auto = 0
			local targetPart = if current then current:FindFirstChild(spec.partName, true) else nil
			if targetPart and targetPart:IsA("BasePart") then
				highlight.Adornee = targetPart
				highlight.Enabled = true
			else
				highlight.Adornee = current
				highlight.Enabled = current ~= nil
			end
		end,
		setLow = function(state: boolean)
			low = state
			frame.Ambient = if low then Color3.fromRGB(185, 185, 185) else Color3.fromRGB(118, 128, 142)
		end,
	}
	apply()

	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(apply)
	-- Pointer drag rotates the model. Touch drag works without stealing taps.
	local dragging = false
	local last = Vector2.zero
	frame.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = true
			last = Vector2.new(input.Position.X, input.Position.Y)
			input.Changed:Connect(function()
				if
					input.UserInputState == Enum.UserInputState.End
					or input.UserInputState == Enum.UserInputState.Cancel
				then
					dragging = false
				end
			end)
		end
	end)
	frame.InputChanged:Connect(function(input: InputObject)
		local isPointer = input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch
		if not dragging or not isPointer then
			return
		end
		local point = Vector2.new(input.Position.X, input.Position.Y)
		local delta = point - last
		last = point
		if delta.Magnitude > 0 then
			preview.rotate(delta.X, delta.Y)
		end
	end)
	frame.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			dragging = false
		end
	end)

	preview.tick = function(dt: number)
		local dirty = false
		local lerpAlpha = 1 - math.exp(-dt * 10)
		if math.abs(targetDistance - distance) > 0.005 then
			distance += (targetDistance - distance) * lerpAlpha
			dirty = true
		end
		if (targetFocus - focusOffset).Magnitude > 0.005 then
			focusOffset = focusOffset:Lerp(targetFocus, lerpAlpha)
			dirty = true
		end
		if highlight.Enabled and not low then
			highlight.OutlineTransparency = 0.08 + math.sin(os.clock() * 4.2) * 0.14
		end
		if not dragging and not low then
			auto += dt
			if auto > 2.4 then
				yaw += dt * 0.35
				dirty = true
			end
		end
		if dirty then
			apply()
		end
	end
	return preview
end

return WeaponPreview
