-- Execute the production relay service with a controlled clock and simulated players.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local config = require("../src/shared/DeadHarbor")
local now, returns, rotations = 100, 0, 0
local beat
local h = { Health = 0, RootPart = {} }
local ready, exploring = nil, nil
local player = {
	GetAttribute = function(_, key)
		assert(key == "VFDeployReady" or key == "VFExploreMap", "Unexpected attribute read: " .. tostring(key))
		return if key == "VFExploreMap" then exploring else ready
	end,
	Character = {
		FindFirstChildOfClass = function()
			return h
		end,
	},
	SetAttribute = function(_, key, value)
		assert(key == "VFDeployReady" and value == nil)
		returns += 1
		ready = nil
	end,
}
local attrs = {}
local secondReady = nil
local spectator = {
	GetAttribute = function(_, key)
		return if key == "VFDeployReady" then secondReady else nil
	end,
	LoadCharacterAsync = function()
		error("Lobby player was respawned")
	end,
}
local services = {
	Players = {
		GetPlayers = function()
			return { player, spectator }
		end,
	},
	RunService = { Heartbeat = {
		Connect = function(_, cb)
			beat = cb
		end,
	} },
	ReplicatedStorage = {
		GetAttribute = function(_, k)
			return attrs[k]
		end,
		shared = { DeadHarbor = config },
		SetAttribute = function(_, key, value)
			attrs[key] = value
		end,
	},
}
player.Parent = services.Players
spectator.Parent = services.Players
local create = luau.load(
	"return function(game,workspace,require,Vector2,task)\n" .. fs.readFile("src/server/HarborRelay.luau") .. "\nend"
)()(
	{
		GetService = function(_, name)
			return services[name]
		end,
	},
	{
		GetServerTimeNow = function()
			return now
		end,
	},
	function(value)
		return value
	end,
	rb.Vector2,
	{
		spawn = function(f)
			f()
		end,
	}
)
local function pos(i, y)
	local r = config.relays[i]
	return rb.Vector3.new(r.x, y, r.z)
end
local link = "CLEAR"
create({
	FindFirstChild = function(_, name)
		return { Position = pos(tonumber(name:sub(6)), 0) }
	end,
}, function()
	return link
end, function(map)
	assert(map == "DeadHarbor")
	rotations += 1
end)
local function walk(i, ticks, y)
	h.RootPart.Position = pos(i, y or 3)
	for _ = 1, ticks do
		now += 0.1
		beat(0.1)
	end
end
h.Health = 100
walk(1, 30)
assert(attrs.RelayDeadline == 0 and attrs.RelayHold == 0, "Undeployed player must not start a hold")
ready = "TrainingFacility"
walk(1, 30)
assert(attrs.RelayDeadline == 0, "Other map must not advance relay")
ready = "DeadHarbor"
exploring = "Gridshift"
walk(1, 30)
assert(attrs.RelayDeadline == 0, "Alternate-map exploration cannot start the harbor mission")
exploring = nil
h.Health = 0
walk(1, 30)
assert(attrs.RelayDeadline == 0, "Dead player must not advance relay")
h.Health = 100
walk(1, 21)
assert(attrs.RelayIndex == 2, "Expected relay index 2 after holding terminal 1")
ready = nil
walk(2, 2)
assert(attrs.RelayDeadline == 0 and attrs.RelayIndex == 1 and attrs.RelayHold == 0, "Lobby reset must clear hold")
ready = "DeadHarbor"
spectator.Character = {
	FindFirstChildOfClass = function()
		return { Health = 100, RootPart = { Position = pos(1, 3) } }
	end,
}
walk(2, 25)
assert(attrs.RelayIndex == 1 and attrs.RelayHold == 0, "Spectator must not advance the relay")
walk(1, 10)
assert(attrs.RelayHold >= 49 and attrs.RelayHold <= 51, "Expected about 5 seconds of hold")
walk(1, 1, 10)
assert(attrs.RelayHold == 0, "Standing outside the terminal must clear hold")
walk(1, 10)
h.Health = 0
walk(1, 10)
assert(attrs.RelayHold == 0 and attrs.RelayIndex == 1, "Death must clear hold and keep the active pad")
h.Health = 100
attrs.VFRelayGunKill = true
for i = 1, 3 do
	assert(attrs.RelayIndex == i, "Expected sequential relay index " .. i)
	walk(i, 21)
end
assert(attrs.RelayFinishTime and attrs.RelayFinishTime > 0, "Missing solo completion time")
assert(attrs.RelayResult == "ALL RELAYS ONLINE" and attrs.RelayIndex == 0, "Completion must reset the relay")
walk(3, 61)
assert(returns == 1 and rotations == 1 and ready == nil and attrs.RelayIndex == 1 and not attrs.RelayResult, "Completion returns to lobby and rotates")
ready = "DeadHarbor"
walk(3, 902)
assert(attrs.RelayResult == "TIME EXPIRED" and attrs.RelayIndex == 0, "90 second timer must expire the relay")
walk(3, 61)
assert(returns == 2 and rotations == 2 and ready == nil and attrs.RelayIndex == 1 and not attrs.RelayResult, "Timeout returns to lobby and rotates")
ready = "DeadHarbor"
-- A second deployment cancels partial captures and pending result respawns.
for _, phase in { "capture", "combat", "win", "timeout" } do
	local previous = returns
	if phase == "capture" then
		walk(1, 10)
	elseif phase == "combat" then
		walk(1, 21)
	elseif phase == "win" then
		attrs.VFRelayGunKill = true
		for i = 1, 3 do
			walk(i, 21)
		end
	else
		walk(3, 902)
	end
	assert(attrs.RelayDeadline > 0, "Expected active solo timer")
	secondReady = "DeadHarbor"
	walk(1, 65)
	assert(
		attrs.RelayIndex == 1 and attrs.RelayDeadline == 0 and attrs.RelayHold == 0 and not attrs.RelayResult,
		"Solo leaked into TDM"
	)
	assert(returns == previous, "Stale solo reset during TDM")
	secondReady = nil
	walk(3, 1)
	assert(attrs.RelayIndex == 1 and attrs.RelayDeadline > 0 and attrs.RelayHold == 0, "Solo did not resume cleanly")
end
link = "EXPOSED"
walk(1, 20)
assert(
	attrs.RelayHold >= 49 and attrs.RelayHold <= 51 and attrs.RelayLinkState == "EXPOSED",
	"Exposed hold must be slower"
)
link = "CLEAR"
walk(1, 11)
assert(attrs.RelayIndex == 2 and attrs.RelayHold == 0, "Cover restores normal capture progress")
link = "SECURED"
walk(2, 7)
assert(attrs.RelayIndex == 3 and attrs.RelayLinkState == "CLEAR", "Guard down should allow sub-second capture")
link = "EXPOSED"
walk(3, 41)
assert(attrs.RelayIndex == 3 and attrs.RelayHold == 0, "No-shot run must not finish")
attrs.VFRelayGunKill = true
walk(3, 41)
assert(attrs.RelayIndex == 0 and attrs.RelayFinishTime, "Firearm down must enable final pad")
walk(1, 61)
assert(attrs.RelayFinishTime == nil, "Stale finish time")
print(
	"Harbor relay passed deployment, spectator isolation, lobby reset, order, interrupted hold, death, completion, timeout and both resets"
)
