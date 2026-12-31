--!strict
-- DEV_ONLY: a floating arcade projector, separate from the character and physics.
local storage = game:GetService("ReplicatedStorage")
local shared = storage:WaitForChild("shared")
local cfg = require(shared:WaitForChild("MovementConfig"))
local Arc = require(shared:WaitForChild("ArcBuild"))
local WeaponFeel = require(shared:WaitForChild("WeaponFeel"))
local AudioMixer = require(shared:WaitForChild("AudioMixer"))
local EffectLevels = require(shared:WaitForChild("EffectLevels"))
local motionFX = require(script.Parent.MovementFX)
local sprintCarry, tacticalCarry = 0, 0
local GameAudio = require(script.Parent.GameAudio)
local Inputs = require(script.Parent.Inputs)
local players = game:GetService("Players")
local user = game:GetService("UserInputService")
local player = players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "VF_Range"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.DisplayOrder = -1
gui.Parent = player:WaitForChild("PlayerGui")
-- Keep controls and ammo clear of cutouts. The camera ray uses the whole image.
local aimLayer = Instance.new("ScreenGui")
aimLayer.Name = "VF_AimLayer"
aimLayer.ResetOnSpawn = false
aimLayer.ScreenInsets = Enum.ScreenInsets.None
aimLayer.ClipToDeviceSafeArea = false
aimLayer.DisplayOrder = gui.DisplayOrder
aimLayer.Parent = gui.Parent
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	aimLayer.Enabled = gui.Enabled
end)
gui.Destroying:Connect(function()
	aimLayer:Destroy()
end)
local aqua = Color3.fromHex("49DFDB")
local dark = Color3.fromHex("0C1016")
local function label(size: UDim2, pos: UDim2, fontSize: number): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = pos
	t.Size = size
	t.BackgroundTransparency = 1
	t.FontFace = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
	t.TextSize = fontSize
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.5
	t.Text = ""
	t.Parent = aimLayer
	return t
end
local updateHUD = require(script.Parent.CombatHUD)(gui, aimLayer)
local controls = require(script.Parent.ControlMath)
local reticle = label(UDim2.fromOffset(32, 32), UDim2.fromScale(0.5, 0.5), 24)
reticle.Name = "TrainingReticle"
local dot = Instance.new("Frame")
dot.Name = "FocusDot"
dot.Size = UDim2.fromOffset(5, 5)
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.BackgroundColor3 = Color3.fromHex("FF4135")
dot.BorderSizePixel = 0
dot.Visible = false
dot.Parent = reticle
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0.5, 0)
corner.Parent = dot
local function outline(frame: Frame)
	local stroke = Instance.new("UIStroke")
	stroke.Color = dark
	stroke.Transparency = 0.2
	stroke.Parent = frame
end
outline(dot)
local aimDot = dot:Clone()
aimDot.Name = "AimDot"
aimDot.Size = UDim2.fromOffset(2, 2)
aimDot.BackgroundColor3 = Color3.fromHex("F5F5F3")
local aimDotStroke = aimDot:FindFirstChildOfClass("UIStroke")
if aimDotStroke then
	aimDotStroke.Thickness = 0.65
	aimDotStroke.Transparency = 0.72
end
aimDot.Parent = reticle
local function ticks(name: string, angle: number, radius: number, length: number, width: number, color: Color3)
	local group = Instance.new("Frame")
	group.Name = name
	group.BackgroundTransparency = 1
	group.Size = UDim2.fromScale(1, 1)
	group.Visible = false
	group.Parent = reticle
	for i = 0, 3 do
		local degrees = i * 90 + angle
		local a = math.rad(degrees)
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0.5, 0.5)
		line.Position = UDim2.new(0.5, math.cos(a) * radius, 0.5, math.sin(a) * radius)
		line.Rotation = degrees
		line.Size = UDim2.fromOffset(length, width)
		line.BackgroundColor3 = color
		line.BorderSizePixel = 0
		line.Parent = group
		outline(line)
	end
	return group
end
local lastCrossAlpha = -1
-- Restrained four-tick HUD artwork, inspired by the owner's COD reference.
local crosshair = ticks("Crosshair", 0, 14, 7, 1, Color3.fromHex("F5F5F3"))
for _, tick in crosshair:GetChildren() do
	if tick:IsA("Frame") then
		local stroke = tick:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = 0.65
			stroke.Transparency = 0.72
		end
	end
end
local confirm = ticks("ConfirmedHit", 45, 10, 9, 2, Color3.fromHex("FF634E"))
-- A second, color-independent channel for confirmed precision hits.
local headUntil = 0
local headCue = Instance.new("TextLabel")
headCue.Name = "ConfirmedHeadshot"
headCue.AnchorPoint = Vector2.new(0.5, 1)
headCue.Position = UDim2.new(0.5, 0, 0.5, -24)
headCue.Size = UDim2.fromOffset(132, 20)
headCue.BackgroundTransparency = 1
headCue.Font = Enum.Font.GothamBold
headCue.TextSize = 13
headCue.TextColor3 = Color3.fromHex("FFD181")
headCue.TextStrokeTransparency = 0.16
headCue.Text = "HEADSHOT"
headCue.Visible = false
headCue.Parent = reticle
local confirmScale = Instance.new("UIScale")
confirmScale.Scale = 1
confirmScale.Parent = confirm
local markerLines: { [Frame]: UIStroke } = {}
for _, line in confirm:GetChildren() do
	if line:IsA("Frame") then
		markerLines[line] = line:FindFirstChildOfClass("UIStroke") :: UIStroke
	end
end
local hitColor = Color3.new(1, 1, 1)
local downColor = Color3.fromHex("FF5B3A")
local reloadTrack = Instance.new("Frame")
reloadTrack.Name = "ReloadProgress"
reloadTrack.Size = UDim2.fromOffset(44, 3)
reloadTrack.AnchorPoint = Vector2.new(0.5, 0)
reloadTrack.Position = UDim2.new(0.5, 0, 0.5, 21)
reloadTrack.BackgroundColor3 = dark
reloadTrack.BackgroundTransparency = 0.25
reloadTrack.BorderSizePixel = 0
reloadTrack.Visible = false
reloadTrack.Parent = reticle
outline(reloadTrack)
local reloadFill = Instance.new("Frame")
reloadFill.Name = "Fill"
reloadFill.Size = UDim2.fromScale(0, 1)
reloadFill.BackgroundColor3 = aqua
reloadFill.BorderSizePixel = 0
reloadFill.Parent = reloadTrack
-- Honest status line: with no uploaded audio IDs the weapon is silent, and the
-- HUD says so for a few seconds instead of pretending a sound played.
local audioNote = label(UDim2.fromOffset(360, 14), UDim2.new(0.5, 0, 1, -14), 10)
audioNote.Name = "AudioNote"
audioNote.TextColor3 = Color3.fromHex("9FB4C4")
audioNote.Text = ""
local function part(name: string, size: Vector3, color: Color3, glow: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = if glow then Enum.Material.Neon else Enum.Material.Metal
	p.Parent = workspace
	return p
end
local model = Instance.new("Model")
model.Name = "VF_Pulse"
model.Parent = workspace
local function piece(pos: Vector3, size: Vector3, color: Color3, glow: boolean, angle: number): Part
	local p = part("Shell", size, color, glow)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, angle)
	p.Parent = model
	return p
