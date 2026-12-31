--!strict
-- MENU-03 cinematic staging facility. Client-only placeholder scene built from
-- original primitives. It uses no uploaded assets and no gameplay state.
-- A low graphics preset replaces drift and idle animation with a static view.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MobileLayout = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("MobileLayout"))
local MenuTheme = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("MenuTheme"))

local LobbyStage = {}
-- Stage the operator above the playable deck, away from world geometry.
local origin = Vector3.new(0, 420, 0)

export type Stage = {
	folder: Folder,
	operator: string,
	turn: (number) -> (),
	mount: (number) -> (),
	update: (dt: number, destination: string, slot: Frame?) -> (),
	setOperator: (operatorId: string, accent: string) -> (),
	setParty: (members: { Player }) -> (),
	setLow: (low: boolean) -> (),
	destroy: () -> (),
}

local function hex(value: string): Color3
	return Color3.fromHex(value)
end

-- PLAY/OPERATORS cameras share the 3D viewport with the menu chrome. Reserve
-- the Roblox inset, top bar, optional stacked nav and footer so the helmet
-- stays below the navigation and the boots stay above the footer.
local function chromeFractions(viewport: Vector2, destination: string): (number, number)
	local inset = GuiService:GetGuiInset()
	local safeH = math.max(200, viewport.Y - inset.Y)
	local chrome = MenuTheme.ChromeLayout(viewport.X, safeH)
	local topBar = chrome.topBar
	local stackedNav = not chrome.wide
	local stackedPlay = destination == "play" and viewport.X < 620
	-- Helmet mesh sits above the Head bone. Reserve extra top pixels so the
	-- crown stays below the navigation instead of clipping the header.
	local topPx = inset.Y + 6 + topBar + (if stackedNav then chrome.navH + 8 else 0) + 38
	if stackedPlay then
		-- Stacked nav already consumes the extra header. Keep a little more
		-- helmet gap; the briefing stays on the left so the face remains visible.
		topPx += 22
	end
	if destination == "operators" then
		-- OPERATORS keeps a page title and BACK under the tab bar. Drop the
		-- figure so the helmet stays below that chrome on desktop and narrow.
		topPx += if stackedNav then 64 else 36
	end
	local bottomPx = math.max(68, math.round(viewport.Y * 0.14))
	if stackedPlay then
		bottomPx = math.max(bottomPx, 72)
	end
	return topPx / math.max(1, viewport.Y), bottomPx / math.max(1, viewport.Y)
end

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cframe + origin
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function glow(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3): Part
	local p = block(parent, name, size, cframe, color, Enum.Material.Neon)
	return p
end

