--!strict
-- DEV_ONLY. Solo Harbor encounter service. The server owns target volumes,
-- health, line of sight, attack timing, damage and respawn safety.
-- All three lanes use the authored encounter brain.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local http = game:GetService("HttpService")
local roster = require(storage.shared.MenuData)
local patrol = require(storage.shared.HarborPatrol)
local Encounter = require(storage.shared.HarborEncounter)
local FieldKit = require(storage.shared.FieldKit)
local v = Vector3.new
local T = Encounter.Tuning
local opponents = {}
type Bot = {
	index: number,
	id: string,
	lane: any,
	model: Model,
	health: number,
	revive: number,
	fire: number,
	params: RaycastParams,
	beam: Part,
	trace: number,
	brain: any,
	lastState: string,
	firstSpawn: boolean,
	lastEntry: Vector3?,
}
local bots: { Bot } = {}
local targets: { [Instance]: Bot } = {}
local folder: Folder? = nil
local connection: RBXScriptConnection? = nil
local grace: { [Player]: { character: Model, untilTime: number } } = {}

-- Local decision log: Studio + zero place id only, bounded ring, no gameplay effect.
local devGate = run:IsStudio() and game.PlaceId == 0
local LOG_LIMIT = 48
local logEntries: { any } = {}
local function logDecision(bot: Bot?, event: string, extra: any?)
	if not devGate then
		return
	end
	local stamp = workspace:GetServerTimeNow()
	local entry: any = { t = math.floor(stamp * 100) / 100, event = event }
	if bot then
		entry.operator = bot.id
		entry.state = bot.brain.state
		entry.health = bot.health
		entry.x = math.floor(bot.brain.x * 10) / 10
		entry.z = math.floor(bot.brain.z * 10) / 10
	end
	if extra then
		for key, value in extra do
			entry[key] = value
		end
	end
	table.insert(logEntries, entry)
	if #logEntries > LOG_LIMIT then
		table.remove(logEntries, 1)
	end
	storage:SetAttribute("VFEncounterLog", http:JSONEncode(logEntries))
end

local function placeBot(bot: Bot)
	local brain = bot.brain
	local dx, dz = math.sin(brain.yaw), math.cos(brain.yaw)
	if dx * dx + dz * dz < 1e-6 then
		dx, dz = 0, 1
	end
	bot.model:PivotTo(CFrame.lookAt(v(brain.x, 0, brain.z), v(brain.x + dx, 0, brain.z + dz)))
end

local function health(bot: Bot, value: number)
	bot.health = value
	bot.model:SetAttribute("VFBotHealth", value)
	bot.model:SetAttribute("VFBotDown", value == 0)
	for _, part in bot.model:GetChildren() do
		if part:IsA("BasePart") then
			part.CanQuery = value > 0
		end
	end
	if value <= 0 then
		bot.brain:cancel()
		bot.model:SetAttribute("VFThreat", false)
		bot.trace = 0
		bot.beam.Transparency = 1
	end
end

local function create(parent: Folder, index: number, lane: any)
	local data = assert(roster.Operator(lane.id))
	local model = Instance.new("Model")
	model.Name = data.name
	model:SetAttribute("VFOperator", lane.id)
	local params = RaycastParams.new()
	-- Exclude the whole proxy folder (volumes and tracers) from world sight checks.
	params.FilterDescendantsInstances = { parent }
	-- One tracer per bot, reused each shot: no per-shot Instance or Debris task.
	local beam = Instance.new("Part")
	beam.Name = "HarborTrace"
	beam.Size = v(0.022, 0.022, 0.05)
	beam.Color = Color3.fromHex("FFAA4C")
	beam.Material = Enum.Material.Neon
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanTouch = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Transparency = 1
	beam.Parent = parent
	local bot: Bot = {
		index = index,
		id = lane.id,
		lane = lane,
		model = model,
		health = 0,
		revive = math.huge,
		fire = 0,
		params = params,
		beam = beam,
		trace = 0,
		brain = Encounter.new(lane, 302101 + index * 131),
		lastState = "warmup",
		firstSpawn = true,
	}
	table.insert(bots, bot)
	local function volume(name: string, y: number, size: Vector3)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = CFrame.new(0, y - 60, 0)
		p.Anchored = true
		p.Transparency = 1
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Parent = model
		targets[p] = bot
		return p
	end
	local torso = volume("Torso", 3.65, v(1.98, 2.2, 1.18))
	torso.PivotOffset = CFrame.new(0, -3.65, 0)
	model.PrimaryPart = torso
	volume("Legs", 1.275, v(1.43, 2.55, 1.1))
	volume("Head", 5.33, v(1.16, 1.16, 1.16))
	placeBot(bot)
	health(bot, 0)
	-- Keep the three small guard proxies intact across the lobby and arena.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = parent
