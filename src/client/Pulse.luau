--!strict
-- DEV_ONLY: a floating arcade projector, separate from the character and physics.
local players = game:GetService("Players")
local user = game:GetService("UserInputService")
local tween = game:GetService("TweenService")
local player = players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "VF_Range"
gui.ResetOnSpawn = false
gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
gui.DisplayOrder = -1
gui.Parent = player:WaitForChild("PlayerGui")
local aqua = Color3.fromHex("49DFDB")
local dark = Color3.fromHex("0C1016")
local function label(size: UDim2, pos: UDim2, fontSize: number): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = pos
	t.Size = size
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextSize = fontSize
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.5
	t.Text = ""
	t.Parent = gui
	return t
end
local meter = label(UDim2.fromOffset(164, 25), UDim2.new(0.5, 0, 1, -16), 12)
meter.BackgroundTransparency = 0.15
meter.BackgroundColor3 = dark
meter.TextColor3 = aqua
Instance.new("UICorner", meter).CornerRadius = UDim.new(0, 8)
local reticle = label(UDim2.fromOffset(32, 32), UDim2.fromScale(0.5, 0.5), 24)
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
if cyber.arc then
	for _, p in model:GetChildren() do
		if p == base or p == core then
			p.Transparency = 1
		else
			p:Destroy()
		end
	end
	local shell = cyber.arc:Clone()
	shell.CFrame = CFrame.new(0, -0.02, -0.1627) * cyber.flip
	shell.Parent = model
	core.Position = v(0, 0.065, -1.55)
end
local sight = Instance.new("Frame")
sight.AnchorPoint = Vector2.new(0.5, 0.5)
sight.Position = UDim2.fromScale(0.5, 0.5)
sight.Size = UDim2.fromOffset(82, 64)
sight.BackgroundTransparency = 0.92
sight.BackgroundColor3 = aqua
sight.Visible = false
sight.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0.28, 0)
corner.Parent = sight
local outline = Instance.new("UIStroke")
outline.Thickness = 4
outline.Color = dark
outline.Parent = sight
local ads, kick, velocity = 0, 0, 0
local last = -1
local hitUntil = 0
local hits = 0
local function point(cam: Camera): Vector2
	if
		not user.TouchEnabled
		and user.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		and player.CameraMode ~= Enum.CameraMode.LockFirstPerson
		and user.MouseBehavior ~= Enum.MouseBehavior.LockCenter
	then
		return user:GetMouseLocation()
	end
	return cam.ViewportSize / 2
end
local hands: { [number]: Model } = {}
for _, s in { -1, 1 } do
	local hand = Instance.new("Model")
	hand.Name = "VF_Glove"
	local palm = part("Palm", v(0.37, 0.38, 0.44), dark, false)
	palm.CFrame = CFrame.identity
	palm.Shape = Enum.PartType.Ball
	palm.Parent = hand
	hand.PrimaryPart = palm
	local function detail(offset: Vector3, size: Vector3, color: Color3)
		local p = part("Glove", size, color, false)
		p.CFrame = CFrame.new(offset)
		p.Parent = hand
	end
	detail(v(0, -0.13, 0.31), v(0.32, 0.33, 0.58), alloy)
	detail(v(0, -0.07, 0.15), v(0.36, 0.35, 0.075), Color3.fromHex("F12D49"))
	for i = -1, 2 do
		detail(v((i - 0.5) * 0.079, 0.055, -0.13), v(0.075, 0.2, 0.18), alloy)
	end
	detail(v(-s * 0.155, 0.04, -0.055), v(0.115, 0.14, 0.23), dark)
	hands[s] = hand
end
local function hideHands()
	for _, hand in hands do
		hand.Parent = nil
	end