-- The curated interior already replaces the exterior. Build the legacy
-- harbor only when it can actually be seen or the mounted art is absent.
local function exterior(folder: Folder, galleryOn: boolean, lights: { PointLight }): ParticleEmitter
	local concrete = hex("3A3F46")
	local concreteDark = hex("2C3138")
	-- Weathered concrete floor: offset slabs with alternating tone and seams.
	local floorY = 0
	for ix = -3, 0 do
		for iz = -4, 3 do
			local tone = if (ix + iz) % 2 == 0 then concrete else concreteDark
			local slab = block(
				folder,
				"Floor",
				Vector3.new(11.6, 1, 9.6),
				CFrame.new(ix * 11.8 + 6.0, floorY - 0.5 + ((ix * 7 + iz * 3) % 5) * 0.008, iz * 9.8 - 9),
				tone,
				Enum.Material.Concrete
			)
			slab.Reflectance = 0.2
			slab.Color = tone:Lerp(concreteDark, math.abs(math.sin(ix * 1.3 + iz * 2.1)) * 0.35)
		end
	end
	-- Drain grates and painted guide lanes add scale and depth.
	for i = -3, 1 do
		block(
			folder,
			"LaneStripe",
			Vector3.new(0.22, 0.02, 16),
			CFrame.new(-9.2 + i * 4.6, 0.012, -2.5),
			hex("6B5B3E"),
			Enum.Material.SmoothPlastic
		)
	end
	block(folder, "Drain", Vector3.new(30, 0.04, 0.9), CFrame.new(0, 0.02, 5.4), hex("14181E"), Enum.Material.Metal)
	-- Deterministic puddles: flat glass discs with high reflectance so the warm
	-- practicals streak across the deck like the approved render.
	for i = 1, 20 do
		local x = -28 + (i * 7.3) % 52
		local z = -24 + (i * 11.7) % 48
		local radius = 0.9 + (i % 5) * 0.42
		local puddle = block(
			folder,
			"Puddle",
			Vector3.new(0.012, radius, radius * (0.55 + (i % 3) * 0.18)),
			CFrame.new(x, 0.018, z) * CFrame.Angles(0, i * 0.7, math.pi / 2),
			hex("1B2730")
		)
		puddle.Shape = Enum.PartType.Cylinder
		puddle.Material = Enum.Material.Glass
		puddle.Reflectance = 0.35
		puddle.Transparency = 0.25
	end

	-- Open berth. All coordinates are local to the isolated preview deck.
	local function steelwork(
		name: string,
		x: number,
		y: number,
		z: number,
		w: number,
		h: number,
		d: number,
		tint: string
	)
		return block(folder, name, Vector3.new(w, h, d), CFrame.new(x, y, z), hex(tint), Enum.Material.Metal)
	end
	local water = steelwork("Basin", 58, -1.5, -56, 94, 1, 150, "1D3644")
	water.Material = Enum.Material.Glass
	water.Reflectance = 0.16
	for i = 1, 38 do
		local x = 31 + math.sin(i * 4.8) * 18
		local ripple = steelwork("Wake", x, -0.68, -16 - (i * 11) % 31, 1 + (i % 6), 0.03, 0.13, "4E7C82")
		ripple.Transparency = 0.58
	end
	for i = -6, 6 do
		local h = 4 + (i * 17) % 7
		steelwork("Terminal", i * 12, h / 2 - 1, -72, 12, h, 13, "384958")
		steelwork("Eaves", i * 12, h - 1, -72, 12, 0.34, 14, "24303A")
		for j = -1, 1 do
			steelwork("Shutter", i * 12 + j * 3.7, 1.3, -65.37, 3, 3, 0.18, "233343")
			if h >= 7 and j == 0 then
				glow(
					folder,
					"Clerestory",
					Vector3.new(2.2, 0.46, 0.1),
					CFrame.new(i * 12, h - 2, -65.3),
					hex(if i % 3 == 0 then "C7A36A" else "6F8992")
				)
			end
		end
		-- Fewer, shorter warm strips: the terminal reads as lit, not a wall of orange bars.
		if i % 2 == 0 then
			glow(folder, "PierLight", Vector3.new(2.4, 0.13, 0.08), CFrame.new(i * 12, 2, -65.4), hex("B78242"))
		end
	end
	for _, x in { -19, 22, 51 } do
		local z = if x == 22 then -44 else -59
		local function truss(ax: number, ay: number, bx: number, by: number, w: number)
			local a = Vector3.new(x + ax, ay, z)
			local b = Vector3.new(x + bx, by, z)
			block(
				folder,
				"Truss",
				Vector3.new(w, w, (a - b).Magnitude),
				CFrame.lookAt((a + b) / 2, b),
				hex("7A5638"),
				Enum.Material.Metal
			)
		end
		for _, side in { -1, 1 } do
			truss(side * 6, -1, side * 2, 15, 0.94)
			truss(0, 19, side * 13, 11, 0.16)
			truss(side * 6, 1, -side * 3, 10, 0.34)
		end
		steelwork("Bridge", x, 11, z, 32, 1.2, 2.6, "8A5E3A")
		steelwork("Mast", x, 15, z, 1.1, 9, 1.6, "94673F")
		steelwork("Cab", x - 3, 12.6, z, 4, 2, 3, "39414A")
		glow(folder, "CabWindow", Vector3.new(2.4, 0.42, 0.1), CFrame.new(x - 3, 12.8, z + 1.55), hex("D8A65C"))
		for _, dx in { -1, 1 } do
			truss(-10 + dx, 11, -10 + dx, 6, 0.1)
		end
		steelwork("Spreader", x - 10, 6, z, 4, 0.5, 1, "8E6742")
		glow(folder, "Beacon", Vector3.new(0.38, 0.3, 0.38), CFrame.new(x, 19.9, z), hex("C7563F"))
	end
	for _, side in { -1 } do
		local x = 5 + side * 13
		for layer = 0, (if side < 0 then 1 else 0) do
			local y = 2.2 + layer * 4.45
			local tint = if layer == 1 then "3D5965" elseif side == 1 then "984938" else "50605F"
			steelwork("Freight", x, y, -9, 13, 4.4, 5, tint)
			for i = -9, 9 do
				steelwork("Rib", x + i * 0.67, y, -6.47, 0.22, 4, 0.16, tint)
			end
			for _, dy in { -2.09, 2.09 } do
				steelwork("Sill", x, y + dy, -6.42, 13, 0.19, 0.25, "29353B")
			end
		end
	end
	-- The gallery owns its own key/fill/rim lighting. Do not stack the legacy softboxes.
	if not galleryOn then
		for _, side in { -1, 1 } do
			local fill = steelwork("Softbox", 5 + side * 4, 5, 4, 0.1, 0.1, 0.1, "14191B")
			fill.Transparency = 1
			local light = Instance.new("PointLight")
			light.Color = hex(if side < 0 then "FFD6A1" else "97D5FF")
			light.Range = 12
			light.Brightness = 0.85
			light.Parent = fill
			table.insert(lights, light)
		end
	end
	-- The offshore feeder reuses the original harbor hull and fittings.
	local ship = Instance.new("Model")
	ship.Name = "LobbyFeeder"
	require(script.Parent.Parent.HarborHorizon)(ship, true)
	for _, part in ship:GetDescendants() do
		if part:IsA("BasePart") then
			part.Size *= 0.43
			part.CFrame = CFrame.new(origin + Vector3.new(-5, -0.65, -28) + part.Position * 0.43) * part.CFrame.Rotation
			-- Pull the feeder into the dusk palette instead of bright container hues.
			part.Color = part.Color:Lerp(hex("33404B"), 0.28)
		end
	end
	ship.Parent = folder
	-- Mooring edge, amber lamp towers and soft specular patches.
	for i = 0, 9 do
		local z = -39 + i * 6
		local bumper = steelwork("QuayCoping", 11.65, 0.18, z, 0.55, 0.36, 5.8, "88816B")
		bumper.Material = Enum.Material.Concrete
		local bollard = steelwork("Bollard", 10.9, 0.51, z, 0.62, 1.02, 0.62, "28313A")
		bollard.Shape = Enum.PartType.Cylinder
		bollard.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
		for j = 0, 2 do
			local stripe = block(
				folder,
				"EdgeStripe",
				Vector3.new(0.58, 0.026, 0.64),
				CFrame.new(11.65, 0.371, z + j * 1.55 - 2) * CFrame.Angles(0, 0.36, 0),
				hex("252A30")
			)
			stripe.CastShadow = false
		end
	end
	for _, position in { Vector3.new(-4, 0, -33), Vector3.new(10.2, 0, -22), Vector3.new(-9, 0, -17) } do
		steelwork("Mast", position.X, 5.9, position.Z, 0.26, 11.8, 0.26, "343F46")
		for _, side in { -1, 1 } do
			steelwork("LampArm", position.X + side * 0.85, 11.6, position.Z, 1.8, 0.2, 0.24, "37424B")
			local emitter = glow(
				folder,
				"Flood",
				Vector3.new(0.76, 0.18, 0.66),
				CFrame.new(position.X + side * 1.43, 11.4, position.Z),
				hex("FFE1AC")
			)
			local light = Instance.new("PointLight")
			light.Color = emitter.Color
			light.Range = 17
			light.Brightness = 1.05
			light.Parent = emitter
			table.insert(lights, light)
		end
		for i = 1, 7 do
			local wet = block(
				folder,
				"WetGlint",
				Vector3.new(0.45 + (i % 3) * 0.3, 0.012, 1.8 + i * 0.28),
				CFrame.new(position.X + math.sin(i * 2.3) * 0.8, 0.017, position.Z + i * 0.73),
				hex("977D50")
			)
			wet.Transparency = 0.7 + i * 0.025
			wet.Reflectance = 0.28
		end
	end
	-- Rain lives only in the lobby scene. Avoid particle work on Low.
	local nozzle = steelwork("LobbyRain", 5, 13, 2, 26, 0.05, 29, "273844")
	nozzle.Transparency = 1
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Squash = NumberSequence.new(-2.5)
	rain.Size = NumberSequence.new(0.36)
	rain.Transparency = NumberSequence.new(0.73)
	rain.Color = ColorSequence.new(hex("B7CAD7"))
	rain.Rate = 170
	rain.Lifetime = NumberRange.new(0.4, 0.55)
	rain.Speed = NumberRange.new(38, 46)
	rain.Acceleration = Vector3.new(-10, -10, 0)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Parent = nozzle
	return rain
