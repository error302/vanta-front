--!strict
-- DEV_ONLY. Coastal lighting, deck lamps and wind-driven rain in the harbor fixture.
local lighting = game:GetService("Lighting")
local player = game.Players.LocalPlayer
local v, rgb = Vector3.new, Color3.fromHex
local warm, steel = rgb("FFBE74"), rgb("374652")
local function sky()
	lighting.ClockTime = 19.05
	lighting.Brightness = 1.85
	lighting.Ambient = rgb("687787")
	lighting.OutdoorAmbient = rgb("8B9BAD")
	lighting.ExposureCompensation = 0.12
	lighting.EnvironmentDiffuseScale = 0.5
	lighting.EnvironmentSpecularScale = 1
	lighting.GlobalShadows = true
	local air = Instance.new("Atmosphere")
	air.Density = 0.46
	air.Offset = 0.05
	air.Color = rgb("9BAEC1")
	air.Decay = rgb("66748B")
	air.Haze = 3.25
	air.Glare = 0
	air.Parent = lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Threshold = 0.98
	bloom.Intensity = 0.64
	bloom.Size = 32
	bloom.Parent = lighting
	local clouds = Instance.new("Clouds")
	clouds.Cover = 0.94
	clouds.Density = 0.87
	clouds.Color = rgb("465364")
	clouds.Parent = workspace.Terrain
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast = 0.02
	grade.Saturation = -0.21
	grade.Parent = lighting
end

return function()
	local map = workspace:WaitForChild("VF_Training")
	if workspace:FindFirstChild("VF_Port") then
		return
	end
	sky()
	local scene = Instance.new("Folder")
	scene.Name = "VF_Port"
	scene.Parent = workspace
	local function part(name: string, pos: Vector3, size: Vector3, color: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Metal
		p.Color = color
		p.Size = size
		p.Position = pos
		p.Parent = scene
		return p
	end
	local sea = part("Channel", v(0, -2.6, 0), v(1400, 1, 1400), rgb("214753"))
	sea.Material = Enum.Material.Glass
	sea.Reflectance = 0.24
	if not workspace:FindFirstChild("DH_Static") then
		local horizon = Instance.new("Model")
		horizon.Name = "Wharf"
		require(script.Parent.HarborHorizon)(horizon)
		horizon:PivotTo(horizon:GetPivot() + v(52, 0, 0))
		horizon.Parent = scene
		require(script.Parent.HarborFreight)(scene, map)
		require(script.Parent.HarborApron)(scene)
	end
	local sources: { BasePart } = {}
	for _, spec in
		{
			{ 68, 45, 18 },
			{ 47, 31, 18 },
			{ 82, -3, 24 },
			{ 45, -23, 21 },
			{ 8, 24, 19 },
			{ -23, 9, 17 },
			{ -43, 45, 22 },
			{ -43, -32, 18 },
			{ 17, -51, 20 },
			{ -30, -71, 21 },
			{ -86, -23, 19 },
		}
	do
		local x, z, h = table.unpack(spec)
		local tip = v(x, h, z)
		part("Mast", tip / 2 + v(x / 2, 0, z / 2), v(0.24, h, 0.24), steel)
		part("Conduit", v(x, 1.25, z), v(0.46, 2.5, 0.46), steel)
		part("Crossarm", tip, v(3.4, 0.16, 0.2), steel)
		local hue = if x < 0 then rgb("BBDDF9") else warm
		for _, s in { -1, 1 } do
			local center = tip + v(1.5 * s, 0, 0)
			part("Hood", center, v(1.4, 0.32, 1.18), steel)
			local lamp = part("Flood", center - v(0, 0.195, 0), v(1.28, 0.12, 1.08), hue)
			lamp.Material = Enum.Material.Neon
			lamp.Orientation = v(-18, 0, 14 * s)
			local glow = Instance.new("BillboardGui")
			glow.Size = UDim2.fromScale(14, 14)
			glow.StudsOffsetWorldSpace = v(0, -0.18, 0)
			glow.LightInfluence = 0
			glow.MaxDistance = 145
			glow.Parent = lamp
			local halo = Instance.new("ImageLabel")
			halo.Image = "rbxasset://textures/particles/forcefield_glow_main.dds"
			halo.Size = UDim2.fromScale(1, 1)
			halo.BackgroundTransparency = 1
			halo.ImageColor3 = hue
			halo.ImageTransparency = 0.23
			halo.Parent = glow
			if s == 1 then
				table.insert(sources, lamp)
				local light = Instance.new("PointLight")
				light.Color = hue
				light.Range = math.min(40, h + 17)
				light.Brightness = 2.1
				light.Parent = lamp
			end
		end
	end
	for _, s in { -1, 1 } do
		for i = -6, 6 do
			local x, z = 99.6 * s, i * 13
			part("Railing", v(x, 4.6, z), v(0.13, 2.6, 0.14), steel)
			for _, y in { 4.3, 5.85 } do
				part("Rail", v(x, y, z), v(0.16, 0.14, 13), steel)
			end
			part("Edge", v(x - s * 0.64, 3.1, z), v(0.4, 0.23, 2.6), rgb("C4883E"))
		end
	end
	require(script.Parent.HarborReflections)(scene, sources)
	local source = part("Squall", v(55, 22, 70), v(55, 0.1, 55), steel)
	source.Transparency = 1
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Squash = NumberSequence.new(-2.26)
	rain.Size = NumberSequence.new(0.48)
	rain.Transparency = NumberSequence.new(0.64)
	rain.Color = ColorSequence.new(rgb("ADBFD3"))
	rain.Rate = if game:GetService("UserInputService").TouchEnabled then 185 else 410
	rain.Lifetime = NumberRange.new(0.46)
	rain.Speed = NumberRange.new(47, 53)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Acceleration = v(-27, -12, 0)
	rain.Parent = source
	while source.Parent do
		local cam = workspace.CurrentCamera
		rain.Enabled = player:GetAttribute("VFReducedMotion") ~= true and player:GetAttribute("VFMenuOpen") ~= true
		if cam and rain.Enabled then
			source.Position = cam.CFrame.Position + v(0, 18, 0) + cam.CFrame.LookVector * v(10, 0, 10)
		end
		task.wait(0.2)
	end
end