end
local v = Vector3.new
local function disc(z: number, d: number, depth: number, color: Color3, glow: boolean): Part
	local ring = piece(v(0, 0, z), v(depth, d, d), color, glow, 0)
	ring.CFrame = CFrame.new(0, 0, z) * CFrame.Angles(0, math.pi / 2, 0)
	ring.Shape = Enum.PartType.Cylinder
	return ring
end
local silver = Color3.fromHex("B7CED9")
local alloy = Color3.fromHex("425365")
local orange = Color3.fromHex("FF9D36")
-- One short-lived local trace per accepted shot. Reuse the geometry even
-- when multiple replies arrive in a single network frame.
local hot = Color3.fromHex("FFF1C2")
-- Effects are world-space traces, so they cannot live under the pivoted prop
-- model. Keep them in one folder owned by this GUI and release it on teardown.
local effects = Instance.new("Folder")
effects.Name = "VF_PulseEffects"
effects.Parent = workspace
gui.Destroying:Connect(function()
	effects:Destroy()
end)
local function effect(name: string, size: Vector3, color: Color3)
	local p = part(name, size, color, true)
	p.Transparency = 1
	p.Parent = effects
	return p
end
-- Pooled ring buffer of fast local tracers so rapid automatic fire shows a
-- crisp streak per shot immediately on trigger press (server owns outcomes).
type TracerSlot = { trail: Part, halo: Part, at: number }
local tracerPool: { TracerSlot } = {}
local TRACER_COUNT = 6
local TRACER_LIFE = 0.095
local tracerIndex = 0
local traceEnd = -1
for _ = 1, TRACER_COUNT do
	tracerPool[#tracerPool + 1] = {
		trail = effect("PulseTrail", v(0.024, 0.024, 1), hot),
		halo = effect("PulseHalo", v(0.072, 0.072, 1), orange),
		at = -1,
	}
end
local flare = effect("ArcFlare", v(0.15, 0.15, 0.15), hot)
flare.Shape = Enum.PartType.Ball
local sparks: { Part } = {}
for i = 1, 6 do
	sparks[i] = effect("PulseSpark", v(0.028, 0.028, 0.2), if i % 2 == 0 then hot else orange)
end
local muzzleFlash = effect("PulseMuzzleFlash", v(0.22, 0.22, 0.22), hot)
muzzleFlash.Shape = Enum.PartType.Ball
local muzzleLight = Instance.new("PointLight")
muzzleLight.Name = "VF_MuzzleLight"
muzzleLight.Color = hot
muzzleLight.Brightness = 3.0
muzzleLight.Range = 11
muzzleLight.Shadows = false
muzzleLight.Enabled = false
muzzleLight.Parent = muzzleFlash
local shotParams = RaycastParams.new()
local lastCamLook: Vector3? = nil
local swayVelY = 0
local traceAt = -1
local impact: CFrame? = nil
local killFlashUntil = 0
local lastDowns = 0
local lastRoundKills = player:GetAttribute("VFRoundKills") or 0
local function placeTrace(slot: TracerSlot, startPos: Vector3, endPos: Vector3): boolean
	local length, midpoint = WeaponFeel.TraceSpan((endPos - startPos).Magnitude)
	if length == 0 then
		return false
	end
	local cf = CFrame.lookAt(startPos:Lerp(endPos, midpoint), endPos)
	slot.trail.Size = v(0.024, 0.024, length)
	slot.halo.Size = v(0.072, 0.072, length)
	slot.trail.CFrame = cf
	slot.halo.CFrame = cf
	return true
