--!strict
-- DEV_ONLY. Coastal lighting, deck lamps and wind-driven rain in the harbor fixture.
local lighting = game:GetService("Lighting")
local player = game.Players.LocalPlayer
local v, rgb = Vector3.new, Color3.fromHex
local quality = require(script.Parent.HarborQuality)
local warm, steel = rgb("FFB15D"), rgb("374652")

-- Warm vapour at the outlet cools into the sky colour. The crosswind
-- follows the squall. All movement is handled by the native emitter.
local function vent(stack: BasePart, rate: number): ParticleEmitter
	local outlet = Instance.new("Attachment")
	outlet.Name = "WharfOutlet"
	outlet.Position = v(0, stack.Size.Y / 2, 0)
	local steam = Instance.new("ParticleEmitter")
	steam.Name = "WharfSteam"
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb("FFF2DC")),
		ColorSequenceKeypoint.new(0.28, rgb("AC998E")),
		ColorSequenceKeypoint.new(1, rgb("708198")),
	})
	steam.LightInfluence = 0.28
	steam.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 3.5),
		NumberSequenceKeypoint.new(0.42, 12),
		NumberSequenceKeypoint.new(1, 23),
	})
	steam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.07, 0.12),
		NumberSequenceKeypoint.new(0.44, 0.39),
		NumberSequenceKeypoint.new(1, 1),
	})
	steam.Rotation = NumberRange.new(-180, 180)
	steam.RotSpeed = NumberRange.new(-19, 14)
	steam.SpreadAngle = Vector2.new(9, 9)
	steam.Speed = NumberRange.new(6, 8)
	steam.Acceleration = v(-8, -1.8, 0.8)
	steam.Lifetime = NumberRange.new(3.2, 4)
	steam.Rate = rate
	steam.Parent = outlet
	outlet.Parent = stack
	return steam
end

-- Index the four outer barriers once. Only touch the parts on an edge
-- crossing. Preserve the original transparency and all physical queries.
local function perimeter(map: Instance, width: number, depth: number)
	local x, z = width / 2, depth / 2
	local sides: { [number]: { [BasePart]: number } } = { [-1] = {}, [1] = {}, [-2] = {}, [2] = {} }
	local lastX, lastZ = 0, 0
	local function track(part: BasePart)
		if part.Name ~= "Quay" and part.Name ~= "Stanchion" and part.Name ~= "Handrail" then
			return
		end
		local pos = part.Position
		local side = if math.abs(math.abs(pos.X) - x) < 0.6 then math.sign(pos.X)
			elseif math.abs(math.abs(pos.Z) - z) < 0.6 then 2 * math.sign(pos.Z)
			else 0
		if side ~= 0 and sides[side][part] == nil then
			sides[side][part] = part.LocalTransparencyModifier
			if side == lastX or side == lastZ then
				part.LocalTransparencyModifier = 1
			end
		end
	end
	local function release(part: BasePart)
		for _, members in sides do
			if members[part] ~= nil then
				part.LocalTransparencyModifier = members[part]
				members[part] = nil
			end
		end
	end
	local function set(side: number, hidden: boolean)
		if side ~= 0 then
			for part, original in sides[side] do
				part.LocalTransparencyModifier = if hidden then 1 else original
			end
		end
	end
	local function update(active: boolean)
		local cam = workspace.CurrentCamera
		local sx, sz = 0, 0
		if active and cam and cam.CameraType == Enum.CameraType.Custom
			and player.CameraMode ~= Enum.CameraMode.LockFirstPerson then
			local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
			sx = quality.foregroundEdge(eye.X, look.X, x)
			sz = 2 * quality.foregroundEdge(eye.Z, look.Z, z)
		end
		if sx ~= lastX then
			set(lastX, false)
			set(sx, true)
			lastX = sx
		end
		if sz ~= lastZ then
			set(lastZ, false)
			set(sz, true)
			lastZ = sz
		end
	end
	for _, item in map:GetChildren() do
		if item:IsA("BasePart") then
			track(item)
		end
	end
	map.ChildAdded:Connect(function(item)
		if item:IsA("BasePart") then
			track(item)
		end
	end)
	map.ChildRemoved:Connect(function(item)
		if item:IsA("BasePart") then
			release(item)
		end
	end)
	return track, release, update
