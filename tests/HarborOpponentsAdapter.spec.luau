-- Headless adapter checks for HarborOpponents: spawn grace, warmup silence,
-- bounded bursts, pause, smoke/cover, ping lifecycle, safe revive, PvP cleanup
-- and clean solo restoration. No Roblox engine required.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local patrol = require("../src/shared/HarborPatrol")
local Encounter = require("../src/shared/HarborEncounter")
local roster = require("../src/shared/MenuData")
local dh = require("../src/shared/DeadHarbor")
local Vector3, CFrame, Color3, Enum = rb.Vector3, rb.CFrame, rb.Color3, rb.Enum
local T = Encounter.Tuning
local DT = 1 / 60

local function createInstance(class)
	local data = { ClassName = class, Name = "", Attributes = {}, Children = {} }
	local obj = {}
	local methods = {}
	local mt = {}
	mt.__index = function(_, key)
		if key == "_data" then
			return data
		end
		local value = data[key]
		if value ~= nil then
			return value
		end
		if type(key) == "string" then
			for _, child in data.Children do
				if child.Name == key then
					return child
				end
			end
		end
		return methods[key]
	end
	mt.__newindex = function(_, key, value)
		if key == "Parent" then
			local old = data.Parent
			if old and old._removeChild then
				old:_removeChild(obj)
			end
			data.Parent = value
			if value and value._addChild then
				value:_addChild(obj)
			end
		else
			data[key] = value
		end
	end
	methods._addChild = function(_, child)
		table.insert(data.Children, child)
	end
	methods._removeChild = function(_, child)
		local i = table.find(data.Children, child)
		if i then
			table.remove(data.Children, i)
		end
	end
	methods.SetAttribute = function(_, key, value)
		data.Attributes[key] = value
	end
	methods.GetAttribute = function(_, key)
		return data.Attributes[key]
	end
	methods.GetChildren = function(_)
		return table.clone(data.Children)
	end
	methods.IsA = function(_, className)
		if className == data.ClassName then
			return true
		end
		return className == "BasePart" and (data.ClassName == "Part" or data.ClassName == "MeshPart")
	end
	methods.IsDescendantOf = function(_, ancestor)
		local parent = data.Parent
		while parent do
			if parent == ancestor then
				return true
			end
			parent = parent.Parent
		end
		return false
	end
	methods.PivotTo = function(_, cf)
		data.Pivot = cf
	end
	methods.Destroy = function(_)
		local old = data.Parent
		if old and old._removeChild then
			old:_removeChild(obj)
		end
		data.Parent = nil
		for _, child in data.Children do
			child._data.Parent = nil
		end
		data.Children = {}
	end
	return setmetatable(obj, mt)
end

local InstanceMock = {}
function InstanceMock.new(class)
	return createInstance(class)
end

local RaycastParamsMock = {}
function RaycastParamsMock.new()
	return { FilterDescendantsInstances = {} }
end

local function mockRandom()
	local seed = 1301
	return {
		NextNumber = function(_, lo, hi)
			seed = (seed * 1664525 + 1013904223) % 4294967296
			return lo + (hi - lo) * (seed / 4294967296)
		end,
	}
end
local RandomMock = { new = mockRandom }

local ROPE = fs.readFile("src/server/HarborOpponents.luau")

