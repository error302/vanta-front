--!strict
-- One non-replicated scene at a time. The server arena owns all gameplay geometry.
local shared = game:GetService("ReplicatedStorage").shared
local player = game:GetService("Players").LocalPlayer
local lighting = game:GetService("Lighting")
local defaultSoftness = lighting.ShadowSoftness
local defaultSun = lighting.ColorShift_Top
local quality = require(script.Parent.HarborQuality)
local build = require(shared.ArenaScenery)
local layout = require(shared.ArenaLayout)
local harbor = require(shared.DeadHarbor)
local run = game:GetService("RunService")
local motion = require(shared.PresentationMotion)
local levels = require(shared.EffectLevels)
local guiService = game:GetService("GuiService")
type Paint = { gui: SurfaceGui, normal: Vector3, center: Vector3, radius: number, limit: number }

-- Repeat the route number at both the approach and the destination.
-- Keep the name intact for players who do not distinguish the accents.
local routePlates: { [string]: string } = {
	["QUAY    /    01"] = '<font color="#FFBF62">01</font>   /   QUAY',
	["EXCHANGE    /    02"] = '<font color="#84E4EC">02</font>   /   EXCHANGE',
	["NORTH    /    03"] = '<font color="#CDCBFF">03</font>   /   NORTH SHED',
}
routePlates["02    EXCHANGE"] = routePlates["EXCHANGE    /    02"]
routePlates["03    NORTH SHED"] = routePlates["NORTH    /    03"]

-- Only static, authored surfaces. Skip dynamic objectives and avatar UI.
local function indexPaint(root: Instance, entries: { Paint }, cargoLimit: number?)
	for _, gui in root:GetDescendants() do
		if not gui:IsA("SurfaceGui") or not gui.Enabled or gui.Adornee then
			continue
		end
		local part = gui.Parent
		if part and part:IsA("BasePart") and part.Anchored then
			local plate = routePlates[part:GetAttribute("Inscription") or ""]
			if plate then
				local label = gui:FindFirstChildWhichIsA("TextLabel")
				if label then
					label.RichText = true
					label.Text = plate
					label.Font = Enum.Font.Oswald
				end
			end
			local axis = Vector3.FromNormalId(gui.Face)
			table.insert(entries, {
				gui = gui,
				normal = part.CFrame:VectorToWorldSpace(axis),
				center = part.CFrame * (axis * part.Size * 0.5),
				radius = (part.Size - axis:Abs() * part.Size).Magnitude * 0.5,
				limit = if cargoLimit and part.Name == "Cargo" then math.min(gui.MaxDistance, cargoLimit) else gui.MaxDistance,
			})
		end
	end