end

local function sky()
	lighting.ClockTime = 18.26
	lighting.Brightness = 1.85
	lighting.Ambient = rgb("495E74")
	lighting.OutdoorAmbient = rgb("6888A2")
	lighting.ExposureCompensation = 0.04
	lighting.EnvironmentDiffuseScale = 0.5
	lighting.EnvironmentSpecularScale = 1
	lighting.GlobalShadows = true
	local low = quality.low()
	local isTouch = game:GetService("UserInputService").TouchEnabled
	local air = Instance.new("Atmosphere")
	air.Density = if low or isTouch then 0.22 else 0.28
	air.Offset = 0.05
	air.Color = rgb("A8C2D6")
	air.Decay = rgb("7A889B")
	air.Haze = if low or isTouch then 1.1 else 1.5
	air.Glare = 0
	air.Parent = lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Threshold = 1.65
	bloom.Intensity = 0
	bloom.Size = if low or isTouch then 16 else 26
	bloom.Parent = lighting
	local clouds = Instance.new("Clouds")
	clouds.Enabled = not low and not isTouch
	clouds.Density = 0.58
	clouds.Parent = workspace.Terrain
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Contrast = 0.06
	grade.Saturation = if low or isTouch then -0.02 else -0.05
	grade.Parent = lighting
	-- Deployment and the lobby switch independently. Do not leave a tween
	-- running that can overwrite the new map's exposure after a fast deploy.
	local tier = quality.preset()
	local pressure, recovery, frames, elapsed = 0, 0, 0, 0
	local skyPressure = 0
	local shadowPressure = 0
	local detailPressure = 0
	local onHarbor = false
	local deployed = player:GetAttribute("VFDeployReady")
	local optional: { [PostEffect]: boolean } = {}
	for _, effect in lighting:GetChildren() do
		if effect:IsA("SunRaysEffect") or effect:IsA("BloomEffect") then
			optional[effect] = effect.Enabled
		end
	end
	local function budget(playing: boolean)
		local busy = pressure >= 2 or (playing and detailPressure == 3)
		quality.setConstrained(busy)
		local simple = quality.low() or busy
		clouds.Enabled = not simple and not isTouch and skyPressure < 2
		for effect, enabled in optional do
			if effect.Parent then
				effect.Enabled = enabled and not simple and not (playing and skyPressure == 2)
			end
		end
	end
	local function sample(dt: number): boolean
		if dt > 0.2 or quality.menuOpen() then
			return false
		end
		elapsed += dt
		frames += 1
		if elapsed < 1.25 then
			return false
		end
		pressure, recovery = quality.weatherWindow(pressure, recovery, elapsed, frames)
		local wasLight, wasFlat = skyPressure == 2, shadowPressure == 3
		if onHarbor and deployed == "DeadHarbor" and (tier == "Low" or (tier == "Medium" and wasFlat)) then
			detailPressure = quality.detailWindow(detailPressure, elapsed, frames)
		end
		if tier == "Medium" and deployed == "DeadHarbor" then
			if wasLight then
				shadowPressure = quality.shadowWindow(shadowPressure, elapsed, frames)
			else
				skyPressure = quality.skyWindow(skyPressure, elapsed, frames)
			end
		end
		frames, elapsed = 0, 0
		return quality.constrained() ~= (pressure >= 2 or detailPressure == 3) or wasLight ~= (skyPressure == 2)
			or wasFlat ~= (shadowPressure == 3)
	end
	local function weather(harbor: boolean): boolean
		local deployment = player:GetAttribute("VFDeployReady")
		if quality.preset() ~= tier or deployment ~= deployed or onHarbor ~= harbor then
			onHarbor = harbor
			tier = quality.preset()
			deployed = deployment
			skyPressure, shadowPressure, detailPressure = 0, 0, 0
			pressure, recovery, frames, elapsed = 0, 0, 0, 0
		end
		local simple = quality.low()
		local playing = harbor and deployed == "DeadHarbor" and not quality.menuOpen()
		budget(playing)
		lighting.GlobalShadows = not (playing and (simple or shadowPressure == 3))
		clouds.Cover = if harbor then 0.68 else 0.42
		clouds.Color = if harbor then rgb("889DB2") else rgb("9DB2C9")
		bloom.Intensity = if simple then 0.055 elseif harbor then 0.12 else 0.105
		bloom.Size = if simple then 20 elseif harbor then 26 else 32
		bloom.Threshold = if harbor then 1.35 else 1.65
		return simple or isTouch or skyPressure == 2 or quality.constrained()
	end
	return weather, air, grade, sample
