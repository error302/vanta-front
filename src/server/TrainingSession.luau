--!strict
-- DEV_ONLY. The range recognizes only its own anchored panels.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local dress = require(script.Parent.Zero)
local mantle = require(script.Parent.Mantle)
local motion = require(script.Parent.Motion)
local harbor = storage:GetAttribute("VFMap") == "DeadHarbor"
local PracticeBot = if harbor then require(script.Parent.HarborOpponents) else require(script.Parent.PracticeBot)
local MenuService = require(script.Parent.MenuService)
local WeaponFeel = require(storage.shared.WeaponFeel)
local MovementReconcile = require(storage.shared.MovementReconcile)
type Session = {
	paused: boolean?,
	body: Humanoid,
	state: motion.State,
	nextPulse: number,
	nextFacing: number,
	facing: number?,
	lastPos: Vector3?,
	stanceAck: number?,
	hits: number,
	untilReset: number,
	count: number,
	ammo: number,
	refill: number,
	shotIndex: number,
	lastShot: number,
	seed: number,
}
local sessions: { [Player]: Session } = {}
local channels: { RemoteEvent } = {}
local connections: { RBXScriptConnection } = {}
local function session(p: Player): Session?
	local character = p.Character
	local body = character and character:FindFirstChildOfClass("Humanoid")
	if p:GetAttribute("VFDeployReady") ~= (if harbor then "DeadHarbor" else "TrainingFacility") then
		if body and body.WalkSpeed ~= 0 then
			body.WalkSpeed = 0
		end
		local paused = sessions[p]
		if paused and not paused.paused then
			paused.state = motion.new()
			paused.paused = true
		end
		return nil
	end
	if not body or body.Health <= 0 then
		sessions[p] = nil
		return nil
	end
	local s = sessions[p]
	if s then
		-- Pausing on undeploy is intentional; resuming must not carry a stale combat cycle.
		if s.paused and s.body == body then
			s.state = motion.new()
			s.hits = 0
			s.count = 0
			s.untilReset = 0
			s.ammo = 24
			s.refill = 0
			s.shotIndex = 0
			s.lastShot = -10
			s.facing = nil
			s.lastPos = nil
			body:SetAttribute("VFCharge", 24)
			body:SetAttribute("VFRefill", nil)
		end
		s.paused = false
	end
	if not s or s.body ~= body then
		s = {
			body = body,
			state = motion.new(),
			nextPulse = 0,
			nextFacing = 0,
			hits = 0,
			untilReset = 0,
			count = 0,
			ammo = 24,
			refill = 0,
			shotIndex = 0,
			lastShot = -10,
			seed = math.random(1, 999983),
		}
		sessions[p] = s
		body:SetAttribute("VFStowed", false)
		body:SetAttribute("VFCharge", 24)
	end
	-- Humanoid can arrive before the R15 head and torso on a slow spawn.
	if character and not character:GetAttribute("VFZero") then
		dress(character)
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
local function contact(h: Humanoid, probe: boolean)
	local root = h.RootPart
	if not root then
		return { speed = 0, grade = 0, drag = 0 }
	end
	local vel = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local grade, drag = 0, 0
	if probe and vel.Magnitude > 1 and h.Parent then
		local params = RaycastParams.new()
		params.RespectCanCollide = true
		params.FilterDescendantsInstances = { h.Parent }
		local floor = workspace:Raycast(root.Position, -Vector3.yAxis * (h.HipHeight + root.Size.Y / 2 + 1.3), params)
		if floor then
			grade = floor.Normal:Dot(vel.Unit)
			drag = if floor.Material == Enum.Material.Ice
				then -0.16
				elseif floor.Material == Enum.Material.Sand or floor.Material == Enum.Material.Grass then 0.17
				else 0
		end
	end
	return { speed = vel.Magnitude, grade = grade, drag = drag }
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
	PracticeBot.Start()
	table.insert(
		connections,
		request.OnServerEvent:Connect(function(p: Player, key: unknown, value: unknown, token: unknown, aim: unknown)
			local s = session(p)
			if not s then
				return
			end
			local now = os.clock()
			if key == "Facing" then
				if now >= s.nextFacing and typeof(value) == "number" and math.abs(value) <= math.pi then
					s.nextFacing = now + 0.09
					local authoritative = s.facing
					if
						authoritative == nil
						or not MovementReconcile.ShouldCorrect(
							MovementReconcile.YawAngle(authoritative, value),
							MovementReconcile.AimTolerance
						)
					then
						-- First report, or a report inside the aim tolerance (latency
						-- jitter): adopt it as the authoritative facing.
						s.facing = value
						s.body:SetAttribute("VFFacing", value)
					else
						-- The report deviates beyond the aim tolerance: correct
						-- the client's pose to the authoritative facing.
						s.body:SetAttribute("VFFacing", s.facing)
					end
				end
				return
			end
			if now >= s.untilReset then
				s.count = 0
				s.untilReset = now + 1
			end
			if s.count >= 40 then
				-- Drop excess requests. Resetting the state here would desync the client,
				-- which still holds its stance keys.
				return
			end
			s.count += 1
			if
				key == "Mantle"
				and typeof(value) == "Vector3"
				and now >= s.state.ready
				and now >= s.state.dodgeEnd
				and not s.body:GetAttribute("VFMantle")
				and s.refill == 0
				and not s.state.aim
				and not s.state.crouch
				and not s.state.prone
			then
				if mantle(s.body, value) then
					s.state.ready = now + 1
				end
				return
			end
			if s.body:GetAttribute("VFMantle") and value ~= false then
				return
			end
			if key == "Stow" and typeof(value) == "boolean" then
				s.body:SetAttribute("VFStowed", value)
				s.refill = 0
				s.body:SetAttribute("VFRefill", nil)
				s.state.aim = false
				return
			end
			if s.body:GetAttribute("VFStowed") and (key == "Aim" or key == "Pulse") then
				return
			end
			if
				key == "Reload"
				and value == true
				and not s.body:GetAttribute("VFStowed")
				and s.ammo < 24
				and s.refill == 0
				and now >= s.state.dodgeEnd
			then
				s.refill = now + WeaponFeel.ReloadTime
				s.body:SetAttribute("VFRefill", workspace:GetServerTimeNow())
				return
			end
			if (key == "Evade" or key == "Roll") and s.refill == 0 and value == true then
				local prev = s.state.dodgeEnd
				motion.input(s.state, key, true, now, s.body.FloorMaterial ~= Enum.Material.Air, moving(s.body))
				if prev ~= s.state.dodgeEnd then
					s.body:SetAttribute("VFEvade", workspace:GetServerTimeNow())
				end
				return
			end
			if key == "Prone" or key == "Tactical" or key == "Sprint" or key == "Crouch" or key == "Aim" then
				if typeof(value) == "boolean" then
					if
						key == "Prone"
						and value
						and typeof(token) == "number"
						and token >= 1
						and token <= 2147483647
						and token % 1 == 0
					then
						s.stanceAck = token
					end
					motion.input(
						s.state,
						key,
						value,
						now,
						s.body.FloorMaterial ~= Enum.Material.Air,
						moving(s.body),
						if key == "Crouch" and value then contact(s.body, true) else nil
					)
				end
				return
			end
			if
				key ~= "Pulse"
				or typeof(value) ~= "Vector3"
				or now < s.nextPulse
				or s.ammo <= 0
				or s.refill > 0
				or now < s.state.dodgeEnd
			then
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
			-- Reject silently and before cadence or ammo are consumed. The target
			-- must lie along the reported camera view, and that view must sit in
			-- the cone around the server-owned head facing. A spoofed view can
			-- still pass the first cone but not both, and neither check grants
			-- damage; the server raycast below stays authoritative.
			local look = if typeof(aim) == "Vector3" then aim.Unit else Vector3.zero
			if
				not WeaponFeel.AimWithinCone(look, delta, WeaponFeel.AimCone.Shot)
				or not WeaponFeel.AimWithinCone(head.CFrame.LookVector, look, WeaponFeel.AimCone.View)
			then
				return
			end
			s.nextPulse = now + WeaponFeel.FireInterval - 0.012
			if now - s.lastShot > WeaponFeel.BurstReset then
				s.shotIndex = 0
			end
			s.shotIndex += 1
			s.lastShot = now
			s.ammo -= 1
			s.body:SetAttribute("VFCharge", s.ammo)
			if s.ammo == 0 then
				s.refill = now + WeaponFeel.ReloadTime
				s.body:SetAttribute("VFRefill", workspace:GetServerTimeNow())
			end
			-- Server-owned spread: deterministic from the session seed and burst index.
			local span = moving(s.body)
			local stance = if s.state.airborne
				then "Airborne"
				elseif s.state.prone then "Prone"
				elseif (s.state.sprint or s.state.tactical) and span then "Sprint"
				else "Idle"
			local base = WeaponFeel.BaseSpread(stance, s.state.aim, span)
			local bloom = math.min(WeaponFeel.Spread.MaxBloom, (s.shotIndex - 1) * WeaponFeel.Spread.PerShot)
			local spread = math.rad(WeaponFeel.SpreadDegrees(base, bloom))
			local ox, oy = WeaponFeel.Scatter(s.seed, s.shotIndex)
			local dir = delta.Unit
			local right = dir:Cross(Vector3.yAxis)
			right = if right.Magnitude > 0.001 then right.Unit else Vector3.xAxis
			local upVector = right:Cross(dir).Unit
			local aimDir = (dir + right * (ox * spread) + upVector * (oy * spread)).Unit
			local filter = RaycastParams.new()
			filter.FilterDescendantsInstances = { character }
			local ray = workspace:Raycast(head.Position, aimDir * (delta.Magnitude + 0.25), filter)
			local botHit = ray ~= nil and PracticeBot.IsTarget(ray.Instance)
			local hit = ray ~= nil and (targets[ray.Instance] == true or botHit)
			if hit then
				s.hits += 1
			end
			if botHit and ray then
				-- Shared bot contract: Hit(damage, attacker, position, target). PracticeBot
				-- ignores target; Harbor uses it to select the bot that was hit.
				PracticeBot.Hit(20, p, ray.Position, ray.Instance)
			end
			MenuService.RecordShot(p, hit)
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
					if s.refill > 0 and os.clock() >= s.refill then
						s.ammo = 24
						s.refill = 0
						h:SetAttribute("VFCharge", 24)
						h:SetAttribute("VFRefill", nil)
					end
					local now = os.clock()
					-- Bounded position reconciliation: correct teleport-scale horizontal
					-- movement (exploits) while tolerating normal speed and latency jitter.
					-- Vertical motion is ignored so falls do not trigger correction.
					local root = h.RootPart
					if root then
						local pos = root.Position
						local lastPos = s.lastPos
						if h:GetAttribute("VFMantle") or not lastPos then
							s.lastPos = pos
						else
							local moved = MovementReconcile.HorizontalDistance(lastPos, pos)
							local allowed = MovementReconcile.MaxHorizontalDisplacement(24, interval)
							if MovementReconcile.ShouldCorrect(moved, allowed) then
								root.CFrame = CFrame.new(lastPos.X, pos.Y, lastPos.Z)
									* (root.CFrame - root.CFrame.Position)
								root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
							else
								s.lastPos = pos
							end
						end
					end
					local grounded = h.FloorMaterial ~= Enum.Material.Air
					local pending = s.state.buffered > 0
						and now <= s.state.buffered
						and now >= s.state.ready
						and grounded
					local sample = if pending or (not grounded and not s.state.airborne)
						then contact(h, pending)
						else nil
					local mode, speed = motion.sample(s.state, now, grounded, moving(h), sample)
					if h:GetAttribute("VFMantle") then
						mode = "Mantle"
						speed = 0
					end
					if mode ~= "Slide" and mode ~= "Dive" and mode ~= "Roll" then
						speed = motion.ease(h.WalkSpeed, speed, interval)
					end
					if h.WalkSpeed ~= speed then
						h.WalkSpeed = speed
					end
					if h:GetAttribute("VFStayLow") ~= s.state.finishLow then
						h:SetAttribute("VFStayLow", s.state.finishLow)
					end
					if h:GetAttribute("VFMode") ~= mode then
						h:SetAttribute("VFMode", mode)
					end
					if s.stanceAck then
						h:SetAttribute("VFStanceAck", s.stanceAck)
						s.stanceAck = nil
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
		PracticeBot.Stop()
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
