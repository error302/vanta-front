--!strict
-- Local-only presentation of the server's accepted equipment burst marker.
-- Existing gameplay and damage stay on the server. This script never sends an input.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local debris = game:GetService("Debris")
local tween = game:GetService("TweenService")
local guiService = game:GetService("GuiService")
local player = players.LocalPlayer
local policy = require(storage.shared.EquipmentVisualPolicy)
local audio = require(script.Parent.GameAudio)
local quality = require(script.Parent.HarborQuality)
local smokeTexture = "rbxasset://textures/particles/smoke_main.dds"
local sparkTexture = "rbxasset://textures/particles/sparkles_main.dds"
local seen: { [Instance]: boolean } = setmetatable({}, { __mode = "k" })
local active = 0

local function emitter(parent: BasePart, name: string, texture: string): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = texture
	e.Enabled = false
	e.Rate = 0
	e.LightInfluence = 0.35
	e.Rotation = NumberRange.new(-180, 180)
	e.RotSpeed = NumberRange.new(-28, 28)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = parent
	return e
end

local function render(pos: Vector3, plan: policy.Plan)
	local anchor = Instance.new("Part")
	anchor.Name = "VF_LocalEquipmentBurst"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.CastShadow = false
	anchor.Size = Vector3.one * 0.1
	anchor.Transparency = 1
	anchor.Position = pos
	anchor.Parent = workspace
	active += 1
	anchor.Destroying:Once(function()
		active = math.max(0, active - 1)
	end)
	debris:AddItem(anchor, policy.CleanupAfter)

	-- A broad soft plume makes the impact readable after the initial beat.
	local haze = emitter(anchor, "AfterglowDust", smokeTexture)
	haze.Color = ColorSequence.new(Color3.fromHex("A39782"), Color3.fromHex("4D5159"))
	haze.Lifetime = NumberRange.new(0.8, 1.75)
	haze.Speed = NumberRange.new(4, 9)
	haze.Drag = 3
	haze.Acceleration = Vector3.new(0, 3, 0)
	haze.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.5),
		NumberSequenceKeypoint.new(0.35, 4.2),
		NumberSequenceKeypoint.new(1, 5.5),
	})
	haze.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(0.2, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	haze:Emit(plan.haze)
	if plan.glow > 0 then
		local glow = emitter(anchor, "WarmBloom", smokeTexture)
		glow.Color = ColorSequence.new(Color3.fromHex("FFC383"), Color3.fromHex("B96A3C"))
		glow.LightEmission = 0.6
		glow.Lifetime = NumberRange.new(0.20, 0.34)
		glow.Speed = NumberRange.new(2, 5)
		glow.Size = NumberSequence.new(2.1, 5)
		glow.Transparency = NumberSequence.new(0.23, 1)
		glow:Emit(plan.glow)
	end
	if plan.flecks > 0 then
		local flecks = emitter(anchor, "SoftSparks", sparkTexture)
		flecks.Color = ColorSequence.new(Color3.fromHex("F7CD91"), Color3.fromHex("BC7953"))
		flecks.LightEmission = 0.45
		flecks.Lifetime = NumberRange.new(0.25, 0.55)
		flecks.Speed = NumberRange.new(6, 11)
		flecks.Drag = 4
		flecks.Size = NumberSequence.new(0.20, 0.05)
		flecks.Transparency = NumberSequence.new(0.2, 1)
		flecks:Emit(plan.flecks)
	end
	if plan.light then
		local light = Instance.new("PointLight")
		light.Color = Color3.fromHex("FFBC83")
		light.Brightness = 2
		light.Range = 16
		light.Shadows = false
		light.Parent = anchor
		tween:Create(light, TweenInfo.new(0.24), { Brightness = 0 }):Play()
	end
	audio.Play("EquipmentBurst", { position = pos })
end

local function consider(marker: Instance)
	if marker.Name ~= "VF_Burst" or not marker:IsA("BasePart") or seen[marker] then
		return
	end
	local cam = workspace.CurrentCamera
	local stamp = marker:GetAttribute("VFImpactAt")
	if not cam or type(stamp) ~= "number" then
		return
	end
	seen[marker] = true
	-- Suppress the server's legacy glow on clients with this new effect,
	-- including reduced-flash mode. No duplicate bright flashes.
	marker.LocalTransparencyModifier = 1
	local reduced = player:GetAttribute("VFReducedFlash") == true
		or player:GetAttribute("VFReducedMotion") == true
		or guiService.ReducedMotionEnabled
	local plan = policy.plan(
		workspace:GetServerTimeNow() - stamp,
		(cam.CFrame.Position - marker.Position).Magnitude,
		player:GetAttribute("VFDeployReady") ~= nil,
		player:GetAttribute("VFMenuOpen") == true,
		quality.low() or quality.constrained(),
		reduced,
		active
	)
	if plan then
		render(marker.Position, plan)
	end
end

local art = require(script.Parent.RewardArt)
local rewards = require(storage.shared.RewardSelection)
local models = 0
local lastWarning = 0
local function pulse(anchor: BasePart)
	local entry = rewards.Catalog[anchor:GetAttribute("Reward")]
	local cam = workspace.CurrentCamera
	local to = anchor:GetAttribute("Destination")
	local remaining = (anchor:GetAttribute("Ends") or 0) - workspace:GetServerTimeNow()
	if
		not entry
		or not entry.legacyIndex
		or not cam
		or not to
		or remaining <= 0
		or player:GetAttribute("VFDeployReady") ~= "DeadHarbor"
	then
		return
	end
	local distance = (to - cam.CFrame.Position).Magnitude
	if distance > 150 then
		return
	end
	local hostile = anchor:GetAttribute("Side") ~= player:GetAttribute("VFTeam")
	local color = if hostile then Color3.fromHex("FF6D47") else Color3.fromHex("62DBEC")
	local radius = anchor:GetAttribute("Radius")
	if radius then
		-- A persistent footprint communicates the impact even with flashes disabled.
		local disk = Instance.new("Part")
		disk.Name = "PulseArea"
		disk.CanQuery, disk.CanTouch, disk.CanCollide, disk.CastShadow = false, false, false, false
		disk.Anchored = true
		disk.Shape = Enum.PartType.Cylinder
		disk.Size = Vector3.new(0.08, radius * 2, radius * 2)
		disk.Color = color
		disk.Transparency = 0.76
		local floor = workspace:Raycast(to, -Vector3.yAxis * 16)
		disk.CFrame = CFrame.new(if floor then floor.Position + Vector3.yAxis * 0.1 else to - Vector3.yAxis * 2.5)
			* CFrame.Angles(0, 0, math.pi / 2)
		disk.Parent = anchor
		tween:Create(disk, TweenInfo.new(remaining), { Transparency = 0.57 }):Play()
		task.delay(remaining, function()
			if disk.Parent then
				tween:Create(disk, TweenInfo.new(0.28), { Transparency = 1 }):Play()
			end
		end)
		if hostile and distance < radius + 10 and os.clock() - lastWarning > 0.8 then
			lastWarning = os.clock()
			audio.Play("HudReady")
		end
	end
	local budget = if quality.low() or quality.constrained() then 2 else 6
	if models >= budget then
		return
	end
	local model = art.build(entry.legacyIndex)
	model:ScaleTo(if radius then 0.25 else 0.44)
	local from = anchor.Position
	local dir = to - from
	local rotation = if dir.Magnitude > 0.1 and math.abs(dir.Unit.Y) < 0.95
		then CFrame.lookAt(from, to).Rotation * CFrame.Angles(0, math.pi / 2, 0)
		else CFrame.identity
	model:PivotTo(rotation + from)
	model.Parent = anchor
	models += 1
	model.Destroying:Once(function()
		models -= 1
	end)
	if dir.Magnitude > 0.1 then
		local cursor = Instance.new("Vector3Value")
		cursor.Value = from
		cursor.Parent = anchor
		cursor.Changed:Connect(function(pos)
			if model.Parent then
				model:PivotTo(rotation + pos)
			end
		end)
		tween:Create(cursor, TweenInfo.new(remaining, Enum.EasingStyle.Linear), { Value = to }):Play()
	end
	debris:AddItem(model, remaining)
end

local function observe(child: Instance)
	if child.Name == "VF_FieldPulse" and child:IsA("BasePart") then
		task.defer(pulse, child)
		return
	end
	if child.Name ~= "VF_Burst" or not child:IsA("BasePart") then
		return
	end
	-- Attribute replication can be delayed relative to ChildAdded.
	local changed: RBXScriptConnection? = nil
	local removed: RBXScriptConnection? = nil
	local function cleanup()
		if changed then
			changed:Disconnect()
			changed = nil
		end
		if removed then
			removed:Disconnect()
			removed = nil
		end
	end
	local function ready()
		if type(child:GetAttribute("VFImpactAt")) == "number" then
			cleanup()
			task.defer(consider, child)
		end
	end
	changed = child:GetAttributeChangedSignal("VFImpactAt"):Connect(ready)
	removed = child.Destroying:Connect(cleanup)
	ready()
end
workspace.ChildAdded:Connect(observe)
for _, child in workspace:GetChildren() do
	observe(child)
end