end
local function emitTracer(startPos: Vector3, endPos: Vector3, normal: Vector3?, now: number)
	local nextIndex = tracerIndex % TRACER_COUNT + 1
	local slot = tracerPool[nextIndex]
	if not placeTrace(slot, startPos, endPos) then
		return
	end
	tracerIndex = nextIndex
	slot.trail.Transparency = 0.14
	slot.halo.Transparency = 0.62
	slot.at = now
	traceEnd = now + TRACER_LIFE
	flare.Position = startPos
	flare.Transparency = 0.15
	traceAt = now
	if not normal and impact then
		for _, spark in sparks do
			spark.Transparency = 1
		end
	end
	-- Positive local Z faces out of the wall. Use a stable tangent for floors.
	local axis = if normal and math.abs(normal.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis
	impact = if normal then CFrame.lookAt(endPos, endPos - normal, axis) else nil
end
local function fadeTrace(now: number)
	if traceEnd < 0 then
		return
	end
	if now >= traceEnd then
		traceEnd = -1
		now = math.huge
	end
	for _, slot in tracerPool do
		if slot.at >= 0 then
			local age = math.clamp((now - slot.at) / TRACER_LIFE, 0, 1)
			slot.trail.Transparency = math.min(1, 0.14 + age * 0.86)
			slot.halo.Transparency = math.min(1, 0.62 + age * 0.38)
			if age >= 1 then
				slot.at = -1
			end
		end
	end
	if traceAt < 0 then
		return
	end
	local t = math.clamp((now - traceAt) / 0.09, 0, 1)
	flare.Transparency = math.min(1, 0.15 + t * 0.85)
	local frame = impact
	if frame then
		-- Reduce flash scales the impact sparks. Full removes them; the main
		-- trace still marks where the shot landed.
		local flash = EffectLevels.Flash(player:GetAttribute("VFReduceFlash"), player:GetAttribute("VFReducedFlash"))
		for i, spark in sparks do
			if flash <= 0 or t >= 1 then
				spark.Transparency = 1
				continue
			end
			local angle = i * 2 * math.pi / #sparks + traceAt % 6 + 0.13 * (i % 3)
			local distance, depth, alpha = WeaponFeel.Spark(t, i)
			spark.CFrame = frame
				* CFrame.Angles(0, 0, angle)
				* CFrame.new(distance, 0, depth)
				* CFrame.Angles(0, 1.1, 0)
			spark.Transparency = 1 - alpha * (0.5 + 0.5 * flash)
		end
	end
	if t == 1 then
		traceAt = -1
		impact = nil
	end
end
local base = piece(v(0, 0, 0), v(0.06, 0.06, 0.06), dark, false, 0)
model.PrimaryPart = base
local core = piece(v(0, 0, -0.93), v(0.38, 0.38, 0.38), aqua, true, 0)
core.Shape = Enum.PartType.Ball
disc(-0.41, 0.41, 0.63, alloy, false)
disc(-0.78, 0.49, 0.065, dark, false)
disc(-0.69, 0.43, 0.05, aqua, true)
disc(-0.16, 0.59, 0.24, dark, false)
disc(0.025, 0.52, 0.12, silver, false)
disc(0.11, 0.5, 0.055, dark, false)
disc(0.15, 0.465, 0.035, aqua, true)
disc(0.205, 0.51, 0.09, alloy, false)
disc(0.276, 0.45, 0.065, dark, false)
disc(0.315, 0.34, 0.025, silver, false)
disc(0.34, 0.31, 0.036, dark, false)
disc(0.37, 0.19, 0.035, aqua, true)
disc(0.395, 0.14, 0.025, dark, false)
disc(0.416, 0.06, 0.02, aqua, true)
for i = 0, 5 do
	local a = i * math.pi / 3
	local axis = v(-math.sin(a), math.cos(a), 0)
	local rim = axis * 0.278
	piece(rim + v(0, 0, -0.46), v(0.175, 0.09, 0.81), dark, false, a)
	piece(axis * 0.329 + v(0, 0, -0.24), v(0.148, 0.05, 0.38), if i == 1 or i == 4 then orange else silver, false, a)
	piece(axis * 0.322 + v(0, 0, -0.68), v(0.049, 0.025, 0.36), aqua, true, a)
	piece(axis * 0.277 + v(0, 0, 0.165), v(0.094, 0.055, 0.28), alloy, false, a)
	piece(axis * 0.281 + v(0, 0, 0.31), v(0.058, 0.036, 0.026), orange, false, a)
end
for i = 0, 4 do
	piece(v(0, 0.367, -0.36 + 0.061 * i), v(0.09, 0.012, 0.026), dark, false, 0)
end
local cyber = require(script.Parent.CyberView)
local eye = v(0, 0.64, 0.19)
if cyber.arc then
	for _, p in model:GetChildren() do
		if p == base or p == core then
			p.Transparency = 1
		else
			p:Destroy()
		end
	end
	local shell = cyber.arc:Clone()
	cyber.tone(shell)
	shell.Anchored = true
	shell.CanCollide = false
	shell.CanTouch = false
	shell.CanQuery = false
	shell.Massless = true
	shell.CFrame = CFrame.new(0, -0.02, -0.1627) * cyber.flip
	shell.Name = "TrialShell"
	shell.Parent = model
	core.Position = v(0, 0.065, -1.55)
	-- DEV_ONLY open arch mounted on ARC-7's existing twin posts.
	local anchor = Instance.new("Attachment")
	anchor.Name = "FocusCenter"
	anchor.Position = eye
	anchor.Parent = base
end
local leftGrip = model:FindFirstChild("LeftGripAttachment", true) :: Attachment?
if not leftGrip or not leftGrip:IsA("Attachment") then
	local att = Instance.new("Attachment")
	att.Name = "LeftGripAttachment"
	att.CFrame = CFrame.new(-0.19, -0.13, -0.82) * CFrame.Angles(0.22, -0.15, -0.42)
	att.Parent = base
	leftGrip = att
end
local rightGrip = model:FindFirstChild("RightGripAttachment", true) :: Attachment?
if not rightGrip or not rightGrip:IsA("Attachment") then
	local att = Instance.new("Attachment")
	att.Name = "RightGripAttachment"
	att.CFrame = CFrame.new(0.01, -0.31, 0.11) * CFrame.Angles(0.06, 0.1, 0)
	att.Parent = base
	rightGrip = att
end
local kick, velocity = 0, 0
local nextPulse = -100
local hitUntil = 0
local hits = 0
-- Virtual recoil presentation: kick decays back to zero, aim is never changed.
local shotCount, lastShotAt = 0, -100
local absorbPitch, absorbYaw = 0, 0
local bloomCharge = 0
local flashUntil = 0
local shotToken = 0
-- Viewmodel presentation state. Purely cosmetic: the server owns ammo, cadence
-- and aim validation, and none of these clocks can trigger a shot.
local view = WeaponFeel.NewView()
local inspectRequest = false
local fireEdge = false
local wasStowed = false
local aimAudible = false
local equipAudible = 0
local inspectPlaying = false
local reloadMarks = { 0.14, 0.44, 0.66 }
local reloadCues = { "Arc7ReloadMagOut", "Arc7ReloadMagIn", "Arc7ReloadSeat" }
local reloadBeats = 0
local lastReloadPhase = 0
local reloadSeen = false
local strideWeight = 0
local slideWeight = 0
local reloadPose: WeaponFeel.ReloadPose = WeaponFeel.ReloadPose(0)
local neutralReload = WeaponFeel.ReloadPose(0)
local reloadWeight = 0
local hintUntil = os.clock() + 7
local catalog = require(shared.TrialArsenal)
local trialView = require(script.Parent.TrialView)(model, core)
-- Trigger and server requests stay immediate. Sample the cosmetic socket only
-- after the visible variant, hand pose and camera have all moved this frame.
local pendingEnd: Vector3? = nil
local pendingNormal: Vector3? = nil
local pendingId: string? = nil
local traceTarget: Vector3? = nil
local function clearShot()
	pendingEnd, pendingNormal, pendingId = nil, nil, nil
	traceTarget = nil
	flashUntil = 0
	muzzleLight.Enabled = false
	muzzleFlash.Transparency = 1
	fadeTrace(math.huge)
end
local function presentShot(now: number, id: string, visible: boolean, reduced: boolean, flash: number)
	if not pendingEnd and flashUntil == 0 and traceEnd < 0 then
		return
	end
	if reduced or not visible or not gui.Enabled or not model.Parent or pendingId ~= id then
		clearShot()
		return
	end
	local origin = core.Position
	if pendingEnd then
		trialView.fire()
		emitTracer(origin, pendingEnd, pendingNormal, now)
		traceTarget = pendingEnd
		pendingEnd, pendingNormal = nil, nil
		flashUntil = now + 0.04
	elseif traceTarget and now < traceEnd then
		-- Keep the bright near end attached as the hands rise or fall.
		placeTrace(tracerPool[tracerIndex], origin, traceTarget)
	end
	fadeTrace(now)
	if traceAt >= 0 then
		flare.Position = origin
	end
	if now < flashUntil and flash > 0 then
		local size = 0.16 * (0.6 + 0.4 * flash)
		muzzleFlash.Size = v(size, size, size)
		muzzleFlash.Position = origin
		muzzleFlash.Transparency = 0.05 + 0.5 * (1 - flash)
		muzzleLight.Brightness = 2.4 * flash
		muzzleLight.Enabled = true
	elseif flashUntil > 0 then
		flashUntil = 0
		muzzleLight.Enabled = false
		muzzleFlash.Transparency = 1
	end
end
local function resetPresentation()
	trialView.reset()
	view = WeaponFeel.NewView()
	inspectRequest = false
	fireEdge = false
	wasStowed = false
	aimAudible = false
	equipAudible = 0
	inspectPlaying = false
	reloadBeats = 0
	lastReloadPhase = 0
	reloadSeen = false
	strideWeight, slideWeight, sprintCarry, tacticalCarry = 0, 0, 0, 0
	reloadPose = WeaponFeel.ReloadPose(0)
	reloadWeight = 0
	lastCamLook = nil
	swayVelY = 0
	clearShot()
end
user.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if
		processed
		-- R3 belongs to equipment on both Studio and live servers.
		or input.KeyCode ~= Enum.KeyCode.F
		or not Inputs.enabled()
	then
		return
	end
	if user:GetFocusedTextBox() or player:GetAttribute("VFMenuOpen") == true then
		return
	end
	inspectRequest = true
end)
player:GetAttributeChangedSignal("VFMenuOpen"):Connect(function()
	if player:GetAttribute("VFMenuOpen") then
		resetPresentation()
	else
		hintUntil = os.clock() + 6
	end
end)
local bloomScale = Instance.new("UIScale")
bloomScale.Scale = 1
bloomScale.Parent = crosshair
-- ViewportSize excludes safe insets. Its midpoint can miss the optical axis.
local function opticalCenter(cam: Camera): Vector2
	local p = cam:WorldToViewportPoint(cam.CFrame.Position + cam.CFrame.LookVector * 50)
	return Vector2.new(p.X, p.Y)