end

local function quiesce(bot: Bot)
	health(bot, 0)
	bot.revive = math.huge
	bot.trace = 0
	bot.fire = 0
	bot.beam.Transparency = 1
	bot.model:SetAttribute("VFPingPosition", nil)
	bot.model:SetAttribute("VFPingUntil", 0)
	bot.model:SetAttribute("VFFired", 0)
	bot.lastState = "warmup"
end

-- Picks an authored route point far enough from every live deployed player.
-- Returns nil when every point is inside the safe radius, so the caller waits.
local function safeRevivePoint(lane: any, alive: { Vector3 }, last: Vector3?): (number?, number?)
	local candidates = {}
	for _, point in lane.route do
		table.insert(candidates, point)
	end
	table.insert(candidates, lane.fallback)
	local best, bestDistance = nil, -1
	for _, point in candidates do
		local nearest = math.huge
		for _, pos in alive do
			local dx, dz = pos.X - point.x, pos.Z - point.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < nearest then
				nearest = d
			end
		end
		if nearest >= T.safeReviveRadius then
			local moved = not last or (point.x - last.X) ^ 2 + (point.z - last.Z) ^ 2 >= 64
			local rank = math.min(100, nearest) + (if moved then 120 else 0)
			if rank > bestDistance then
				best, bestDistance = point, rank
			end
		end
	end
	if best then
		return best.x, best.z
	end
	return nil, nil
end

-- Round start uses the authored lane start when it is already safe, so the first
-- opponent is visible on its route instead of waiting behind the pad. Revives
-- prefer a different safe section of the route.
local function safeStartPoint(lane: any, alive: { Vector3 }): (number?, number?)
	local start = lane.route[1]
	local nearest = math.huge
	for _, pos in alive do
		local dx, dz = pos.X - start.x, pos.Z - start.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < nearest then
			nearest = d
		end
	end
	if nearest >= T.safeReviveRadius then
		return start.x, start.z
	end
	return safeRevivePoint(lane, alive, nil)
end

local function fireShot(
	bot: Bot,
	origin: Vector3,
	victim: Humanoid,
	goal: Vector3,
	now: number,
	jx: number,
	jy: number,
	jz: number
): boolean
	local aim = goal + v(jx, jy, jz)
	local hit = workspace:Raycast(origin, (aim - origin) * 1.1, bot.params)
	local damaged = false
	if hit and victim.Parent and hit.Instance:IsDescendantOf(victim.Parent) then
		local shield = victim.Parent:GetAttribute("VFShield")
		victim:TakeDamage(
			(bot.lane.damage or T.damage) * (if shield and shield > workspace:GetServerTimeNow() then 0.75 else 1)
		)
		-- FEEL-PASS-34: attacker position for the client damage direction marker.
		-- Position first, then the stamp, so a new stamp never reads an old source.
		victim.Parent:SetAttribute("VFHitFrom", Vector3.new(origin.X, origin.Y, origin.Z))
		victim.Parent:SetAttribute("VFHitAt", workspace:GetServerTimeNow())
		damaged = true
	end
	local dest = if hit then hit.Position else aim
	bot.beam.Size = v(0.022, 0.022, math.max(0.05, (dest - origin).Magnitude))
	bot.beam.CFrame = CFrame.lookAt((origin + dest) / 2, dest)
	bot.beam.Transparency = 0.36
	bot.trace = now + 0.055
	local stamp = workspace:GetServerTimeNow()
	bot.model:SetAttribute("VFPingPosition", origin)
	bot.model:SetAttribute("VFPingUntil", stamp + 1.25)
	bot.model:SetAttribute("VFFired", stamp)
	return damaged
