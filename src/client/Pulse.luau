--!strict
-- DEV_ONLY: a floating arcade projector, separate from the character and physics.
local storage = game:GetService("ReplicatedStorage")
local shared = storage:WaitForChild("shared")
local cfg = require(shared:WaitForChild("MovementConfig"))
local Arc = require(shared:WaitForChild("ArcBuild"))
local WeaponFeel = require(shared:WaitForChild("WeaponFeel"))
local AudioMixer = require(shared:WaitForChild("AudioMixer"))
local motionFX = require(script.Parent.MovementFX)
local sprintCarry = 0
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
aimDot.Size = UDim2.fromOffset(3, 3)
aimDot.BackgroundColor3 = Color3.fromHex("F8FAFF")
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
local crosshair = ticks("Crosshair", 0, 12, 8, 1, Color3.fromHex("F1F4F8"))
local confirm = ticks("ConfirmedHit", 45, 10, 9, 2, Color3.fromHex("FF634E"))
local confirmScale = Instance.new("UIScale")
confirmScale.Scale = 1
confirmScale.Parent = confirm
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
local trail = effect("PulseTrail", v(0.04, 0.04, 1), hot)
local halo = effect("PulseHalo", v(0.12, 0.12, 1), orange)
local flare = effect("ArcFlare", v(0.26, 0.26, 0.26), hot)
flare.Shape = Enum.PartType.Ball
local sparks: { Part } = {}
for i = 1, 5 do
	sparks[i] = effect("PulseSpark", v(0.04, 0.04, 0.24), if i % 2 == 0 then hot else orange)
end
local muzzleFlash = effect("PulseMuzzleFlash", v(0.3, 0.3, 0.3), hot)
muzzleFlash.Shape = Enum.PartType.Ball
local muzzleLight = Instance.new("PointLight")
muzzleLight.Name = "VF_MuzzleLight"
muzzleLight.Color = hot
muzzleLight.Brightness = 3.2
muzzleLight.Range = 11
muzzleLight.Shadows = false
muzzleLight.Enabled = false
muzzleLight.Parent = muzzleFlash
local lastCamLook: Vector3? = nil
local swayVelY = 0
local traceAt = -1
local impact: CFrame? = nil
local function fadeTrace(now: number)
	if traceAt < 0 then
		return
	end
	local t = math.clamp((now - traceAt) / 0.12, 0, 1)
	trail.Transparency = math.min(1, t * 1.35)
	halo.Transparency = 0.72 + 0.28 * t
	flare.Transparency = math.min(1, t * 2.1)
	local frame = impact
	if frame then
		for i, spark in sparks do
			local angle = i * 2 * math.pi / #sparks + traceAt % 6
			local distance = (0.12 + t * (0.55 + 0.15 * (i % 3)))
			spark.CFrame = frame
				* CFrame.Angles(0, 0, angle)
				* CFrame.new(distance, 0, 0.09 + t * 0.38)
				* CFrame.Angles(0, 1.1, 0)
			spark.Transparency = t * t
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
local updateSight: ((string) -> ())? = nil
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
	-- FocusCenter is unchanged. Rebuild only the cosmetic sight when the
	-- equipped socket changes, never on camera or movement updates.
	local parts: { Part } = {}
	local lastStyle = -1
	updateSight = function(id: string)
		local code = player:GetAttribute("VFArcBuild") or 0
		local style = if id == "ar_01" and Arc.valid(code) then Arc.choice(code, 1) else 1
		if style == lastStyle then
			return
		end
		lastStyle = style
		for _, old in parts do
			old:Destroy()
		end
		table.clear(parts)
		local function rail(offset: Vector3, size: Vector3, color: Color3, angle: number?): Part
			local p = piece(Vector3.zero, size, color, false, 0)
			p.Name = "SightFrame"
			p.CFrame = base.CFrame * CFrame.new(eye + offset) * CFrame.Angles(0, 0, angle or 0)
			table.insert(parts, p)
			return p
		end
		local width = if style == 2 then 0.173 else 0.122
		local tint = if style == 2 then Color3.fromHex("FFBC60") else aqua
		for _, side in { -1, 1 } do
			local x = side * width
			rail(v(x, -0.043, 0), v(0.035, 0.198, 0.104), alloy)
			rail(v(x + side * 0.018, -0.073, 0), v(0.015, 0.104, 0.093), dark)
			rail(v(x, -0.085, 0.055), v(0.021, 0.042, 0.011), dark)
			rail(v(x, 0.034, 0.052), v(0.028, 0.011, 0.009), silver)
			rail(v(x, 0, 0.053), v(0.022, 0.009, 0.004), tint).Material = Enum.Material.Neon
			if style ~= 0 then
				rail(v(side * (width - 0.026), 0.077, 0), v(0.034, 0.099, 0.104), alloy, side * math.pi / 4)
			end
		end
		if style ~= 0 then
			rail(v(0, 0.107, 0), v(2 * width - 0.092, 0.032, 0.104), dark)
			rail(v(0, 0.119, 0.052), v(2 * width - 0.108, 0.009, 0.01), alloy)
			local lens = rail(v(0, -0.015, 0), v(2 * width - 0.035, 0.185, 0.012), tint)
			lens.Name = "SightLens"
			lens.Material = Enum.Material.Glass
			lens.Transparency = 0.8
		end
		-- The existing FocusDot draws the aligned reticle at the optical
		-- center. A second physical dot produces a false off-axis hip mark.
		model:SetAttribute("SightStyle", style)
	end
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
local reloadBeats = 0
local lastReloadPhase = 0
local reloadSeen = false
local reloadPhase = 0
local reloadPose: WeaponFeel.ReloadPose = WeaponFeel.ReloadPose(0)
local reloadWeight = 0
local hintUntil = os.clock() + 7
local catalog = require(shared.TrialArsenal)
local trialView = require(script.Parent.TrialView)(model, core)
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
	reloadPhase = 0
	reloadPose = WeaponFeel.ReloadPose(0)
	reloadWeight = 0
	lastCamLook = nil
	swayVelY = 0
	muzzleLight.Enabled = false
