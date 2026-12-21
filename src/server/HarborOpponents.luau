--!strict
-- DEV_ONLY. Fixed patrol corridors. The server owns all target volumes, health and shot decisions.
local players = game:GetService("Players")
local storage = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local roster = require(storage.shared.MenuData)
local patrol = require(storage.shared.HarborPatrol)
local v = Vector3.new
local opponents = {}
type Bot = {
	model: Model,
	health: number,
	revive: number,
	fire: number,
	phase: number,
	params: RaycastParams,
	beam: Part,
	trace: number,
}
local bots: { Bot } = {}
local targets: { [Instance]: Bot } = {}
local folder: Folder? = nil
local connection: RBXScriptConnection? = nil
local grace: { [Player]: { character: Model, untilTime: number } } = {}
local rng = Random.new()

local function health(bot: Bot, value: number)
	bot.health = value
	bot.model:SetAttribute("VFBotHealth", value)
	bot.model:SetAttribute("VFBotDown", value == 0)
	for _, part in bot.model:GetChildren() do
		if part:IsA("BasePart") then
			part.CanQuery = value > 0
		end
	end
end

local function create(parent: Folder, id: string)
	local data = assert(roster.Operator(id))
	local model = Instance.new("Model")
	model.Name = data.name
	model:SetAttribute("VFOperator", id)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { model }
	-- One tracer per bot, reused each shot: no per-shot Instance or Debris task.
	local beam = Instance.new("Part")
	beam.Name = "HarborTrace"
	beam.Size = v(0.05, 0.05, 0.05)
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
		model = model,
		health = 0,
		revive = 0,
		fire = 0,
		phase = 0,
		params = params,
		beam = beam,
		trace = 0,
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
	health(bot, 0)
	model.Parent = parent
end

local function engage(bot: Bot, pos: Vector3, now: number, list: { Player })
	local best, goal, victim = 76, nil :: Vector3?, nil :: Humanoid?
	local origin = pos + v(0, 4.24, 0)
	local params = bot.params
	for _, p in list do
		local c = p.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local root = h and h.RootPart
		if not c or not h or not root or h.Health <= 0 or p:GetAttribute("VFDeployReady") ~= "DeadHarbor" then
			grace[p] = nil
			continue
		end
		local shield = grace[p]
		if not shield or shield.character ~= c then
			grace[p] = { character = c, untilTime = now + 4 }
			continue
		end
		local delta = root.Position - origin
		if now < shield.untilTime or delta.Magnitude >= best or delta.Magnitude < 3 then
			continue
		end
		if require(game.ReplicatedStorage.shared.FieldKit).blocked(origin, root.Position) then
			continue
		end
		local check = workspace:Raycast(origin, delta, params)
		if check and check.Instance:IsDescendantOf(c) then
			best, goal, victim = delta.Magnitude, root.Position, h
		end
	end
	local flat = if goal then (goal - pos) * v(1, 0, 1) else Vector3.zAxis
	bot.model:PivotTo(CFrame.lookAt(pos, if flat.Magnitude > 0.1 then pos + flat else pos + Vector3.zAxis))
	if not goal or not victim or now < bot.fire then
		return
	end
	bot.fire = now + rng:NextNumber(1.35, 2.05)
	local aim = goal + v(rng:NextNumber(-1.5, 1.5), rng:NextNumber(-1.15, 1.15), rng:NextNumber(-1.5, 1.5))
	local hit = workspace:Raycast(origin, (aim - origin) * 1.1, params)
	if hit and victim.Parent and hit.Instance:IsDescendantOf(victim.Parent) then
		victim:TakeDamage(7)
	end
	local dest = if hit then hit.Position else aim
	bot.beam.Size = v(0.05, 0.05, math.max(0.05, (dest - origin).Magnitude))
	bot.beam.CFrame = CFrame.lookAt((origin + dest) / 2, dest)
	bot.beam.Transparency = 0
	bot.trace = now + 0.09
	bot.model:SetAttribute("VFPingPosition", origin)
	bot.model:SetAttribute("VFPingUntil", workspace:GetServerTimeNow() + 1.25)
	bot.model:SetAttribute("VFFired", workspace:GetServerTimeNow())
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
end

function opponents.Start()
	opponents.Stop()
	local root = Instance.new("Folder")
	root.Name = "VF_Opponents"
	folder = root
	for _, lane in patrol.lanes do
		create(root, lane.id)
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
					health(bot, 0)
					bot.revive = 0
					bot.phase = 0
					bot.trace = 0
					bot.beam.Transparency = 1
				end
				table.clear(grace)
			end
			active = false
			return
		end
		active = true
		for p in grace do
			if not p.Parent then
				grace[p] = nil
			end
		end
		local list = players:GetPlayers()
		for i, bot in bots do
			if bot.trace > 0 and now >= bot.trace then
				bot.trace = 0
				bot.beam.Transparency = 1
			end
			if bot.health == 0 and now >= bot.revive then
				health(bot, 100)
				bot.fire = now + 1.6 + i * 0.3
			end
			if bot.health > 0 then
				bot.phase += step
				local x, z = patrol.position(i, bot.phase)
				engage(bot, v(x, 0, z), now, list)
			end
		end
	end)
end

function opponents.IsTarget(instance: Instance)
	local bot = targets[instance]
	return bot ~= nil and bot.health > 0
end
function opponents.Hit(damage: number, player: Player, _position: Vector3, instance: Instance): (boolean, boolean)
	local bot = targets[instance]
	if not bot or bot.health <= 0 or player:GetAttribute("VFDeployReady") ~= "DeadHarbor" then
		return false, false
	end
	health(bot, math.max(0, bot.health - damage))
	local killed = bot.health == 0
	if killed then
		bot.revive = os.clock() + 9
		local c = player.Character
		if c then
			c:SetAttribute("VFPracticeDowns", (c:GetAttribute("VFPracticeDowns") or 0) + 1)
		end
	end
	return true, killed
end
return opponents