end
local function point(cam: Camera): Vector2
	if
		not user.TouchEnabled
		and user.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and player.CameraMode ~= Enum.CameraMode.LockFirstPerson
		and user.MouseBehavior ~= Enum.MouseBehavior.LockCenter
	then
		local mouse = user:GetMouseLocation()
		local viewport = cam.ViewportSize
		if mouse.X >= 0 and mouse.Y >= 0 and mouse.X < viewport.X and mouse.Y < viewport.Y then
			return mouse
		end
	end
	return opticalCenter(cam)
end
local gloves = require(script.Parent.FieldGloves)
local hands: { [number]: Model } = {}
for _, s in { -1, 1 } do
	local hand = gloves.make(s)
	hands[s] = hand
end
-- DEV_ONLY sculpted tactical forearm entering cleanly from the lower-left shoulder.
-- Keeps a grounded silhouette across hipfire, ADS, sprint cant and 3-beat reloads.
local sleeve = Instance.new("Model")
sleeve.Name = "VF_SupportSleeve"
local reloadMag: Part? = nil
if cyber.arc then
	local slate = Color3.fromHex("232A31")
	local cloth = Color3.fromHex("2D363E")
	local armor = Color3.fromHex("39444F")
	local trim = Color3.fromHex("7E6E52")
	local function band(z: number, length: number, diameter: number, color: Color3, material: Enum.Material?)
		local p = part("Cuff", v(length, diameter, diameter), color, false)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new(0, 0, z) * CFrame.Angles(0, math.pi / 2, 0)
		p.Material = material or Enum.Material.SmoothPlastic
		p.Parent = sleeve
		return p
	end
	band(0.0, 0.14, 0.34, dark, Enum.Material.Rubber)
	band(0.14, 0.24, 0.36, slate, Enum.Material.SmoothPlastic)
	band(0.28, 0.045, 0.375, trim, Enum.Material.SmoothPlastic)
	band(0.39, 0.16, 0.385, armor, Enum.Material.Metal)
	band(1.02, 1.15, 0.42, cloth, Enum.Material.SmoothPlastic)
	band(1.68, 0.9, 0.47, slate, Enum.Material.SmoothPlastic)
	band(2.35, 1.3, 0.5, slate, Enum.Material.SmoothPlastic)
	local guard = part("ForearmPlate", v(0.165, 0.055, 0.66), armor, false)
	guard.CFrame = CFrame.new(0, 0.19, 0.74) * CFrame.Angles(-0.04, 0, 0)
	guard.Material = Enum.Material.SmoothPlastic
	guard.Parent = sleeve
	local strap = part("ForearmStrap", v(0.055, 0.432, 0.432), dark, false)
	strap.Shape = Enum.PartType.Cylinder
	strap.CFrame = CFrame.new(0, 0, 0.56) * CFrame.Angles(0, math.pi / 2, 0)
	strap.Material = Enum.Material.Rubber
	strap.Parent = sleeve
	local mag = part("ReloadMag", v(0.12, 0.42, 0.24), Color3.fromHex("27313A"), false)
	mag.Material = Enum.Material.Metal
	mag.Parent = model
	reloadMag = mag
	gloves.finishSleeve(sleeve)
	sleeve.WorldPivot = CFrame.identity
end
-- Both gauntlets need a continuous silhouette to the screen edge.
local triggerSleeve = sleeve:Clone()
triggerSleeve.Name = "VF_TriggerSleeve"
-- Use the same plate and accent finishes as the field outfit, on both arms.
local sleeveColors: { [string]: { string } } = {
	op_zero = { "4B5961", "D7A954" },
	op_nova = { "7259B5", "33DCCB" },
	op_echo = { "9E9582", "D4A657" },
	op_kifaru = { "343B42", "287578" },
	op_phantom = { "334868", "65BAE1" },
	op_ronin = { "41363D", "D5773B" },
	op_protocol09 = { "ADB6BD", "EB583C" },
	op_wraith = { "202230", "BE2842" },
}
local function matchSleeve()
	local id = player:GetAttribute("VFOperator") or "op_zero"
	if not sleeveColors[id] then
		id = "op_zero"
	end
	local colors = sleeveColors[id]
	for _, arm in { sleeve, triggerSleeve } do
		arm:SetAttribute("VFOperator", id)
		for _, panel in arm:GetChildren() do
			if panel:IsA("BasePart") then
				if panel.Name == "ForearmPlate" then
					panel.Color = Color3.fromHex(colors[1])
				elseif panel.Name == "ForearmStrap" or (panel.Name == "Cuff" and panel.Size.X < 0.1) then
					panel.Color = Color3.fromHex(colors[2])
				end
			end
		end
	end
end
matchSleeve()
player:GetAttributeChangedSignal("VFOperator"):Connect(matchSleeve)
local meleeProp = require(script.Parent.MeleeProp)
local heldProp = meleeProp.create()
local function hideHands()
	heldProp.model.Parent = nil
	if not gui.Enabled then
		fadeTrace(math.huge)
	end
	sleeve.Parent = nil
	triggerSleeve.Parent = nil
	for _, hand in hands do
		hand.Parent = nil
	end
