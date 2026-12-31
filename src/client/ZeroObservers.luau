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
local primaryVisual = require(script.Parent.FieldPrimaryVisual)
local nameplateStyle = require(storage.shared.NameplateStyle)
local fieldKit = require(storage.shared.FieldKit)
local function create(p: Player, h: Humanoid)
	local currentRoot: BasePart? = nil
	-- Peer steps share the positional footstep bus so movement is audible in PvP.
	local gait = feet.new(true, function()
		return if currentRoot then currentRoot.Position else nil
	end)
	local view = cyber.create(gait, true)
	view.suit.Name = "VF_Observer_" .. p.UserId
	local original = h.DisplayDistanceType
	h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local tag = Instance.new("BillboardGui")
	tag.Name = "SquadTag"
	tag.Size = UDim2.fromOffset(160, nameplateStyle.HeightPixels)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 3.8, 0)
	tag.MaxDistance = 105
	tag.AlwaysOnTop = false
	tag.Adornee = h.RootPart
	tag.Parent = view.suit
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromScale(1, 1)
	name.TextSize = nameplateStyle.TextPixels
	name.FontFace = Font.new(nameplateStyle.FontFamily, Enum.FontWeight.Bold)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.TextStrokeTransparency = nameplateStyle.StrokeAlpha
	name.TextStrokeColor3 = Color3.fromHex(nameplateStyle.StrokeHex)
	name.BackgroundTransparency = 1
	name.Parent = tag
	local nextTag = 0
	local spark: Model? = nil
	local alternate: Model? = nil
	local alternateId: string? = nil
	local shell = if view.arc then view.arc:Clone() else nil
	if shell then
		cyber.tone(shell)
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
		if os.clock() >= nextTag then
			nextTag = os.clock() + 0.1
			local me = players.LocalPlayer
			local relation = nameplateStyle.relation(storage:GetAttribute("VFPvP") == true, me:GetAttribute("VFTeam"), p:GetAttribute("VFTeam"), storage:GetAttribute("VFMatchMode"))
			local enemy = relation == "enemy"
			local head = view.head()
			if head and head.Parent then
				tag.Adornee = head
				tag.StudsOffsetWorldSpace = Vector3.new(0, 1.05, 0)
			else
				tag.Adornee = root
				tag.StudsOffsetWorldSpace = Vector3.new(0, 3.8, 0)
			end
			tag.Enabled = not outside
				and distance <= (if enemy then 68 else 105)
				and not fieldKit.blocked(cam.CFrame.Position, root.Position)
			local text, tone = nameplateStyle.describe(p.DisplayName, relation, me:GetAttribute("VFColorblind") == true)
			name.Text = text
			name.TextColor3 = Color3.fromHex(tone)
		end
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
		currentRoot = root
		dt = math.min(elapsed, 0.1)
		elapsed = 0
		local mode = h:GetAttribute("VFMode") or "Idle"
		local t = if mode == "Dive"
			then (workspace:GetServerTimeNow() - (h:GetAttribute("VFEvade") or 0)) / cfg.DiveTime
			else nil
		gait.advance(mode, dt, root.AssemblyLinearVelocity.Y, t, h:GetAttribute("VFStayLow") == true)
		local stowed = h:GetAttribute("VFStowed") == true
		local carry = view.draw(h, false, stowed, dt)
		local id = h:GetAttribute("VFWeapon")
		local secondary = not stowed and (id == "side_01" or id == "side_02")
		if secondary and carry then
			local prop = spark or require(script.Parent.SparkShell)(view.suit)
			spark = prop
			prop:PivotTo(carry * CFrame.new(0, 0.16, -0.05))
			prop.Parent = view.suit
		elseif spark then
			spark.Parent = nil
		end
		local selectedArt = not stowed and primaryVisual.usesPreview(id)
		if alternate and (not selectedArt or alternateId ~= id) then
			alternate:Destroy()
			alternate = nil
			alternateId = nil
		end
		if selectedArt and carry then
			if not alternate then
				alternate = primaryVisual.create(view.suit, id, carry)
				alternateId = id
			end
			alternate:PivotTo(carry)
		elseif alternate then
			alternate.Parent = nil
		end
		if alternate and selectedArt and carry then
			alternate.Parent = view.suit
		end
		if shell then
			shell.LocalTransparencyModifier = if stowed or secondary or selectedArt then 1 else 0
		end
		if carry and shell then
			shell.CFrame = carry * CFrame.new(0, -0.02, -0.1627) * view.flip
		end
	end
	return {
		body = h,
		step = step,
		destroy = function()
			if h.Parent then
				h.DisplayDistanceType = original
			end
			if spark then
				spark:Destroy()
			end
			if alternate then
				alternate:Destroy()
			end
			view.destroy()
		end,
	}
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
-- When outside the same session, suppress both the cosmetic suit and native
-- fallback. Save local values so transferring back to the pose solver is safe.
type Mask = { model: Model, release: () -> () }
local masks: { [Player]: Mask } = {}
local function mask(p: Player, model: Model?)
	local old = masks[p]
	if old then
		if old.model == model then
			return
		end
		old.release()
		masks[p] = nil
	end
	if not model then
		return
	end
	local values: { [BasePart]: number } = {}
	local labels: { [Humanoid]: Enum.HumanoidDisplayDistanceType } = {}
	local function hide(item: Instance)
		if item:IsA("BasePart") and values[item] == nil then
			values[item] = item.LocalTransparencyModifier
			item.LocalTransparencyModifier = 1
		elseif item:IsA("Humanoid") and labels[item] == nil then
			labels[item] = item.DisplayDistanceType
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
	local function restore(item: Instance)
		if item:IsA("BasePart") and values[item] ~= nil then
			item.LocalTransparencyModifier = values[item]
			values[item] = nil
		elseif item:IsA("Humanoid") and labels[item] ~= nil then
			item.DisplayDistanceType = labels[item]
			labels[item] = nil
		end
	end
	for _, item in model:GetDescendants() do
		hide(item)
	end
	local added = model.DescendantAdded:Connect(hide)
	local removed = model.DescendantRemoving:Connect(restore)
	masks[p] = {
		model = model,
		release = function()
			added:Disconnect()
			removed:Disconnect()
			for part in values do
				restore(part)
			end
			for humanoid in labels do
				restore(humanoid)
			end
		end,
	}
end
players.PlayerRemoving:Connect(function(p)
	clear(p)
	mask(p, nil)
end)
local last: Vector3? = nil
local elapsed = 0
local previous: Model? = nil
run:BindToRenderStep("VF_ZeroObservers", Enum.RenderPriority.Character.Value + 1, function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local me = players.LocalPlayer
	local deployment = if me and not me:GetAttribute("VFMenuOpen") then me:GetAttribute("VFDeployReady") else nil
	local list = players:GetPlayers()
	local own = me and me.Character
	if previous ~= own or #list < 2 or not deployment then
		last = nil
		previous = own
	end
	elapsed += dt
	if deployment and #list > 1 and elapsed >= 0.11 and own then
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
		if not deployment or p:GetAttribute("VFDeployReady") ~= deployment then
			clear(p)
			mask(p, p.Character)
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
			mask(p, c)
			continue
		end
		local distance = (root.Position - cam.CFrame.Position).Magnitude
		if distance > (if peer then 260 else 240) then
			clear(p)
			mask(p, c)
			continue
		end
		if masks[p] then
			mask(p, nil)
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