end
local presets: any = {
	DeadHarbor = { 17.14, "7E838B", "A8AAB2", "FFDBAF", 0.19 },
	Default = { 17.58, "607289", "849EB4", "D0E2EC", 0.085 },
	Gridshift = { 1.3, "566D88", "5D7891", "ACDCFA", 0.20 },
	SectorZero = { 17.68, "7A8B9B", "99B4CA", "BFDAE1", 0.22 },
	TheGrid = { 18.68, "8395B0", "94ABC2", "B3C3E3", 0.36 },
	BlackoutPier = { 4.7, "526C76", "648695", "8FD1CD", 0.35 },
}
return function(air: Atmosphere, grade: ColorCorrectionEffect)
	local current = ""
	local shell: Folder? = nil
	local paint: { Paint } = {}
	local lastEye: Vector3? = nil
	local forward = Vector3.zero
	local lastFov, lastSize = 0, Vector2.zero
	local elapsed = 0
	local exposure: number? = nil
	local shade, sampleAt = 0, 0
	local probe = RaycastParams.new()
	probe.RespectCanCollide = true
	run.Heartbeat:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if not cam or quality.menuOpen() then
			exposure = nil
			return
		end
		-- One slow overhead probe, no screen readback, no brightness pumping on turns.
		local baseline = exposure
		if baseline then
			local now = os.clock()
			if now >= sampleAt then
				sampleAt = now + .30
				shade = 0
				if current ~= "" and not quality.low() and not quality.constrained() and not guiService.ReducedMotionEnabled
					and not player:GetAttribute("VFReducedMotion") then
					local flash = levels.Flash(player:GetAttribute("VFReduceFlash"), player:GetAttribute("VFReducedFlash"))
					local hit = workspace:Raycast(cam.CFrame.Position, Vector3.yAxis * 26, probe)
					if hit and hit.Instance.Anchored and hit.Instance.Transparency < .4 then
						shade = .16 * flash
					end
				end
			end
			local value = lighting.ExposureCompensation
			if math.abs(value-baseline-shade) > .001 then
				lighting.ExposureCompensation = motion.adapt(value, baseline+shade, dt)
			end
		end
		if #paint == 0 then
			return
		end
		elapsed += dt
		local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
		local size, fov = cam.ViewportSize, cam.FieldOfView
		if size.Y < 1 then
			return
		end
		local turned = forward:Dot(look) < 0.996
		local lens = size ~= lastSize or math.abs(lastFov - fov) > 3
		if lastEye and not turned and not lens and (elapsed < 0.09 or (lastEye - eye).Magnitude < 1) then
			return
		end
		lastEye, forward, elapsed = eye, look, 0
		lastSize, lastFov = size, fov
		local right, up = cam.CFrame.RightVector, cam.CFrame.UpVector
		local slope = math.tan(math.rad(fov * 0.5))
		local function plane(t: number): number
			return math.tan(math.min(1.55, math.atan(t) + math.rad(8)))
		end
		local tx, ty = plane(slope * size.X / size.Y), plane(slope)
		local nx, ny = math.sqrt(1 + tx * tx), math.sqrt(1 + ty * ty)
		for _, item in paint do
			local d = item.center - eye
			local z = d:Dot(look)
			local visible = quality.paintVisible(-d:Dot(item.normal), z, item.radius, d.Magnitude, item.limit)
				and quality.inView(d:Dot(right), d:Dot(up), z, item.radius, tx, ty, nx, ny)
			if item.gui.Parent and item.gui.Enabled ~= visible then
				item.gui.Enabled = visible
			end
		end
	end)
	local function update(): string
		local arena = workspace:FindFirstChild("VF_Arena")
		local id = if arena then arena:GetAttribute("MapId") or "DeadHarbor" else "DeadHarbor"
		local origin = if arena then arena:GetAttribute("ArenaOrigin") or Vector3.zero else Vector3.zero
		local deployed = player:GetAttribute("VFDeployReady")
		local tier = if quality.low() then 1 elseif quality.preset() == "High" then 3 else 2
		local key = quality.sceneKey(deployed, id, tier)
		if key ~= current then
			for _, item in paint do
				if item.gui.Parent then
					item.gui.Enabled = true
				end
			end
			table.clear(paint)
			lastEye = nil
			if shell then
				shell:Destroy()
				shell = nil
			end
			current = key
			if key ~= "" then
				local folder = Instance.new("Folder")
				folder.Name = "VF_Environment"
				build(id, layout, harbor, tier, folder, origin)
				folder.Parent = workspace
				indexPaint(folder, paint)
				local map = workspace:FindFirstChild("VF_Training")
				if id == "DeadHarbor" and map then
					-- Keep nearby ribbing and door markings. These layered surfaces can
					-- otherwise cost more draw calls than the entire pier.
					local touchDevice = game:GetService("UserInputService").TouchEnabled
					local cargoLimit = if tier == 1
						then 18
						elseif tier == 2 then (if touchDevice then 22 else 38)
						else 62
					indexPaint(map, paint, cargoLimit)
				end
				if tier > 1 and id ~= "Gridshift" and id ~= "DeadHarbor" then
					local lights = {}
					for _, part in folder:GetChildren() do
						if
							part:IsA("BasePart")
							and part.Name == "Luminaire"
							and part.Position.Y > 4
							and part.Position.Y < 20
						then
							table.insert(lights, part)
						end
					end
					local half, depth = layout.dimensions(id)
					require(script.Parent.HarborReflections)(folder, lights, origin, half, depth)
				end
				shell = folder
			end
		end
		if not quality.menuOpen() then
			local p = presets[if key == "" then "Default" else id]
			local practice = deployed == "TrainingFacility"
			lighting.ClockTime = if practice then 15.4 else p[1]
			local quay = key ~= "" and id == "DeadHarbor"
			-- A low warm sun and cool open shade. Only the existing map
			-- grade changes, with no extra lights or render passes.
			lighting.ShadowSoftness = if quay then 0.23 else defaultSoftness
			lighting.ColorShift_Top = if quay then Color3.fromHex("462208") else defaultSun
			local unlit = quay and tier == 1
			if unlit then
				-- Low omits the floodlights, so keep the sun above the rail.
				lighting.ClockTime = 16.92
			end
			lighting.Brightness = if unlit then 1.94 elseif quay then 2.14 else 1.85
			lighting.EnvironmentDiffuseScale = if unlit then 0.58 elseif quay then 0.48 else 0.5
			lighting.EnvironmentSpecularScale = if quay then 0.86 else 1
			grade.Contrast = if unlit then 0.042 elseif quay then 0.061 else 0.045
			if quay then
				air.Density = if tier == 1 then 0.22 else 0.26
				air.Haze = 1.25
				air.Decay = Color3.fromHex("727C8A")
				grade.Saturation = if tier == 1 then -0.02 else -0.04
			else
				air.Density = if tier == 1 then 0.24 else 0.3
				air.Haze = if tier == 1 then 1.4 else 1.8
				air.Decay = Color3.fromHex("66748B")
				grade.Saturation = if tier == 1 then -0.04 else -0.08
			end
			local dockFill = tier == 1 and key ~= "" and id == "BlackoutPier"
			local target = if practice then .16 elseif unlit then .32 elseif dockFill then .68 else p[5]
			if exposure ~= target then
				exposure, shade, sampleAt = target, 0, 0
				lighting.ExposureCompensation = target
			end
			lighting.Ambient = if tier == 1 and key ~= ""
				then Color3.fromHex(p[2]):Lerp(Color3.fromHex("B7CCE0"), 0.44)
				else Color3.fromHex(p[2])
			if unlit then
				lighting.Ambient = Color3.fromHex("91A6B9")
				lighting.OutdoorAmbient = Color3.fromHex("A3BACD")
			elseif dockFill then
				lighting.Ambient = Color3.fromHex("C0D9E0")
				lighting.OutdoorAmbient = Color3.fromHex("BED7DB")
			else
				lighting.OutdoorAmbient = Color3.fromHex(p[3])
			end
			air.Color = Color3.fromHex(p[4])
			grade.TintColor = if quay
				then Color3.fromHex("FFF6EA")
				elseif key ~= "" and id == "Gridshift" then Color3.fromHex("DAF4FF")
				else Color3.new(1, 1, 1)
		end
		return if key == "" then "" else id
	end
	return update
end