end
local function render(cam: Camera, h: Humanoid, first: boolean, _side: number, mode: string, focus: boolean, dt: number)
	local refill = h:GetAttribute("VFRefill")
	local charge = h:GetAttribute("VFCharge") or 24
	local id = h:GetAttribute("VFWeapon") or "ar_01"
	local phase = if refill
		then WeaponFeel.ReloadPhase(refill, workspace:GetServerTimeNow(), catalog.get(id).reload)
		else 0
	local dodge = mode == "Mantle" or mode == "Roll" or mode == "Dive"
	local stowed = h:GetAttribute("VFStowed") == true
	-- sin(pi) is slightly positive. End the pose exactly or a second sleeve stays drawn.
	local strikeAt = h:GetAttribute("VFStrike")
	local phaseStrike = if strikeAt then (workspace:GetServerTimeNow() - strikeAt) / 0.34 else 0
	local strike = if phaseStrike > 0 and phaseStrike < 1 then math.sin(math.pi * phaseStrike) else 0
	local selected = meleeProp.selected(h:GetAttribute("VFSlot"), stowed, mode)
	local reduced = player:GetAttribute("VFReducedMotion") == true or game.GuiService.ReducedMotionEnabled
	-- FEEL-PASS-33: Reduce camera shake and Reduce flash (Off, Low, Full).
	local shake = EffectLevels.Shake(player:GetAttribute("VFReduceShake"))
	local flash = EffectLevels.Flash(player:GetAttribute("VFReduceFlash"), player:GetAttribute("VFReducedFlash"))
	local reloading = refill ~= nil
	local now = os.clock()
	-- Freeze the last reload pose when the server clears VFRefill, then fade it
	-- out. A cancel (stow, evade, death) must not snap the prop back to neutral.
	if reloading then
		reloadPose = WeaponFeel.ReloadPose(phase)
		reloadWeight = math.min(1, reloadWeight + dt * 10)
	else
		reloadWeight = math.max(0, reloadWeight - dt * 6)
	end
	local reload: WeaponFeel.ReloadPose = if reloadWeight == 0 then neutralReload else {
		roll = reloadPose.roll * reloadWeight,
		lift = reloadPose.lift * reloadWeight,
		magOut = reloadPose.magOut * reloadWeight,
		magIn = reloadPose.magIn * reloadWeight,
		grasp = reloadPose.grasp * reloadWeight,
		travel = reloadPose.travel * reloadWeight,
		seat = reloadPose.seat * reloadWeight,
	}
	if stowed and not wasStowed then
		inspectRequest = false
	end
	if not stowed and wasStowed then
		view.equip = 0
	end
	wasStowed = stowed
	view = WeaponFeel.StepView(view, {
		ready = true,
		aim = focus,
		stowed = stowed,
		blocked = dodge or mode == "Mantle",
		reloading = reloading,
		inspect = inspectRequest and first,
		fire = fireEdge,
		reduced = reduced,
	}, dt)
	inspectRequest = false
	fireEdge = false
	local aimingNow = view.aim > 0.5
	if aimingNow ~= aimAudible then
		aimAudible = aimingNow
		GameAudio.Play(if aimingNow then "Arc7AimIn" else "Arc7AimOut")
	end
	if equipAudible < 0.5 and view.equip >= 0.5 then
		GameAudio.Play("Arc7Equip")
	end
	equipAudible = view.equip
	if view.inspecting and not inspectPlaying then
		GameAudio.Play("Arc7Inspect")
	end
	inspectPlaying = view.inspecting
	if reloading then
		if not reloadSeen or phase < lastReloadPhase - 0.5 then
			reloadBeats = 0
			GameAudio.Play("Arc7ReloadStart")
		end
		for index, mark in reloadMarks do
			if reloadBeats < index and AudioMixer.Crossed(lastReloadPhase, phase, mark) then
				reloadBeats = index
				GameAudio.Play(reloadCues[index])
				if index == 3 then
					-- FEEL-PASS-34: a small downward tap when the magazine seats.
					-- Reduce camera shake scales it and Full removes it.
					motionFX.punch(-0.3)
				end
			end
		end
		lastReloadPhase = phase
		reloadSeen = true
	else
		reloadSeen = false
		reloadBeats = 0
		lastReloadPhase = 0
	end
	bloomCharge = WeaponFeel.Bloom(bloomCharge, false, dt)
	local fast = mode == "Sprint" or mode == "Tactical"
	bloomScale.Scale = 1
		+ bloomCharge * 0.36
		+ (if fast or mode == "Airborne" then 0.28 elseif mode == "Slide" or mode == "Dive" then 0.14 else 0)
	local crossAlpha = if fast and not focus then 0.55 elseif focus or reloading then 1 else 0
	if crossAlpha ~= lastCrossAlpha then
		lastCrossAlpha = crossAlpha
		for _, line in crosshair:GetChildren() do
			if line:IsA("Frame") then
				line.BackgroundTransparency = crossAlpha
				local stroke = line:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Transparency = 0.72 + 0.28 * crossAlpha
				end
			end
		end
	end
	local bobX, bobY, bobRoll = 0, 0, 0
	local movingRoot = h.RootPart
	local pace = if movingRoot
		then math.min(1, (movingRoot.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / 14)
		else 0
	local lifted = fast and not reduced and not dodge and not reloading and not Inputs.isHeld("Pulse") and not focus
	local shift, catch, absorption, surge = motionFX.weightShift()
	-- Reversing through zero velocity is a single weight transfer. Avoid
	-- dropping the sprint pose for one draw then raising it all over again.
	local carryPace = if lifted then math.max(pace, sprintCarry * catch) else 0
	sprintCarry += (carryPace - sprintCarry) * (1 - math.exp(-dt * (if lifted then 14 else 30)))
	local turn = trialView.step(cam, id, dt, reduced) * (1 - view.aim)
	local carryWeight = sprintCarry * (1 - view.aim) * (1 - view.inspect)
	local high = mode == "Tactical" and lifted
	tacticalCarry += ((if high then 1 else 0) - tacticalCarry) * (1 - math.exp(-dt * (if high then 12 else 24)))
	local raiseWeight = tacticalCarry * tacticalCarry * (3 - 2 * tacticalCarry) * carryWeight
	local grounded = movingRoot and h.FloorMaterial ~= Enum.Material.Air
	local step = if grounded and (fast or mode == "Walk" or mode == "Crouch")
		then pace * (if fast then 1.32 elseif mode == "Crouch" then 0.52 else 0.94)
		else 0
	strideWeight += (step - strideWeight) * (1 - math.exp(-16 * dt))
	slideWeight += ((if mode == "Slide" then 1 else 0) - slideWeight) * (1 - math.exp(-18 * dt))
	local skid = if reduced then 0 else slideWeight * (1 - view.aim) * (1 - reloadWeight)
	if not reduced and not dodge then
		local amp = strideWeight * (1 - view.aim) * (1 - reloadWeight)
		local t = motionFX.phase()
		local weight = (1 - view.aim) * (1 - reloadWeight) * (1 - view.inspect)
		bobX = math.sin(t) * 0.034 * amp - 0.078 * shift * weight
		bobY = -math.cos(2 * t - 0.35) * 0.019 * amp - (0.038 * catch + 0.068 * absorption) * weight
		bobRoll = math.sin(t - 0.32) * 0.023 * amp - 0.068 * shift * weight
		-- Let the raised wrist lag the torso by part of the stride. The
		-- camera stays level and full aiming still lands on the sight axis.
		bobX += raiseWeight * 0.034 * math.sin(t - 0.7)
		bobY += raiseWeight * 0.028 * math.cos(2 * t - 0.92)
		bobRoll += raiseWeight * 0.041 * math.sin(t - 1.13)
	end
	local decay = math.exp(-dt * 20)
	local delta = velocity + 20 * kick
	kick = (kick + delta * dt) * decay
	velocity = (velocity - 20 * delta * dt) * decay
	local pt = if first then opticalCenter(cam) else point(cam)
	local aligned = first
		and focus
		and view.aim >= 0.999
		and not dodge
		and not reloading
		and view.inspect == 0
		and cyber.arc ~= nil
	local localPoint = pt + gui.AbsolutePosition - aimLayer.AbsolutePosition
	-- Offsets round half-pixels. Preserve the center of odd-sized viewports.
	local bounds = aimLayer.AbsoluteSize
	if bounds.X > 0 and bounds.Y > 0 then
		reticle.Position = UDim2.fromScale(localPoint.X / bounds.X, localPoint.Y / bounds.Y)
	end
	dot.Visible = aligned and now >= hitUntil and now >= killFlashUntil
	aimDot.Visible = not aligned and not reloading and now >= hitUntil and now >= killFlashUntil
	crosshair.Visible = not aligned and not reloading and crossAlpha < 0.99 and now >= hitUntil and now >= killFlashUntil
	if reloading and not stowed and not dodge then
		reloadTrack.Visible = true
		reloadFill.Size = UDim2.fromScale(math.clamp(phase, 0, 1), 1)
	else
		reloadTrack.Visible = false
	end
	headCue.Visible = now < headUntil
	if headCue.Visible then
		local fade = 1 - math.clamp((headUntil - now) / 0.14, 0, 1)
		headCue.TextTransparency = fade
		headCue.TextStrokeTransparency = 0.16 + 0.84 * fade
		headCue.Position = UDim2.new(0.5, 0, 0.5, -24 - (if reduced then 0 else 4 * fade))
	end
	local charNow = h.Parent
	local downs = if charNow then charNow:GetAttribute("VFPracticeDowns") or 0 else 0
	local roundKills = player:GetAttribute("VFRoundKills") or 0
	if (downs > lastDowns or roundKills > lastRoundKills)
		and WeaponFeel.Elimination(storage:GetAttribute("VFPvP") == true, downs, lastDowns, roundKills, lastRoundKills)
	then
		killFlashUntil = now + 0.24
		GameAudio.Play("Elimination", { volume = 0.85 })
		motionFX.punch(0.55)
	end
	lastDowns = downs
	lastRoundKills = roundKills
	local killFlash = now < killFlashUntil
	confirm.Visible = now < hitUntil or killFlash
	if confirm.Visible then
		local window = if killFlash then 0.24 else 0.16
		local untilAt = if killFlash then killFlashUntil else hitUntil
		local scale, fade = WeaponFeel.Marker(1 - (untilAt - now) / window, killFlash, reduced, shake)
		confirmScale.Scale = scale
		local size = if killFlash then UDim2.fromOffset(12, 3) else UDim2.fromOffset(9, 2)
		for line, stroke in markerLines do
			line.Size = size
			line.BackgroundColor3 = if killFlash then downColor else hitColor
			line.BackgroundTransparency = fade
			stroke.Transparency = 0.2 + 0.8 * fade
		end
	else
		confirmScale.Scale = 1
	end
	local note = GameAudio.SilenceNote()
	audioNote.Text = note
	audioNote.TextTransparency = if note ~= "" and now < hintUntil then 0.4 else 1
	local displayedMode = if mode == "Focus" and not focus then "Idle" else mode
	updateHUD(cam, displayedMode, hits, charge, stowed, refill ~= nil, phase)
	reticle.Visible = not stowed and not dodge
	local recoil = if reduced
		then 0
		else kick * (1 - view.aim * 0.72) * EffectLevels.Kick(player:GetAttribute("VFReduceShake"))
	local carry = cyber.draw(h, first, stowed, dt, recoil)
	local sidearm = not stowed and catalog.get(id).kind == "HANDGUN"
	if stowed or (first and mode == "Mantle") then
		if model.Parent then
			model.Parent = nil
		end
	elseif not model.Parent then
		model.Parent = workspace
	end
	local root = h.RootPart
	local character = h.Parent
	local right = character and character:FindFirstChild("RightHand")

	if first then
		local equip = WeaponFeel.EquipPose(view.equip)
		local look = WeaponFeel.InspectPose(view.inspect, reduced)
		local mount: CFrame
		local breathFade = if reduced or aligned then 0 else 1 - view.aim
		local currentLook = cam.CFrame.LookVector
		if lastCamLook and not reduced then
			local turnLocal = cam.CFrame:VectorToObjectSpace(currentLook - lastCamLook)

			local targetY = math.clamp(-turnLocal.Y * 1.1, -0.045, 0.045)
			local blendTurn = 1 - math.exp(-dt * 12)

			swayVelY += (targetY - swayVelY) * blendTurn
		else
			swayVelY = 0
		end
		lastCamLook = currentLook
		local turnSwayX = turn * breathFade
		local turnSwayY = swayVelY * breathFade
		local swayX = math.sin(view.breath * 0.5) * 0.008 * breathFade + turnSwayX
		local swayY = math.sin(view.breath) * 0.015 * breathFade + turnSwayY
		local swayPitch = math.sin(view.breath) * 0.006 * breathFade + turnSwayY * 0.8
		local swayRoll = math.sin(view.breath * 0.5) * 0.005 * breathFade - turnSwayX * 1.2
		if cyber.arc then
			local aim = WeaponFeel.AimMount(view.aim, if sidearm then 0.492 else eye.Y)
			local aimLock = if aligned then 0 else 1
			mount = cam.CFrame
				* CFrame.new(
					aim.x
						+ equip.x
						+ look.x
						+ (bobX + 0.13 * carryWeight + 0.335 * raiseWeight) * aimLock
						+ swayX
						- 0.17 * reload.lift
						- 0.06 * skid,
					aim.y
						+ equip.y
						+ look.y
						+ 0.18 * reload.lift
						- (if dodge then 0.34 else 0)
						- 0.07 * skid
						+ swayY
						+ (bobY - 0.07 * raiseWeight) * aimLock,
					aim.z + equip.z + look.z - 0.08 * reload.lift + 0.16 * recoil
						+ 0.075 * surge * breathFade * (1 - reloadWeight) * (1 - view.inspect)
				)
				* CFrame.Angles(
					aim.pitch
						+ equip.pitch
						+ look.pitch
						+ (0.36 * carryWeight + 0.91 * raiseWeight) * aimLock
						+ swayPitch
						+ 0.066 * recoil
						+ 0.075 * reload.lift,
					aim.yaw + equip.yaw + look.yaw - 0.22 * reload.lift,
					aim.roll
						+ equip.roll
						+ look.roll
						+ 0.42 * reload.roll
						+ 0.14 * skid
						+ (bobRoll - 0.28 * carryWeight) * aimLock
						+ swayRoll
				)
		else
			mount = cam.CFrame
				* CFrame.new(if focus then 0 else 0.68 + bobX + swayX, -0.52 + bobY + swayY, -1.54 + 0.09 * recoil)
				* CFrame.Angles(0.12 + bobRoll + swayPitch, 0.2, -0.09 + swayRoll)
				* CFrame.new(
					equip.x + look.x,
					equip.y + look.y - 0.22 * reload.lift,
					equip.z + look.z + 0.23 * reload.lift
				)
				* CFrame.Angles(equip.pitch + look.pitch, equip.yaw + look.yaw, equip.roll + look.roll)
		end
		if not stowed and mode ~= "Mantle" then
			model:PivotTo(mount)
			if reloadMag then
				local socket = if sidearm then CFrame.new(0, -0.42, 0.18) else CFrame.new(0, -0.36, -0.46)
				local depth = if reduced then 0.26 else 0.48
				local travel = reload.travel
				reloadMag.CFrame = mount
					* socket
					* CFrame.new(-0.36 * travel, -depth * travel + 0.055 * reload.seat, -0.10 * travel)
					* CFrame.Angles(0.12 + 0.32 * travel, 0, -0.23 * travel)
				reloadMag.Transparency = if reloadWeight > 0 then 1 - reload.grasp else 1
			end
		end
		for s, hand in hands do
			if mode == "Mantle" then
				hand.Parent = workspace
				local t = math.clamp(
					(workspace:GetServerTimeNow() - (h:GetAttribute("VFMantle") or 0)) / cfg.MantleTime,
					0,
					1
				)
				hand:PivotTo(cam.CFrame * CFrame.new(s * 0.58, -0.8 + 0.61 * math.sin(t * math.pi), -1.58 + 0.6 * t))
			elseif s == -1 and cyber.arc and not stowed then
				-- DEV_ONLY ARC-7 grip locked to LeftGripAttachment, keeping the support hand visible
				-- through the 3-beat magazine exchange (pull down-left -> insert -> slap home).
				hand.Parent = workspace
				local inspect = math.sin(math.pi * math.clamp(view.inspect, 0, 1))
				-- Spark has its own palm sockets. Using the hidden ARC sockets
				-- put both palms below the grip, especially in the close view.
				local gripBase = if sidearm
					then mount * CFrame.new(-0.143, -0.146, 0.022) * CFrame.Angles(0.14, -0.19, -0.66)
					elseif leftGrip then leftGrip.WorldCFrame
					else mount
				local hold = gripBase
					* CFrame.new(-0.09 * inspect, -0.1 * inspect, 0)
					* CFrame.Angles(-0.35 * inspect, 0.4 * inspect, 0.3 * inspect)
				if reloadMag and reload.grasp > 0 then
					local grasp = reloadMag.CFrame
						* CFrame.new(-0.145, -0.045, 0.04)
						* CFrame.Angles(-0.18, -0.44, -0.9)
					hold = hold:Lerp(grasp, reload.grasp)
				end
				-- Release the support hand into the run, then recover the exact grip.
				if raiseWeight > 0.001 then
					local drive = math.sin(motionFX.phase() - 0.35)
					local pump = cam.CFrame
						* CFrame.new(-0.68, -0.83 + 0.18 * drive, -1.16 - 0.26 * drive)
						* CFrame.Angles(0.48 + 0.2 * drive, 0.23, -0.26)
					hold = hold:Lerp(pump, raiseWeight)
				end
				hand:PivotTo(hold)
				local wrist = hand:GetPivot() * v(0, -0.09, 0.38)
				local fovTan = math.tan(math.rad(math.clamp(cam.FieldOfView, 40, 120) * 0.5))
				local elbowY = -1.16 - math.max(0, fovTan - 0.92) * 0.85
				local elbow = cam.CFrame * v(-1.12 - 0.08 * inspect, elbowY, -0.36 - 0.14 * fovTan)
				local away = wrist - elbow
				if away.Magnitude < 0.05 then
					away = cam.CFrame.LookVector
				else
					away = away.Unit
				end
				local up = cam.CFrame.UpVector
				if math.abs(away:Dot(up)) > 0.98 then
					up = cam.CFrame.RightVector
				end
				sleeve:PivotTo(CFrame.lookAt(wrist, wrist + away, up))
				sleeve.Parent = workspace
			elseif stowed or s == 1 or refill then
				hand.Parent = workspace
				local swing = if mode == "Sprint" and not reduced then math.sin(os.clock() * 13) * 0.13 * s else 0
				hand:PivotTo(
					if stowed
						then cam.CFrame * CFrame.new(0.62 * s, -0.57 + swing, -1.21) * (if selected and s == 1
							then CFrame.Angles(0, 0.2, 0.42)
							elseif selected then CFrame.new(-0.05, -0.145, -0.26) * CFrame.Angles(0, 0, -0.24)
							else CFrame.identity) * (if s == 1
							then CFrame.new(-0.45 * strike, 0.28 * strike, -0.66 * strike)
							else CFrame.identity) * CFrame.Angles(0.2, -0.26 * s, 0)
						elseif s == -1 then mount * CFrame.new(-0.29, -0.75 + 0.57 * reload.lift, -0.26)
						elseif sidearm then mount * CFrame.new(0.065, -0.113, 0.195) * CFrame.Angles(
							-0.12,
							0.08,
							0.09
						)
						elseif rightGrip then rightGrip.WorldCFrame
						else mount * CFrame.new(0.01, -0.31, 0.11) * CFrame.Angles(0.06, 0.1, 0)
				)
			else
				hand.Parent = nil
			end
		end
		if mode ~= "Mantle" and cyber.arc and (sidearm or selected or strike > 0) then
			local wrist = hands[1]:GetPivot() * v(0, -0.085, 0.34)
			local elbow = cam.CFrame * v(1.11, -1.27, -0.39)
			triggerSleeve:PivotTo(CFrame.lookAt(wrist, wrist + (wrist - elbow), cam.CFrame.UpVector))
			triggerSleeve.Parent = workspace
		else
			triggerSleeve.Parent = nil
		end
		heldProp.show(selected, hands[1]:GetPivot(), true, workspace)
		if stowed or mode == "Mantle" then
			sleeve.Parent = nil
		end
	else
		lastCamLook = nil
		swayVelY = 0
		hideHands()
		-- CyberView attaches to its own solved hand. Only an unskinned
		-- fallback uses the native limb, never both on the same frame.
		if not carry and selected and right and right:IsA("BasePart") then
			heldProp.show(selected, right.CFrame, false, workspace)
		end
		if stowed then
			presentShot(now, id, false, reduced, flash)
			return
		end
		if carry and cyber.arc then
			model:PivotTo(carry)
		elseif root and right and right:IsA("BasePart") then
			local pos = right.Position + root.CFrame.UpVector * 0.28
			model:PivotTo(CFrame.lookAt(pos, pos + root.CFrame.LookVector))
		end
	end
	presentShot(now, id, not stowed and not dodge and not selected, reduced, flash)
end
local function pulse(remote: RemoteEvent)
	local cam = workspace.CurrentCamera
	local character = player.Character
	local now = os.clock()
	if not cam or not character or now + WeaponFeel.Tolerance < nextPulse then
		return
	end
	local h = character:FindFirstChildOfClass("Humanoid")
	if
		not h
		or h.Health <= 0
		or (h:GetAttribute("VFCharge") or 0) <= 0
		or not h:GetAttribute("VFSpawnAt")
		or player:GetAttribute("VFOut") == true
		or (storage:GetAttribute("VFPvP") == true and player:GetAttribute("VFDeployReady") == "DeadHarbor" and storage:GetAttribute(
			"VFMatchPhase"
		) ~= "Active")
		or not controls.canFocus(
			h:GetAttribute("VFMode") or "Idle",
			h:GetAttribute("VFStowed") == true,
			h:GetAttribute("VFRefill") ~= nil,
			h:GetAttribute("VFMantle") ~= nil
		)
	then
		return
	end

	local id = h:GetAttribute("VFWeapon") or "ar_01"
	local w = catalog.get(id)
	local impulse = math.clamp(math.sqrt(w.interval / WeaponFeel.FireInterval), 0.78, 1.52)
	velocity += WeaponFeel.Recoil.Kick * 38 * impulse
	local interval = Arc.stats(if id == "ar_01" then player:GetAttribute("VFArcBuild") or 0 else 0).interval
	nextPulse = WeaponFeel.NextPulse(nextPulse, now, interval * w.interval / WeaponFeel.FireInterval)
	if now - lastShotAt > WeaponFeel.BurstReset then
		shotCount = 0
	end
	shotCount += 1
	lastShotAt = now
	local pitchKick, yawKick = WeaponFeel.Kick(shotCount)
	absorbPitch += pitchKick
	absorbYaw += yawKick
	bloomCharge = math.min(WeaponFeel.Spread.MaxBloom, bloomCharge + WeaponFeel.Spread.PerShot)
	-- Local trigger feedback follows the viewmodel. Only server replies confirm hits.
	-- Keep rapid fire from repeating a single identical sample.
	local pitch = 1 + ((shotCount * 7) % 11 - 5) * 0.005
	GameAudio.Play("Arc7FireLocal", { speed = w.tone * pitch, volume = if w.quiet then 0.36 elseif shotCount == 1 then 1 else 0.92 })
	-- Short camera punch scaled by Reduce camera shake. It restores itself
	-- and never rotates the aim point.
	motionFX.punch(impulse * 1.25)
	shotToken += 1
	fireEdge = true
	local p = point(cam)
	local ray = cam:ViewportPointToRay(p.X, p.Y)
	shotParams.FilterDescendantsInstances = { character, effects }
	local result = workspace:Raycast(ray.Origin, ray.Direction * (w.range + 6), shotParams)
	local endPos = if result then result.Position else ray.Origin + ray.Direction * (w.range + 6)
	pendingEnd, pendingNormal, pendingId = endPos, if result then result.Normal else nil, id
	remote:FireServer("Pulse", endPos, shotToken, ray.Direction.Unit)
end

-- Called by TrainingView after camera input. The weapon kick, bloom and flash
-- carry the shot feedback; the camera itself is never rotated, so the view
-- stays exactly where the player aims. absorbPitch/absorbYaw decay to zero.
local function camera(_cam: Camera, dt: number, blocked: boolean)
	if player:GetAttribute("VFReducedMotion") == true or blocked then
		absorbPitch, absorbYaw = 0, 0
		return
	end
	local decay = math.exp(-dt * WeaponFeel.Recoil.Return)
	absorbPitch *= decay
	absorbYaw *= decay
	if math.abs(absorbPitch) < 0.00002 and math.abs(absorbYaw) < 0.00002 then
		absorbPitch, absorbYaw = 0, 0
	end
end
local function response(character: Model, pos: Vector3, hit: boolean, total: number, head: boolean?, melee: boolean?)
	if player.Character ~= character then
		return
	end
	hits = total
	if hit then
		hitUntil = os.clock() + 0.16
		hitColor = if head then Color3.fromHex("FFAF29") else Color3.new(1, 1, 1)
		if head then
			headUntil = os.clock() + 0.48
			GameAudio.Play("ConfirmHeadshot", { speed = 1.32, volume = 1.04 })
		else
			GameAudio.Play("ConfirmHit", { speed = 1.04, volume = 1.1 })
		end
	end
	if melee then
		return
	end
	-- Without a shot identifier an old response can arrive during a new
	-- trace. Only refine a nearby impact, retaining its surface orientation.
	local frame = impact
	if hit and frame and traceAt >= 0 and (pos - frame.Position).Magnitude <= 1.5 then
		impact = CFrame.new(pos) * frame.Rotation
	end
end
player.CharacterAdded:Connect(function()
	fadeTrace(math.huge)
	hits = 0
	headUntil = 0
	headCue.Visible = false
	hitUntil = 0
	killFlashUntil = 0
	lastDowns = 0
	lastRoundKills = player:GetAttribute("VFRoundKills") or 0
	nextPulse = -100
	sprintCarry, tacticalCarry = 0, 0
	shotCount = 0
	lastShotAt = -100
	absorbPitch, absorbYaw = 0, 0
	bloomCharge = 0
	flashUntil = 0
	resetPresentation()
	hintUntil = os.clock() + 7
end)
return {
	suit = cyber.suit,
	aimBlend = function(focus: boolean, dt: number): number
		return WeaponFeel.FocusWeight(WeaponFeel.NextAim(view.aim, focus, dt))
	end,
	clearShot = clearShot,
	hideHands = hideHands,
	render = render,
	pulse = pulse,
	camera = camera,
	response = response,
	model = model,
	gui = gui,
}