end

type Candidate = { p: Player, c: Model, h: Humanoid, root: BasePart, pos: Vector3 }

local function observe(bot: Bot, candidates: { Candidate }): Candidate?
	local brain = bot.brain
	local origin = v(brain.x, 4.24, brain.z)
	local range = bot.lane.noticeRange or T.noticeRange
	local best, bestFlat = nil, math.huge
	for _, target in candidates do
		local dx, dz = target.pos.X - brain.x, target.pos.Z - brain.z
		local flat = math.sqrt(dx * dx + dz * dz)
		if flat <= range and flat < bestFlat then
			if not FieldKit.blocked(origin, target.pos) then
				local check = workspace:Raycast(origin, target.pos - origin, bot.params)
				if check and check.Instance:IsDescendantOf(target.c) then
					best, bestFlat = target, flat
				end
			end
		end
	end
	return best
end

function opponents.Stop()
	if connection then
		connection:Disconnect()
	end
	if folder then
		folder:Destroy()
	end
	connection, folder = nil, nil
	table.clear(bots)
	table.clear(targets)
	table.clear(grace)
	table.clear(logEntries)
	if devGate then
		storage:SetAttribute("VFEncounterLog", nil)
	end
end

function opponents.Start()
	opponents.Stop()
	local root = Instance.new("Folder")
	root.Name = "VF_Opponents"
	folder = root
	for i, lane in patrol.lanes do
		create(root, i, lane)
	end
	root.Parent = workspace
	local dtSum = 0
	local active = false
	connection = run.Heartbeat:Connect(function(dt)
		dtSum += dt
		if dtSum < 0.05 then
			return
		end
		local step = math.min(dtSum, 0.15)
		dtSum = 0
		local now = os.clock()
		if
			storage:GetAttribute("VFPvP")
			or (storage:GetAttribute("RelayDeadline") or 0) <= 0
			or storage:GetAttribute("RelayIndex") == 0
		then
			if active then
				for _, bot in bots do
					quiesce(bot)
				end
				table.clear(grace)
				table.clear(logEntries)
				logDecision(nil, "solo_suspended")
			end
			active = false
			return
		end
		if not active then
			active = true
			for i, bot in bots do
				bot.revive = now + 0.5 + i * 0.35
				bot.lastState = "warmup"
				bot.firstSpawn = true
			end
			logDecision(nil, "solo_started")
		end
		for p in grace do
			if not p.Parent then
				grace[p] = nil
			end
		end
		local candidates: { Candidate } = {}
		local alivePositions: { Vector3 } = {}
		for _, p in players:GetPlayers() do
			local c = p.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			local rootPart = h and h.RootPart
			if not c or not h or not rootPart or h.Health <= 0 or p:GetAttribute("VFDeployReady") ~= "DeadHarbor" then
				grace[p] = nil
				continue
			end
			table.insert(alivePositions, rootPart.Position)
			local shield = grace[p]
			if not shield or shield.character ~= c then
				grace[p] = { character = c, untilTime = now + T.grace }
				continue
			end
			if now < shield.untilTime then
				continue
			end
			table.insert(candidates, { p = p, c = c, h = h, root = rootPart, pos = rootPart.Position })
		end
		local attacker: Bot? = nil
		for _, bot in bots do
			if bot.health > 0 and bot.brain:isAttacking() then
				attacker = bot
				break
			end
		end
		for _, bot in bots do
			if bot.trace > 0 and now >= bot.trace then
				bot.trace = 0
				bot.beam.Transparency = 1
			end
			if bot.health == 0 and now >= bot.revive then
				local rx, rz
				if bot.firstSpawn then
					rx, rz = safeStartPoint(bot.lane, alivePositions)
				else
					rx, rz = safeRevivePoint(bot.lane, alivePositions, bot.lastEntry)
				end
				if rx and rz then
					bot.firstSpawn = false
					bot.lastEntry = v(rx, 0, rz)
					bot.brain:reset(now, rx, rz)
					placeBot(bot)
					bot.model:SetAttribute("VFPulseLock", nil)
					bot.model:SetAttribute("VFBlackout", nil)
					health(bot, T.health)
					bot.lastState = "warmup"
					logDecision(bot, "revive")
				else
					bot.revive = now + 0.4
				end
			end
			if bot.health > 0 then
				local observed = if (bot.model:GetAttribute("VFBlackout") or 0) > workspace:GetServerTimeNow()
					then nil
					else observe(bot, candidates)
				local canAttack = attacker == nil or attacker == bot
				local sense = if observed
					then {
						visible = true,
						alive = true,
						canAttack = canAttack,
						px = observed.pos.X,
						py = observed.pos.Y,
						pz = observed.pos.Z,
					}
					else { visible = false, alive = true, canAttack = canAttack }
				local origin = v(bot.brain.x, 4.24, bot.brain.z)
				local events = bot.brain:step(step, now, sense)
				if bot.brain:isAttacking() then
					attacker = bot
				elseif attacker == bot then
					attacker = nil
				end
				placeBot(bot)
				if bot.brain.state ~= bot.lastState then
					bot.lastState = bot.brain.state
					bot.model:SetAttribute("VFThreat", bot.brain:isAttacking())
					logDecision(bot, "state")
				end
				if observed then
					for _, event in events do
						if event.kind == "fire" then
							local hit =
								fireShot(bot, origin, observed.h, observed.pos, now, event.jx, event.jy, event.jz)
							logDecision(bot, "fire", { hit = hit })
						end
					end
				end
			end
		end
	end)
