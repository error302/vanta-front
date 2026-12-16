--!strict
-- DEV_ONLY moving practice bot for the training range. Server owns movement, health and shots.
local players = game:GetService("Players")
local run = game:GetService("RunService")
local debris = game:GetService("Debris")
local storage = game:GetService("ReplicatedStorage")
local PracticeMath = require(storage:WaitForChild("shared"):WaitForChild("PracticeMath"))

local v = Vector3.new
local ink = Color3.fromHex("101724")
local slate = Color3.fromHex("2B3A4E")
local armor = Color3.fromHex("44566E")
local amber = Color3.fromHex("FFC15C")
local coral = Color3.fromHex("FF6B5A")

local PracticeBot = {}
local MODEL_NAME = "VF_PracticeBot"
local LANE_Z = -30
local LANE_MIN_X = -4
local LANE_MAX_X = 24
local LANE_Y = 0.2
local LANE_SPEED = 7
local MAX_HEALTH = 100
local SHOT_DAMAGE = 8
local SHOT_INTERVAL = 1.35
local SHOT_RANGE = 125
local RESPAWN_TIME = 3
local MUZZLE = v(1.65, 3.0, 1.3)

local model: Model? = nil
local fill: Frame? = nil
local status: TextLabel? = nil
local hitParts: { BasePart } = {}
local health = MAX_HEALTH
local down = false
local nextShot = 0
local respawnAt = 0
local elapsed = 0
local connections: { RBXScriptConnection } = {}
local rng = Random.new(302)

local function part(parent: Instance, name: string, size: Vector3, pos: Vector3, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(pos)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = true
	p.CastShadow = true
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local function flash(pos: Vector3, color: Color3, diameter: number, life: number)
	local ball = Instance.new("Part")
	ball.Name = "VF_BotFlash"
	ball.Shape = Enum.PartType.Ball
	ball.Size = v(diameter, diameter, diameter)
	ball.Position = pos
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanTouch = false
	ball.CanQuery = false
	ball.CastShadow = false
	ball.Material = Enum.Material.Neon
	ball.Color = color
	ball.Parent = workspace
	debris:AddItem(ball, life)
end

local function tracer(from: Vector3, to: Vector3, color: Color3)
	local span = to - from
	if span.Magnitude < 0.2 then
		return
	end
	local beam = Instance.new("Part")
	beam.Name = "VF_BotTracer"
	beam.Size = v(0.1, 0.1, span.Magnitude)
	beam.CFrame = CFrame.lookAt((from + to) * 0.5, to)
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanTouch = false
	beam.CanQuery = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Color = color
	beam.Parent = workspace
	debris:AddItem(beam, 0.12)
end

local function build(): Model
	local bot = Instance.new("Model")
	bot.Name = MODEL_NAME
	bot:SetAttribute("DEV_ONLY", true)
	bot:SetAttribute("VFTarget", true)
	bot:SetAttribute("VFBotHealth", health)
	bot:SetAttribute("VFBotDown", down)
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = v(0.5, 0.5, 0.5)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.Parent = bot
	bot.PrimaryPart = root
	local torso = part(bot, "Torso", v(2.4, 2.8, 1.1), v(0, 3.6, 0), slate)
	local core = part(bot, "Core", v(0.95, 0.95, 0.24), v(0, 3.9, 0.62), amber, true)
	local headPart = part(bot, "Head", v(1.4, 1.2, 1.3), v(0, 5.6, 0), armor)
	local visor = part(bot, "Visor", v(1.1, 0.32, 0.12), v(0, 5.65, 0.68), coral, true)
	local armL = part(bot, "LeftArm", v(0.7, 2.3, 0.7), v(-1.65, 3.4, 0), armor)
	local armR = part(bot, "RightArm", v(0.7, 2.3, 0.7), v(1.65, 3.4, 0), armor)
	local legL = part(bot, "LeftLeg", v(0.85, 1.9, 0.85), v(-0.62, 1.05, 0), slate)
	local legR = part(bot, "RightLeg", v(0.85, 1.9, 0.85), v(0.62, 1.05, 0), slate)
	local cannon = part(bot, "Cannon", v(0.42, 0.42, 0.95), v(1.65, 3.0, 0.95), ink)
	local tip = part(bot, "Tip", v(0.28, 0.28, 0.16), v(1.65, 3.0, 1.45), coral, true)
	local halo = part(bot, "Halo", v(2.7, 0.16, 1.4), v(0, 0.08, 0), ink)
	hitParts = { torso, core, headPart, visor, armL, armR, legL, legR, cannon, tip, halo }

	local gui = Instance.new("BillboardGui")
	gui.Name = "BotStatus"
	gui.Adornee = headPart
	gui.Size = UDim2.fromOffset(162, 40)
	gui.StudsOffset = v(0, 1.15, 0)
	gui.MaxDistance = 140
	gui.Parent = headPart
	local plate = Instance.new("Frame")
	plate.Size = UDim2.fromScale(1, 1)
	plate.BackgroundColor3 = ink
	plate.BackgroundTransparency = 0.18
	plate.BorderSizePixel = 0
	plate.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = plate
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 22)
	label.Position = UDim2.fromOffset(0, 2)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = amber
	label.Text = "PRACTICE BOT"
	label.Parent = plate
	local back = Instance.new("Frame")
	back.Size = UDim2.new(1, -16, 0, 4)
	back.Position = UDim2.new(0, 8, 1, -10)
	back.BackgroundColor3 = slate
	back.BorderSizePixel = 0
	back.Parent = plate
	fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = amber
	fill.BorderSizePixel = 0
	fill.Parent = back
	status = label
	return bot