end

function LobbyStage.Build(): Stage
	local folder = Instance.new("Folder")
	folder.Name = "VF_LobbyStage"
	folder.Parent = workspace
	-- Curated harbor environment (owner-approved private import). It is
	-- cloned from an isolated Workspace group; disabling the config restores
	-- the procedural stage without touching the map.
	local lobbyEnv =
		require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("LobbyEnvironment"))
	local galleryOn = lobbyEnv.InteriorGallery == true
	local curatedMounted = false
	if lobbyEnv.Enabled then
		local assets = ReplicatedStorage:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
			or workspace:FindFirstChild("VF_CuratedHarborAssets_DEV_ONLY")
		local source = assets and assets:FindFirstChild("CuratedHarborLobby")
		if source and source:IsA("Model") then
			local curated = source:Clone()
			curated.Name = "CuratedHarbor"
			curated:SetAttribute("CuratedAssetId", lobbyEnv.AssetId)
			curated:ScaleTo(curated:GetScale() * lobbyEnv.Scale)
			curated:PivotTo(CFrame.new(origin + Vector3.new(lobbyEnv.OffsetX, lobbyEnv.OffsetY, lobbyEnv.OffsetZ)))
			for _, item in curated:GetDescendants() do
				if item:IsA("BasePart") then
					item.Anchored = true
					item.CanCollide = false
					item.CanTouch = false
					item.CanQuery = false
					item.CastShadow = true
				end
			end
			curated.Parent = folder
			curatedMounted = true
			folder:SetAttribute("CuratedHarbor", true)
			local plane = curated:FindFirstChild("Plane", true)
			if plane and plane:IsA("BasePart") then
				folder:SetAttribute("DeckY", plane.Position.Y + plane.Size.Y * 0.5)
			end
		end
	end
	local lighting = {
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		Brightness = Lighting.Brightness,
		ClockTime = Lighting.ClockTime,
		FogColor = Lighting.FogColor,
		FogEnd = Lighting.FogEnd,
		FogStart = Lighting.FogStart,
		EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
		EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
		ExposureCompensation = Lighting.ExposureCompensation,
	}
	-- Owner-approved harbor direction: blue-gray dusk, warm practicals, wet
	-- surfaces. Hold ambient and exposure down so the lamps and saturated
	-- harbor steel do not flatten the scene or wash out the operator.
	Lighting.Ambient = hex("3A4654")
	Lighting.OutdoorAmbient = hex("465462")
	Lighting.Brightness = 1.35
	Lighting.ClockTime = 18.35
	Lighting.FogColor = hex("243140")
	Lighting.FogStart = 42
	Lighting.FogEnd = 190
	Lighting.EnvironmentDiffuseScale = 0.28
	Lighting.EnvironmentSpecularScale = 0.78
	Lighting.ExposureCompensation = -0.08

	local graphite = hex("1A2029")
	local amber = hex("FFB454")
	local cyan = hex("4FD8E8")
	local lights: { PointLight } = {}
	local displays: { { label: TextLabel, part: BasePart, text: string } } = {}

	-- Soft ambient contact under the feet, including at minimum shadow quality.
	for i = 1, 4 do
		local shadow = block(
			folder,
			"Contact",
			Vector3.new(0.05, 1.4 + i * 0.37, 1.1 + i * 0.24),
			CFrame.new(5, if galleryOn then 0.057 + (5 - i) * 0.0015 else 0.025 + i * 0.003, -1.2) * CFrame.Angles(0, 0, math.pi / 2),
			hex("050B12")
		)
		shadow.Shape = Enum.PartType.Cylinder
		shadow.Transparency = 0.76
	end
	local rain = if curatedMounted and galleryOn then nil else exterior(folder, galleryOn, lights)
	local gearScenery = Instance.new("Folder")
	gearScenery.Name = "GearScenery"
	-- Equipment racks and displays on the right side behind the operator.
	for i = 0, 2 do
		local z = -16 + i * 4.4
		block(
			gearScenery,
			"Rack",
			Vector3.new(2.2, 4.6, 1.4),
			CFrame.new(13.6, 2.3, z),
			hex("161D28"),
			Enum.Material.Metal
		)
		block(
			gearScenery,
			"RackCase",
			Vector3.new(1.6, 1.3, 0.24),
			CFrame.new(13.0, 3.3, z - 0.72),
			hex("26303E"),
			Enum.Material.Metal
		)
		local screen = block(
			gearScenery,
			"DisplayPanel",
			Vector3.new(2.4, 1.4, 0.18),
			CFrame.new(-13.4, 4.4 + i * 0.2, z),
			hex("0B2530"),
			Enum.Material.SmoothPlastic
		)
		glow(
			gearScenery,
			"DisplayEdge",
			Vector3.new(2.46, 0.06, 0.06),
			CFrame.new(-13.4, 5.13 + i * 0.2, z - 0.1),
			cyan
		)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Right
		gui.CanvasSize = Vector2.new(240, 140)
		gui.Parent = screen
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.fromScale(1, 1)
		label.Font = Enum.Font.Code
		label.TextSize = 20
		label.TextColor3 = cyan
		label.TextWrapped = true
		label.Text = "VANTA FRONT\nBAY 02 // READY"
		label.Parent = gui
		table.insert(displays, { label = label, part = screen, text = "" })
	end
	-- Restrained dust motes: a few anchored neon specks instead of particles.
	local motes: { BasePart } = {}
	local moteAnchors: { CFrame } = {}
	for i = 1, if curatedMounted and galleryOn then 0 else 10 do
		local anchor = CFrame.new(math.sin(i * 2.3) * 8, 2 + (i % 5) * 0.9, -8 + math.cos(i * 1.7) * 4)
		local mote = glow(folder, "Mote", Vector3.new(0.05, 0.05, 0.05), anchor, if i % 3 == 0 then amber else cyan)
		-- Round specks read as dust; cubes can look like stray UI squares.
		mote.Shape = Enum.PartType.Ball
		mote.Transparency = 0.55
		table.insert(motes, mote)
		table.insert(moteAnchors, anchor)
	end

	-- Operator placeholder rig. R15-like proportions, replaceable by the
	-- canonical rig through attachRig when the approved mesh is in the place.
	local rig = Instance.new("Model")
	rig.Name = "OperatorPreview"
	rig.Parent = folder
	local rigRoot = Instance.new("Part")
	rigRoot.Name = "RigRoot"
	rigRoot.Anchored = true
	rigRoot.CanCollide = false
	rigRoot.CanTouch = false
	rigRoot.CanQuery = false
	rigRoot.CastShadow = false
	rigRoot.Transparency = 1
	rigRoot.Size = Vector3.new(2, 5, 1)
	rigRoot.Parent = rig
	local pieces: { { part: BasePart, offset: CFrame } } = {}
	local function limb(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material?): BasePart
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Parent = rig
		table.insert(pieces, { part = p, offset = offset })
		return p
	end
	local jacket = hex("2B323C")
	local jacketLight = hex("3B4452")
	local trouser = hex("1D232C")
	local skin = hex("D9B59A")
	local accentPart =
		limb("Visor", Vector3.new(0.62, 0.14, 0.1), CFrame.new(0, 4.72, -0.42), amber, Enum.Material.Neon)
	limb("LeftLeg", Vector3.new(0.62, 2.2, 0.66), CFrame.new(-0.42, 1.15, 0), trouser)
	limb("RightLeg", Vector3.new(0.62, 2.2, 0.66), CFrame.new(0.42, 1.15, 0), trouser)
	limb("LeftBoot", Vector3.new(0.66, 0.42, 0.86), CFrame.new(-0.42, 0.21, -0.08), hex("12161C"))
	limb("RightBoot", Vector3.new(0.66, 0.42, 0.86), CFrame.new(0.42, 0.21, -0.08), hex("12161C"))
	limb("LowerTorso", Vector3.new(1.32, 0.8, 0.78), CFrame.new(0, 2.62, 0), jacket)
	limb("UpperTorso", Vector3.new(1.46, 1.32, 0.82), CFrame.new(0, 3.68, 0), jacketLight)
	limb("ChestPlate", Vector3.new(0.8, 0.62, 0.14), CFrame.new(0, 3.8, -0.45), hex("1E2632"), Enum.Material.Metal)
	limb("Backpack", Vector3.new(0.94, 1.16, 0.44), CFrame.new(0, 3.72, 0.62), hex("202833"), Enum.Material.Metal)
	limb("LeftUpperArm", Vector3.new(0.46, 1.24, 0.5), CFrame.new(-0.98, 3.9, 0), jacket)
	limb("RightUpperArm", Vector3.new(0.46, 1.24, 0.5), CFrame.new(0.98, 3.9, 0), jacket)
	limb("LeftLowerArm", Vector3.new(0.42, 1.08, 0.46), CFrame.new(-1.0, 2.86, -0.04), jacketLight)
	limb("RightLowerArm", Vector3.new(0.42, 1.08, 0.46), CFrame.new(1.0, 2.86, -0.04), jacketLight)
	limb("LeftGlove", Vector3.new(0.4, 0.42, 0.44), CFrame.new(-1.0, 2.26, -0.06), hex("141920"))
	limb("RightGlove", Vector3.new(0.4, 0.42, 0.44), CFrame.new(1.0, 2.26, -0.06), hex("141920"))
	limb("Head", Vector3.new(0.78, 0.86, 0.8), CFrame.new(0, 4.78, 0), skin)
	limb("Hair", Vector3.new(0.86, 0.36, 0.88), CFrame.new(0, 5.18, 0.02), hex("141A22"))
	limb("Headset", Vector3.new(0.94, 0.22, 0.2), CFrame.new(0, 4.86, 0.34), hex("2A3340"), Enum.Material.Metal)
	-- Held DEV_ONLY ARC-7 silhouette at the right hip.
	limb(
		"PropBody",
		Vector3.new(0.2, 0.28, 1.5),
		CFrame.new(1.08, 2.62, -0.52) * CFrame.Angles(-0.5, 0.12, 0.1),
		hex("1B2432"),
		Enum.Material.Metal
	)
	limb(
		"PropCell",
		Vector3.new(0.1, 0.1, 0.5),
		CFrame.new(1.08, 2.82, -0.9) * CFrame.Angles(-0.5, 0.12, 0.1),
		cyan,
		Enum.Material.Neon
	)

	local galleryLights: { Light } = {}
	local floorDetails: { [BasePart]: number } = {}
	local weatherReady: RBXScriptConnection? = nil
	if galleryOn then
		local curated = folder:FindFirstChild("CuratedHarbor")
		local gallery = require(script.Parent.LobbyGallery).Apply(
			folder,
			origin,
			if curated and curated:IsA("Model") then curated else nil
		)
		galleryLights = gallery.lights
		floorDetails = gallery.floorDetails
		-- Recessed berth lights on the two loading frames. Lit geometry
		-- carries the color split even when local lighting is disabled.
		for _, side in { -1, 1 } do
			local upright = CFrame.new(5 + side * 3.8, 4.25, -6.3)
			local tint = hex(if side == 1 then "76DFFF" else "FFAA47")
			block(gallery.folder, "DockPost", Vector3.new(0.35, 8.5, 0.38), upright, hex("1A2633"), Enum.Material.Metal)
			block(gallery.folder, "Channel", Vector3.new(0.18, 4.9, 0.06), upright * CFrame.new(0, -0.04, 0.21), hex("070D13"))
			for _, level in { -1.55, 0, 1.55 } do
				glow(gallery.folder, "BerthLamp", Vector3.new(0.075, 1.37, 0.04), upright * CFrame.new(0, level, 0.25), tint)
			end
			for i = 0, 2 do
				block(gallery.folder, "Caution", Vector3.new(0.32, 0.11, 0.04),
					upright * CFrame.new(0, -2.68 - i * 0.23, 0.20) * CFrame.Angles(0, 0, side * 0.46), tint)
			end
		end
		folder:SetAttribute("DeckY", gallery.deckY)
		folder:SetAttribute("InteriorGallery", true)
		-- Keep the fabric legible even when Low disables all local lamps, but
		-- hold ambient down so the terminal stays deep and the key/rim sculpt
		-- the operator instead of washing the olive atlas into flat grey.
		local function lightGallery()
			local flatLighting = folder:GetAttribute("LowGraphics") == true
			Lighting.Ambient = hex(if flatLighting then "C7D0D6" else "92979A")
			Lighting.OutdoorAmbient = hex(if flatLighting then "B7C7D4" else "9DADB9")
			Lighting.Brightness = 2.25
			Lighting.ClockTime = 17.2
			Lighting.FogColor = hex("16232F")
			Lighting.FogStart = 30
			Lighting.FogEnd = 92
			Lighting.EnvironmentDiffuseScale = 0.44
			Lighting.EnvironmentSpecularScale = 0.84
			Lighting.ExposureCompensation = if flatLighting then 0.61 else 0.47
		end
		folder:GetAttributeChangedSignal("LowGraphics"):Connect(lightGallery)
		lightGallery()
		-- HarborStorm may finish initializing after the lobby. Save its match
		-- values once, then restore the gallery until this stage is destroyed.
		if not workspace:FindFirstChild("VF_Port") then
			weatherReady = workspace.ChildAdded:Connect(function(child)
				if child.Name ~= "VF_Port" then
					return
				end
				if weatherReady then
					weatherReady:Disconnect()
					weatherReady = nil
				end
				lighting.Ambient = Lighting.Ambient
				lighting.OutdoorAmbient = Lighting.OutdoorAmbient
				lighting.Brightness = Lighting.Brightness
				lighting.ClockTime = Lighting.ClockTime
				lighting.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale
				lighting.EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale
				lighting.ExposureCompensation = Lighting.ExposureCompensation
				lightGallery()
			end)
		end
		local existingGrade = Lighting:FindFirstChild("VF_LobbyGrade")
		if existingGrade then
			existingGrade:Destroy()
		end
		local grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "VF_LobbyGrade"
		grade.TintColor = Color3.fromRGB(255, 245, 230)
		grade.Saturation = -0.03
		grade.Contrast = 0.035
		grade.Brightness = 0.036
		grade.Parent = Lighting
	end
	local deckY = if typeof(folder:GetAttribute("DeckY")) == "number"
		then folder:GetAttribute("DeckY") :: number
		else origin.Y
	local deck = Vector3.new(origin.X, deckY, origin.Z)
	local base = CFrame.new(deck) * CFrame.new(5.0, 0, -1.2) * CFrame.Angles(0, math.rad(-26), 0)
	local preview = require(script.Parent.ZeroPreview)
	-- Match the wearable rig, even when the separate human study is available.
	local fieldDraw = preview(folder, base, "op_zero", false, true)
	local partyPreview = require(script.Parent.PartyPreview).new(folder, base)
	local drawZero = fieldDraw or require(script.Parent.HumanZeroPreview)(folder, base, "op_zero", false, true)
	if not folder:GetAttribute("ZeroPreview") then
		folder:SetAttribute("ZeroPreview", if fieldDraw then "field" else "fallback")
	end
	folder:SetAttribute("DeckY", deckY)
	local previews: { [string]: typeof(drawZero) } = { op_zero = drawZero }
	local activePreview = drawZero
	local usingFieldRig = false
	local cam = workspace.CurrentCamera
	local elapsed = 0
	local low = false
	local inspect = 0
	local accentColor = amber

	local rotation = 0
	local showBench = false
	local function poseRig(t: number, animate: boolean, dt: number?)
		local step = dt or 1 / 60
		if activePreview then
			activePreview(usingFieldRig and not showBench, t, animate, rotation)
		end
		if usingFieldRig then
			return
		end
		local rigCFrame = base
		if animate then
			local breath = math.sin(t * 1.7)
			local sway = math.sin(t * 0.52)
			local shift = math.clamp(math.sin(t * 0.31) * 1.4, -1, 1)
			rigCFrame = base * CFrame.new(sway * 0.16, breath * 0.02, 0) * CFrame.Angles(0, 0.14 * sway, 0.012 * shift)
			-- Occasional equipment inspection: right forearm lifts toward the visor.
			local cycle = t % MenuTheme.Motion.InspectCycle
			local inspectTarget = if cycle > 3.2 and cycle < 5.6 then 1 else 0
			inspect += (inspectTarget - inspect) * (1 - math.exp(-4.5 * step))
			rigCFrame = rigCFrame * CFrame.Angles(0, 0, 0)
		else
			-- 0.2 per 60 Hz frame expressed as a frame-rate independent decay.
			inspect *= 0.8 ^ (step * 60)
		end
		rigCFrame *= CFrame.Angles(0, rotation, 0)
		rigRoot.CFrame = rigCFrame
		for _, item in pieces do
			local offset = item.offset
			local name = item.part.Name
			if animate then
				local breath = math.sin(t * 1.7)
				if
					name == "UpperTorso"
					or name == "ChestPlate"
					or name == "Backpack"
					or name == "Head"
					or name == "Hair"
					or name == "Headset"
					or name == "Visor"
				then
					offset = offset * CFrame.new(0, breath * 0.035, 0)
				end
				if name == "Head" or name == "Hair" or name == "Headset" or name == "Visor" then
					offset = offset * CFrame.Angles(0, math.sin(t * 0.37) * 0.12, 0)
				end
				if name == "RightLowerArm" or name == "RightGlove" then
					offset = offset
						* CFrame.new(0, 0.34 * inspect, 0.42 * inspect)
						* CFrame.Angles(-1.15 * inspect, 0.35 * inspect, 0)
				end
				if name == "PropBody" or name == "PropCell" then
					offset = offset
						* CFrame.new(0, 0.2 * inspect, 0.16 * inspect)
						* CFrame.Angles(-0.32 * inspect, 0, 0)
				end
			end
			item.part.CFrame = rigCFrame * offset
		end
	end

	local tweenService = game:GetService("TweenService")
	local player = game:GetService("Players").LocalPlayer
	local weaponPreview = require(script.Parent.WeaponPreview)
	local bench = Instance.new("Folder")
	bench.Name = "SteelBench"
	local center = CFrame.new(2.45, 4, 4.8)
	local function steel(name: string, size: Vector3, x: number, y: number, z: number, color: string)
		return block(bench, name, size, center * CFrame.new(x, y, z), hex(color), Enum.Material.Metal)
	end
	steel("Worktop", Vector3.new(11, 0.22, 3.6), 0, -1.25, 0, "333D48")
	steel("Plinth", Vector3.new(3.65, 0.09, 0.78), 0, -1.09, 0, "141A22")
	for _, x in { -1.18, 1.15 } do
		steel("Support", Vector3.new(0.11, 0.96, 0.2), x, -0.57, 0, "606975")
		steel("Cradle", Vector3.new(0.19, 0.12, 0.42), x, -0.14, 0, "1A232B")
		steel("Inlay", Vector3.new(0.13, 0.035, 0.22), x, -0.82, 0, "EBAF41")
	end
	for i = -18, 18 do
		steel("Groove", Vector3.new(0.015, 0.01, 3.5), i * 0.28, -1.14, 0, "131921")
	end
	local lamp = Instance.new("PointLight")
	lamp.Color = hex("FFE1BA")
	lamp.Range = 10
	lamp.Brightness = 1.5
	local emitter = steel("TaskLight", Vector3.one * 0.1, -1, 1.9, 1.2, "FFFFFF")
	emitter.Transparency = 1
	lamp.Parent = emitter
	local rim: PointLight? = nil
	if not galleryOn then
		local legacyRim = lamp:Clone()
		legacyRim.Color = hex("99DCFF")
		legacyRim.Parent = block(folder, "Rim", Vector3.one * 0.05, CFrame.new(6.2, 5, -2.8), graphite)
		legacyRim.Parent.Transparency = 1
		legacyRim.Brightness = 0.85
		legacyRim.Range = 14
		local heroKey = Instance.new("PointLight")
		heroKey.Name = "HeroKey"
		heroKey.Color = hex("F3F0EA")
		heroKey.Brightness = 1.95
		heroKey.Range = 12
		local keyPart = block(folder, "HeroKey", Vector3.one * 0.05, CFrame.new(3.4, 5.4, 2.2), graphite)
		keyPart.Transparency = 1
		heroKey.Parent = keyPart
		rim = legacyRim
	end
	local mounted: Model? = nil
	local function mount(code: number)
		local id = player:GetAttribute("VFTrialPrimary") or "ar_01"
		if mounted then
			if
				mounted:GetAttribute("WeaponId") == id
				and mounted:GetAttribute("Build") == (if id == "ar_01" then code else 0)
			then
				return
			end
			mounted:Destroy()
		end
		local gun = weaponPreview.primary(bench, id, code)
		local extent = gun:GetExtentsSize().Z
		if extent > 3.8 then
			gun:ScaleTo(3.8 / extent)
		end
		gun:PivotTo((center + origin) * CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 1.49, 0))
		mounted = gun
	end
	local selection = player:GetAttributeChangedSignal("VFTrialPrimary"):Connect(function()
		mount(player:GetAttribute("VFArcBuild") or 0)
	end)
	local blur = Instance.new("DepthOfFieldEffect")
	blur.FarIntensity = 0.32
	blur.NearIntensity = 0
	blur.InFocusRadius = 1.5
	blur.Enabled = false
	local anchors = {}
	for id, name in { play = "LobbyCam", operators = "OperatorCam", loadout = "GunsmithCam", kit = "KitCam", challenges = "ChallengeCam", rewards = "RewardsCam" } do
		local v = Instance.new("CFrameValue")
		v.Name = name
		v.Parent = folder
		anchors[id] = v
	end
	local previous = ""
	local size = Vector2.zero
	local lastInset = -1
	local lastLift = -1
	local lastSlot: Frame? = nil
	local tween: Tween? = nil
	local pose = Instance.new("CFrameValue")
	pose.Name = "CameraPose"
	pose.Parent = folder
	local function cancel()
		if tween then
			tween:Cancel()
			tween = nil
		end
	end
	local stage: Stage
	stage = {
		folder = folder,
		turn = function(delta)
			rotation += delta
		end,
		mount = mount,
		operator = "op_zero",
		setParty = function(members)
			if partyPreview.setMembers(members) then
				previous = ""
			end
		end,
		update = function(dt: number, destination: string, slot: Frame?)
			elapsed += dt
			local camera = workspace.CurrentCamera or cam
			if not camera then
				return
			end
			local reduced = player:GetAttribute("VFReducedMotion") == true or GuiService.ReducedMotionEnabled
			local viewport = camera.ViewportSize
			local aspect = viewport.X / math.max(1, viewport.Y)
			local narrow = aspect < 1
			local key = if destination == "challenges" and not slot then "play"
				elseif destination == "store" and viewport.X > 730 and viewport.Y - GuiService:GetGuiInset().Y >= 385
				then "operators"
				elseif anchors[destination] then destination else "play"
			local gear = key == "loadout"
			showBench = gear
			if not usingFieldRig then
				rig.Parent = if gear then nil else folder
			end
			if key ~= "operators" then
				rotation = if (key == "kit" or key == "rewards") and aspect > 1.35 then math.rad(24) else 0
			end
			poseRig(elapsed, not low and not reduced, dt)
			blur.Enabled = (galleryOn or gear) and not low and not reduced
			if rain then
				rain.Enabled = not galleryOn and not low and not reduced and key == "play"
			end
			lamp.Enabled = not low
			if rim then
				rim.Enabled = not low
			end
			local topInset = GuiService:GetGuiInset().Y
			local bar = GuiService.TopbarInset
			local lift = MobileLayout.lobbyLift(viewport.X, viewport.Y - topInset, math.min(topInset, bar.Height),
				math.min(bar.Max.X, viewport.X) - bar.Min.X)
			if
				previous ~= key
				or size ~= viewport
				or slot ~= lastSlot
				or lastInset ~= topInset
				or lastLift ~= lift
				or blur.Parent ~= camera
				or (reduced and tween)
			then
				lastSlot = slot
				lastInset = topInset
				lastLift = lift
				cancel()
				blur.Parent = camera
				local slope = math.tan(math.rad(16))
				local playSlope = math.tan(math.rad(15))
				local topFrac, botFrac = chromeFractions(viewport, key)
				local usable = math.clamp(1 - topFrac - botFrac, 0.28, 0.76)
				local inset = math.max(topFrac, 0.16)
				local height = if narrow then 0.42 else math.min(0.50, usable)
				-- Visible ZERO is now 5.6 studs on the harbor deck. Pull the
				-- operators camera back so the boots stay above the rotate bar.
				local distance = 5.6 / (2 * math.min(height, 0.50) * slope)
				local bandCenter = topFrac + usable * 0.5
				local worldSpan = 5.6 / math.max(0.40, height)
				local level = 2.80 + (bandCenter - 0.5) * worldSpan
				local offset = if narrow then 0 else distance * slope * aspect * 0.42
				local operatorCam = deck + Vector3.new(5 - offset, level, -1.2 + distance)
				if galleryOn then
					-- Full-body three-quarter. The close portrait cropped the
					-- boots and pushed the helmet into the header. Frame the
					-- 5.6-stud figure in the chrome-safe band so both arms,
					-- helmet and planted soles stay visible.
					local stackedPlay = key == "play" and viewport.X < 620
					-- Helmet gap after the first rescue pass was ~85 px on desktop.
					-- Raise occupancy so the full-body figure fills the chrome-safe
					-- band without returning the helmet to the navigation.
					local occupancy = math.clamp(
						usable * (if stackedPlay then 0.96 else 1.02),
						if stackedPlay then 0.64 else 0.76,
						0.86
					)
					local halfHeight = 5.6 / (2 * occupancy)
					local playSpan = 5.6 / occupancy
					local lookY = 2.88 + (bandCenter - 0.5) * playSpan
					if stackedPlay then
						lookY -= 0.04
					end
					-- Preserve the solo camera. A wider real party needs more stage width.
					local groupCount = if key == "play" then partyPreview.count() else 1
					local groupScale = 1 + 0.22 * (groupCount - 1)
					local camZ = halfHeight / playSlope
					-- Fit to the physical projection, including phone cutouts outside ViewportSize.
					if key == "play" and (narrow or viewport.Y < 550) then
						camera.FieldOfView = 34
						local safeInset = GuiService:GetGuiInset()
						local safeHeight = viewport.Y - safeInset.Y
						local chrome = MenuTheme.ChromeLayout(viewport.X, safeHeight)
						local top = safeInset.Y + chrome.contentY + (if narrow then 102 else 48)
						local bottom = viewport.Y - (if narrow then chrome.bottomSafe + 102 else 36)
						local span = math.max(86, bottom - top)
						local focal = viewport.Y / 2
							- camera:WorldToViewportPoint(camera.CFrame * Vector3.new(0, 1, -1)).Y
						camZ = focal * 5.6 / span
						lookY = 2.8 + ((top + bottom - viewport.Y) / 2) * 5.6 / span
					end
					-- Desktop sits nearer the subject's right shoulder so the
					-- three-quarter pose, dock window and rim light read together.
					-- A closer solo framing on PLAY leaves room for the actual weapon
					-- and visor. Keep the full squad and operator inspection shots.
					if key == "play" and groupCount == 1 and not narrow then
						camera.FieldOfView = 34
						local top = GuiService:GetGuiInset().Y
						local chrome = MenuTheme.ChromeLayout(viewport.X, viewport.Y - top)
						local headRoom = top + chrome.contentY - lift + (if viewport.Y < 270 then 23 else 30)
						local visible = math.max(76, viewport.Y - headRoom)
						local focal = viewport.Y / 2
							- camera:WorldToViewportPoint(camera.CFrame * Vector3.new(0, 1, -1)).Y
						local span = if viewport.Y < 380 then 3.14 elseif viewport.Y < 530 then 3.48 else 4.08
						camZ = focal * span / visible
						lookY = 5.76 - (viewport.Y / 2 - headRoom) * span / visible
					end
					local camX = if key == "play" and groupCount == 1 and not narrow then 3.05 elseif stackedPlay then 3.35 elseif narrow then 3.15 else 4.15
					local lookX = if narrow then 5 elseif key == "play" and groupCount == 1 then 4.46 elseif stackedPlay then 5.22 else 4.65
					anchors.operators.Value = CFrame.lookAt(
						deck + Vector3.new(camX, lookY + 0.06, -1.2 + camZ + 0.35),
						deck + Vector3.new(lookX - 0.18, lookY, -1.2)
					)
					if key == "operators" and not narrow then
						-- Project helmet and boots into the actual content band, including
						-- the cutout, and move the figure clear of the portrait rail.
						local top, bottom = MenuTheme.PageBand(viewport.X, viewport.Y - topInset, lift)
						top += 7
						top += topInset + 5
						bottom += topInset - 4
						camera.FieldOfView = 36
						local focal = viewport.Y * 0.5
							- camera:WorldToViewportPoint(camera.CFrame * Vector3.new(0, 1, -1)).Y
						local units = 6.16 / math.max(94, bottom - top)
						local portraitCenter = base.Position + Vector3.new(
							-viewport.X * 0.092 * units,
							2.98 + (top + bottom - viewport.Y) * 0.5 * units,
							0
						)
						anchors.operators.Value = CFrame.new(portraitCenter + Vector3.zAxis * focal * units)
					end
					anchors.play.Value = CFrame.lookAt(
						deck + Vector3.new(camX, lookY, -1.2 + camZ * groupScale),
						deck + Vector3.new(lookX - (if groupCount == 4 then 0.52 else 0), lookY - 0.04, -1.2)
					)
				else
					anchors.operators.Value = CFrame.lookAt(operatorCam, deck + Vector3.new(5, level, -1.2))
					-- Frame the visible hero in the chrome-safe band, three-quarter,
					-- so the helmet stays below the top nav and the boots stay planted.
					local occupancy = math.clamp(usable * 0.90, if viewport.X < 620 then 0.34 else 0.40, 0.56)
					local halfHeight = 5.6 / (2 * occupancy)
					local playSpan = 5.6 / occupancy
					local lookY = 2.78 + (bandCenter - 0.5) * playSpan
					anchors.play.Value = CFrame.lookAt(
						deck + Vector3.new(6.28, lookY + 0.16, -1.2 + halfHeight / playSlope),
						deck + Vector3.new(5.02, lookY, -1.2)
					)
				end
				-- Fit the live operator between the safe insets, independently of
				-- the inspection bench. Keep existing group framing for parties.
				if key == "kit" or (key == "operators" and narrow) or (galleryOn and key == "play" and partyPreview.count() == 1) then
				    local top, bottom = MenuTheme.PageBand(viewport.X, viewport.Y-topInset, lift)
					if key == "operators" then
						bottom = top + 0.57 * (bottom-top)
					end
					top += topInset + (if key == "kit" and narrow then 48 else 6)
				    bottom += topInset - (if key == "play" and narrow then 118 else 5)
				    camera.FieldOfView = if key == "play" then 34 else 36
				    local focal = viewport.Y * 0.5 - camera:WorldToViewportPoint(camera.CFrame * Vector3.new(0, 1, -1)).Y
				    local units = math.max(6.1/math.max(95,bottom-top), 3.28/(viewport.X*(if narrow then 0.53 else 0.46)))
				    local lateral = if key == "play" and narrow then -0.105 * viewport.X * units else 0
					local target = base.Position + Vector3.new(lateral, 2.98 + (top+bottom-viewport.Y)*0.5*units,0)
				    anchors[key].Value = CFrame.lookAt(target+Vector3.new(-0.16,0,1).Unit*focal*units,target)
				end
				if key == "challenges" and slot then
					-- Center the rig in the space left by the current challenge list.
					camera.FieldOfView = if galleryOn then 36 else 32
					local frame = slot.AbsoluteSize
					local centerPx = slot.AbsolutePosition + frame * 0.5 + Vector2.new(0, topInset)
					local focal = viewport.Y * 0.5 - camera:WorldToViewportPoint(camera.CFrame * Vector3.new(0, 1, -1)).Y
					local units = math.max(6.3 / math.max(1, frame.Y), 3.9 / math.max(1, frame.X))
					local target = base.Position + Vector3.new(
						(viewport.X * 0.5 - centerPx.X) * units,
						2.98 + (centerPx.Y - viewport.Y * 0.5) * units, 0
					)
					anchors.challenges.Value = CFrame.new(target + Vector3.zAxis * focal * units)
				end
				if key == "rewards" and slot then
					-- Project the live rig into the exact opening left by the menu.
					-- AbsolutePosition excludes the CoreUI top inset.
					local span = slot.AbsoluteSize
					local centerPx = slot.AbsolutePosition + span * 0.5 + Vector2.new(0, topInset)
					local focal = viewport.Y / (2 * math.tan(math.rad(if galleryOn then 18 else 16)))
					local units = math.max(6.35 / math.max(1, span.Y), 4.2 / math.max(1, span.X))
					local target = base.Position + Vector3.new(
						(viewport.X * 0.5 - centerPx.X) * units,
						2.98 + (centerPx.Y - viewport.Y * 0.5) * units, 0
					)
					anchors.rewards.Value = CFrame.new(target + Vector3.zAxis * focal * units)
				end
				local depth = math.max(9, 4.55 / (2 * slope * aspect * (if narrow then 0.88 else 0.49)))
				local y = if narrow then 0.36 else (inset + 0.8) / 2
				anchors.loadout.Value = (center + origin)
					* CFrame.Angles(-0.075, 0, 0)
					* CFrame.new(0, (y - 0.5) * 2 * slope * depth, depth)
				-- One camera effect follows the active subject, including wider squad shots.
				local portrait = galleryOn and not gear
				blur.FocusDistance = if portrait then (anchors[key].Value.Position - base.Position).Magnitude else depth
				blur.InFocusRadius = if portrait then 3.0 else 1.5
				blur.FarIntensity = if portrait then 0.31 else 0.40
				bench.Parent = if gear then folder else nil
				gearScenery.Parent = if gear then folder else nil
				camera.FieldOfView = if galleryOn
					then (if key == "play" then 34 else 36)
					elseif key == "play" then 30
					else 32
				local target = anchors[key].Value
				if previous == "" or reduced or size ~= viewport then
					pose.Value = target
				else
					local glide = tweenService:Create(
						pose,
						TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
						{ Value = target }
					)
					tween = glide
					glide:Play()
				end
				previous = key
				size = viewport
			end
			camera.CFrame = pose.Value
			partyPreview.update(key == "play", elapsed, destination == "play")
			camera.Focus = camera.CFrame * CFrame.new(0, 0, -blur.FocusDistance)
			if not low then
				for i, mote in motes do
					local anchor = moteAnchors[i]
					mote.CFrame = (anchor + origin)
						* CFrame.new(math.sin(elapsed * 0.22 + i) * 0.5, math.cos(elapsed * 0.18 + i * 1.3) * 0.35, 0)
				end
				for _, light in lights do
					light.Brightness = 0.95 + math.sin(elapsed * 1.3 + light.Range) * 0.05
				end
			end
		end,
		setOperator = function(operatorId: string, accent: string)
			if stage.operator ~= operatorId then
				rotation = 0
			end
			stage.operator = operatorId
			if activePreview then
				activePreview(false, 0, false)
			end
			if not previews[operatorId] then
				-- The untextured import stays available to the Studio inspector.
				local inspectImport = operatorId == "op_echo" and game:GetService("RunService"):IsStudio()
					and workspace:GetAttribute("VFInspectEcho") == true
				previews[operatorId] = if inspectImport then require(script.Parent.EchoPreview)(folder, base)
					else preview(folder, base, operatorId, false, true)
			end
			folder:SetAttribute("EchoWalk", false)
			activePreview = previews[operatorId]
			usingFieldRig = activePreview ~= nil
			rig.Parent = if usingFieldRig then nil else folder
			accentColor = hex(accent)
			accentPart.Color = accentColor
			local name = string.upper(operatorId:gsub("^op_", ""))
			for i, item in displays do
				if i == 1 then
					item.text = "CONTENDER // " .. name
				elseif i == 2 then
					item.text = "ARC-7 // READY"
				else
					item.text = "GRID 0" .. ((#operatorId % 7) + 2) .. " // STANDBY"
				end
				item.label.Text = item.text
			end
		end,
		setLow = function(state: boolean)
			low = state
			folder:SetAttribute("LowGraphics", state)
			for _, light in lights do
				light.Enabled = not state
			end
			for part, alpha in floorDetails do
				part.Transparency = if state then 1 else alpha
			end
			for _, light in galleryLights do
				light.Enabled = not state
			end
			for _, mote in motes do
				mote.Transparency = if state then 1 else 0.55
			end
			poseRig(elapsed, not state)
		end,
		destroy = function()
			cancel()
			blur:Destroy()
			if weatherReady then
				weatherReady:Disconnect()
			end
			selection:Disconnect()
			bench:Destroy()
			gearScenery:Destroy()
			for key, value in lighting do
				(Lighting :: any)[key] = value
			end
			local grade = Lighting:FindFirstChild("VF_LobbyGrade")
			if grade then
				grade:Destroy()
			end
			rig:Destroy()
			folder:Destroy()
		end,
	}
	if curatedMounted then
		-- Only the active gallery and its light sources should be visible.
		local keep: { [string]: boolean } = {
			CuratedHarbor = true,
			TerminalGallery = true,
			OperatorPreview = true,
			HumanZeroPreview = true,
			PartyPreview = true,
			Contact = true,
			FootShadowL = true,
			FootShadowR = true,
			HeroKey = true,
			Softbox = true,
			Rim = true,
			GearScenery = true,
			SteelBench = true,
			LobbyCam = true,
			OperatorCam = true,
			GunsmithCam = true,
			CameraPose = true,
		}
		for _, child in folder:GetChildren() do
			if not keep[child.Name] then
				if child:IsA("BasePart") then
					child.Transparency = 1
					child.CastShadow = false
				end
				for _, item in child:GetDescendants() do
					if item:IsA("BasePart") then
						item.Transparency = 1
						item.CastShadow = false
					elseif item:IsA("ParticleEmitter") or item:IsA("SurfaceGui") or item:IsA("Light") then
						item.Enabled = false
					end
				end
				if child:IsA("ParticleEmitter") or child:IsA("SurfaceGui") then
					child.Enabled = false
				end
			end
		end
	end
	stage.setOperator("op_zero", "FFB454")
	poseRig(0, true)
	return stage
end

return LobbyStage