end

-- A live guard with sight of its own pad slows the link. Use the same
-- smoke and cover checks as fire, including during player spawn protection.
function opponents.LinkState(index: number, character: Model, position: Vector3): string
	local bot = bots[index]
	if not bot or bot.firstSpawn or storage:GetAttribute("VFPvP") then
		return "CLEAR"
	end
	if bot.health <= 0 then
		return "SECURED"
	end
	local origin = v(bot.brain.x, 4.24, bot.brain.z)
	if not FieldKit.blocked(origin, position) then
		local hit = workspace:Raycast(origin, position - origin, bot.params)
		if hit and hit.Instance:IsDescendantOf(character) then
			return "EXPOSED"
		end
	end
	return "CLEAR"
end

function opponents.Threats(): { any }
	local peers = {}
	for _, bot in bots do
		if bot.health > 0 then
			table.insert(peers, { team = "Guard", pos = v(bot.brain.x, 4, bot.brain.z) })
		end
	end
	return peers
end

function opponents.IsTarget(instance: Instance)
	local bot = targets[instance]
	return bot ~= nil and bot.health > 0
end

local function applyHit(bot: Bot, damage: number, player: Player?)
	health(bot, math.max(0, bot.health - damage))
	local killed = bot.health == 0
	if killed then
		bot.revive = os.clock() + T.revive
		local c = player and player.Character
		if c then
			c:SetAttribute("VFPracticeDowns", (c:GetAttribute("VFPracticeDowns") or 0) + 1)
		end
		logDecision(bot, "down")
	else
		logDecision(bot, "damaged", { remaining = bot.health })
	end
	return true, killed
end

function opponents.Hit(damage: number, player: Player, _position: Vector3, instance: Instance): (boolean, boolean)
	local bot = targets[instance]
	if not bot or bot.health <= 0 or player:GetAttribute("VFDeployReady") ~= "DeadHarbor" then
		return false, false
	end
	return applyHit(bot, damage, player)
end

function opponents.Contacts(visit: (Model, Vector3) -> ())
	for _, bot in bots do
		if bot.health > 0 then
			visit(bot.model, v(bot.brain.x, 4, bot.brain.z))
		end
	end
end

function opponents.Pulse(model: Model, amount: number)
	for _, bot in bots do
		if bot.model == model and bot.health > 0 then
			applyHit(bot, amount, nil) -- No practice points for a streak elimination.
			return
		end
	end
end

return opponents