local function build(opts)
	local state = {
		clock = 0,
		serverTime = 0,
		players = {},
		entries = {},
		attrs = { RelayDeadline = 60, RelayIndex = 1 },
		heartbeat = nil,
		losOpen = opts.losOpen ~= false,
		smokeBlocked = false,
		damage = {},
		raycasts = 0,
		studio = opts.studio ~= false,
	}
	local workspace = createInstance("Workspace")
	local function fieldKitBlocked()
		return state.smokeBlocked
	end
	local function raycast(_, origin, direction)
		state.raycasts += 1
		local target = state.entries[1]
		if not state.losOpen or not target then
			return { Instance = state.coverPart, Position = origin + direction * 0.5 }
		end
		local flat = math.sqrt((target.Root.Position.X - origin.X) ^ 2 + (target.Root.Position.Z - origin.Z) ^ 2)
		-- Sight line uses the same harbor cover data as the geometry suite.
		local clear = patrol.segmentClear(origin.X, origin.Z, target.Root.Position.X, target.Root.Position.Z, dh, 0.4)
		if not clear or flat > 76 then
			return { Instance = state.coverPart, Position = origin + direction * 0.5 }
		end
		return { Instance = target.HitPart, Position = target.Root.Position }
	end
	workspace.Raycast = raycast
	workspace.GetServerTimeNow = function()
		return state.serverTime
	end
	workspace.FindFirstChild = function()
		return nil
	end
	state.coverPart = createInstance("Part")
	state.coverPart.Parent = workspace

	local serde = require("@lune/serde")
	local storage = {
		shared = {
			MenuData = roster,
			HarborPatrol = patrol,
			HarborEncounter = Encounter,
			FieldKit = { blocked = fieldKitBlocked },
		},
		SetAttribute = function(_, key, value)
			state.attrs[key] = value
		end,
		GetAttribute = function(_, key)
			return state.attrs[key]
		end,
	}
	local run = {
		IsStudio = function()
			return state.studio
		end,
		Heartbeat = {
			Connect = function(_, cb)
				state.heartbeat = cb
				return {
					Disconnect = function()
						state.heartbeat = nil
					end,
				}
			end,
		},
	}
	local game = {
		PlaceId = 0,
		GetService = function(_, name)
			if name == "Players" then
				return {
					GetPlayers = function()
						return state.players
					end,
				}
			elseif name == "ReplicatedStorage" then
				return storage
			elseif name == "RunService" then
				return run
			elseif name == "HttpService" then
				return {
					JSONEncode = function(_, value)
						return serde.encode("json", value)
					end,
				}
			end
			error("Unexpected service " .. name)
		end,
	}
	local osStub = {
		clock = function()
			return state.clock
		end,
	}
	local modules = {}
	for _, module in storage.shared do
		modules[module] = module
	end
	local function requireStub(module)
		return assert(modules[module], "Unexpected require")
	end
	local loader = luau.load(
		"return function(game, workspace, os, require, Vector3, CFrame, Color3, Enum, Instance, Random, RaycastParams)\n"
			.. ROPE
			.. "\nend"
	)
	local opponents = loader()(
		game,
		workspace,
		osStub,
		requireStub,
		Vector3,
		CFrame,
		Color3,
		Enum,
		InstanceMock,
		RandomMock,
		RaycastParamsMock
	)

	local harness = { state = state, workspace = workspace, opponents = opponents }
	function harness.addPlayer(x, y, z)
		local root = { Position = Vector3.new(x, y, z) }
		local humanoid = {
			Health = 100,
			RootPart = root,
			TakeDamage = function(self, amount)
				self.Health -= amount
				table.insert(state.damage, { t = state.clock, amount = amount })
			end,
		}
		local char = createInstance("Model")
		humanoid.Parent = char
		char.FindFirstChildOfClass = function()
			return humanoid
		end
		char.Humanoid = humanoid
		local hitPart = createInstance("Part")
		hitPart.Parent = char
		local player = {
			Character = char,
			Parent = true,
			Attrs = { VFDeployReady = "DeadHarbor" },
		}
		function player.GetAttribute(_, key)
			return player.Attrs[key]
		end
		local entry = { Player = player, Char = char, Humanoid = humanoid, Root = root, HitPart = hitPart }
		table.insert(state.entries, entry)
		table.insert(state.players, player)
		return entry
	end
	function harness.tick(dt)
		state.clock += dt
		state.serverTime += dt
		if state.heartbeat then
			state.heartbeat(dt)
		end
	end
	function harness.run(seconds)
		local frames = math.floor(seconds / DT)
		for _ = 1, frames do
			harness.tick(DT)
		end
	end
	function harness.models()
		local folder = state.workspaceModel
		local out = {}
		if not folder then
			return out
		end
		for _, child in folder:GetChildren() do
			if child:IsA("Model") then
				table.insert(out, child)
			end
		end
		return out
	end
	function harness.traceBeams()
		local out = {}
		local folder = state.workspaceModel
		if not folder then
			return out
		end
		for _, child in folder:GetChildren() do
			if child:IsA("BasePart") and child.Name == "HarborTrace" then
				table.insert(out, child)
			end
		end
		return out
	end
	local originalStart = opponents.Start
	function opponents.Start()
		opponents.Stop()
		-- Capture the folder the adapter creates so tests can inspect proxies.
		local realNew = InstanceMock.new
		InstanceMock.new = function(class)
			local obj = realNew(class)
			if class == "Folder" then
				state.workspaceModel = obj
			end
			return obj
		end
		originalStart()
		InstanceMock.new = realNew
	end
	return harness