end

local function updateBar()
	if not status or not fill then
		return
	end
	fill.Size = UDim2.fromScale(math.clamp(health / MAX_HEALTH, 0, 1), 1)
	status.Text = if down then "TARGET DOWN   /   RESETTING" else `PRACTICE BOT   {health}`
	status.TextColor3 = if down then coral else amber
end

local function setTargetable(on: boolean)
	for _, p in hitParts do
		p.CanQuery = on
		p.Transparency = if on then 0 else 0.78
	end
end

local function revive()
	health = MAX_HEALTH
	down = false
	elapsed = 0
	nextShot = os.clock() + 0.8
	local bot = model
	if bot then
		bot:SetAttribute("VFBotHealth", health)
		bot:SetAttribute("VFBotDown", false)
	end
	setTargetable(true)
	updateBar()
end

local function fire()
	local bot = model
	if not bot or down then
		return
	end
	local muzzlePos = bot:GetPivot() * MUZZLE
	local target: Player? = nil
	local center = Vector3.zero
	local bestGap = SHOT_RANGE
	for _, p in players:GetPlayers() do
		local character = p.Character
		local h = character and character:FindFirstChildOfClass("Humanoid")
		local root = h and h.RootPart
		if character and h and root and h.Health > 0 then
			local torso = character:FindFirstChild("UpperTorso")
			local point = if torso and torso:IsA("BasePart") then torso.Position else root.Position
			local gap = (point - muzzlePos).Magnitude
			if gap > 4 and gap < bestGap then
				bestGap = gap
				target = p
				center = point
			end
		end
	end
	local p = target
	local targetCharacter = p and p.Character
	local targetHumanoid = targetCharacter and targetCharacter:FindFirstChildOfClass("Humanoid")
	if not p or not targetCharacter or not targetHumanoid or targetHumanoid.Health <= 0 then
		return
	end
	local delta = center - muzzlePos
	local direction = if delta.Magnitude > 0.01 then delta.Unit else bot:GetPivot().LookVector
	local right = direction:Cross(v(0, 1, 0))
	if right.Magnitude < 0.01 then
		right = v(1, 0, 0)
	end
	right = right.Unit
	local up = right:Cross(direction).Unit
	local aim = center + right * rng:NextNumber(-1, 1) * 0.85 + up * rng:NextNumber(-1, 1) * 0.85
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { bot }
	local ray = workspace:Raycast(muzzlePos, (aim - muzzlePos) * 1.05, params)
	local hitPos = if ray then ray.Position else aim
	local hitPlayer = ray ~= nil and ray.Instance:IsDescendantOf(targetCharacter)
	tracer(muzzlePos, hitPos, if hitPlayer then amber else coral)
	flash(muzzlePos, coral, 0.45, 0.08)
	if ray then
		if hitPlayer then
			targetHumanoid:TakeDamage(SHOT_DAMAGE)
			p:SetAttribute("VFBotHitsTaken", (p:GetAttribute("VFBotHitsTaken") or 0) + 1)
			flash(ray.Position, amber, 0.55, 0.12)
		else
			flash(ray.Position, coral, 0.38, 0.1)
		end
	end
end

function PracticeBot.Start()
	PracticeBot.Stop()
	local old = workspace:FindFirstChild(MODEL_NAME)
	if old then
		old:Destroy()
	end
	health = MAX_HEALTH
	down = false
	elapsed = 0
	nextShot = os.clock() + 1.2
	model = build()
	model.Parent = workspace
	setTargetable(true)
	updateBar()
	table.insert(
		connections,
		run.Heartbeat:Connect(function(dt)
			local bot = model
			if not bot then
				return
			end
			elapsed += dt
			if down then
				if os.clock() >= respawnAt then
					revive()
				end
				return
			end
			local x = PracticeMath.laneX(elapsed, LANE_MIN_X, LANE_MAX_X, LANE_SPEED)
			local bob = math.sin(elapsed * 3.1) * 0.1
			bot:PivotTo(CFrame.new(x, LANE_Y + bob, LANE_Z))
			if os.clock() >= nextShot then
				nextShot = os.clock() + SHOT_INTERVAL
				fire()
			end
		end)
	)
end

function PracticeBot.Stop()
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	local bot = model
	model = nil
	fill = nil
	status = nil
	table.clear(hitParts)
	health = MAX_HEALTH
	down = false
	if bot then
		bot:Destroy()
	end
end

function PracticeBot.IsTarget(instance: Instance): boolean
	local bot = model
	return bot ~= nil and not down and instance:IsDescendantOf(bot)
end

function PracticeBot.Hit(damage: number, _attacker: Player?, position: Vector3?): boolean
	local bot = model
	if not bot or down then
		return false
	end
	health = PracticeMath.health(health, damage)
	bot:SetAttribute("VFBotHealth", health)
	if position then
		flash(position, amber, 0.5, 0.12)
	end
	if health <= 0 then
		down = true
		respawnAt = os.clock() + RESPAWN_TIME
		bot:SetAttribute("VFBotDown", true)
		if _attacker and _attacker.Character then
			local c = _attacker.Character
			c:SetAttribute("VFPracticeDowns", (c:GetAttribute("VFPracticeDowns") or 0) + 1)
		end
		setTargetable(false)
	end
	updateBar()
	return true
end

return PracticeBot
