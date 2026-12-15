--!strict
-- DEV_ONLY. The range recognizes only its own anchored panels.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local dress = require(script.Parent.Zero)
local motion = require(script.Parent.Motion)
type Session =
	{ body: Humanoid, state: motion.State, nextPulse: number, hits: number, untilReset: number, count: number }
local sessions: { [Player]: Session } = {}
local channels: { RemoteEvent } = {}
local connections: { RBXScriptConnection } = {}
local function session(p: Player): Session?
	local character = p.Character
	local body = character and character:FindFirstChildOfClass("Humanoid")
	if not body or body.Health <= 0 then
		sessions[p] = nil
		return nil
	end
	local s = sessions[p]
	if not s or s.body ~= body then
		s = { body = body, state = motion.new(), nextPulse = 0, hits = 0, untilReset = 0, count = 0 }
		sessions[p] = s
		if character then
			dress(character)
		end
		body:SetAttribute("VFStowed", false)
	end
	return s
end
local function moving(body: Humanoid): boolean
	local root = body.RootPart
	if not root then
		return false
	end
	local v = root.AssemblyLinearVelocity
	return v.X * v.X + v.Z * v.Z > 1
end
local function channel(name: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = name
	table.insert(channels, r)
	r.Parent = storage
	return r
end
local function start()
	local map = workspace:FindFirstChild("VF_Training")
	assert(map and map:GetAttribute("DEV_ONLY"), "Missing training map")
	local targets: { [Instance]: boolean } = {}
	for _, part in map:GetChildren() do
		if part.Name == "Marker" and part:IsA("BasePart") and part.Anchored then
			targets[part] = true
		end
	end
	local result = channel("VF_Response")
	local request = channel("VF_Request")
	table.insert(
		connections,
		request.OnServerEvent:Connect(function(p: Player, key: unknown, value: unknown)
			local s = session(p)
			if not s then
				return
			end
			local now = os.clock()
			if now >= s.untilReset then
				s.count = 0
				s.untilReset = now + 1
			end
			s.count += 1
			if s.count > 40 then
				s.state = motion.new()
				return
			end
			if key == "Stow" and typeof(value) == "boolean" then
				s.body:SetAttribute("VFStowed", value)
				s.state.aim = false
				return
			end
			if s.body:GetAttribute("VFStowed") and (key == "Aim" or key == "Pulse") then
				return
			end
			if key == "Sprint" or key == "Crouch" or key == "Aim" then
				if typeof(value) == "boolean" then
					motion.input(s.state, key, value, now, s.body.FloorMaterial ~= Enum.Material.Air, moving(s.body))
				end
				return
			end
			if key ~= "Pulse" or typeof(value) ~= "Vector3" or now < s.nextPulse then
				return
			end
			local character = p.Character
			local head = character and character:FindFirstChild("Head")
			if not character or not head or not head:IsA("BasePart") then
				return
			end
			local delta = value - head.Position
			if not (delta.Magnitude > 0.1 and delta.Magnitude < 220) then
				return
			end
			s.nextPulse = now + 0.22
			local filter = RaycastParams.new()
			filter.FilterDescendantsInstances = { character }
			local ray = workspace:Raycast(head.Position, delta.Unit * (delta.Magnitude + 0.25), filter)
			local hit = ray ~= nil and targets[ray.Instance] == true
			if hit then
				s.hits += 1
			end
			result:FireClient(p, character, if ray then ray.Position else value, hit, s.hits)
		end)
	)
	table.insert(
		connections,
		players.PlayerRemoving:Connect(function(p)
			sessions[p] = nil
		end)
	)
	local elapsed = 0
	table.insert(
		connections,
		run.Heartbeat:Connect(function(dt)
			elapsed += dt
			if elapsed < 1 / 30 then
				return
			end
			local interval = elapsed
			elapsed = 0
			for _, p in players:GetPlayers() do
				local s = session(p)
				if s then
					local h = s.body
					local mode, speed =
						motion.sample(s.state, os.clock(), h.FloorMaterial ~= Enum.Material.Air, moving(h))
					if mode ~= "Slide" then
						speed = motion.ease(h.WalkSpeed, speed, interval)
					end
					if h.WalkSpeed ~= speed then
						h.WalkSpeed = speed
					end
					if h:GetAttribute("VFMode") ~= mode then
						h:SetAttribute("VFMode", mode)
					end
				end
			end
		end)
	)
end
return {
	Name = "TrainingSession",
	Start = start,
	Stop = function()
		for _, c in connections do
			c:Disconnect()
		end
		for _, r in channels do
			r:Destroy()
		end
		table.clear(connections)
		table.clear(channels)
		table.clear(sessions)
	end,
}
