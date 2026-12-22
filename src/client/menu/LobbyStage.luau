--!strict
-- MENU-03 cinematic staging facility. Client-only placeholder scene built from
-- original primitives. It uses no uploaded assets and no gameplay state.
-- A low graphics preset replaces drift and idle animation with a static view.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MenuTheme = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("MenuTheme"))

local LobbyStage = {}
-- Stage the operator above the playable deck, away from world geometry.
local origin = Vector3.new(0, 420, 0)

export type Stage = {
	folder: Folder,
	operator: string,
	turn: (number) -> (),
	mount: (number) -> (),
	update: (dt: number, destination: string) -> (),
	setOperator: (operatorId: string, accent: string) -> (),
	setLow: (low: boolean) -> (),
	destroy: () -> (),
}

local function hex(value: string): Color3
	return Color3.fromHex(value)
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

function LobbyStage.Build(): Stage
	local folder = Instance.new("Folder")
	folder.Name = "VF_LobbyStage"
	folder.Parent = workspace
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
	}
	Lighting.Ambient = Color3.fromRGB(165, 174, 186)
	Lighting.OutdoorAmbient = Color3.fromRGB(181, 194, 202)
	Lighting.Brightness = 2.3
	Lighting.ClockTime = 15.4
	Lighting.FogColor = hex("7492A1")
	Lighting.FogStart = 28
	Lighting.FogEnd = 120
	Lighting.EnvironmentDiffuseScale = 0.3
	Lighting.EnvironmentSpecularScale = 0.4

	local concrete = hex("3A3F46")
	local concreteDark = hex("2C3138")
	local graphite = hex("1A2029")
	local graphiteLight = hex("252D3A")
	local amber = hex("FFB454")
	local cyan = hex("4FD8E8")
	local lights: { PointLight } = {}
	local displays: { { label: TextLabel, part: BasePart, text: string } } = {}

	-- Weathered concrete floor: offset slabs with alternating tone and seams.
	local floorY = 0
	for ix = -3, 3 do
		for iz = 0, 2 do
			local tone = if (ix + iz) % 2 == 0 then concrete else concreteDark
			local slab = block(
				folder,
				"Floor",
				Vector3.new(11.6, 1, 9.6),
				CFrame.new(ix * 11.8, floorY - 0.5 + ((ix * 7 + iz * 3) % 5) * 0.008, iz * 9.8 - 9),
				tone,
				Enum.Material.Concrete
			)
			slab.Color = tone:Lerp(concreteDark, math.abs(math.sin(ix * 1.3 + iz * 2.1)) * 0.35)
		end
	end
	-- Drain grates and painted guide lanes add scale and depth.
	for i = -2, 2 do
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
	-- Soft ambient contact under the feet, including at minimum shadow quality.
	for i = 1, 4 do
		local shadow = block(
			folder,
			"Contact",
			Vector3.new(0.05, 1.4 + i * 0.37, 1.1 + i * 0.24),
			CFrame.new(5, 0.025 + i * 0.003, -1.2) * CFrame.Angles(0, 0, math.pi / 2),
			hex("050B12")
		)
		shadow.Shape = Enum.PartType.Cylinder
		shadow.Transparency = 0.76
	end
	local water = steelwork("Basin", 0, -1.2, -68, 220, 1, 110, "237582")
	water.Material = Enum.Material.Glass
	water.Reflectance = 0.16
	for i = 1, 38 do
		local x = math.sin(i * 4.8) * 31
		local ripple = steelwork("Wake", x, -0.68, -16 - (i * 11) % 31, 1 + (i % 6), 0.03, 0.13, "6FADB0")
		ripple.Transparency = 0.58
	end
	for i = -6, 6 do
		local h = 4 + (i * 17) % 7
		steelwork("Terminal", i * 12, h / 2 - 1, -72, 12, h, 13, "384958")
		steelwork("Eaves", i * 12, h - 1, -72, 12, 0.34, 14, "24303A")
		for j = -1, 1 do
			steelwork("Shutter", i * 12 + j * 3.7, 1.3, -65.37, 3, 3, 0.18, "233343")
			if h >= 6 then
				glow(
					folder,
					"Clerestory",
					Vector3.new(2.8, 0.65, 0.12),
					CFrame.new(i * 12 + j * 3.7, h - 2, -65.3),
					hex(if (i + j) % 3 == 0 then "FFCF84" else "9DBDC7")
				)
			end
		end
		glow(folder, "PierLight", Vector3.new(4, 0.21, 0.1), CFrame.new(i * 12, 2, -65.4), amber)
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
				hex("BA702E"),
				Enum.Material.Metal
			)
		end
		for _, side in { -1, 1 } do
			truss(side * 6, -1, side * 2, 15, 0.94)
			truss(0, 19, side * 13, 11, 0.16)
			truss(side * 6, 1, -side * 3, 10, 0.34)
		end
		steelwork("Bridge", x, 11, z, 32, 1.2, 2.6, "C77732")
		steelwork("Mast", x, 15, z, 1.1, 9, 1.6, "D38940")
		steelwork("Cab", x - 3, 12.6, z, 4, 2, 3, "39414A")
		glow(folder, "CabWindow", Vector3.new(3, 0.62, 0.12), CFrame.new(x - 3, 12.8, z + 1.55), amber)
		for _, dx in { -1, 1 } do
			truss(-10 + dx, 11, -10 + dx, 6, 0.1)
		end
		steelwork("Spreader", x - 10, 6, z, 4, 0.5, 1, "DC9340")
		glow(folder, "Beacon", Vector3.new(0.44, 0.35, 0.44), CFrame.new(x, 19.9, z), hex("FF6045"))
	end
	for _, side in { -1, 1 } do
		local x = 5 + side * 15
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
	for _, side in { -1, 1 } do
		local fill = steelwork("Softbox", 5 + side * 4, 5, 4, 0.1, 0.1, 0.1, "14191B")
		fill.Transparency = 1
		local light = Instance.new("PointLight")
		light.Color = hex(if side < 0 then "FFD6A1" else "97D5FF")
		light.Range = 13
		light.Brightness = 2
		light.Parent = fill
		table.insert(lights, light)
	end
	-- Side columns frame the operator bay.
	for _, side in { -1, 1 } do
		block(
			folder,
			"Column",
			Vector3.new(1.8, 10.4, 1.8),
			CFrame.new(5 + side * 10.6, 5.2, -11.4),
			graphiteLight,
			Enum.Material.Metal
		)
		block(
			folder,
			"ColumnTrim",
			Vector3.new(2.0, 0.34, 2.0),
			CFrame.new(5 + side * 10.6, 2.1, -11.4),
			hex("3B4656"),
			Enum.Material.Metal
		)
		glow(folder, "BayStrip", Vector3.new(0.16, 5.6, 0.16), CFrame.new(5 + side * 9.62, 5.6, -11.4), cyan)
	end

	-- Warm amber overhead lights and cyan equipment displays.
	for i = -2, 2 do
		local x = i * 7.2
		local housing = block(
			folder,
			"LightHousing",
			Vector3.new(4.6, 0.32, 0.9),
			CFrame.new(x, 8.5, -7 + math.abs(i) * 1.2),
			hex("141920"),
			Enum.Material.Metal
		)
		local bar =
			glow(folder, "AmberBar", Vector3.new(4.1, 0.14, 0.34), CFrame.new(x, 8.3, housing.Position.Z), amber)
		if i % 2 == 0 then
			local light = Instance.new("PointLight")
			light.Color = amber
			light.Brightness = 2.4
			light.Range = 20
			light.Shadows = false
			light.Parent = bar
			table.insert(lights, light)
		end
	end
	-- Equipment racks and displays on the right side behind the operator.
	for i = 0, 2 do
		local z = -16 + i * 4.4
		block(folder, "Rack", Vector3.new(2.2, 4.6, 1.4), CFrame.new(13.6, 2.3, z), hex("161D28"), Enum.Material.Metal)
		block(
			folder,
			"RackCase",
			Vector3.new(1.6, 1.3, 0.24),
			CFrame.new(13.0, 3.3, z - 0.72),
			hex("26303E"),
			Enum.Material.Metal
		)
		local screen = block(
			folder,
			"DisplayPanel",
			Vector3.new(2.4, 1.4, 0.18),
			CFrame.new(-13.4, 4.4 + i * 0.2, z),
			hex("0B2530"),
			Enum.Material.SmoothPlastic
		)
		glow(folder, "DisplayEdge", Vector3.new(2.46, 0.06, 0.06), CFrame.new(-13.4, 5.13 + i * 0.2, z - 0.1), cyan)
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
	-- Low foreground console and safety rail near the camera.
	block(
		folder,
		"ForegroundRail",
		Vector3.new(26, 0.12, 0.3),
		CFrame.new(0, 1.05, -9.6),
		hex("2A3340"),
		Enum.Material.Metal
	)
	for i = -3, 3 do
		block(
			folder,
			"RailPost",
			Vector3.new(0.14, 1.05, 0.14),
			CFrame.new(i * 4.1, 0.52, -9.6),
			hex("2A3340"),
			Enum.Material.Metal
		)
	end
	-- Restrained dust motes: a few anchored neon specks instead of particles.
	local motes: { BasePart } = {}
	local moteAnchors: { CFrame } = {}
	for i = 1, 10 do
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

	local base = CFrame.new(origin) * CFrame.new(5.0, 0, -1.2) * CFrame.Angles(0, math.rad(-26), 0)
	local preview = require(script.Parent.ZeroPreview)
	local drawZero = preview(folder, base, "op_zero")
	local drawNova: typeof(drawZero) = nil
	local activePreview = drawZero
	local usingFieldRig = false
	local cam = workspace.CurrentCamera
	local elapsed = 0
	local low = false
	local inspect = 0
	local accentColor = amber

	local rotation = 0
	local function poseRig(t: number, animate: boolean, dt: number?)
		local step = dt or 1 / 60
		if activePreview then
			activePreview(usingFieldRig, t, animate, rotation)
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
	local arc = require(ReplicatedStorage.shared.ArcBuild)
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
	lamp.Range = 6
	lamp.Brightness = 2
	local emitter = steel("TaskLight", Vector3.one * 0.1, -1, 1.9, 1.2, "FFFFFF")
	emitter.Transparency = 1
	lamp.Parent = emitter
	local rim = lamp:Clone()
	rim.Color = hex("99DCFF")
	rim.Parent = block(folder, "Rim", Vector3.one * 0.05, CFrame.new(6.2, 5, -2.8), graphite)
	rim.Parent.Transparency = 1
	rim.Brightness = 0.6
	local gun = require(script.Parent.WeaponPreview).buildArc(bench)
	gun:PivotTo((center + origin) * CFrame.new(0, -0.2, 0) * CFrame.Angles(0, 1.49, 0))
	local modules = {}
	for i, xy in { { 0.48, 0.47 }, { -1.13, 0.01 }, { -1.79, -0.06 }, { -0.88, -0.28 }, { -0.27, -0.79 } } do
		modules[i] =
			steel(arc.nodes[i], Vector3.new(if i == 2 then 0.52 else 0.24, 0.065, 0.38), xy[1], xy[2], 0, "EBAF41")
		modules[i].Transparency = 1
	end
	local blur = Instance.new("DepthOfFieldEffect")
	blur.FarIntensity = 0.32
	blur.NearIntensity = 0
	blur.InFocusRadius = 1.5
	blur.Enabled = false
	local anchors = {}
	for id, name in { play = "LobbyCam", operators = "OperatorCam", loadout = "GunsmithCam" } do
		local v = Instance.new("CFrameValue")
		v.Name = name
		v.Parent = folder
		anchors[id] = v
	end
	local previous = ""
	local size = Vector2.zero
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
		mount = function(code)
			for i, m in modules do
				local choice = arc.choice(code, i)
				m.Transparency = if choice == 0 then 1 else 0
				m.Color = if choice == 1 then amber else cyan
			end
		end,
		operator = "op_zero",
		update = function(dt: number, destination: string)
			elapsed += dt
			local camera = workspace.CurrentCamera or cam
			if not camera then
				return
			end
			local reduced = player:GetAttribute("VFReducedMotion") == true
			local viewport = camera.ViewportSize
			local aspect = viewport.X / math.max(1, viewport.Y)
			local narrow = aspect < 1
			local key = if anchors[destination] then destination else "play"
			local gear = key == "loadout"
			if key ~= "operators" then
				rotation = 0
			end
			poseRig(elapsed, not low and not reduced, dt)
			blur.Enabled = gear and not low
			lamp.Enabled = not low
			rim.Enabled = not low
			if previous ~= key or size ~= viewport or blur.Parent ~= camera or (reduced and tween) then
				cancel()
				blur.Parent = camera
				local slope = math.tan(math.rad(16))
				local inset = math.clamp(152 / math.max(1, viewport.Y), 0.16, 0.44)
				local height = if narrow then 0.36 else 1 - inset - 0.105
				local distance = 6.35 / (2 * height * slope)
				local level = if narrow
					then 3.15 + (0.5 - height / 2 - inset) * -2 * distance * slope
					else 3.15 + (inset - 0.105) * distance * slope
				local offset = if narrow then 0 else distance * slope * aspect * 0.45
				local focus = CFrame.new(origin + Vector3.new(5, level, -1.2))
				anchors.operators.Value = focus * CFrame.new(-offset, 0, distance)
				anchors.play.Value = CFrame.new(origin + Vector3.new(5, 3.72, -1.2 + 6.35 / (2 * slope * 0.71)))
				local depth = math.max(9, 4.55 / (2 * slope * aspect * (if narrow then 0.88 else 0.49)))
				local y = if narrow then 0.36 else (inset + 0.8) / 2
				anchors.loadout.Value = (center + origin)
					* CFrame.Angles(-0.075, 0, 0)
					* CFrame.new(0, (y - 0.5) * 2 * slope * depth, depth)
				blur.FocusDistance = depth
				bench.Parent = if gear then folder else nil
				camera.FieldOfView = 32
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
			camera.Focus = camera.CFrame * CFrame.new(0, 0, -blur.FocusDistance)
			if not low then
				for i, mote in motes do
					local anchor = moteAnchors[i]
					mote.CFrame = (anchor + origin)
						* CFrame.new(math.sin(elapsed * 0.22 + i) * 0.5, math.cos(elapsed * 0.18 + i * 1.3) * 0.35, 0)
				end
				for _, light in lights do
					light.Brightness = 2.25 + math.sin(elapsed * 1.3 + light.Range) * 0.12
				end
			end
		end,
		setOperator = function(operatorId: string, accent: string)
			stage.operator = operatorId
			if activePreview then
				activePreview(false, 0, false)
			end
			if operatorId == "op_nova" and not drawNova then
				drawNova = preview(folder, base, operatorId)
			end
			activePreview = if operatorId == "op_zero"
				then drawZero
				elseif operatorId == "op_nova" then drawNova
				else nil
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
			for _, mote in motes do
				mote.Transparency = if state then 1 else 0.55
			end
			poseRig(elapsed, not state)
		end,
		destroy = function()
			cancel()
			blur:Destroy()
			bench:Destroy()
			for key, value in lighting do
				(Lighting :: any)[key] = value
			end
			rig:Destroy()
			folder:Destroy()
		end,
	}
	stage.setOperator("op_zero", "FFB454")
	poseRig(0, true)
	return stage
end

return LobbyStage