end
user.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if
		processed
		or (input.KeyCode ~= Enum.KeyCode.F and (input.KeyCode ~= Enum.KeyCode.ButtonR3 or game:GetService("RunService")
			:IsStudio()))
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
local hands: { [number]: Model } = {}
for _, s in { -1, 1 } do
	local hand = Instance.new("Model")
	hand.Name = "VF_Glove"
	local palm = part("Palm", v(0.34, 0.3, 0.4), dark, false)
	palm.CFrame = CFrame.identity
	palm.Shape = Enum.PartType.Ball
	palm.Parent = hand
	hand.PrimaryPart = palm
	local function detail(offset: Vector3, size: Vector3, color: Color3, angle: Vector3?): Part
		local rx, ry, rz = if angle then angle.X else 0, if angle then angle.Y else 0, if angle then angle.Z else 0
		local p = part("Glove", size, color, false)
		p.CFrame = CFrame.new(offset) * CFrame.Angles(rx, ry, rz)
		p.Parent = hand
		return p
	end
	-- Back-of-hand shell, wrist cuff and a cloth band keep the glove readable
	-- against the dark prop without adding uploaded geometry.
	detail(v(0, -0.1, 0.28), v(0.3, 0.3, 0.52), alloy)
	detail(v(0, -0.03, 0.5), v(0.315, 0.27, 0.09), dark)
	detail(v(0, 0.005, 0.44), v(0.27, 0.19, 0.05), Color3.fromHex("827355"))
	-- Four curled fingers in two segments wrap the grip (-z).
	for i = -1, 2 do
		local x = (i - 0.5) * 0.074
		detail(v(x, 0.06, -0.12), v(0.068, 0.17, 0.17), alloy, v(-0.35, 0, 0))
		detail(v(x, 0.035, -0.22), v(0.062, 0.12, 0.12), dark, v(-0.8, 0, 0))
	end
	-- Thumb crosses the grip from the palm side; the mirror keeps it inward.
	detail(v(-s * 0.14, 0.02, -0.04), v(0.1, 0.12, 0.24), dark, v(0, 0, s * 0.5))
	detail(v(-s * 0.15, 0.04, -0.17), v(0.085, 0.09, 0.14), alloy, v(0.4, 0, s * 0.7))
	hands[s] = hand
