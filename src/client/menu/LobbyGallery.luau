--!strict
-- LOBBY-04 cinematic Dead Harbor terminal interior. Client-only lobby gallery.
-- Reuses already-imported curated meshes as distant dock silhouettes. No new
-- uploads. Poly Haven maps stay on disk; this pass uses built-in materials
-- plus the textures already present on the imported harbor model.

local LobbyGallery = {}

export type Result = {
	folder: Folder,
	lights: { Light },
	deckY: number,
	craneReused: boolean,
	warehouseReused: boolean,
}

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

local function slab(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	origin: Vector3
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cframe + origin
	p.Color = color
	p.Material = material
	p.Parent = parent
	return p
end

local function hidePart(part: BasePart)
	part.Transparency = 1
	part.CastShadow = false
	part.CanCollide = false
end

local HIDE_CORRIDOR: { [string]: boolean } = {
	Plane = true,
	["Object_0.001"] = true,
	["Object_0.0012"] = true,
	WoodenPalet_Wood_0 = true,
	WoodenPalet_Wood_02 = true,
	WoodenPalet_Wood_03 = true,
}

function LobbyGallery.Apply(parent: Folder, origin: Vector3, curated: Model?): Result
	local folder = Instance.new("Folder")
	folder.Name = "TerminalGallery"
	folder.Parent = parent

	local lights: { Light } = {}
	local craneReused = false
	local warehouseReused = false

	if curated then
		for _, item in curated:GetDescendants() do
			if item:IsA("BasePart") then
				if HIDE_CORRIDOR[item.Name] then
					hidePart(item)
				end
			end
		end
		local crane = curated:FindFirstChild("Cube.001_Material.001_0", true)
		if crane and crane:IsA("BasePart") then
			-- Imported crane is a large untextured mass. Pull it outside the
			-- dock window, darken it, and keep it as a silhouette only.
			crane.Size = Vector3.new(10.2, 8, 6)
			crane.CFrame = CFrame.new(origin + Vector3.new(0.35, 4.2, -22.4)) * CFrame.Angles(0, math.rad(8), 0)
			crane.Color = hex("07090C")
			crane.Material = Enum.Material.Metal
			crane.Reflectance = 0.02
			crane.CastShadow = false
			crane.Transparency = 0
			craneReused = true
		end
		local warehouse = curated:FindFirstChild("Cube.001_Industrial_0", true)
		if warehouse and warehouse:IsA("BasePart") then
			warehouse.Size = Vector3.new(6.6, 4.6, 8.4)
			warehouse.CFrame = CFrame.new(origin + Vector3.new(-1.2, 2.2, -21.4)) * CFrame.Angles(0, math.rad(-18), 0)
			warehouse.Color = hex("0C1014")
			warehouse.CastShadow = false
			warehouse.Transparency = 0
			warehouseReused = true
		end
	end

	-- Local gallery copies. Leave the party positions in the center unobstructed.
	if curated then
		local function freight(name: string, x: number, z: number, factor: number, yaw: number)
			local prop = curated:FindFirstChild(name, true)
			if prop and prop:IsA("BasePart") then
				prop.Size *= factor
				prop.CFrame = CFrame.new(origin + Vector3.new(x, prop.Size.Y / 2, z)) * CFrame.Angles(0, yaw, 0)
				prop.Transparency = 0
				prop.CastShadow = true
			end
		end
		freight("WoodenPalet_Wood_02", 10.3, -3.5, 1.65, 0.4)
	end
	local containers = Instance.new("Model")
	containers.Name = "DockFreight"
	containers.WorldPivot = CFrame.identity
	for i, side in { -1, 1 } do
		local cargo = slab(
			containers,
			"Cargo",
			Vector3.new(10, 11, 19),
			CFrame.new(side * 19, 5.5, -2.4) * CFrame.Angles(0, side * 0.4, 0),
			hex(if i == 1 then "7A4030" else "345464"),
			Enum.Material.Metal,
			Vector3.zero
		)
		cargo:SetAttribute("Serial", i + 4)
	end
	require(script.Parent.Parent.HarborFreight)(containers, containers)
	-- Corrugation reads at this distance, tiny stencils fight the overlay.
	for _, item in containers:GetDescendants() do
		if item:IsA("TextLabel") then
			item.Visible = false
		end
	end
	containers:ScaleTo(0.43)
	containers:PivotTo(CFrame.new(origin + Vector3.new(5, 0, -9.3)))
	containers.Parent = folder

	local concrete = hex("303C47")
	local concreteDark = hex("0F1419")
	local graphite = hex("10151B")
	local steel = hex("4A5560")
	local steelDark = hex("2A323A")
	local brushed = hex("5A6570")

	-- Weathered dark concrete floor with a brushed-steel inlay under the hero.
	local floor = slab(
		folder,
		"GalleryFloor",
		Vector3.new(36, 0.46, 28),
		CFrame.new(4.2, -0.23, -2.4),
		concrete,
		Enum.Material.Concrete,
		origin
	)
	floor.Reflectance = 0.16
	for i = -3, 3 do
		local seam = slab(
			folder,
			"FloorSeam",
			Vector3.new(0.04, 0.015, 26.2),
			CFrame.new(4.2 + i * 4.6, 0.01, -2.4),
			concreteDark,
			Enum.Material.Concrete,
			origin
		)
		seam.CastShadow = false
		seam.Transparency = 0.12
	end
	local inlay = slab(
		folder,
		"SteelInlay",
		Vector3.new(5.6, 0.03, 4.4),
		CFrame.new(5.05, 0.02, -1.15),
		hex("171E26"),
		Enum.Material.Metal,
		origin
	)
	inlay.Reflectance = 0.20
	inlay.CastShadow = false

	-- Left wall stays quiet for UI, with shallow panel seams so the room is
	-- not a blank box. Right wall carries steel variation.
	for i = 0, 5 do
		local panel = slab(
			folder,
			"LeftPanel",
			Vector3.new(0.08, 8.4, 3.6),
			CFrame.new(-9.02, 5.2, 8.2 - i * 4.3),
			hex("1A2028"),
			Enum.Material.Concrete,
			origin
		)
		panel.CastShadow = false
	end
	for i = 0, 4 do
		slab(
			folder,
			"RightRib",
			Vector3.new(0.16, 10.4, 0.22),
			CFrame.new(18.02, 5.2, 7.4 - i * 4.6),
			steel,
			Enum.Material.Metal,
			origin
		)
	end
	slab(
		folder,
		"FloorEdge",
		Vector3.new(34.4, 0.06, 0.18),
		CFrame.new(4.2, 0.04, 10.4),
		brushed,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"LeftWall",
		Vector3.new(0.7, 11.2, 28),
		CFrame.new(-9.4, 5.4, -2.4),
		graphite,
		Enum.Material.Concrete,
		origin
	)
	slab(
		folder,
		"RightWall",
		Vector3.new(0.7, 11.2, 28),
		CFrame.new(18.4, 5.4, -2.4),
		steelDark,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"Ceiling",
		Vector3.new(26.2, 0.5, 26),
		CFrame.new(4.1, 10.85, -2.4),
		hex("12151A"),
		Enum.Material.Concrete,
		origin
	)
	for i = 0, 4 do
		slab(
			folder,
			"CeilingBeam",
			Vector3.new(25.4, 0.28, 0.42),
			CFrame.new(4.1, 10.42, 6.4 - i * 4.4),
			steelDark,
			Enum.Material.Metal,
			origin
		)
	end

	-- Back wall with a large dock window offset to the right of the hero.
	slab(
		folder,
		"BackWallLeft",
		Vector3.new(8.4, 11.2, 0.7),
		CFrame.new(-4.3, 5.4, -14.6),
		graphite,
		Enum.Material.Concrete,
		origin
	)
	slab(
		folder,
		"BackWallRight",
		Vector3.new(3.4, 11.2, 0.7),
		CFrame.new(15.2, 5.4, -14.6),
		steelDark,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"BackWallSill",
		Vector3.new(12.4, 1.15, 0.7),
		CFrame.new(6.1, 0.575, -14.6),
		concreteDark,
		Enum.Material.Concrete,
		origin
	)
	slab(
		folder,
		"BackWallHead",
		Vector3.new(12.4, 1.7, 0.7),
		CFrame.new(6.1, 10.05, -14.6),
		graphite,
		Enum.Material.Concrete,
		origin
	)
	slab(
		folder,
		"WindowJambL",
		Vector3.new(0.28, 8.4, 0.34),
		CFrame.new(0.05, 5.35, -14.42),
		steel,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"WindowJambR",
		Vector3.new(0.28, 8.4, 0.34),
		CFrame.new(12.15, 5.35, -14.42),
		steel,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"WindowMullion",
		Vector3.new(0.16, 8.4, 0.22),
		CFrame.new(9.6, 5.35, -14.4),
		steel,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"WindowTransom",
		Vector3.new(12.1, 0.16, 0.22),
		CFrame.new(6.1, 8.85, -14.4),
		steel,
		Enum.Material.Metal,
		origin
	)
	local glass = slab(
		folder,
		"DockGlass",
		Vector3.new(12.05, 8.25, 0.08),
		CFrame.new(6.1, 5.35, -14.52),
		hex("3A5164"),
		Enum.Material.Glass,
		origin
	)
	glass.Transparency = 0.86
	glass.Reflectance = 0.12
	glass.CastShadow = false

	-- Exterior dock: cool sky, dark water, crane and warehouse silhouettes.
	-- Keep the sky card close so the default Roblox sky cannot wash the window.
	local sky = slab(
		folder,
		"DockSky",
		Vector3.new(42, 20, 0.4),
		CFrame.new(6, 8.2, -26.2),
		hex("34546A"),
		Enum.Material.SmoothPlastic,
		origin
	)
	sky.CastShadow = false
	local horizon = Instance.new("SurfaceGui")
	horizon.Face = Enum.NormalId.Back
	horizon.LightInfluence = 0
	horizon.Parent = sky
	local dusk = Instance.new("Frame")
	dusk.Size = UDim2.fromScale(1, 1)
	dusk.BackgroundColor3 = Color3.new(1, 1, 1)
	dusk.BorderSizePixel = 0
	dusk.Parent = horizon
	local haze = Instance.new("UIGradient")
	haze.Rotation = 90
	haze.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, hex("0B1624")),
		ColorSequenceKeypoint.new(0.48, hex("294350")),
		ColorSequenceKeypoint.new(0.79, hex("A7B5B1")),
		ColorSequenceKeypoint.new(1, hex("FFBC7A")),
	})
	haze.Parent = dusk
	for i = 1, 9 do
		local x = -3 + i * 2.1
		local height = 2.2 + (i * 13 % 7) * 0.46
		slab(
			folder,
			"Breakwater",
			Vector3.new(2, height, 1.1),
			CFrame.new(x, height / 2, -24.7),
			hex("23333A"),
			Enum.Material.Concrete,
			origin
		)
		slab(
			folder,
			"HarborLamp",
			Vector3.new(0.42, 0.09, 0.08),
			CFrame.new(x, height - 0.29, -24.1),
			hex("FFC17F"),
			Enum.Material.Neon,
			origin
		)
	end
	local water = slab(
		folder,
		"DockWater",
		Vector3.new(42, 0.4, 12),
		CFrame.new(6, -0.55, -22.4),
		hex("101820"),
		Enum.Material.Glass,
		origin
	)
	water.Reflectance = 0.28
	water.Transparency = 0.18
	slab(
		folder,
		"DockApron",
		Vector3.new(42, 0.5, 6.4),
		CFrame.new(6, -0.2, -17.6),
		hex("161A20"),
		Enum.Material.Concrete,
		origin
	)
	-- Only build the blockout when the imported dock crane is absent.
	if not craneReused then
		local ink = hex("07090C")
		slab(
			folder,
			"CraneMast",
			Vector3.new(0.72, 9.6, 0.72),
			CFrame.new(8.6, 5.4, -20.6),
			ink,
			Enum.Material.Metal,
			origin
		)
		slab(
			folder,
			"CraneBoom",
			Vector3.new(11.4, 0.42, 0.48),
			CFrame.new(4.2, 9.7, -20.6),
			ink,
			Enum.Material.Metal,
			origin
		)
		slab(
			folder,
			"CraneCounter",
			Vector3.new(2.4, 0.7, 0.7),
			CFrame.new(10.2, 9.55, -20.6),
			ink,
			Enum.Material.Metal,
			origin
		)
		slab(
			folder,
			"CraneLegL",
			Vector3.new(0.38, 6.8, 0.38),
			CFrame.new(7.3, 3.5, -20.6),
			ink,
			Enum.Material.Metal,
			origin
		)
		slab(
			folder,
			"CraneLegR",
			Vector3.new(0.38, 6.8, 0.38),
			CFrame.new(9.9, 3.5, -20.6),
			ink,
			Enum.Material.Metal,
			origin
		)
		slab(
			folder,
			"CraneCab",
			Vector3.new(1.3, 1.1, 1.1),
			CFrame.new(8.6, 8.7, -20.6),
			ink,
			Enum.Material.Metal,
			origin
		)
		slab(
			folder,
			"CraneHook",
			Vector3.new(0.12, 2.4, 0.12),
			CFrame.new(1.4, 8.3, -20.6),
			ink,
			Enum.Material.Metal,
			origin
		)
		folder:SetAttribute("CraneFallback", true)
	end
	if not warehouseReused then
		slab(
			folder,
			"DistantShed",
			Vector3.new(8.2, 4.6, 6.4),
			CFrame.new(-1.8, 2.3, -25.4),
			hex("171C22"),
			Enum.Material.Concrete,
			origin
		)
	end

	-- Extra architecture so the room reads as a terminal, not a sparse box.
	slab(
		folder,
		"LeftBase",
		Vector3.new(0.22, 0.28, 26.4),
		CFrame.new(-8.92, 0.16, -2.4),
		steelDark,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"RightBase",
		Vector3.new(0.22, 0.28, 26.4),
		CFrame.new(17.92, 0.16, -2.4),
		brushed,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"CableTray",
		Vector3.new(24.6, 0.12, 0.55),
		CFrame.new(4.1, 10.18, 2.2),
		steel,
		Enum.Material.Metal,
		origin
	)
	-- Reuse the four strip fixtures as paired lights on the two window jambs.
	for i = 0, 3 do
		local right = i >= 2
		local strip = slab(
			folder,
			"DockStrip",
			Vector3.new(0.055, 2.8, 0.07),
			CFrame.new(if right then 13.82 else -0.4, 2.15 + (i % 2) * 2.98, -14.18),
			hex(if right then "96DDF6" else "FFB567"),
			Enum.Material.Neon,
			origin
		)
		strip.CastShadow = false
		strip.Transparency = 0.29
	end
	slab(
		folder,
		"WindowFrameTop",
		Vector3.new(12.7, 0.22, 0.22),
		CFrame.new(6.1, 9.55, -14.28),
		steelDark,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"WindowFrameBot",
		Vector3.new(12.7, 0.22, 0.22),
		CFrame.new(6.1, 1.15, -14.28),
		steelDark,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"LeftBench",
		Vector3.new(3.6, 0.42, 1.15),
		CFrame.new(-5.4, 0.28, 2.6),
		steelDark,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"BenchLegL",
		Vector3.new(0.16, 0.28, 0.9),
		CFrame.new(-6.8, 0.14, 2.6),
		steel,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"BenchLegR",
		Vector3.new(0.16, 0.28, 0.9),
		CFrame.new(-4.0, 0.14, 2.6),
		steel,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"HeroColumn",
		Vector3.new(0.55, 10.2, 0.55),
		CFrame.new(13.6, 5.1, -6.4),
		steel,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"ColumnBase",
		Vector3.new(1.15, 0.22, 1.15),
		CFrame.new(13.6, 0.11, -6.4),
		brushed,
		Enum.Material.Metal,
		origin
	)
	local plinth = slab(
		folder,
		"HeroPlinth",
		Vector3.new(3.4, 0.08, 2.6),
		CFrame.new(5.05, 0.04, -1.2),
		hex("1C2228"),
		Enum.Material.Metal,
		origin
	)
	plinth.Reflectance = 0.10
	plinth.CastShadow = false

	slab(
		folder,
		"BayPaint",
		Vector3.new(4.8, 0.02, 3.6),
		CFrame.new(5.05, 0.035, -1.2),
		hex("1F2931"),
		Enum.Material.Metal,
		origin
	).CastShadow =
		false
	slab(
		folder,
		"WindowColumn",
		Vector3.new(0.42, 9.4, 0.42),
		CFrame.new(0.55, 4.7, -13.6),
		steelDark,
		Enum.Material.Metal,
		origin
	)
	slab(
		folder,
		"BackBeam",
		Vector3.new(16.4, 0.28, 0.36),
		CFrame.new(5.4, 8.55, -12.8),
		steelDark,
		Enum.Material.Metal,
		origin
	)
	local pendant = slab(
		folder,
		"HeroPendant",
		Vector3.new(0.55, 0.18, 0.55),
		CFrame.new(5.05, 8.15, -0.4),
		hex("F0C27A"),
		Enum.Material.Neon,
		origin
	)
	pendant.CastShadow = false
	pendant.Transparency = 0.12
	local pendantLight = Instance.new("PointLight")
	pendantLight.Name = "HeroPendantLight"
	pendantLight.Color = hex("F4EDE2")
	pendantLight.Brightness = 0.42
	pendantLight.Range = 12
	pendantLight.Parent = pendant
	table.insert(lights, pendantLight)

	local function practical(
		name: string,
		position: Vector3,
		color: Color3,
		brightness: number,
		range: number
	): PointLight
		local emitter =
			slab(folder, name, Vector3.new(0.18, 0.42, 0.18), CFrame.new(position), color, Enum.Material.Neon, origin)
		emitter.CastShadow = false
		emitter.Transparency = 1
		local light = Instance.new("PointLight")
		light.Name = name .. "Light"
		light.Color = color
		light.Brightness = brightness
		light.Range = range
		light.Shadows = true
		light.Parent = emitter
		table.insert(lights, light)
		return light
	end

	practical("SconceLeft", Vector3.new(0.3, 3, -3.7), hex("FFC47A"), 1.45, 9)
	practical("SconceWindow", Vector3.new(9.8, 3.4, -3.7), hex("ADD9FA"), 1.6, 9)
	practical("CeilingPractical", Vector3.new(5.1, 9.6, -0.4), hex("F4E6D0"), 0.95, 16)

	-- Shape light around the character: a tighter, higher warm key models the
	-- vest and helmet instead of flooding them, and a cool rear rim separates
	-- the olive/khaki atlas from the dark terminal window.
	local keyPart = slab(
		folder,
		"GalleryKey",
		Vector3.new(0.08, 0.08, 0.08),
		CFrame.new(1.9, 5.9, 2.7),
		hex("FFE2B8"),
		Enum.Material.SmoothPlastic,
		origin
	)
	keyPart.Transparency = 1
	keyPart.CastShadow = false
	local key = Instance.new("SpotLight")
	key.Name = "GalleryKeyLight"
	key.Face = Enum.NormalId.Front
	key.Angle = 54
	key.Range = 15
	key.Brightness = 5.4
	key.Color = hex("FFD09A")
	key.Shadows = false
	key.Parent = keyPart
	keyPart.CFrame = CFrame.lookAt(origin + Vector3.new(1.9, 5.9, 2.7), origin + Vector3.new(5.05, 3.9, -1.2))
	table.insert(lights, key)

	local rimPart = slab(
		folder,
		"GalleryRim",
		Vector3.new(0.08, 0.08, 0.08),
		CFrame.new(8.6, 5.4, -6.4),
		hex("9FCBE8"),
		Enum.Material.SmoothPlastic,
		origin
	)
	rimPart.Transparency = 1
	rimPart.CastShadow = false
	local rim = Instance.new("SpotLight")
	rim.Name = "GalleryRimLight"
	rim.Face = Enum.NormalId.Front
	rim.Angle = 48
	rim.Range = 18
	rim.Brightness = 6.4
	rim.Color = hex("7AC8F2")
	rim.Shadows = true
	rim.Parent = rimPart
	rimPart.CFrame = CFrame.lookAt(origin + Vector3.new(8.6, 5.4, -6.4), origin + Vector3.new(5, 3.2, -1.2))
	table.insert(lights, rim)

	local fillPart = slab(
		folder,
		"GalleryFill",
		Vector3.new(0.08, 0.08, 0.08),
		CFrame.new(7.6, 4.4, 1.6),
		hex("C9D4DE"),
		Enum.Material.SmoothPlastic,
		origin
	)
	fillPart.Transparency = 1
	fillPart.CastShadow = false
	local fill = Instance.new("PointLight")
	fill.Name = "GalleryFillLight"
	fill.Color = hex("C6D7E6")
	fill.Brightness = 0.42
	fill.Range = 14
	fill.Parent = fillPart
	table.insert(lights, fill)

	folder:SetAttribute("CraneReused", craneReused)
	folder:SetAttribute("WarehouseReused", warehouseReused)
	folder:SetAttribute("DeckY", origin.Y)
	return {
		folder = folder,
		lights = lights,
		deckY = origin.Y + 0.08, -- top of HeroPlinth, above the steel inlay
		craneReused = craneReused,
		warehouseReused = warehouseReused,
	}
end

return LobbyGallery