end
local function render(cam: Camera, h: Humanoid, first: boolean, _side: number, mode: string, focus: boolean, dt: number)
	local refill = h:GetAttribute("VFRefill")
	local charge = h:GetAttribute("VFCharge") or 24
	local phase = if refill then math.clamp((workspace:GetServerTimeNow() - refill) / 1.45, 0, 1) else 0
	local sweep = math.sin(math.pi * phase)
	local dodge = mode == "Mantle" or mode == "Roll" or mode == "Dive"
	focus = focus and not refill and not dodge and not h:GetAttribute("VFStowed")
	ads += ((if focus then 1 else 0) - ads) * (1 - math.exp(-dt * 19))
	local decay = math.exp(-dt * 20)
	local delta = velocity + 20 * kick
	kick = (kick + delta * dt) * decay
	velocity = (velocity - 20 * delta * dt) * decay
	local pt = if first then cam.ViewportSize / 2 else point(cam)
	sight.Visible = first and ads > 0.7
	sight.Position = UDim2.fromOffset(pt.X, pt.Y)
	reticle.TextSize = if sight.Visible then 15 else 24
	reticle.Position = UDim2.fromOffset(pt.X, pt.Y)
	local hit = os.clock() < hitUntil
	reticle.Text = if hit then "×" elseif sight.Visible then "●" else "+"
	reticle.TextColor3 = if hit then aqua else Color3.new(1, 1, 1)
	meter.Text = string.format(
		"%s    /    %02d %s",
		if mode == "Idle" or mode == "Walk" then (if cyber.arc then "ARC-7" else "PULSE") else string.upper(mode),
		hits,
		if hits == 1 then "HIT" else "HITS"
	)
	meter.Text = if refill
		then string.format("RECHARGE    %02d%%", phase * 100)
		else string.format(
			"%s   %02d / 24    •    %02d",
			if dodge then string.upper(mode) else "ARC-7",
			charge,
			hits
		)
	local stowed = h:GetAttribute("VFStowed") == true
	reticle.Visible = not stowed
	local carry = cyber.draw(h, first, stowed, dt)
	if not (first and stowed) and not model.Parent then
		model.Parent = workspace
	end
	local root = h.RootPart
	local character = h.Parent
	local right = character and character:FindFirstChild("RightHand")
	local back = character and character:FindFirstChild("UpperTorso")
	local recoil = if player:GetAttribute("VFReducedMotion") then 0 else kick * (1 - ads * 0.66)
	if stowed then
		meter.Text = "ZERO    /    FISTS"
	end
	if first then
		local mount = cam.CFrame
			* CFrame.new(if focus then 0.41 else 0.68, -0.52, -1.54 + 0.09 * recoil)
			* CFrame.Angles(0.12, 0.2, -0.09)
		if cyber.arc then
			mount = cam.CFrame
				* CFrame.new(
					0.54 * (1 - ads),
					-0.51 - 0.12 * ads - 0.22 * sweep - (if dodge then 0.34 else 0),
					-1.83 - 0.23 * ads + 0.16 * recoil + 0.23 * sweep
				)
				* CFrame.Angles(
					0.035 * (1 - ads) + 0.066 * recoil + 0.17 * sweep,
					0.129 * (1 - ads) - 0.33 * sweep,
					-0.035 * (1 - ads) + 0.92 * sweep
				)
		end
		if stowed or mode == "Mantle" then
			model.Parent = nil
		else
			model:PivotTo(mount)
		end
		for s, hand in hands do
			if mode == "Mantle" then
				hand.Parent = workspace
				local t = math.clamp((workspace:GetServerTimeNow() - (h:GetAttribute("VFMantle") or 0)) / 0.63, 0, 1)
				hand:PivotTo(cam.CFrame * CFrame.new(s * 0.58, -0.8 + 0.61 * math.sin(t * math.pi), -1.58 + 0.6 * t))
			elseif stowed or s == 1 or refill then
				hand.Parent = workspace
				local swing = if mode == "Sprint" and not player:GetAttribute("VFReducedMotion")
					then math.sin(os.clock() * 13) * 0.13 * s
					else 0
				hand:PivotTo(
					if stowed
						then cam.CFrame * CFrame.new(0.62 * s, -0.57 + swing, -1.21) * CFrame.Angles(0.2, -0.26 * s, 0)
						elseif s == -1 then mount * CFrame.new(-0.29, -0.75 + 0.57 * sweep, -0.26)
						else mount * CFrame.new(0, -0.31, 0.11)
				)
			else
				hand.Parent = nil
			end
		end
	else
		hideHands()
		if carry and cyber.arc then
			model:PivotTo(carry * CFrame.Angles(0.035 * recoil, 0.0, 0.47 * sweep))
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
	if not cam or not character or os.clock() - last < 0.13 then
		return
	end
	local h = character:FindFirstChildOfClass("Humanoid")
	if
		not h
		or h:GetAttribute("VFRefill")
		or h:GetAttribute("VFStowed")
		or h:GetAttribute("VFMode") == "Dive"
		or h:GetAttribute("VFMode") == "Roll"
	then
		return
	end
	velocity += 36
	last = os.clock()
	local p = if player.CameraMode == Enum.CameraMode.LockFirstPerson then cam.ViewportSize / 2 else point(cam)
	local ray = cam:ViewportPointToRay(p.X, p.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local result = workspace:Raycast(ray.Origin, ray.Direction * 165, params)
	remote:FireServer("Pulse", if result then result.Position else ray.Origin + ray.Direction * 165)
end
local function response(character: Model, pos: Vector3, hit: boolean, total: number)
	if player.Character ~= character then
		return
	end
	hits = total
	if hit then
		hitUntil = os.clock() + 0.22
	end
	local start = core.Position
	local beam = part("PulseTrail", v(0.07, 0.07, math.max(0.01, (pos - start).Magnitude)), aqua, true)
	beam.CFrame = CFrame.lookAt((start + pos) * 0.5, pos)
	local flash = part("PulseRing", v(0.32, 0.32, 0.32), if hit then aqua else Color3.fromHex("F1B65C"), true)
	flash.Shape = Enum.PartType.Ball
	flash.Position = pos
	local info = TweenInfo.new(0.18)
	tween:Create(beam, info, { Transparency = 1 }):Play()
	tween:Create(flash, info, { Transparency = 1, Size = v(1, 1, 1) * (if hit then 2 else 0.65) }):Play()
	game:GetService("Debris"):AddItem(beam, 0.21)
	game:GetService("Debris"):AddItem(flash, 0.21)
end
player.CharacterAdded:Connect(function()
	hits = 0
	hitUntil = 0
	last = -1
end)
return {
	suit = cyber.suit,
	hideHands = hideHands,
	render = render,
	pulse = pulse,
	response = response,
	model = model,
	gui = gui,
}