end
-- DEV_ONLY sleeve follows the cuff toward a camera-relative elbow. The
-- silhouette continues off screen even while the prop rolls during refill.
local sleeve = Instance.new("Model")
sleeve.Name = "VF_SupportSleeve"
if cyber.arc then
	local function band(z: number, length: number, diameter: number, color: Color3)
		local p = part("Cuff", v(length, diameter, diameter), color, false)
		p.Shape = Enum.PartType.Cylinder
		p.CFrame = CFrame.new(0, 0, z) * CFrame.Angles(0, math.pi / 2, 0)
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = sleeve
	end
	band(0.0, 0.15, 0.375, dark)
	band(0.09, 0.33, 0.415, dark)
	band(0.24, 0.055, 0.43, Color3.fromHex("827355"))
	band(0.33, 0.14, 0.455, alloy)
	band(1.12, 1.5, 0.49, Color3.fromHex("333B39"))
	for i = 0, 4 do
		band(0.49 + i * 0.115, 0.06, 0.51 + 0.007 * i, Color3.fromHex("262D2E"))
	end
	band(1.62, 0.5, 0.535, Color3.fromHex("2E3534"))
	band(2.2, 1.4, 0.535, Color3.fromHex("2E3534"))
	sleeve.WorldPivot = CFrame.identity
end
local blade = Instance.new("Model")
blade.Name = "VF_Knife"
local function bladePart(size: Vector3, offset: CFrame, color: string, tip: boolean?)
	local p = if tip then Instance.new("WedgePart") else Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = offset
	p.Color = Color3.fromHex(color)
	p.Material = Enum.Material.Metal
	p.Parent = blade
	return p
end
bladePart(Vector3.new(0.1, 0.56, 0.12), CFrame.identity, "202A34")
bladePart(Vector3.new(0.14, 0.06, 0.29), CFrame.new(0, 0.27, 0), "B35739")
local edge = bladePart(Vector3.new(0.046, 0.48, 0.145), CFrame.new(0, 0.54, 0), "9DAFBA")
local tip = bladePart(Vector3.new(0.04, 0.22, 0.145), CFrame.new(0, 0.89, 0), "9DAFBA", true)
blade.WorldPivot = CFrame.identity
local function hideHands()
	blade.Parent = nil
	if not gui.Enabled then
		fadeTrace(math.huge)
	end
	sleeve.Parent = nil
	for _, hand in hands do
		hand.Parent = nil
	end
