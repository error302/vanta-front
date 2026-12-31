-- Walk a reproducible, no-jump route against the production relay clock.
-- Supply a BuildHarbor tag to also sweep the path against actual map solids.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local cfg = require("../src/shared/DeadHarbor")
local tag = require("@lune/process").args[1]
local v = rb.Vector3.new
local solids = {}
local map = rb.Instance.new("Model")
if tag then
	assert(tag:match("^[%w_-]+$"))
	map = rb.deserializePlace(fs.readFile("places/DeadHarbor-" .. tag .. ".rbxl")).Workspace.VF_Training
	for _, p in map:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.CFrame.Y + p.Size.Y / 2 > 0 and p.CFrame.Y - p.Size.Y / 2 < 6 then
			assert(p.CFrame.Rotation == rb.CFrame.identity, "Sweep requires axis-aligned geometry")
			table.insert(solids, p)
		end
	end
	assert(#solids >= #cfg.cargo, "Missing packaged obstacles")
else
	for i, site in cfg.relays do
		local pad = rb.Instance.new("Part")
		pad.Name, pad.CFrame, pad.Parent = "Relay" .. i, rb.CFrame.new(site.x, 0.012, site.z), map
	end
end

local runner = { Health = 100, RootPart = { Position = v(cfg.spawn[1], 3, cfg.spawn[2]) } }
local player = {
	GetAttribute = function(_, k)
		return if k == "VFDeployReady" then "DeadHarbor" else nil
	end,
	Character = {
		FindFirstChildOfClass = function()
			return runner
		end,
	},
}
local now, beat = 0, nil
local attrs = { RelayResult = "TIME EXPIRED" } -- TrainingService restarted after a timeout.
local services = {
	Players = {
		GetPlayers = function()
			return { player }
		end,
	},
	ReplicatedStorage = {
		GetAttribute = function(_, k)
			return attrs[k]
		end,
		shared = { DeadHarbor = cfg },
		SetAttribute = function(_, k, value)
			attrs[k] = value
		end,
	},
	RunService = { Heartbeat = {
		Connect = function(_, cb)
			beat = cb
		end,
	} },
}
local start = luau.load(
	"return function(game,workspace,require,Vector2)\n" .. fs.readFile("src/server/HarborRelay.luau") .. "\nend"
)()({
	GetService = function(_, name)
		return services[name]
	end,
}, {
	GetServerTimeNow = function()
		return now
	end,
}, function(module)
	return module
end, rb.Vector2)
-- Lune parts expose CFrame independently of Position.
start({
	FindFirstChild = function(_, name)
		return { Position = map[name].CFrame.Position }
	end,
}, function()
	return "CLEAR"
end)
assert(attrs.RelayResult == nil, "Service restart retained previous relay result")
local function tick(pos)
	runner.RootPart.Position = pos
	now += 1 / 60
	beat(1 / 60)
end
local distance = 0
local function walk(x, z)
	local from, goal = runner.RootPart.Position, v(x, 3, z)
	assert(from.X == x or from.Z == z, "Expected cardinal route")
	for _, p in solids do
		local xGap = math.abs(p.CFrame.X - (from.X + x) / 2) - (p.Size.X + math.abs(from.X - x)) / 2
		local zGap = math.abs(p.CFrame.Z - (from.Z + z) / 2) - (p.Size.Z + math.abs(from.Z - z)) / 2
		assert(math.max(xGap, zGap) > 2, "Route blocked by " .. p.Name .. " at " .. tostring(p.CFrame.Position))
	end
	local length = (goal - from).Magnitude
	distance += length
	local frames = math.ceil(length * 60 / 12)
	for j = 1, frames do
		tick(from:Lerp(goal, j / frames))
	end
end
for i, site in cfg.relays do
	-- The accepted combat flag belongs to the active run, never a prior runner.
	if i == 2 then attrs.VFRelayGunKill = true end
	if i == 2 then
		-- Turn south of cargo 2, then cut in east of the landing crate.
		walk(55, 22)
		walk(26, 22)
		walk(26, 0)
	end
	walk(site.x, site.z)
	assert(attrs.RelayIndex == i and attrs.RelayHold > 0, "Arrival must link at the active site")
	for _ = 1, 60 * cfg.hold do
		tick(runner.RootPart.Position)
	end
	assert(
		attrs.RelayIndex == i + 1 or (i == #cfg.relays and attrs.RelayIndex == 0),
		"Hold must advance to next site or finish"
	)
end
assert(attrs.RelayResult == "ALL RELAYS ONLINE" and now < cfg.seconds, "Route did not finish in time")
print("Offline 12 stud/s relay walk", distance, "studs", math.round(now * 100) / 100, "s", #solids, "solids checked")