end

-- 1. Grace, warmup silence, readable telegraph, two-shot burst, pause, radar ping.
do
	local h = build({})
	local p = h.addPlayer(55, 3, 44)
	h.opponents.Start()
	h.run(0.2)
	assert(h.state.damage and #h.state.damage == 0, "Damage before anything spawned")
	h.run(3.5)
	assert(#h.state.damage == 0, "Damage during spawn grace")
	local nova
	for _, model in h.models() do
		if model:GetAttribute("VFOperator") == "op_nova" then
			nova = model
		end
	end
	assert(nova and nova:GetAttribute("VFBotHealth") == 100, "NOVA should be alive after grace begins")
	p.Root.Position = Vector3.new(55, 3, 44)
	h.run(0.65)
	assert(nova:GetAttribute("VFThreat") and #h.state.damage == 0, "Missing visible warning before damage")
	h.run(1.85)
	assert(not nova:GetAttribute("VFThreat"), "Warning stuck after burst")
	assert(#h.state.damage >= 1, "NOVA never engaged after grace")
	local first = h.state.damage[1]
	assert(first.amount == (patrol.lanes[1].damage or T.damage), "Wrong damage amount " .. first.amount)
	-- Grace ends, then the visible telegraph must elapse before any shot.
	assert(first.t >= T.grace + T.telegraph - 0.15, "No telegraph before first shot " .. first.t)
	assert(#h.state.damage >= 2, "Burst did not produce a second shot")
	local second = h.state.damage[2]
	assert(math.abs(second.t - first.t - T.burstInterval) <= 0.08, "Burst interval " .. (second.t - first.t))
	local pingUntil = nova:GetAttribute("VFPingUntil")
	local firedAt = nova:GetAttribute("VFFired")
	assert(nova:GetAttribute("VFPingPosition") ~= nil, "Missing radar ping position on fire")
	assert(pingUntil and firedAt and pingUntil - firedAt == 1.25, "Radar ping must last 1.25s")
	-- Pause: no third shot within 1.0s of the second shot.
	local before = #h.state.damage
	h.run(1.0)
	assert(#h.state.damage == before, "Shot fired during punishable pause")
	-- Re-engage after pause + relocation + telegraph, never sooner than pause.
	h.run(4.5)
	local third = h.state.damage[before + 1]
	assert(third, "NOVA never re-engaged after pause")
	assert(third.t - second.t >= T.pause + T.telegraph, "Pause too short " .. (third.t - second.t))
	assert(p.Humanoid.Health < 100, "Player took no damage")
	-- Trace beam hides after its short lifetime.
	h.run(0.2)
	for _, beam in h.traceBeams() do
		assert(beam.Transparency == 1, "Trace beam lingered")
	end
	h.opponents.Stop()
	assert(#h.models() == 0, "Stop must remove proxies")
end

-- 2. Cover and smoke stop fire; bot never fires while blind.
do
	local h = build({})
	h.addPlayer(55, 3, 44)
	h.opponents.Start()
	h.run(4.0)
	h.state.losOpen = false
	h.run(6.0)
	assert(#h.state.damage == 0, "Fired through cover")
	h.state.losOpen = true
	h.run(2.5)
	assert(#h.state.damage > 0, "Expected engagement once sight is clear")
	local count = #h.state.damage
	h.state.smokeBlocked = true
	h.run(5.0)
	assert(#h.state.damage == count, "Fired through smoke")
	h.state.smokeBlocked = false
	h.opponents.Stop()
end

-- 3. Downing NOVA increments practice downs once, safe revive is >= 12 studs away,
-- and revived bots never fire while materializing.
do
	local h = build({})
	local p = h.addPlayer(55, 3, 25.2)
	h.opponents.Start()
	h.run(2.0)
	local nova
	for _, model in h.models() do
		if model:GetAttribute("VFOperator") == "op_nova" then
			nova = model
		end
	end
	assert(nova, "Missing NOVA proxy")
	local torso = nova.Torso
	local function state()
		return h.opponents.LinkState(1, p.Char, p.Root.Position)
	end
	assert(state() == "EXPOSED", "Live guard must contest its pad")
	h.state.smokeBlocked = true
	assert(state() == "CLEAR", "Smoke breaks pressure")
	h.state.smokeBlocked = false
	h.state.losOpen = false
	assert(state() == "CLEAR", "Cover breaks pressure")
	h.state.losOpen = true
	assert(h.opponents.IsTarget(torso), "NOVA torso must be a live target")
	assert(h.opponents.Hit(100, p.Player, Vector3.zero, torso), "Hit should register")
	assert(not h.opponents.IsTarget(torso), "Downed NOVA must not be targetable")
	assert(state() == "SECURED", "Clearing the guard grants fast link")
	assert(not torso.CanQuery, "Downed target volume must not be queryable")
	assert(nova:GetAttribute("VFBotHealth") == 0 and nova:GetAttribute("VFBotDown") == true, "Down attrs")
	assert(p.Char:GetAttribute("VFPracticeDowns") == 1, "Practice downs should increment once")
	local ok = h.opponents.Hit(100, p.Player, Vector3.zero, torso)
	assert(not ok, "Downed NOVA took a second killing hit")
	h.run(8.0)
	assert(nova:GetAttribute("VFBotHealth") == 0, "NOVA revived too early")
	-- Keep the player on route point A so safe revive must pick a farther point.
	local reviveStart = h.state.clock
	h.run(1.4)
	assert(nova:GetAttribute("VFBotHealth") == 100, "NOVA did not revive after 9s")
	local reviveAt = h.state.clock
	local chosen = nova._data.Pivot.Position
	local px, pz = p.Root.Position.X, p.Root.Position.Z
	local dist = math.sqrt((chosen.X - px) ^ 2 + (chosen.Z - pz) ^ 2)
	assert(dist >= T.safeReviveRadius, "Revived inside safe radius: " .. dist)
	local onPoint = false
	for _, point in patrol.lanes[1].route do
		if math.abs(point.x - chosen.X) < 0.01 and math.abs(point.z - chosen.Z) < 0.01 then
			onPoint = true
		end
	end
	local fallback = patrol.lanes[1].fallback
	if math.abs(fallback.x - chosen.X) < 0.01 and math.abs(fallback.z - chosen.Z) < 0.01 then
		onPoint = true
	end
	assert(onPoint, "Revive picked an unauthored point")
	-- No fire as the bot materializes: warmup + telegraph must elapse first.
	local before = #h.state.damage
	h.run(T.warmup * 0.5)
	assert(#h.state.damage == before, "Bot fired while materializing")
	h.run(T.warmup + T.telegraph + 1.0)
	assert(#h.state.damage > before, "Revived NOVA never resumed fighting")
	assert(h.state.damage[before + 1].t - reviveAt >= T.telegraph, "Revived bot skipped telegraph")
	assert(reviveAt >= reviveStart, "Clock sanity")
	-- Wrong deploy attribute cannot register hits.
	p.Player.Attrs.VFDeployReady = "Practice"
	assert(not h.opponents.Hit(10, p.Player, Vector3.zero, torso), "Practice player hit solo bot")
	h.opponents.Stop()
end

-- 4. PvP clears health, traces, pings, target volumes and pending damage; leaving
-- PvP restores a fresh solo round with grace and warmup intact.
do
	local h = build({})
	h.addPlayer(55, 3, 44)
	h.opponents.Start()
	h.run(6.5)
	assert(#h.state.damage > 0, "Expected active solo combat before PvP")
	h.addPlayer(0, 3, 0)
	h.state.attrs.VFPvP = true
	h.run(0.2)
	for _, model in h.models() do
		assert(model:GetAttribute("VFBotHealth") == 0 and model:GetAttribute("VFBotDown") == true, "PvP left bot alive")
		assert(model:GetAttribute("VFPingPosition") == nil, "PvP left ping position")
		assert(model:GetAttribute("VFPingUntil") == 0, "PvP left ping deadline")
		assert(not model:GetAttribute("VFThreat"), "Stale PvP warning")
		assert(model:GetAttribute("VFFired") == 0, "PvP left fire stamp")
		for _, child in model:GetChildren() do
			if child:IsA("BasePart") then
				assert(not child.CanQuery, "PvP left target volume queryable")
			end
		end
	end
	for _, beam in h.traceBeams() do
		assert(beam.Transparency == 1, "PvP left tracer visible")
	end
	local before = #h.state.damage
	h.run(3.0)
	assert(#h.state.damage == before, "PvP took damage from solo opponents")
	-- Remove the second deployed player; solo resumes cleanly.
	table.remove(h.state.players, 2)
	table.remove(h.state.entries, 2)
	h.state.attrs.VFPvP = false
	h.run(0.3)
	assert(#h.state.damage == before, "Resumed solo fired before revive warmup")
	local nova
	for _, model in h.models() do
		if model:GetAttribute("VFOperator") == "op_nova" then
			nova = model
		end
	end
	h.run(1.0)
	assert(nova and nova:GetAttribute("VFBotHealth") == 100, "NOVA did not revive after PvP")
	-- Grace restarts for the player's existing character on solo resume.
	h.run(2.5)
	assert(#h.state.damage == before, "Resumed solo damaged player during grace/warmup")
	h.run(3.0)
	assert(#h.state.damage > before, "Resumed solo never re-engaged")
	h.opponents.Stop()
end

-- 5. Relay timeout/end and non-Studio gating.
do
	local h = build({})
	h.addPlayer(55, 3, 44)
	h.opponents.Start()
	h.run(5.0)
	h.state.attrs.RelayDeadline = 0
	h.run(0.2)
	for _, model in h.models() do
		assert(model:GetAttribute("VFBotHealth") == 0, "Expired relay left bots active")
	end
	assert(h.state.attrs.VFEncounterLog ~= nil, "DEV log missing in Studio PlaceId 0")
	h.opponents.Stop()
	assert(h.state.attrs.VFEncounterLog == nil, "Stop must clear the DEV log attribute")
	local g = build({ studio = false })
	g.addPlayer(55, 3, 44)
	g.opponents.Start()
	g.run(6.0)
	assert(g.state.attrs.VFEncounterLog == nil, "Decision logging must be gated")
	g.opponents.Stop()
end

-- 6. Headless Quay rush timing with the production brain: sprint from spawn
-- (55, 71) to the pad (55, 17) at 24 studs/s, then hold inside the 6-stud radius.
do
	local h = build({})
	local p = h.addPlayer(55, 3, 71)
	h.opponents.Start()
	local z = 71
	local hold, enteredAt, capturedAt = 0, nil, nil
	while h.state.clock < 10 do
		z = math.max(17, z - 24 * DT)
		p.Root.Position = Vector3.new(55, 3, z)
		h.tick(DT)
		local inside = z - 17 <= 6
		if inside then
			hold += DT * dh.linkRates[h.opponents.LinkState(1, p.Char, p.Root.Position)]
			if not enteredAt then
				enteredAt = h.state.clock
			end
			if hold >= 2 and not capturedAt then
				capturedAt = h.state.clock
			end
		else
			hold = 0
		end
	end
	assert(enteredAt and capturedAt, "Rush did not capture Quay")
	local beforeCapture, firstShot = 0, nil
	for _, hit in h.state.damage do
		if hit.t <= capturedAt then
			beforeCapture += 1
		end
		if not firstShot then
			firstShot = hit.t
		end
	end
	local line = string.format(
		"Quay rush: enters radius %.2fs, capture %.2fs, first shot %s, damage events before capture %d, total by 10s %d",
		enteredAt,
		capturedAt,
		firstShot and string.format("%.2fs", firstShot) or "none",
		beforeCapture,
		#h.state.damage
	)
	print(line)
	assert(firstShot and firstShot >= T.grace + T.telegraph - 0.15, "Rush first shot predates telegraph")
	assert(beforeCapture > 0, "Unopposed rush never drew fire during capture")
	assert(#h.state.damage <= 6, "Rush took unreadable burst spam: " .. #h.state.damage)
	h.opponents.Stop()
end

-- 7. Comparison timings for the review package. These are headless simulations of
-- the production adapter and brain against authored harbor geometry, not Studio runs.
do
	-- AFK at spawn (55, 71): first warning, burst shape and 36 s pressure.
	local h = build({})
	local p = h.addPlayer(55, 3, 71)
	h.opponents.Start()
	h.run(4.0)
	assert(#h.state.damage == 0, "AFK spawn: damage during spawn grace")
	h.run(32.0)
	local first, second, last = h.state.damage[1], h.state.damage[2], h.state.damage[#h.state.damage]
	assert(first and second, "AFK spawn: NOVA never engaged")
	assert(first.t >= T.grace + T.telegraph - 0.15, "AFK spawn: first shot predates telegraph")
	assert(math.abs(second.t - first.t - T.burstInterval) <= 0.08, "AFK spawn: burst spacing")
	print(
		string.format(
			"Quay AFK at spawn: first shot %.2fs, burst gap %.2fs, %d hits by 36s (health %d), last shot %.2fs",
			first.t,
			second.t - first.t,
			#h.state.damage,
			p.Humanoid.Health,
			last.t
		)
	)
	h.opponents.Stop()

	-- Holding the pad: bounded bursts, punishable pauses, relocation between bursts.
	local q = build({})
	local qp = q.addPlayer(55, 3, 17)
	q.opponents.Start()
	q.run(16.0)
	assert(#q.state.damage >= 2, "Pad hold: NOVA never engaged")
	local gaps = {}
	for i = 2, #q.state.damage do
		local gap = q.state.damage[i].t - q.state.damage[i - 1].t
		if gap > 1.0 then
			table.insert(gaps, gap)
		end
	end
	assert(#gaps > 0, "Pad hold: no pause between bursts")
	for _, gap in gaps do
		assert(gap >= T.pause + T.telegraph - 0.2, "Pad hold: pause too short " .. gap)
	end
	print(
		string.format(
			"Quay pad hold: %d hits by 16s (health %d), %d punishable pauses, first pause %.2fs",
			#q.state.damage,
			qp.Humanoid.Health,
			#gaps,
			gaps[1]
		)
	)
	q.opponents.Stop()

	-- Break line of sight after the first hit: the burst stops, the bot searches and
	-- falls back instead of tracking through cargo.
	local e = build({})
	local ep = e.addPlayer(55, 3, 44)
	e.opponents.Start()
	while #e.state.damage == 0 and e.state.clock < 12 do
		e.tick(DT)
	end
	assert(#e.state.damage > 0, "Evade: NOVA never engaged")
	local seen = #e.state.damage
	ep.Root.Position = Vector3.new(30, 3, 44)
	e.run(8.0)
	assert(#e.state.damage == seen, "Evade: NOVA fired through cargo")
	print(string.format("Quay evade: %d hits before cover, %d hits in 8s behind cargo", seen, #e.state.damage - seen))
	e.opponents.Stop()
end

print(
	string.format(
		"HarborOpponents adapter passed grace/warmup/burst/pause/1.25s ping, cover+smoke, safe revive (%d studs), PvP quiesce, clean 2->1 solo resume, Quay rush/AFK/hold/evade timings and DEV gating (grace %.1fs)",
		T.safeReviveRadius,
		T.grace
	)
)
