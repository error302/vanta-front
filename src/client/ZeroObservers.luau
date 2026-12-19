--!strict
-- One independent pose solver per visible peer. Never drive the physics rig.
local players = game:GetService("Players")
local run = game:GetService("RunService")
local storage = game:GetService("ReplicatedStorage")
local request = storage:WaitForChild("VF_Request") :: RemoteEvent
local cfg = require(storage.shared.MovementConfig)
local clips = require(storage.shared.ZeroMotion)
local cyber = require(script.Parent.CyberView)
local feet = require(script.Parent.Footwork)
local quality = require(script.Parent.HarborQuality)
local function create(p: Player, h: Humanoid)
	local gait = feet.new()
	local view = cyber.create(gait, true)
	view.suit.Name = "VF_Observer_" .. p.UserId
	local shell = if view.arc then view.arc:Clone() else nil
	if shell then
		shell.Anchored = true
		shell.CanCollide = false
		shell.CanTouch = false
		shell.CanQuery = false
		shell.Parent = view.suit
	end
	local elapsed = 0
	local interval, remaining = 0, 0
	local phase = (p.UserId * 0.61803398875) % 1
	local initialized = false
	local function step(dt: number, root: BasePart, distance: number, cam: Camera, halfTan: number, aspect: number)
		elapsed += dt
		local q = cam.CFrame:PointToObjectSpace(root.Position)
		local outside = clips.outside(q.X, q.Y, q.Z, halfTan, aspect)
		local period = quality.solveInterval(distance, outside)
		-- Spread deferred solves across frames. A faster tier always draws immediately.
		if period ~= interval then
			remaining = if period > interval then phase * period else 0
			interval = period
		end
		remaining -= dt
		if initialized and remaining > 0 then
			return
		end
		remaining = if period > 0 then (if initialized then remaining % period else period * phase) else 0
		if period > 0 and remaining == 0 then
			remaining = period
		end
		initialized = true
		dt = math.min(elapsed, 0.1)
		elapsed = 0
		local mode = h:GetAttribute("VFMode") or "Idle"
		local t = if mode == "Dive"
			then (workspace:GetServerTimeNow() - (h:GetAttribute("VFEvade") or 0)) / cfg.DiveTime
			else nil
		gait.advance(mode, dt, root.AssemblyLinearVelocity.Y, t, h:GetAttribute("VFStayLow") == true)
		local carry = view.draw(h, false, h:GetAttribute("VFStowed") == true, dt)
		if carry and shell then
			shell.CFrame = carry * CFrame.new(0, -0.02, -0.1627) * view.flip
		end
	end
	return { body = h, step = step, destroy = view.destroy }
end
type ReturnPeer = typeof(create(players.LocalPlayer, nil :: any))
local peers: { [Player]: ReturnPeer } = {}
-- Character lookups are stable for the life of a character: find them once.
type Subject = { character: Model?, humanoid: Humanoid?, root: BasePart? }
local subjects: { [Player]: Subject } = {}
local function subjectOf(p: Player): Subject
	local c = p.Character
	local cached = subjects[p]
	if cached and cached.character == c and cached.humanoid and cached.root then
		return cached
	end
	local h = c and c:FindFirstChildOfClass("Humanoid")
	local fresh: Subject = { character = c, humanoid = h, root = h and h.RootPart }
	if h and fresh.root then
		subjects[p] = fresh
	end
	return fresh
end
local function clear(p: Player)
	local peer = peers[p]
	if peer then
		peer.destroy()
		peers[p] = nil
	end
	subjects[p] = nil
end
players.PlayerRemoving:Connect(clear)
local last: Vector3? = nil
local elapsed = 0
local previous: Model? = nil
run:BindToRenderStep("VF_ZeroObservers", Enum.RenderPriority.Character.Value + 1, function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local me = players.LocalPlayer
	-- The lobby covers the world; freezing the observers there saves the solves.
	if me and me:GetAttribute("VFMenuOpen") == true then
		return
	end
	local list = players:GetPlayers()
	local own = me and me.Character
	if previous ~= own or #list < 2 then
		last = nil
		previous = own
	end
	elapsed += dt
	if #list > 1 and elapsed >= 0.11 and own then
		elapsed = 0
		local flat = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
		if flat.Magnitude > 0.01 and (not last or flat.Unit:Dot(last) < 0.999) then
			last = flat.Unit
			request:FireServer("Facing", math.atan2(-flat.X, -flat.Z))
		end
	end
	local size = cam.ViewportSize
	local aspect = if size.Y > 0 then size.X / size.Y else 0
	local halfTan = math.tan(math.rad(cam.FieldOfView) / 2)
	for _, p in list do
		if p == me then
			continue
		end
		local s = subjectOf(p)
		local c, h, root = s.character, s.humanoid, s.root
		local peer = peers[p]
		if
			not c
			or not c:IsDescendantOf(workspace)
			or not h
			or not root
			or h.Health <= 0
			or not c:FindFirstChild("ZERO")
		then
			clear(p)
			continue
		end
		local distance = (root.Position - cam.CFrame.Position).Magnitude
		if distance > (if peer then 260 else 240) then
			clear(p)
			continue
		end
		if not peer or peer.body ~= h then
			clear(p)
			peer = create(p, h)
			peers[p] = peer
		end
		peer.step(dt, root, distance, cam, halfTan, aspect)
	end
end)
return true