end

return function()
	local map = workspace:WaitForChild("VF_Training")
	if workspace:FindFirstChild("VF_Port") then
		return
	end
	local weather, air, grade, sample = sky()
	-- Repaint existing cargo on the client. Retain the server collision volumes.
	local function finish(item: Instance)
		if not item:IsA("BasePart") then
			return
		end
		if item.Name == "Cargo" then
			local p = item.Position
			local coat = if p.Z < -30 then "784134"
				elseif p.X > 30 then (if p.Z > 30 then "864D37" else "345767")
				elseif p.X < -40 then "455868"
				else "3C6267"
			item.Color = rgb(coat):Lerp(steel, ((item:GetAttribute("Serial") or 0) % 4) * 0.055)
		elseif item.Name == "Deck" then
			item.Color = rgb("283947")
		elseif item.Name == "Column" then
			item.Color = rgb("5E4932")
		end
	end
	for _, item in map:GetChildren() do
		finish(item)
	end
	map.ChildAdded:Connect(finish)
	local updateMap = require(script.Parent.ArenaPresentation)(air, grade)
	local activeMap = ""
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
	-- Four strips keep the channel at the horizon without shading a second
	-- full-size deck under the opaque quay or the off-site practice map.
	local harbor = require(game.ReplicatedStorage.shared.DeadHarbor)
	local trackEdge, releaseEdge, updateEdges = perimeter(map, harbor.width, harbor.depth)
	local halfX, halfZ = harbor.width * 0.5 - 1, harbor.depth * 0.5 - 1
	local extent = 540
	local sea: { BasePart } = {}
	for _, side in { -1, 1 } do
		table.insert(sea, part("Channel", v(0, -2.6, side * (extent + halfZ) / 2),
			v(2 * extent, 1, extent - halfZ), rgb("214753")))
		table.insert(sea, part("Channel", v(side * (extent + halfX) / 2, -2.6, 0),
			v(extent - halfX, 1, 2 * halfZ), rgb("214753")))
	end
	local isTouchDevice = game:GetService("UserInputService").TouchEnabled
	local lights: { [PointLight]: { position: Vector3, peak: number } } = {}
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
	local halos: { [BillboardGui]: boolean } = {}
	for _, spec in harbor.floodlights do
		local x, z, h = table.unpack(spec)
		local tip = v(x, h, z)
		part("Mast", tip / 2 + v(x / 2, 0, z / 2), v(0.24, h, 0.24), steel)
		part("Conduit", v(x, 1.25, z), v(0.46, 2.5, 0.46), steel)
		part("Crossarm", tip, v(3.4, 0.16, 0.2), steel)
		local hue = if x < 0 then rgb("8ECAF5") else warm
		for _, s in { -1, 1 } do
			local center = tip + v(1.5 * s, 0, 0)
			local hood = part("Hood", center, v(1.4, 0.32, 1.18), steel)
			hood.Orientation = v(-18, 0, 14 * s)
			local lamp = part("Flood", center, v(1.12, 0.06, 0.90), hue)
			lamp.Material = Enum.Material.Neon
			lamp.CFrame = hood.CFrame * CFrame.new(0, -0.17, 0)
			do
				local glow = Instance.new("BillboardGui")
				halos[glow] = true
				glow.Enabled = false
				glow.Size = UDim2.fromScale(8, 8)
				glow.StudsOffsetWorldSpace = v(0, -0.18, 0)
				glow.LightInfluence = 0
				glow.MaxDistance = 145
				glow.Parent = lamp
				local halo = Instance.new("ImageLabel")
				halo.Image = "rbxasset://textures/particles/forcefield_glow_main.dds"
				halo.Size = UDim2.fromScale(1, 1)
				halo.BackgroundTransparency = 1
				halo.ImageColor3 = hue
				halo.ImageTransparency = 0.39
				halo.Parent = glow
			end
			if s == 1 then
				table.insert(sources, lamp)
				local light = Instance.new("PointLight")
				light.Color = hue
				light.Range = math.min(34, h + 10)
				light.Brightness = 1.85
				if x == 47 or x == 68 then
					-- Put the diffuse portion of the two Quay lamps inside their
					-- light cones so the lane stays legible under the crane.
					local fill = Instance.new("Attachment")
					fill.Name = "QuayFill"
					fill.Parent = lamp
					fill.WorldPosition = v(if x == 47 then 51 else 62, 10, if x == 47 then 22 else 43)
					light.Color = if x == 47 then rgb("FFD29C") else rgb("DAEBFF")
					light.Range = 24
					light.Brightness = 1.64
					light.Parent = fill
				else
					light.Parent = lamp
				end
				lights[light] = { position = center, peak = light.Brightness }
			end
		end
	end
	require(script.Parent.HarborReflections)(scene, sources)
	-- Readable signage is built on the client: the baked plates carry the text
	-- as attributes so the static place stays asset-free and font-free.
	local static = workspace:FindFirstChild("DH_Static")
	local function sign(plate: BasePart, caption: string, detail: string?)
		for _, side in { Enum.NormalId.Back, Enum.NormalId.Front } do
			local face = Instance.new("SurfaceGui")
			face.Face = side
			face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			face.PixelsPerStud = 24
			face.LightInfluence = 0.4
			face.Parent = plate
			local title = Instance.new("TextLabel")
			title.Size = UDim2.fromScale(0.84, if detail then 0.4 else 0.68)
			title.Position = UDim2.fromScale(0.08, 0.14)
			title.BackgroundTransparency = 1
			title.Font = Enum.Font.Oswald
			title.TextScaled = true
			title.TextColor3 = rgb("E8DFC8")
			title.Text = caption
			title.Parent = face
			local rule = Instance.new("Frame")
			rule.BorderSizePixel = 0
			rule.BackgroundColor3 = rgb("C99A3F")
			rule.Position = UDim2.fromScale(0.06, if detail then 0.58 else 0.86)
			rule.Size = UDim2.fromScale(0.88, 0.045)
			rule.Parent = face
			if detail then
				local sub = Instance.new("TextLabel")
				sub.Size = UDim2.fromScale(0.92, 0.26)
				sub.Position = UDim2.fromScale(0.04, 0.66)
				sub.BackgroundTransparency = 1
				sub.Font = Enum.Font.Code
				sub.TextScaled = true
				sub.TextColor3 = rgb("C99A3F")
				sub.Text = detail
				sub.Parent = face
			end
		end
	end
	if static then
		local plates: { any } = {}
		for _, item in static:GetDescendants() do
			if item:IsA("BasePart") then
				local caption = item:GetAttribute("Label")
				if type(caption) == "string" then
					local detail = item:GetAttribute("Detail")
					table.insert(plates, { item, caption, if type(detail) == "string" then detail else nil })
				end
			end
		end
		for _, entry in plates do
			sign(entry[1], entry[2], entry[3])
		end
	end
	-- Drop baked detail cost on Low without changing geometry or collision.
	type Overlay = SurfaceGui | BillboardGui
	local tracked: { [Instance]: boolean } = {}
	local savedGui: { [Overlay]: boolean } = {}
	local savedReflect: { [BasePart]: number } = {}
	local trim: { [BasePart]: Enum.Material } = {}
	local filmOpacity: { [BasePart]: number } = {}
	local stacks: { [BasePart]: boolean } = {}
	local vapour: { [BasePart]: ParticleEmitter } = {}
	local function clearVent(stack: BasePart)
		local steam = vapour[stack]
		if steam then
			vapour[stack] = nil
			steam:Clear()
			if steam.Parent then
				steam.Parent:Destroy()
			end
		end
	end
	local function syncSteam()
		local rate = quality.steamRate(activeMap, game:GetService("UserInputService").TouchEnabled)
		for stack in stacks do
			local steam = vapour[stack]
			if rate == 0 or not stack:IsDescendantOf(workspace) then
				clearVent(stack)
			elseif not steam then
				vapour[stack] = vent(stack, rate)
			elseif steam.Rate ~= rate then
				steam.Rate = rate
			end
		end
	end
	local function track(item: Instance)
		if tracked[item] then
			return
		end
		if item:IsA("SurfaceGui") or item:IsA("BillboardGui") then
			tracked[item] = true
			if not item:IsA("BillboardGui") or not halos[item] then
				savedGui[item] = item.Enabled
			end
		elseif item:IsA("BasePart") then
			tracked[item] = true
			trackEdge(item)
			if (item.Name == "Stack" or item.Name == "Cap") and item.Parent and item.Parent.Name == "Wharf" then
				stacks[item] = true
			end
			if item.Reflectance ~= 0 then
				savedReflect[item] = item.Reflectance
			end
			-- Channel material belongs to the weather budget, never the metal trim pass.
			if item.Name ~= "Channel" and not item.CanCollide and not item.CanQuery and item.Material == Enum.Material.Metal then
				trim[item] = item.Material
			end
			if item.Name == "Runoff" or item.Name == "Sheen" then
				filmOpacity[item] = item.Transparency
			end
		end
	end
	local function collect(root: Instance)
		for _, item in root:GetDescendants() do
			track(item)
		end
	end
	collect(scene)
	if static then
		collect(static)
	end
	local roofs: { BasePart } = {}
	local deckPart: BasePart? = nil
	local finishDeck: ((boolean) -> ())? = nil
	local releaseDeck: (() -> ())? = nil
	-- Range-aware fade for the cosmetic spill only. The visible lamp, mast,
	-- authored local reflections and structural shadow geometry stay intact.
	local function updateSpill(eye: Vector3)
		for light, info in lights do
			local distance = (info.position - eye).Magnitude - light.Range
			local gain = math.clamp((88 - distance) / 38, 0, 1)
			local brightness = info.peak * gain
			if math.abs(light.Brightness - brightness) > 0.02 then
				light.Brightness = brightness
			end
			if light.Enabled ~= (gain > 0) then
				light.Enabled = gain > 0
			end
		end
	end
	local function syncLights()
		activeMap = updateMap()
		local simpleWater = weather(activeMap == "DeadHarbor")
		for _, water in sea do
			water.Material = if simpleWater then Enum.Material.SmoothPlastic else Enum.Material.Glass
			water.Reflectance = if simpleWater then 0.08 else 0.24
		end
		syncSteam()
		if finishDeck then
			finishDeck(activeMap == "DeadHarbor")
		end
		-- Share the weather budget's hysteresis. No per-frame film updates.
		local device = game:GetService("UserInputService")
		local touchFilms = device.TouchEnabled or device.PreferredInput == Enum.PreferredInput.Touch
		local showPools = quality.showFilm(false, touchFilms)
		local showSheen = quality.showFilm(true, touchFilms)
		for film, opacity in filmOpacity do
			if film.Parent then
				local visible = if film.Name == "Sheen" then showSheen else showPools
				film.Transparency = if visible then opacity else 1
			end
		end
		table.clear(roofs)
		local root = if activeMap == "SectorZero"
			then workspace:FindFirstChild("VF_Arena")
			elseif activeMap == "DeadHarbor" then map
			else nil
		if root then
			for _, candidate in root:GetChildren() do
				if (candidate.Name == "Roof" or candidate.Name == "WestCut") and candidate:IsA("BasePart") then
					table.insert(roofs, candidate)
				end
			end
		end
		local lit = quality.lights() and activeMap == "DeadHarbor"
		for glow in halos do
			glow.Enabled = lit
		end
		if lit and workspace.CurrentCamera then
			updateSpill(workspace.CurrentCamera.CFrame.Position)
		else
			for light in lights do
				light.Enabled = false
			end
		end
	end
	-- The collision floor stays Asphalt for footstep audio and movement.
	-- Only the visible surface switches to the inexpensive shader on Low.
	local pavement: BasePart? = nil
	local function applyPreset()
		local low = quality.low()
		syncLights()
		for gui, enabled in savedGui do
			if gui.Parent then
				gui.Enabled = if low then false else enabled
			end
		end
		for p, reflect in savedReflect do
			if p.Parent then
				p.Reflectance = if low or isTouchDevice then 0 else reflect
			end
		end
		for item, material in trim do
			if item.Parent then
				item.Material = if low or isTouchDevice then Enum.Material.SmoothPlastic else material
			end
		end
		local deck = map:FindFirstChild("Deck")
		if deck and deck:IsA("BasePart") then
			if deck ~= deckPart and deck.Material == Enum.Material.Asphalt then
				deckPart = deck
				local paint, dispose = require(script.Parent.QuayFinish)(deck)
				finishDeck, releaseDeck = paint, dispose
				paint(activeMap == "DeadHarbor")
			end
			if low and not pavement then
				local surface = part("Apron", deck.Position, deck.Size, rgb("465F70"))
				surface.CFrame = deck.CFrame
				surface.Material = Enum.Material.SmoothPlastic
				pavement = surface
			end
			if pavement then
				pavement.Transparency = if low then 0 else 1
			end
			deck.LocalTransparencyModifier = if low then 1 else 0
			deck.Reflectance = if low then 0 else 0.09
		end
	end
	local function arenaChanged(child: Instance)
		if child.Name == "VF_Arena" then
			task.defer(syncLights)
		end
	end
	workspace.ChildAdded:Connect(arenaChanged)
	workspace.ChildRemoved:Connect(arenaChanged)
	-- A replicated folder can arrive long before its parts. Batch streamed
	-- arrivals so the Low preset also applies to late scenery and the deck.
	local queued = false
	local function refreshScenery()
		if queued then
			return
		end
		queued = true
		task.delay(0.12, function()
			queued = false
			applyPreset()
		end)
	end
	-- Removing the whole scene does not fire DescendantRemoving on the
	-- scene itself. Release its local attachments as well as individual parts.
	workspace.ChildRemoved:Connect(function(root)
		if root.Name ~= "DH_Static" and root ~= scene then
			return
		end
		for _, item in root:GetChildren() do
			if item:IsA("BasePart") then
				releaseEdge(item)
				tracked[item] = nil
			end
		end
		for stack in stacks do
			if stack:IsDescendantOf(root) then
				clearVent(stack)
				stacks[stack] = nil
				tracked[stack] = nil
			end
		end
	end)
	local function watchStatic(root: Instance)
		root.DescendantAdded:Connect(function(item)
			if item:IsA("BasePart") or item:IsA("SurfaceGui") or item:IsA("BillboardGui") then
				track(item)
				refreshScenery()
			end
		end)
		-- Keep original values until streaming actually removes the instance.
		root.DescendantRemoving:Connect(function(item)
			tracked[item] = nil
			if item:IsA("BasePart") then
				releaseEdge(item)
				if stacks[item] then
					stacks[item] = nil
					clearVent(item)
				end
				savedReflect[item], trim[item], filmOpacity[item] = nil, nil, nil
			elseif item:IsA("SurfaceGui") or item:IsA("BillboardGui") then
				savedGui[item] = nil
			end
		end)
	end
	if static then
		watchStatic(static)
	end
	workspace.ChildAdded:Connect(function(item)
		if item.Name == "DH_Static" then
			watchStatic(item)
			collect(item)
			refreshScenery()
		end
	end)
	local device = game:GetService("UserInputService")
	device:GetPropertyChangedSignal("TouchEnabled"):Connect(refreshScenery)
	device:GetPropertyChangedSignal("PreferredInput"):Connect(refreshScenery)
	map.ChildAdded:Connect(function(item)
		if item.Name == "Deck" then
			refreshScenery()
		end
	end)
	map.ChildRemoved:Connect(function(item)
		if item == deckPart then
			if releaseDeck then
				releaseDeck()
			end
			deckPart, finishDeck, releaseDeck = nil, nil, nil
			if pavement then
				pavement:Destroy()
				pavement = nil
			end
		end
	end)
	applyPreset()
	player:GetAttributeChangedSignal("VFGraphicsPreset"):Connect(function()
		applyPreset()
	end)
	-- Change only local lighting and cosmetic emitters on budget transitions.
	game:GetService("RunService").PreRender:Connect(function(dt)
		updateEdges(activeMap == "DeadHarbor")
		if sample(dt) then
			syncLights()
		end
	end)
	player:GetAttributeChangedSignal("VFMenuOpen"):Connect(syncLights)
	player:GetAttributeChangedSignal("VFReducedMotion"):Connect(syncSteam)
	player:GetAttributeChangedSignal("VFDeployReady"):Connect(syncLights)
	local source = part("Squall", v(55, 22, 70), v(42, 0.1, 42), steel)
	source.Transparency = 1
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Orientation = Enum.ParticleOrientation.VelocityParallel
	rain.Squash = NumberSequence.new(-2.26)
	rain.Size = NumberSequence.new(0.64)
	rain.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.18, 0.48),
		NumberSequenceKeypoint.new(0.87, 0.56),
		NumberSequenceKeypoint.new(1, 1),
	})
	rain.LightInfluence = 0.25
	rain.Color = ColorSequence.new(rgb("ADBFD3"))
	local base = if isTouchDevice then 60 else 190
	rain.Rate = quality.rate(base)
	rain.Lifetime = NumberRange.new(0.46)
	rain.Speed = NumberRange.new(47, 53)
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Acceleration = v(-27, -12, 0)
	rain.Parent = source
	while source.Parent do
		local cam = workspace.CurrentCamera
		if cam and activeMap == "DeadHarbor" and quality.lights() then
			updateSpill(cam.CFrame.Position)
		end
		-- Fade the squall instead of popping it off when the menu opens.
		rain.Rate += (quality.rate(base) - rain.Rate) * 0.3
		-- A disabled emitter costs nothing: no particles are simulated or drawn.
		local exposed = activeMap == "DeadHarbor" or activeMap == "SectorZero"
		if cam and exposed then
			for _, roof in roofs do
				local delta = cam.CFrame.Position - roof.Position
				if
					delta.Y < 0
					and math.abs(delta.X) <= roof.Size.X * 0.5
					and math.abs(delta.Z) <= roof.Size.Z * 0.5
				then
					exposed = false
					break
				end
			end
		end
		if rain.Enabled and not exposed then
			rain:Clear()
		end
		rain.Enabled = rain.Rate > 0.5 and exposed
		if cam and rain.Enabled then
			source.Position = cam.CFrame.Position + v(0, 18, 0) + cam.CFrame.LookVector * 14
		end
		task.wait(0.12)
	end
end