end
local function render(cam: Camera, h: Humanoid, first: boolean, _side: number, mode: string, focus: boolean, dt: number)
	local refill = h:GetAttribute("VFRefill")
	local charge = h:GetAttribute("VFCharge") or 24
	local id = h:GetAttribute("VFWeapon") or "ar_01"
	if updateSight then
		updateSight(id)
	end
	local reloadScale = if player:GetAttribute("VFPerkQuickHands") == true then 0.75 else 1
	local phase = if refill
		then math.clamp(
			(workspace:GetServerTimeNow() - refill) / math.max(0.01, catalog.get(id).reload * reloadScale),
			0,
			1
		)
		else 0
	local dodge = mode == "Mantle" or mode == "Roll" or mode == "Dive"
	local stowed = h:GetAttribute("VFStowed") == true
	local strike =
		math.sin(math.pi * math.clamp((workspace:GetServerTimeNow() - (h:GetAttribute("VFStrike") or 0)) / 0.34, 0, 1))
	local baton = id == "Baton"
	if (tip.Transparency == 1) ~= baton then
		tip.Transparency = if baton then 1 else 0
		edge.Size = if baton then v(0.135, 0.87, 0.135) else v(0.046, 0.48, 0.145)
		edge.Color = Color3.fromHex(if baton then "364B59" else "9DAFBA")
	end
	local knife = (h:GetAttribute("VFSlot") == "Knife" or id == "Baton") and not dodge
	if not knife then
		blade.Parent = nil
	end
	local reduced = player:GetAttribute("VFReducedMotion") == true
	local reloading = refill ~= nil
	local now = os.clock()
	-- Freeze the last reload pose when the server clears VFRefill, then fade it
	-- out. A cancel (stow, evade, death) must not snap the prop back to neutral.
	if reloading then
		reloadPhase = phase
		reloadPose = WeaponFeel.ReloadPose(phase)
		reloadWeight = math.min(1, reloadWeight + dt * 10)
	else
		reloadWeight = math.max(0, reloadWeight - dt * 6)
	end
	local reload: WeaponFeel.ReloadPose = {
		roll = reloadPose.roll * reloadWeight,
		lift = reloadPose.lift * reloadWeight,
		magOut = reloadPose.magOut * reloadWeight,
		magIn = reloadPose.magIn * reloadWeight,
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
		local marks = { 0.14, 0.44, 0.66 }
		local cues = { "Arc7ReloadMagOut", "Arc7ReloadMagIn", "Arc7ReloadSeat" }
		for index, mark in marks do
			if reloadBeats < index and AudioMixer.Crossed(lastReloadPhase, phase, mark) then
				reloadBeats = index
				GameAudio.Play(cues[index])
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
	bloomScale.Scale = 1 + bloomCharge * 0.36 + (if fast or mode == "Airborne" then 0.16 else 0)
	local bobX, bobY, bobRoll = 0, 0, 0
	local movingRoot = h.RootPart
	local pace = if movingRoot
		then math.min(1, (movingRoot.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / 14)
		else 0
	local lifted = fast and not reduced and not dodge and not reloading and not Inputs.isHeld("Pulse") and not focus
	sprintCarry += ((if lifted then pace else 0) - sprintCarry) * (1 - math.exp(-dt * (if lifted then 14 else 30)))
	local turn = trialView.step(cam, id, dt, reduced) * (1 - view.aim)
	local carryWeight = sprintCarry * (1 - view.aim) * (1 - view.inspect)
	if (fast or mode == "Walk" or mode == "Crouch") and not reduced and not dodge and view.aim < 0.999 then
		local amp = (if fast then 1.35 elseif mode == "Crouch" then 0.5 else 0.85) * (1 - view.aim) * pace
		local t = motionFX.phase()
		bobX = math.sin(t) * 0.011 * amp
		bobY = math.abs(math.cos(t)) * 0.008 * amp
		bobRoll = math.sin(t) * 0.012 * amp
		-- Let the raised wrist lag the torso by part of the stride. The
		-- camera stays level and full aiming still lands on the sight axis.
		bobX += carryWeight * 0.034 * math.sin(t - 0.7)
		bobY += carryWeight * 0.028 * math.cos(2 * t - 0.92)
		bobRoll += carryWeight * 0.041 * math.sin(t - 1.13)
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
	fadeTrace(now)
	-- Muzzle flash is local feedback; the tracer still follows the server reply.
	local flashOn = now < flashUntil and not reduced
	muzzleFlash.Transparency = if flashOn then 0.05 else 1
	muzzleFlash.CFrame = CFrame.new(core.Position) * CFrame.Angles(0, now * 31, 0)
	muzzleLight.Enabled = flashOn
	dot.Visible = aligned and now >= hitUntil
	aimDot.Visible = not aligned and not reloading and now >= hitUntil
	crosshair.Visible = not aligned and not reloading and now >= hitUntil
	if reloading and not stowed and not dodge then
		reloadTrack.Visible = true
		reloadFill.Size = UDim2.fromScale(math.clamp(phase, 0, 1), 1)
	else
		reloadTrack.Visible = false
	end
	confirm.Visible = now < hitUntil
	if confirm.Visible then
		local age = math.clamp(1 - (hitUntil - now) / 0.16, 0, 1)
		confirmScale.Scale = if reduced then 1 else 1.35 - 0.35 * age
	else
		confirmScale.Scale = 1
	end
	local note = GameAudio.SilenceNote()
	audioNote.Text = note
	audioNote.TextTransparency = if note ~= "" and now < hintUntil then 0.4 else 1
	local displayedMode = if mode == "Focus" and not focus then "Idle" else mode
	updateHUD(cam, displayedMode, hits, charge, stowed, refill ~= nil, phase)
	reticle.Visible = not stowed and not dodge
	local recoil = if reduced then 0 else kick * (1 - view.aim * 0.72)
	local carry = cyber.draw(h, first, stowed, dt, recoil)
	if not (first and stowed) and not model.Parent then
		model.Parent = workspace
	end
	local root = h.RootPart
	local character = h.Parent
	local right = character and character:FindFirstChild("RightHand")
	local back = character and character:FindFirstChild("UpperTorso")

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
			local aim = WeaponFeel.AimMount(view.aim, eye.Y)
			local aimLock = if aligned then 0 else 1
			mount = cam.CFrame
				* CFrame.new(
					aim.x + equip.x + look.x + (bobX + 0.255 * carryWeight) * aimLock + swayX,
					aim.y + equip.y + look.y - 0.22 * reload.lift - (if dodge then 0.34 else 0) + swayY + bobY * aimLock,
					aim.z + equip.z + look.z + 0.23 * reload.lift + 0.16 * recoil
				)
				* CFrame.Angles(
					aim.pitch
						+ equip.pitch
						+ look.pitch
						+ (1.02 * carryWeight) * aimLock
						+ swayPitch
						+ 0.066 * recoil
						+ 0.17 * reload.lift,
					aim.yaw + equip.yaw + look.yaw - 0.33 * reload.lift,
					aim.roll
						+ equip.roll
						+ look.roll
						+ 0.92 * reload.roll
						+ (bobRoll - 0.17 * carryWeight) * aimLock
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
		if stowed or mode == "Mantle" then
			model.Parent = nil
		else
			model:PivotTo(mount)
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
				-- DEV_ONLY ARC-7 grip locked to LeftGripAttachment, including recoil and ADS.
				hand.Parent = workspace
				local reach = controls.exchange(reloadPhase) * reloadWeight
				local inspect = math.sin(math.pi * math.clamp(view.inspect, 0, 1))
				local isHandgun = catalog.get(id).kind == "HANDGUN"
				local gripBase = if leftGrip then leftGrip.WorldCFrame else mount
				local handgunShift = if isHandgun then CFrame.new(0, -0.11, 0.7) else CFrame.identity
				hand:PivotTo(
					gripBase
						* handgunShift
						* CFrame.new(
							-0.08 * reload.magOut - 0.09 * inspect,
							-0.14 * carryWeight
								- 0.15 * reach
								- 0.12 * reload.magOut
								+ 0.05 * reload.magIn
								- 0.1 * inspect,
							0.12 * carryWeight + 0.54 * reach + 0.12 * reload.magOut
						)
						* CFrame.Angles(-0.46 * reach - 0.35 * inspect, 0.4 * inspect, 0.28 * reach + 0.3 * inspect)
				)
				local wrist = hand:GetPivot() * v(0, -0.11, 0.39)
				local fovTan = math.tan(math.rad(math.clamp(cam.FieldOfView, 40, 120) * 0.5))
				local elbowY = -1.34 - math.max(0, fovTan - 0.84) * 1.1
				local elbow = cam.CFrame * v(-0.87 - 0.08 * inspect, elbowY, -0.52 - 0.18 * fovTan)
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
						then cam.CFrame * CFrame.new(0.62 * s, -0.57 + swing, -1.21) * (if s == 1
							then CFrame.new(-0.45 * strike, 0.28 * strike, -0.66 * strike)
							else CFrame.identity) * CFrame.Angles(0.2, -0.26 * s, 0)
						elseif s == -1 then mount * CFrame.new(-0.29, -0.75 + 0.57 * reload.lift, -0.26)
						elseif rightGrip then rightGrip.WorldCFrame
						else mount * CFrame.new(0.01, -0.31, 0.11) * CFrame.Angles(0.06, 0.1, 0)
				)
			else
				hand.Parent = nil
			end
		end
		if knife then
			blade:PivotTo(hands[1]:GetPivot() * CFrame.Angles(-0.85, 0.65, 0))
			blade.Parent = workspace
		end
		if stowed or mode == "Mantle" then
			sleeve.Parent = nil
		end
	else
		lastCamLook = nil
		swayVelY = 0
		hideHands()
		if knife and right and right:IsA("BasePart") then
			blade:PivotTo(right.CFrame * CFrame.Angles(-1.3, 0, 0))
			blade.Parent = workspace
		end
		if carry and cyber.arc then
			model:PivotTo(carry)
		elseif stowed and back and back:IsA("BasePart") then
			model:PivotTo(back.CFrame * CFrame.new(0.22, 0, back.Size.Z / 2 + 0.32) * CFrame.Angles(0.97, 0, -0.6))
		elseif root and right and right:IsA("BasePart") then
			local pos = right.Position + root.CFrame.UpVector * 0.28
			model:PivotTo(CFrame.lookAt(pos, pos + root.CFrame.LookVector))
		end
	end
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
	GameAudio.Play("Arc7FireLocal", { speed = w.tone, volume = if w.quiet then 0.36 else 1 })
	if not player:GetAttribute("VFReducedMotion") then
		trialView.fire()
	end
	flashUntil = now + 0.04
	shotToken += 1
	fireEdge = true
	local p = point(cam)
	local ray = cam:ViewportPointToRay(p.X, p.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local result = workspace:Raycast(ray.Origin, ray.Direction * (w.range + 6), params)
	remote:FireServer(
		"Pulse",
		if result then result.Position else ray.Origin + ray.Direction * (w.range + 6),
		shotToken,
		ray.Direction.Unit
	)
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
		for _, line in confirm:GetChildren() do
			if line:IsA("Frame") then
				line.BackgroundColor3 = if head then Color3.fromHex("FFAF29") else Color3.new(1, 1, 1)
			end
		end
		if head then
			GameAudio.Play("ConfirmHeadshot", { speed = 1.45 })
		else
			GameAudio.Play("ConfirmHit", { speed = 1 })
		end
	end
	if melee then
		return
	end
	fadeTrace(math.huge)
	if not gui.Enabled or not model.Parent or player:GetAttribute("VFReducedMotion") then
		return
	end
	local start = core.Position
	local length = (pos - start).Magnitude
	if length < 0.01 then
		return
	end
	trail.Size = v(0.04, 0.04, length)
	halo.Size = v(0.12, 0.12, length)
	trail.CFrame = CFrame.lookAt((start + pos) * 0.5, pos)
	halo.CFrame = trail.CFrame
	flare.Position = start
	traceAt = os.clock()
	impact = if hit then CFrame.new(pos) * trail.CFrame.Rotation else nil
	fadeTrace(traceAt)
end
player.CharacterAdded:Connect(function()
	hits = 0
	hitUntil = 0
	nextPulse = -100
	sprintCarry = 0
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
	hideHands = hideHands,
	render = render,
	pulse = pulse,
	camera = camera,
	response = response,
	model = model,
	gui = gui,
}
