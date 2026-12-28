-- Integration of the actual menu, ballot, team assignment and match services.
-- Lune supplies an in-memory service boundary, no Studio flag or datastore writes.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local function signal()
	local handlers = {}
	return {
		Connect = function(_, handler)
			handlers[handler] = true
			return {
				Disconnect = function()
					handlers[handler] = nil
				end,
			}
		end,
		Fire = function(_, ...)
			for handler in handlers do
				handler(...)
			end
		end,
	}
end
local function object()
	local attrs, changed = {}, {}
	return {
		WaitForChild = function(self, name)
			return assert(self[name], name)
		end,
		FindFirstChild = function(self, name)
			return self[name]
		end,
		GetAttribute = function(_, key)
			return attrs[key]
		end,
		GetAttributeChangedSignal = function(_, key)
			changed[key] = changed[key] or signal()
			return changed[key]
		end,
		SetAttribute = function(_, key, value)
			if attrs[key] ~= value then
				attrs[key] = value
				if changed[key] then
					changed[key]:Fire()
				end
			end
		end,
	}
end
local now, roster = 10, {}
local players, store, world = object(), object(), object()
players.PlayerAdded, players.PlayerRemoving = signal(), signal()
function players:GetPlayers()
	return table.clone(roster)
end
function world:GetServerTimeNow()
	return now
end
world.VF_Training = object()
world.VF_Training:SetAttribute("MapId", "DeadHarbor")
store:SetAttribute("VFMap", "DeadHarbor")
local game = {
	PlaceId = 85291622942077,
	GameId = 10787650062,
	Players = players,
	ReplicatedStorage = store,
	RunService = {
		IsStudio = function()
			return false
		end,
		Heartbeat = signal(),
	},
}
function game:GetService(name)
	return assert(self[name], name)
end
local remote = { OnServerEvent = signal(), Destroy = function() end }
function remote:FireClient(p, reason, data)
	p.response = { reason, data }
end
local timers = {}
local task = {
	wait = coroutine.yield,
	defer = function(fn, ...)
		fn(...)
	end,
	spawn = function(fn)
		local co = coroutine.create(fn)
		local ok, interval = coroutine.resume(co)
		assert(ok, interval)
		timers[interval] = co
	end,
}
local function poll()
	local ok, msg = coroutine.resume(timers[0.25])
	assert(ok, msg)
end
local shared = object()
store.shared = shared
shared.Config = object()
shared.Config.FeatureFlags = require("../src/shared/Config/FeatureFlags")
shared.ArcBuild = require("../src/shared/ArcBuild")
shared.MenuData = require("../src/shared/MenuData")
shared.TrialArsenal = require("../src/shared/TrialArsenal")
shared.ProfileSchema = require("../src/shared/ProfileSchema")
shared.MatchRules = require("../src/shared/MatchRules")
shared.GameModeConfig = require("../src/shared/GameModeConfig")
shared.MapRotationConfig = require("../src/shared/MapRotationConfig")
local arena, mode
local function noop() end
local parent = {
	MapBallot = require("../src/server/MapBallot"),
	ModeEngine = require("../src/server/ModeEngine"),
	ProfileStore = {
		Load = function()
			return shared.ProfileSchema.New()
		end,
		Save = noop,
		Release = noop,
		BindShutdown = noop,
	},
	MatchArena = {
		forget = noop,
		clear = function()
			arena, mode = nil, nil
		end,
		build = function(map, id)
			arena, mode = map, id
		end,
	},
}
for _, name in { "MenuService", "MatchService" } do
	local src = fs.readFile("src/server/" .. name .. ".luau")
	local load =
		luau.load("return function(game, require, script, workspace, Instance, task, Enum)\n" .. src .. "\nend")()
	parent[name] = load(
		game,
		function(m)
			return assert(m)
		end,
		{ Parent = parent },
		world,
		{
			new = function(k)
				assert(k == "RemoteEvent")
				return remote
			end,
		},
		task,
		rb.Enum
	)
	parent[name].Start()
end
local function arrive(id)
	local p = object()
	p.UserId, p.Parent = id, players
	table.insert(roster, p)
	players.PlayerAdded:Fire(p)
	assert(p:GetAttribute("VFQueue") == "idle")
	return p
end
local function leave(p)
	table.remove(roster, table.find(roster, p))
	players.PlayerRemoving:Fire(p)
	p.Parent = nil
end
local function send(p, action, value)
	remote.OnServerEvent:Fire(p, action, value)
end
local function vote(p)
	send(p, "Queue", "DOMINATION")
	assert(p:GetAttribute("VFQueue") == "queued")
	send(p, "MapVote", { id = p:GetAttribute("VFVoteId"), map = "DeadHarbor" })
end
assert(store:GetAttribute("VFLocalQueue") and not store:GetAttribute("VFMatchmakingEnabled"))
local a, b = arrive(101), arrive(102)
send(a, "TrialWeapon", { id = "sr_01", token = 7 })
assert(not a.response[2].ok and not a:GetAttribute("VFTrialPrimary"))
vote(a)
send(b, "Deploy", "DeadHarbor")
assert(b.response[1] == "VoteBusy" and not b:GetAttribute("VFDeployReady"))
vote(b)
assert(store:GetAttribute("VFVotes_DeadHarbor") == 2)
leave(b)
now += 15
poll()
assert(store:GetAttribute("VFVotePlayers") == 1 and not store:GetAttribute("VFVoteEnd") and not arena)
local replacement = arrive(103)
vote(replacement)
now += 11
poll()
assert(not arena and not a:GetAttribute("VFDeployReady"))
now += 1
poll()
assert(arena == "DeadHarbor" and mode == "DOMINATION" and store:GetAttribute("VFPvP"))
assert(store:GetAttribute("VFHarborPlayers") == 2 and store:GetAttribute("VFVotePlayers") == 0)
assert(a:GetAttribute("VFTeam") and a:GetAttribute("VFTeam") ~= replacement:GetAttribute("VFTeam"))
assert(not parent.MatchService.CanDamage(a, replacement))
game.RunService.Heartbeat:Fire(shared.GameModeConfig.Timing.LobbyCountdown)
assert(parent.MatchService.CanDamage(a, replacement) and not parent.MatchService.CanDamage(a, a))
local late = arrive(104)
send(late, "Deploy", "DeadHarbor")
assert(store:GetAttribute("VFHarborPlayers") == 3 and late:GetAttribute("VFTeam"))
send(late, "ReturnLobby")
send(a, "ReturnLobby")
assert(not store:GetAttribute("VFPvP") and store:GetAttribute("VFHarborPlayers") == 1)
send(late, "Deploy", "DeadHarbor")
assert(late.response[1] == "VoteBusy" and not late:GetAttribute("VFDeployReady"))
send(replacement, "ReturnLobby")
assert(not arena and store:GetAttribute("VFHarborPlayers") == 0)
assert(not a:GetAttribute("VFTeam") and not replacement:GetAttribute("VFTeam"))
parent.MatchService.Stop()
parent.MenuService.Stop()
print(
	"Non-Studio server simulation passed: ballot, disconnect, replacement, active Domination, late join, solo guard, return"
)
