--!strict
-- DEV_ONLY. Harbor and practice share combat validation but never damage across arenas.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local dress = require(script.Parent.Zero)
local mantle = require(script.Parent.Mantle)
local motion = require(script.Parent.Motion)
local harbor = storage:GetAttribute("VFMap") == "DeadHarbor"
local PracticeBot = require(script.Parent.PracticeBot)
local HarborOpponents = require(script.Parent.HarborOpponents)
local duelDamage = require(script.Parent.DuelDamage)
local equipment = require(script.Parent.FieldEquipment)
local kit = require(storage.shared.FieldKit)
local practiceOrigin: Vector3? = nil
local harborMap = require(storage.shared.DeadHarbor)
local MenuService = require(script.Parent.MenuService)
local MatchService = require(script.Parent.MatchService)
local Arc = require(storage.shared.ArcBuild)
local WeaponFeel = require(storage.shared.WeaponFeel)
local movementConfig = require(storage.shared.MovementConfig)
local MovementReconcile = require(storage.shared.MovementReconcile)
local inventory = require(script.Parent.TrialInventory)
local catalog = require(storage.shared.TrialArsenal)
type Session = {
	weapon: catalog.Weapon,
	slot: string,
	slots: { [string]: string },
	stock: { [string]: { number } },
	reserve: number,
	paused: boolean?,
	round: number,
	inHarbor: boolean,
	shieldUntil: number,
	body: Humanoid,
	state: motion.State,
	nextPulse: number,
	nextFacing: number,
	facing: number?,
	lastPos: Vector3?,
	stanceAck: number?,
	standHip: number?,
	lowMode: string?,
	settleUntil: number?,
	supportY: number?,
	clearance: RaycastParams?,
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
local function restoreHeight(s: Session)
	if s.standHip and s.body.Parent then
		s.body.HipHeight = s.standHip
		s.body:SetAttribute("VFStandHip", nil)
		s.body:SetAttribute("VFBlockedRise", nil)
	end
	s.standHip, s.lowMode = nil, nil
	s.settleUntil, s.supportY = nil, nil
end

local function stanceFilter(s: Session, root: BasePart): RaycastParams
	if s.clearance then
		return s.clearance
	end
	local filter = RaycastParams.new()
	filter.FilterDescendantsInstances = { s.body.Parent :: Instance }
	filter.RespectCanCollide = true
	filter.CollisionGroup = root.CollisionGroup
	s.clearance = filter
	return filter
end

-- Preserve only an already accepted prone descent. Native contact is still
-- required to start new actions. Check the actual solid floor on the server.
local function supportedDescent(s: Session, now: number): boolean
	local h = s.body
	local root = h.RootPart
	if not s.settleUntil or not s.supportY or not s.standHip or not root then
		return false
	end
	local state = h:GetState()
	-- A second press can clear intent just before the next physics sample.
	-- Keep the last accepted support through that sample to avoid a false jump.
	if not motion.canProbeProne(s.lowMode == "Prone", h.Jump, state.Name, s.settleUntil - now) then
		return false
	end
	local depth = s.standHip + root.Size.Y / 2 + 0.26
	local floor = workspace:Raycast(root.Position, -Vector3.yAxis * depth, stanceFilter(s, root))
	return floor ~= nil and motion.onSameFloor(
		root.AssemblyLinearVelocity.Y, floor.Normal.Y, floor.Position.Y - s.supportY, state == Enum.HumanoidStateType.Running
	)
end

-- Resolve the requested stance against the space above the actual collider.
-- Preserve input intent across a blocked release and retry as the player exits.
local function fitStance(s: Session, mode: string, speed: number, dt: number): (string, number)
	local h = s.body
	local root = h.RootPart
	if not root or not h.Parent then
		return mode, speed
	end
	if not s.standHip then
		if mode ~= "Prone" and mode ~= "Crouch" and mode ~= "Slide" then
			return mode, speed
		end
		s.standHip = h.HipHeight
		h:SetAttribute("VFStandHip", h.HipHeight)
	end
	local base = s.standHip :: number
	local target = motion.stanceHeight(base, mode)
	local blocked = false
	if target > h.HipHeight + 0.001 and s.lowMode then
		local filter = stanceFilter(s, root)
		local up = Vector3.yAxis
		local size = Vector3.new(root.Size.X - 0.04, 0.1, root.Size.Z - 0.04)
		local from = root.CFrame + up * (root.Size.Y / 2 - 0.12)
		local rise = target - h.HipHeight + 1.15
		if workspace:Blockcast(from, size, up * rise, filter) then
			blocked = true
			mode = s.lowMode
			speed = if mode == "Prone" then movementConfig.Prone else movementConfig.Crouch
			target = motion.stanceHeight(base, mode)
		end
	end
	if (h:GetAttribute("VFBlockedRise") == true) ~= blocked then
		h:SetAttribute("VFBlockedRise", if blocked then true else nil)
	end
	if mode == "Prone" and h:GetAttribute("VFMode") ~= "Prone" then
		local depth = base + root.Size.Y / 2 + 0.26
		local floor = workspace:Raycast(root.Position, -Vector3.yAxis * depth, stanceFilter(s, root))
		s.supportY = if floor then floor.Position.Y else nil
		s.settleUntil = os.clock() + 0.62
	elseif mode ~= "Prone" and mode ~= "Idle" and mode ~= "Walk" and mode ~= "Focus" then
		s.supportY, s.settleUntil = nil, nil
	end
	if mode == "Crouch" or mode == "Slide" or mode == "Prone" then
		s.lowMode = if mode == "Prone" then "Prone" else "Crouch"
	end
	local height = motion.stepHeight(h.HipHeight, target, dt)
	if math.abs(height - base) < 0.001 and target == base then
		restoreHeight(s)
	elseif math.abs(height - h.HipHeight) > 0.0001 then
		h.HipHeight = height
	end
	return mode, speed
end

local function session(p: Player): Session?
	local character = p.Character
	local body = character and character:FindFirstChildOfClass("Humanoid")
	local deployment = p:GetAttribute("VFDeployReady")
	if body and body.RootPart and body:GetAttribute("VFSpectating") and not p:GetAttribute("VFOut") then
		body.RootPart.Anchored = false
		body:SetAttribute("VFSpectating", nil)
	end
	local inHarbor = deployment == "DeadHarbor" and harbor
	if not inHarbor and not (deployment == "TrainingFacility" and practiceOrigin) then
		if body and body.WalkSpeed ~= 0 then
			body.WalkSpeed = 0
		end
		local paused = sessions[p]
		if paused and not paused.paused then
			restoreHeight(paused)
			paused.body:SetAttribute("VFMode", nil)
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
	if inHarbor and MatchService.IsPvP() and p:GetAttribute("VFOut") then
		body.WalkSpeed = 0
		if body.RootPart and body.RootPart.Position.Y < 100 then
			body.RootPart.CFrame = CFrame.new(0, 150, 0)
			body.RootPart.Anchored = true
			body:SetAttribute("VFSpectating", true)
		end
		return nil
	end
	local round = if inHarbor then MatchService.Round() else 0
	if not s or s.body ~= body or s.paused or s.round ~= round or s.inHarbor ~= inHarbor then
		local root = body.RootPart
		if not root or not character or not character.Parent then
			return nil
		end
		local spawnAt = if inHarbor
			then MatchService.Spawn(p) or CFrame.new(harborMap.spawn[1], 4, harborMap.spawn[2])
			else CFrame.new((practiceOrigin :: Vector3) + Vector3.new(0, 4, 0))
		if s and s.body == body then
			restoreHeight(s)
		end
		body:SetAttribute("VFStanceAck", nil)
		body:SetAttribute("VFMode", "Idle")
		root.CFrame = spawnAt
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		body.Health = body.MaxHealth
		body:SetAttribute("VFRefill", nil)
		body:SetAttribute("VFFacing", nil)
		body:SetAttribute("VFStayLow", false)
		body:SetAttribute("VFSpawnLook", spawnAt.LookVector)
		body:SetAttribute("VFSpawnAdmission", p:GetAttribute("VFDeploymentId"))
		body:SetAttribute("VFSpawnAt", workspace:GetServerTimeNow())
		character:SetAttribute("VFPracticeDowns", 0)
		character:SetAttribute("VFRelayCaptures", 0)
		p:SetAttribute("VFDeployedAt", workspace:GetServerTimeNow())
		s = {
			round = round,
			lastPos = spawnAt.Position,
			inHarbor = inHarbor,
			shieldUntil = os.clock() + 3,
			body = body,
			state = motion.new(),
			nextPulse = 0,
			nextFacing = 0,
			hits = 0,
			untilReset = 0,
			count = 0,
			ammo = 24,
			weapon = catalog.get(nil),
			slot = "Gun",
			slots = {},
			stock = {},
			reserve = 0,
			refill = 0,
			shotIndex = 0,
			lastShot = -10,
			seed = math.random(1, 999983),
		}
		sessions[p] = s
		if inHarbor and MatchService.IsPvP() and not body:GetAttribute("VFDeathTracked") then
			body:SetAttribute("VFDeathTracked", true)
			body.Died:Once(function()
				local current = sessions[p]
				task.defer(function()
					if
						current
						and sessions[p] == current
						and MatchService.Round() == current.round
						and p.Character == character
					then
						MatchService.Out(p)
					end
				end)
			end)
		end
		character:SetAttribute("VFTagPoints", 0)
		body:SetAttribute("VFStowed", false)
		body:SetAttribute("VFSlot", "Gun")
		equipment.spawn(character, body, p:GetAttribute("VFUtility"), p:GetAttribute("VFRewardSlots"))
		body:SetAttribute("VFUsed", 0)
		body:SetAttribute("VFSweep", nil)
		body:SetAttribute("VFBlackout", nil)
		body:SetAttribute("VFFrag", if equipment.enabled then 1 else nil)
		body:SetAttribute("VFSmoke", if equipment.enabled then 1 else nil)
		inventory.spawn(p, s)
		character:SetAttribute("VFHeadBonuses", 0)
		character:SetAttribute("VFPingUntil", nil)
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
local contactParams = RaycastParams.new()
contactParams.RespectCanCollide = true
local shotFilter = RaycastParams.new()
local function contact(h: Humanoid, probe: boolean)
	local root = h.RootPart
	if not root then
		return { speed = 0, grade = 0, drag = 0 }
	end
	local vel = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local grade, drag = 0, 0
	if probe and vel.Magnitude > 1 and h.Parent then
		contactParams.FilterDescendantsInstances = { h.Parent }
		local floor =
			workspace:Raycast(root.Position, -Vector3.yAxis * (h.HipHeight + root.Size.Y / 2 + 1.3), contactParams)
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
local originalRespawn = players.RespawnTime
local function start()
	local map = workspace:FindFirstChild("VF_Training")
	assert(map and map:GetAttribute("DEV_ONLY"), "Missing training map")
	if harbor then
		players.RespawnTime = 1.65
	end
	local targets: { [Instance]: boolean } = {}
	local practice = workspace:FindFirstChild("VF_Practice")
	local range = if harbor then practice and practice:FindFirstChild("VF_Training") else map
	practiceOrigin = if harbor then practice and practice:GetAttribute("Origin") else Vector3.zero
	if range and typeof(practiceOrigin) == "Vector3" then
		for _, part in range:GetChildren() do
			if part.Name == "Marker" and part:IsA("BasePart") and part.Anchored then
				targets[part] = true
			end
		end
		PracticeBot.Start(practiceOrigin)
	else
		practiceOrigin = nil
	end
	local result = channel("VF_Response")
	local deathReview = channel("VF_DeathReview")
	local request = channel("VF_Request")
	if harbor then
		HarborOpponents.Start()
	end
	table.insert(
		connections,
		request.OnServerEvent:Connect(function(p: Player, key: unknown, value: unknown, token: unknown, aim: unknown)
			local s = session(p)
			if not s or (s.inHarbor and MatchService.IsPvP() and MatchService.State().Phase ~= "Active") then
				return
			end
			local now = os.clock()
			if key == "Facing" then
				-- Rate-limited client facing for remote pose and aim. The character
				-- root is client-owned, so fast mouse turns must apply immediately.
				if now >= s.nextFacing and typeof(value) == "number" and math.abs(value) <= math.pi then
					s.nextFacing = now + 0.09
					s.facing = value
					s.body:SetAttribute("VFFacing", value)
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
				and not s.standHip
			then
				local function active()
					return sessions[p] == s and p.Character == s.body.Parent
						and p:GetAttribute("VFDeployReady") == (if s.inHarbor then "DeadHarbor" else "TrainingFacility")
						and not p:GetAttribute("VFOut")
						and (not s.inHarbor or not MatchService.IsPvP() or MatchService.State().Phase == "Active")
				end
				if mantle(s.body, value, active) then
					s.state.ready = now + (if s.body:GetAttribute("VFPerk1") == "FLOW" then 0.9 else 1)
				end
				return
			end
			if s.body:GetAttribute("VFMantle") and value ~= false then
				return
			end
			if key == "Streak" then
				equipment.streak(p, s, sessions, MatchService, value)
				return
			end
			if key == "Gear" and equipment.enabled then
				local duel = s.inHarbor and MatchService.IsPvP()
				local function valid()
					return sessions[p] == s
						and not s.paused
						and s.body.Health > 0
						and s.body.Parent == p.Character
						and not p:GetAttribute("VFOut")
						and p:GetAttribute("VFDeployReady") == (if s.inHarbor then "DeadHarbor" else "TrainingFacility")
						and (
							not s.inHarbor
							or (
								s.round == MatchService.Round()
								and duel == MatchService.IsPvP()
								and (not duel or MatchService.State().Phase == "Active")
							)
						)
				end
				equipment.use(p, s, value, token, valid, function(ray, damage, melee)
					local applied = false
					if duel then
						local victim: Player?
						applied, victim =
							duelDamage(players, MatchService, sessions, p, ray.Instance, os.clock(), damage, melee)
						if victim then
							local root = s.body.RootPart
							local tool = if melee then (if s.weapon.kind == "MELEE" then s.weapon.name else "MELEE") else "EQUIPMENT"
							deathReview:FireClient(victim, ray.Instance.Parent, p.DisplayName, ray.Distance,
								p.UserId, tool, root and root.Position, ray.Position, false)
						end
					elseif s.inHarbor and HarborOpponents.IsTarget(ray.Instance) then
						local killed: boolean
						applied, killed = HarborOpponents.Hit(damage, p, ray.Position, ray.Instance)
						if killed then
							MatchService.AddScore(p:GetAttribute("VFTeam"), 1)
						end
					elseif not s.inHarbor and PracticeBot.IsTarget(ray.Instance) then
						applied = PracticeBot.Hit(damage, p, ray.Position, ray.Instance)
					end
					if applied then
						s.hits += 1
						result:FireClient(p, p.Character, ray.Position, true, s.hits, false, true)
					end
				end, function(part: Instance): boolean
					if duel then
						local model = part.Parent
						return model ~= nil and model:IsA("Model") and players:GetPlayerFromCharacter(model) ~= nil
					end
					if s.inHarbor then
						return HarborOpponents.IsTarget(part)
					end
					return PracticeBot.IsTarget(part)
				end)
				return
			end
			if key == "Swap" then
				inventory.cycle(s, now, if s.slot == "Gun" then "Secondary" else "Gun")
				return
			end
			if key == "Equip" then
				if value == "Gun" or value == "Secondary" or value == "Melee" then
					inventory.cycle(s, now, value)
				end
				return
			end
			if key == "Cycle" or (key == "Stow" and typeof(value) == "boolean") then
				if inventory.enabled then
					inventory.cycle(s, now, if key == "Cycle" then nil elseif value then "Fists" else "Gun")
					return
				end
				local slot = if key == "Cycle"
					then kit.nextSlot(s.body:GetAttribute("VFSlot") or "Gun", equipment.enabled)
					elseif value then "Fists"
					else "Gun"
				s.body:SetAttribute("VFSlot", slot)
				s.body:SetAttribute("VFStowed", slot ~= "Gun")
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
				and s.ammo < (s.body:GetAttribute("VFCapacity") or WeaponFeel.Capacity)
				and s.reserve > 0
				and s.refill == 0
				and now >= s.state.dodgeEnd
			then
				s.refill = now + s.weapon.reload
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
			if key == "SlideTap" then
				if value == true then
					motion.tap(s.state, now)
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
						s.body.FloorMaterial ~= Enum.Material.Air
							or (key == "Prone" and value and s.state.prone and supportedDescent(s, now)),
						moving(s.body),
						if key == "Crouch" and value then contact(s.body, true) else nil
					)
				end
				return
			end
			if
				key ~= "Pulse"
				or typeof(value) ~= "Vector3"
				or now + 0.012 < s.nextPulse
				or s.ammo <= 0
				or s.refill > 0
				or now < s.state.dodgeEnd
			then
				return
			end
			local duel = s.inHarbor and MatchService.IsPvP()
			if duel and MatchService.State().Phase ~= "Active" then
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
			character:SetAttribute("VFShotAt", workspace:GetServerTimeNow())
			s.shieldUntil = 0
			if not s.weapon.quiet then
				character:SetAttribute("VFPingPosition", head.Position)
				character:SetAttribute("VFPingUntil", workspace:GetServerTimeNow() + 1.25)
			end
			local build = Arc.stats(if s.slots[s.slot] == "ar_01" then p:GetAttribute("VFArcBuild") or 0 else 0)
			s.nextPulse =
				WeaponFeel.NextPulse(s.nextPulse, now, build.interval * s.weapon.interval / WeaponFeel.FireInterval)
			if now - s.lastShot > WeaponFeel.BurstReset then
				s.shotIndex = 0
			end
			s.shotIndex += 1
			s.lastShot = now
			s.ammo -= 1
			s.body:SetAttribute("VFCharge", s.ammo)
			if s.ammo == 0 and s.reserve > 0 then
				s.refill = now + s.weapon.reload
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
			local spread =
				math.rad(WeaponFeel.SpreadDegrees(base * build.spread * s.weapon.spread, bloom * build.bloom))
			local ox, oy = WeaponFeel.Scatter(s.seed, s.shotIndex)
			local dir = delta.Unit
			local right = dir:Cross(Vector3.yAxis)
			right = if right.Magnitude > 0.001 then right.Unit else Vector3.xAxis
			local upVector = right:Cross(dir).Unit
			local aimDir = (dir + right * (ox * spread) + upVector * (oy * spread)).Unit
			local skip: { Instance } = { character }
			if duel then
				for _, peer in players:GetPlayers() do
					local model = peer.Character
					if model and peer ~= p then
						local h = model:FindFirstChildOfClass("Humanoid")
						if
							peer:GetAttribute("VFDeployReady") ~= "DeadHarbor"
							or peer:GetAttribute("VFOut")
							or not h
							or h.Health <= 0
						then
							table.insert(skip, model)
						else
							for _, item in model:GetChildren() do
								if item:IsA("Accessory") then
									table.insert(skip, item)
								end
							end
						end
					end
				end
			end
			shotFilter.FilterDescendantsInstances = skip
			local ray =
				workspace:Raycast(head.Position, aimDir * math.min(delta.Magnitude + 0.25, s.weapon.range), shotFilter)
			local hit = false
			local isHead = ray ~= nil and ray.Instance.Name == "Head"
			local before = character:GetAttribute("VFPracticeDowns") or 0
			if ray then
				local power = catalog.damage(s.weapon, ray.Distance, isHead)
				if duel then
					local victim: Player?
					hit, victim = duelDamage(players, MatchService, sessions, p, ray.Instance, now, power)
					if victim then
						deathReview:FireClient(victim, ray.Instance.Parent, p.DisplayName, ray.Distance,
							p.UserId, s.weapon.name, head.Position, ray.Position, isHead, s.weapon.kind)
					end
				elseif s.inHarbor then
					if HarborOpponents.IsTarget(ray.Instance) then
						local applied, killed = HarborOpponents.Hit(power, p, ray.Position, ray.Instance)
						if killed and s.weapon.kind ~= "MELEE" and (storage:GetAttribute("RelayIndex") or 0) > 0 then
							if s.body.Health > 0 then
								s.body.Health = math.min(s.body.MaxHealth, s.body.Health + 25)
							end
							storage:SetAttribute("VFRelayGunKill", true)
						end
						hit = applied
						if killed then
							MatchService.AddScore(p:GetAttribute("VFTeam"), 1)
						end
					end
				elseif PracticeBot.IsTarget(ray.Instance) then
					hit = PracticeBot.Hit(power, p, ray.Position, ray.Instance)
				else
					hit = targets[ray.Instance] == true
				end
			end
			if hit then
				s.hits += 1
			end
			if hit and isHead and (character:GetAttribute("VFPracticeDowns") or 0) > before then
				character:SetAttribute("VFHeadBonuses", (character:GetAttribute("VFHeadBonuses") or 0) + 1)
			end
			MenuService.RecordShot(p, hit)
			result:FireClient(p, character, if ray then ray.Position else value, hit, s.hits, isHead)
		end)
	)
	table.insert(
		connections,
		players.PlayerRemoving:Connect(function(p)
			sessions[p] = nil
		end)
	)
	local elapsed, credit = 0, 0
	table.insert(
		connections,
		run.Heartbeat:Connect(function(dt)
			elapsed += dt
			local due, remaining = motion.due(credit, dt)
			credit = remaining
			if not due then
				return
			end
			local interval = elapsed
			elapsed = 0
			for _, p in players:GetPlayers() do
				local s = session(p)
				if s then
					local h = s.body
					if s.inHarbor and MatchService.IsPvP() and MatchService.State().Phase ~= "Active" then
						h.WalkSpeed = 0
						if h.RootPart and s.lastPos then
							h.RootPart.CFrame = CFrame.new(s.lastPos) * h.RootPart.CFrame.Rotation
						end
						continue
					end
					if s.refill > 0 and os.clock() >= s.refill then
						inventory.refill(s, false)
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
							local allowed =
								MovementReconcile.MaxHorizontalDisplacement(movementConfig.SlideCap, interval)
							if MovementReconcile.ShouldCorrect(moved, allowed) then
								root.CFrame = CFrame.new(lastPos.X, pos.Y, lastPos.Z)
									* (root.CFrame - root.CFrame.Position)
								root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
							else
								s.lastPos = pos
							end
						end
					end
					local grounded = h.FloorMaterial ~= Enum.Material.Air or supportedDescent(s, now)
					local pending = s.state.buffered > 0
						and now <= s.state.buffered
						and now >= s.state.ready
						and grounded
					local sample = if pending or (not grounded and not s.state.airborne)
						then contact(h, pending)
						else nil
					local previousEnd = s.state.dodgeEnd
					local mode, speed = motion.sample(s.state, now, grounded, moving(h), sample)
					-- An airborne press can be accepted here on touchdown, after
					-- the input handler returned. Publish the same clock as a direct launch.
					if s.state.dodgeEnd ~= previousEnd then
						h:SetAttribute("VFEvade", workspace:GetServerTimeNow())
					end
					mode, speed = fitStance(s, mode, speed, interval)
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
		if harbor then
			players.RespawnTime = originalRespawn
		end
		PracticeBot.Stop()
		if harbor then
			HarborOpponents.Stop()
		end
		for _, c in connections do
			c:Disconnect()
		end
		for _, r in channels do
			r:Destroy()
		end
		table.clear(connections)
		table.clear(channels)
		for _, activeSession in sessions do
			restoreHeight(activeSession)
		end
		table.clear(sessions)
	end,
}
