--!strict
-- DEV_ONLY Foundry art pass. All extra surfaces stay out of camera and gameplay raycasts.
local light = game:GetService("Lighting")
local v, rgb = Vector3.new, Color3.fromHex
local metal, neon = Enum.Material.Metal, Enum.Material.Neon
local warm, black = rgb("FFCA83"), rgb("19232C")
local quality = require(script.Parent.HarborQuality)

local function dusk()
	light.ClockTime = 18.72
	light.Brightness = 2
	light.Ambient = rgb("536073")
	light.OutdoorAmbient = rgb("718397")
	light.EnvironmentDiffuseScale = 0.45
	light.EnvironmentSpecularScale = 0.85
	local air = light:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	air.Color = rgb("95AFC6")
	air.Decay = rgb("677B97")
	air.Density = if quality.low() then 0.3 else 0.42
	air.Offset = 0.05
	air.Haze = if quality.low() then 1.8 else 2.4
	air.Glare = 0
	air.Parent = light
	local bloom = light:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Intensity = if quality.low() then 0.2 else 0.38
		bloom.Size = if quality.low() then 20 else 28
		bloom.Threshold = 1.32
	end
	if quality.low() then
		return
	end
	local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	clouds.Cover = 0.94
	clouds.Density = 0.88
	clouds.Color = rgb("64758C")
	clouds.Parent = workspace.Terrain
end

return function()
	local range = workspace:WaitForChild("VF_Training")
	local foundry = workspace:WaitForChild("VF_Foundry", 15)
	if not foundry or workspace:FindFirstChild("VF_Berth") then
		return
	end
	local player = game:GetService("Players").LocalPlayer
	local lights: { PointLight } = {}
	local scene = Instance.new("Folder")
	scene.Name = "VF_Berth"
	scene.Parent = workspace
	local function trim(pos: Vector3, size: Vector3, color: Color3, material: Enum.Material?): Part
		local part = Instance.new("Part")
		part.Name = "DockDetail"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Position = pos
		part.Size = size
		part.Material = material or metal
		part.Color = color
		part.Parent = scene
		return part
	end
	dusk()
	for _, p in foundry:GetChildren() do
		if p:IsA("BasePart") then
			local gate = math.abs(p.Position.Z + 14) < 0.2 and p.Position.Y > 9
			if not p.CanCollide and (gate or (p.Position.Y >= 25 and p.Position.Z >= -90)) then
				p.LocalTransparencyModifier = 1
			elseif p.Material == neon and (p.Position.Z > -20 or p.Size.X > 6) then
				p.Material = metal
				p.Color = rgb("897358")
			end
		end
	end
	local pad = workspace:FindFirstChildOfClass("SpawnLocation")
	if pad then
		pad.Color = rgb("343F48")
		pad.Material = Enum.Material.DiamondPlate
		for _, d in pad:GetChildren() do
			if d:IsA("Decal") then
				d.Transparency = 1
			end
		end
	end
	for _, p in range:GetChildren() do
		if not p:IsA("BasePart") then
			continue
		end
		if p.Name == "Deck" then
			p.Material = Enum.Material.Asphalt
			p.Color = rgb("46525C")
		elseif p.Name == "GateLight" then
			p.LocalTransparencyModifier = 1
		elseif p.Name == "Wayfinding" and p.Position.Z > -20 and not p.CanQuery and not p.CanCollide then
			p.LocalTransparencyModifier = 1
			local sign = p:FindFirstChildOfClass("SurfaceGui")
			if sign then
				sign.Enabled = false
			end
		elseif p.Name == "Landing" or p.Name == "Launch" then
			p.Material = metal
			p.Color = if p.Name == "Launch" then rgb("854635") else rgb("38536B")
			local face = p.Position + v(0, 0, p.Size.Z / 2 + 0.025)
			for i = -4, 4 do
				trim(face + v(i * p.Size.X / 10, 0, 0), v(0.2, 3.9, 0.06), p.Color:Lerp(black, 0.5))
			end
			for _, s in { -1, 1 } do
				trim(face + v(0, s * 2.06, 0), v(p.Size.X, 0.27, 0.1), black)
			end
		elseif p.Name == "Panel" or p.Name == "Steps" then
			p.Material = Enum.Material.Concrete
			p.Color = rgb("64707A")
		elseif p.Name == "Band" or p.Name == "LaneStripe" or p.Name == "Scale" then
			p.Material = Enum.Material.SmoothPlastic
		end
	end
	for _, s in { -1, 1 } do
		-- Illuminate the bot from each apron edge without blocking either lane.
		local beam = trim(v(s * 14, 14, -42), v(0.24, 28, 0.24), black)
		beam.Transparency = 1
		if not quality.low() then
			local fill = Instance.new("PointLight")
			fill.Color = if s < 0 then rgb("A2C9EE") else rgb("FFD09C")
			fill.Brightness = 1.65
			fill.Range = 26
			fill.Parent = beam
			table.insert(lights, fill)
		end
		for _, x in { 7, 43 } do
			local lamp = trim(v(s * x, 9.65, -12.18), v(1.5, 0.18, 0.52), warm, neon)
			if not quality.low() then
				local pool = Instance.new("PointLight")
				pool.Color = warm
				pool.Brightness = 3.1
				pool.Range = 19
				pool.Parent = lamp
				table.insert(lights, pool)
			end
		end
		for i = 0, 6 do
			local z = -9 - i * 12
			trim(v(s * 25, 0.209, z), v(48, 0.012, 0.064), black)
			trim(v(s * 5, 0.213, z - 2), v(0.22, 0.016, 3), rgb("CCC4A7"))
		end
		for i = 0, 8 do
			trim(v(s * 6, 0.21, -4 - i * 10), v(0.5, 0.016, 9.96), black, Enum.Material.DiamondPlate)
		end
	end
	local function syncLights()
		local on = quality.lights()
		for _, point in lights do
			point.Enabled = on
		end
	end
	if player then
		player:GetAttributeChangedSignal("VFMenuOpen"):Connect(syncLights)
		player:GetAttributeChangedSignal("VFGraphicsPreset"):Connect(syncLights)
	end
	syncLights()
	require(script.Parent.HarborBackdrop)(scene)
	require(script.Parent.HarborCargo)(scene)
	require(script.Parent.HarborDeck)(scene)
	-- A small falling volume follows the player. No per-drop parts or physics.
	local source = trim(v(0, 20, 0), v(54, 0.1, 54), black)
	source.Transparency = 1
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Squash = NumberSequence.new(-1.9)
	rain.Size = NumberSequence.new(0.43)
	rain.Transparency = NumberSequence.new(0.63)
	rain.Color = ColorSequence.new(rgb("C0D4EA"))
	local base = if game:GetService("UserInputService").TouchEnabled then 90 else 245
	rain.Rate = quality.rate(base)
	rain.Lifetime = NumberRange.new(0.44)
	rain.Speed = NumberRange.new(47, 53)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Acceleration = v(-14, -12, 0)
	rain.Parent = source
	while source.Parent do
		local cam = workspace.CurrentCamera
		rain.Rate += (quality.rate(base) - rain.Rate) * 0.3
		-- A disabled emitter costs nothing: no particles are simulated or drawn.
		rain.Enabled = rain.Rate > 0.5
		if cam and rain.Enabled then
			source.Position = cam.CFrame.Position + v(0, 17, 0)
		end
		task.wait(0.12)
	end
end
