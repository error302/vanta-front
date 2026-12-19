-- Execute the production relay service with a controlled clock and simulated players.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local config = require("../src/shared/DeadHarbor")
local now, respawns = 100, 0
local beat
local h = { Health = 0, RootPart = {} }
local ready = nil
local player = {
	GetAttribute = function(_, key)
		assert(key == "VFDeployReady")
		return ready
	end,
	Character = {
		FindFirstChildOfClass = function()
			return h
		end,
	},
	LoadCharacterAsync = function()
		respawns += 1
	end,
}
local attrs = {}
local spectator = {
	GetAttribute = function()
		return nil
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
create({
	FindFirstChild = function(_, name)
		return { Position = pos(tonumber(name:sub(6)), 0) }
	end,
})
local function walk(i, ticks, y)
	h.RootPart.Position = pos(i, y or 3)
	for _ = 1, ticks do
		now += 0.1
		beat(0.1)
	end
end
h.Health = 100
walk(1, 30)
assert(attrs.RelayDeadline == 0 and attrs.RelayHold == 0)
ready = "TrainingFacility"
walk(1, 30)
assert(attrs.RelayDeadline == 0)
ready = "DeadHarbor"
h.Health = 0
walk(1, 30)
assert(attrs.RelayDeadline == 0)
h.Health = 100
walk(1, 21)
assert(attrs.RelayIndex == 2)
ready = nil
walk(2, 2)
assert(attrs.RelayDeadline == 0 and attrs.RelayIndex == 1 and attrs.RelayHold == 0)
ready = "DeadHarbor"
spectator.Character = {
	FindFirstChildOfClass = function()
		return { Health = 100, RootPart = { Position = pos(1, 3) } }
	end,
}
walk(2, 25)
assert(attrs.RelayIndex == 1 and attrs.RelayHold == 0)
walk(1, 10)
assert(attrs.RelayHold >= 49 and attrs.RelayHold <= 51)
walk(1, 1, 10)
assert(attrs.RelayHold == 0)
walk(1, 10)
h.Health = 0
walk(1, 10)
assert(attrs.RelayHold == 0)
h.Health = 100
for i = 1, 3 do
	assert(attrs.RelayIndex == i)
	walk(i, 21)
end
assert(attrs.RelayResult == "ALL RELAYS ONLINE" and attrs.RelayIndex == 0)
walk(3, 61)
assert(respawns == 1 and attrs.RelayIndex == 1 and not attrs.RelayResult)
walk(3, 902)
assert(attrs.RelayResult == "TIME EXPIRED" and attrs.RelayIndex == 0)
walk(3, 61)
assert(respawns == 2 and attrs.RelayIndex == 1 and not attrs.RelayResult)
print(
	"Harbor relay passed deployment, spectator isolation, lobby reset, order, interrupted hold, death, completion, timeout and both resets"
)
