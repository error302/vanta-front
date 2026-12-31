--!strict
-- Short local history of already replicated poses. No live camera, recording
-- service, scripts in the replay world or tracking after a player is down.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local localPlayer = players.LocalPlayer
type Frame = { time: number, eyes: { [number]: Vector3 }, pose: { [string]: CFrame } }
local frames: { Frame } = {}
local subject: Model? = nil
local last = 0
local replay = {}
local motion = require(storage.shared.PresentationMotion)

function replay.listen(): RBXScriptConnection
	return run.Heartbeat:Connect(function()
		local now = os.clock()
		if now - last < 0.085 then
			return
		end
		last = now
		local body = localPlayer.Character
		if
			subject ~= body
			or not storage:GetAttribute("VFPvP")
			or storage:GetAttribute("VFMatchPhase") ~= "Active"
			or localPlayer:GetAttribute("VFMenuOpen")
		then
			subject = body
			table.clear(frames)
			return
		end
		if not body then
			return
		end
		local h = body:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 or localPlayer:GetAttribute("VFOut") then
			return
		end
		local frame: Frame = { time = now, eyes = {}, pose = {} }
		for _, other in players:GetPlayers() do
			local head = other.Character and other.Character:FindFirstChild("Head")
			if head and head:IsA("BasePart") then
				frame.eyes[other.UserId] = head.Position
			end
		end
		for _, part in body:GetChildren() do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				frame.pose[part.Name] = part.CFrame
			end
		end
		if #frames == 15 then
			table.remove(frames, 1)
		end
		table.insert(frames, frame)
	end)
end

function replay.show(
	parent: Instance,
	body: Model,
	attacker: number,
	origin: Vector3,
	impact: Vector3,
	reduced: boolean
): (() -> ())?
	if body ~= subject or #frames == 0 or (impact - origin).Magnitude < 0.1 then
		return nil
	end
	local clip: { Frame } = {}
	for _, sample in frames do
		if sample.eyes[attacker] and sample.pose.Head and os.clock() - sample.time < 1.36 then
			table.insert(clip, sample)
		end
	end
	if #clip < 2 then
		return nil
	end
	local view = Instance.new("ViewportFrame")
	view.Name = "RecordedPoses"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundColor3 = Color3.fromRGB(39, 57, 72)
	view.Ambient = Color3.fromRGB(164, 179, 200)
	view.LightColor = Color3.fromRGB(255, 226, 194)
	view.LightDirection = Vector3.new(-0.6, -1, -0.2)
	local cam = Instance.new("Camera")
	cam.FieldOfView = math.clamp(math.deg(2 * math.atan(8 / (impact - origin).Magnitude)), 23, 78)
	cam.Parent = view
	view.CurrentCamera = cam
	local model = Instance.new("WorldModel")
	model.Parent = view
	local pieces: { [string]: BasePart } = {}
	for _, item in body:GetChildren() do
		if item:IsA("BasePart") and clip[#clip].pose[item.Name] and item.Archivable then
			local copy = item:Clone()
			for _, child in copy:GetChildren() do
				if not child:IsA("DataModelMesh") and not child:IsA("SurfaceAppearance") then
					child:Destroy()
				end
			end
			copy.Anchored = true
			copy.CanCollide = false
			copy.LocalTransparencyModifier = 0
			copy.Transparency = 0
			copy.Material = Enum.Material.SmoothPlastic
			copy.Color = if item.Name == "Head" then Color3.fromRGB(247, 186, 97) else Color3.fromRGB(125, 198, 221)
			copy.Parent = model
			pieces[item.Name] = copy
		end
	end
	if not pieces.Head then
		view:Destroy()
		return nil
	end
	local arena = workspace:FindFirstChild("VF_Arena")
	local harbor = arena and arena:GetAttribute("MapId") == "DeadHarbor"
	local set = if harbor then workspace:FindFirstChild("VF_Training") else arena
	local count = 0
	if set then
		for _, part in set:GetChildren() do
			if count >= 120 then
				break
			end
			if part:IsA("BasePart") and part.Anchored and part.CanCollide and part.Transparency < 1 then
				local shell = Instance.new("Part")
				shell.Anchored = true
				shell.Size = part.Size
				shell.CFrame = part.CFrame
				shell.Color = part.Color:Lerp(Color3.fromRGB(32, 48, 66), 0.52)
				shell.Parent = model
				count += 1
			end
		end
	end
	local target = clip[#clip].pose.Head.Position
	local finish = clip[#clip].time
	local start = clip[1].time
	local begin = os.clock()
	local function draw(t: number)
		local at = start + (finish - start) * t
		local i = 2
		while i < #clip and clip[i].time < at do
			i += 1
		end
		local a, b = clip[i - 1], clip[i]
		local u = math.clamp((at - a.time) / math.max(0.001, b.time - a.time), 0, 1)
		for key, piece in pieces do
			local before, after = a.pose[key], b.pose[key]
			if before and after then
				piece.CFrame = before:Lerp(after, u)
			end
		end
		local settle = math.clamp((t - 0.76) / 0.24, 0, 1)
		local eye = a.eyes[attacker]:Lerp(b.eyes[attacker], u):Lerp(origin, settle)
		local aim = pieces.Head.Position + (impact - target) * settle
		if (aim - eye).Magnitude > 0.01 then
			cam.CFrame = CFrame.lookAt(eye, aim)
		end
	end
	draw(if reduced then 1 else 0)
	view.Parent = parent
	local connection: RBXScriptConnection? = nil
	if not reduced then
		connection = run.RenderStepped:Connect(function()
			local t = (os.clock() - begin) / 1.36
			draw(motion.replay(t))
			if t >= 1 and connection then
				connection:Disconnect()
				connection = nil
			end
		end)
	end
	return function()
		if connection then
			connection:Disconnect()
		end
		view:Destroy()
	end
end
return replay
