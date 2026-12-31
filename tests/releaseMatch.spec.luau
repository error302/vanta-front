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
world:SetAttribute("VFStandardKitOnly", true)
local guid = 0
local game = {
	HttpService = {
		GenerateGUID = function()
			guid += 1
			return "test-" .. guid
		end,
	},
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
shared.UtilityCatalog = require("../src/shared/UtilityCatalog")
shared.FieldKit = require("../src/shared/FieldKit")
shared.RewardSelection = require("../src/shared/RewardSelection")
shared.MatchRules = require("../src/shared/MatchRules")
shared.GameModeConfig = require("../src/shared/GameModeConfig")
shared.MapRotationConfig = require("../src/shared/MapRotationConfig")
local arena, mode
local testOccupancy
local dirty, profiles = {}, {}
local function noop() end
local parent = {
	MapBallot = require("../src/server/MapBallot"),
	ModeEngine = require("../src/server/ModeEngine"),
	ProfileStore = {
		Load = function(player)
			profiles[player] = shared.ProfileSchema.New()
			return profiles[player]
		end,
		MarkDirty = function(player)
			dirty[player] = (dirty[player] or 0) + 1
		end,
		Save = noop,
		AwardState = function() return "SessionOnly" end,
		Release = noop,
		BindShutdown = noop,
	},
	MatchArena = {
		forget = noop,
		spawn = function()
			return rb.CFrame.new(), 1
		end,
		occupancy = function()
			return testOccupancy or { { team = "" }, { team = "" }, { team = "" } }
		end,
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
			return assert(m, "expected fixture dependency")
		end,
		{ Parent = parent },
		world,
		{
			new = function(k)
				assert(k == "RemoteEvent", "only remote events should be created")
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
	p.PlayerGui = object()
	table.insert(roster, p)
	players.PlayerAdded:Fire(p)
	assert(p:GetAttribute("VFQueue") == "idle", "new player enters idle")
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
	assert(p:GetAttribute("VFQueue") == "queued", "vote joins the local queue")
	send(p, "MapVote", { id = p:GetAttribute("VFVoteId"), map = "DeadHarbor" })
end
assert(store:GetAttribute("VFLocalQueue") and not store:GetAttribute("VFMatchmakingEnabled"), "public matchmaking stays off")
local a, b = arrive(101), arrive(102)
local order = { "shield_relay", "signal_sweep", "relay_drone" }
local defaults = shared.RewardSelection.Default()
local function checkOrder(ok)
	assert(a.response[1] == "RewardSelection" and a.response[2].ok == ok, "server acknowledgment")
	assert(table.concat(a.response[2].selected, ",") == table.concat(order, ","), "confirmed slots")
	assert(a:GetAttribute("VFRewardSlots") == table.concat(order, ","), "replicated order")
	assert(table.concat(profiles[a].rewardSlots, ",") == table.concat(order, ","), "profile order")
end
assert(a:GetAttribute("VFRewardSlots") == table.concat(defaults, ","), "default order")
local initial = dirty[a] or 0
send(a, "SetRewards", table.clone(order))
checkOrder(true)
send(a, "SetRewards", order)
checkOrder(true)
for _, invalid in { true, "all", { order[1], order[2] }, { order[1], order[1], order[3] },
	{ order[1], order[2], "haven_beacon" }, { [1] = order[1], [2] = order[2], [3] = order[3], score = 900 } } do
	send(a, "SetRewards", invalid)
	checkOrder(false)
end
assert(dirty[a] == initial + 1 and b:GetAttribute("VFRewardSlots") == table.concat(defaults, ","), "change only on accepted edit")
assert(a:GetAttribute("VFUtility") == "Smoke", "legacy default equipment")
send(a, "SetUtility", "RepairPatch")
assert(a.response[2].ok and a:GetAttribute("VFUtility") == "RepairPatch" and profiles[a].equipped.Utility == "RepairPatch", "accepted utility is saved and replicated")
assert(shared.ProfileSchema.Sanitize(profiles[a]).equipped.Utility == "RepairPatch", "selected utility survives save")
send(a, "SetUtility", "invalid")
assert(not a.response[2].ok and a:GetAttribute("VFUtility") == "RepairPatch", "invalid utility does not replace equipped choice")
send(a, "SetUtility", "Smoke")
assert(a.response[2].ok and a:GetAttribute("VFUtility") == "Smoke", "smoke utility restored")
-- A deliberately selected, existing alternate arena is exploration only.
local previousAdmission
for _, map in {"Gridshift", "SectorZero", "TheGrid", "BlackoutPier"} do
	send(a, "ExploreMap", map)
	assert(a:GetAttribute("VFDeployReady") == "DeadHarbor" and a:GetAttribute("VFExploreMap") == map, "exploration uses the chosen arena")
	local admission = a:GetAttribute("VFDeploymentId")
	assert(type(admission) == "string" and admission ~= previousAdmission, "new admission has unique identity")
	a:SetAttribute("VFDeployedAt", now + 1)
	assert(a:GetAttribute("VFDeploymentId") == admission, "respawn's timestamp cannot alter admission identity")
	previousAdmission = admission
	send(a, "SetRewards", defaults)
	checkOrder(false)
	assert(arena == map and mode == "EXPLORE" and not store:GetAttribute("VFPvP"), "selected solo arena is staged")
	send(a, "SetUtility", "RepairPatch")
	assert(not a.response[2].ok and a:GetAttribute("VFUtility") == "Smoke", "no mid-session utility swap")
	assert(parent.MatchService.Spawn(a), "selected arena can supply a spawn")
	send(b, "Queue", "TDM")
	assert(b.response[1] == "VoteBusy" and not b:GetAttribute("VFDeployReady"), "exploration reserves the arena")
	send(b, "Deploy", "DeadHarbor")
	assert(b.response[1] == "VoteBusy" and not b:GetAttribute("VFDeployReady"), "direct Harbor cannot displace explorer")
	assert(arena == map and a:GetAttribute("VFExploreMap") == map, "another client cannot switch active map")
	send(b, "ExploreMap", "Gridshift")
	assert(not b:GetAttribute("VFDeployReady"), "second explorer cannot replace the arena")
	send(a, "ReturnLobby")
	assert(not arena and not a:GetAttribute("VFExploreMap") and not a:GetAttribute("VFDeployReady"), "explore returns and releases arena")
end
local explorer = arrive(105)
send(explorer, "ExploreMap", "TheGrid")
assert(arena == "TheGrid", "explorer enters the chosen map")
leave(explorer)
assert(not arena and store:GetAttribute("VFHarborPlayers") == 0, "disconnected explorer releases arena")
assert(store:GetAttribute("VFNextMap") == "DeadHarbor", "abandoned exploration does not advance completed-game rotation")
send(a, "ExploreMap", "invalid")
assert(not a:GetAttribute("VFDeployReady"), "unknown map rejected")
send(a, "ExploreMap", "DeadHarbor")
assert(not a:GetAttribute("VFDeployReady"), "Harbor has its own actual solo mission")
assert(a.PlayerGui:GetAttribute("VFOwnedOperators") == "" and a:GetAttribute("VFOwnedOperators") == nil, "earned roster is private to the owner")
assert(a:GetAttribute("VFOperator") == "op_zero", "starter outfit selected")
a.PlayerGui:SetAttribute("VFOwnedOperators", "op_echo")
send(a, "SetOperator", "op_echo")
assert(a:GetAttribute("VFOperator") == "op_zero", "display cannot change server ownership")
a.PlayerGui:SetAttribute("VFOwnedOperators", "")
send(a, "TrialWeapon", { id = "sr_01", token = 7 })
assert(not a.response[2].ok and not a:GetAttribute("VFTrialPrimary"), "invalid trial not applied")
vote(a)
local expiredVote = a:GetAttribute("VFVoteId")
send(a, "SetRewards", defaults)
checkOrder(false)
assert(type(expiredVote) == "number", "save actual initial ballot ID")
send(a, "SetUtility", "RepairPatch")
assert(not a.response[2].ok and a:GetAttribute("VFUtility") == "Smoke", "no utility swap while queued")
send(b, "ExploreMap", "SectorZero")
assert(not b:GetAttribute("VFDeployReady") and store:GetAttribute("VFVotePlayers") == 1, "explore cannot bypass open ballot")
send(b, "Deploy", "DeadHarbor")
assert(b.response[1] == "VoteBusy" and not b:GetAttribute("VFDeployReady"), "active vote prevents direct deployment")
vote(b)
assert(store:GetAttribute("VFVotes_DeadHarbor") == 2, "both votes counted")
leave(b)
now += 15
poll()
assert(store:GetAttribute("VFVotePlayers") == 1 and not store:GetAttribute("VFVoteEnd") and not arena, "departure cancels the ballot deadline")
local replacement = arrive(103)
vote(replacement)
now += 11
poll()
assert(not arena and not a:GetAttribute("VFDeployReady"), "wait for the full countdown")
now += 1
poll()
assert(arena == "DeadHarbor" and mode == "DOMINATION" and store:GetAttribute("VFPvP"), "replacement ballot starts Domination")
send(a, "SetOperator", "op_nova")
assert(a:GetAttribute("VFOperator") == "op_zero", "cannot change outfits during deployment")
assert(store:GetAttribute("VFHarborPlayers") == 2 and store:GetAttribute("VFVotePlayers") == 0, "ballot membership clears at launch")
assert(a:GetAttribute("VFTeam") and a:GetAttribute("VFTeam") ~= replacement:GetAttribute("VFTeam"), "small teams are balanced")
assert(not parent.MatchService.CanDamage(a, replacement), "no damage during countdown")
game.RunService.Heartbeat:Fire(shared.GameModeConfig.Timing.LobbyCountdown)
assert(parent.MatchService.CanDamage(a, replacement) and not parent.MatchService.CanDamage(a, a), "only active opposing players can score")
assert(parent.MatchService.Spawn(a) and parent.MatchService.Spawn(replacement), "both initial participants spawn")
-- A departure during an active match frees the slot without awarding a
-- result or disturbing the surviving pair.
local quitter = arrive(106)
send(quitter, "JoinLive", -1)
assert(not quitter:GetAttribute("VFDeployReady"), "stale active match refused")
send(quitter, "JoinLive", store:GetAttribute("VFSession"))
assert(store:GetAttribute("VFHarborPlayers") == 3 and quitter:GetAttribute("VFTeam"), "active match admits a joiner")
leave(quitter)
assert(store:GetAttribute("VFHarborPlayers") == 2, "active departure frees the slot")
assert(store:GetAttribute("VFPvP") and parent.MatchService.CanDamage(a, replacement), "active match survives one departure")
assert(profiles[quitter].matches == 0, "departing participant is not granted a result")
local late = arrive(104)
send(late, "Deploy", "DeadHarbor")
assert(store:GetAttribute("VFHarborPlayers") == 3 and late:GetAttribute("VFTeam"), "late join is assigned a team")
send(late, "ReturnLobby")
send(a, "ReturnLobby")
assert(not store:GetAttribute("VFPvP") and store:GetAttribute("VFHarborPlayers") == 1, "one remaining player disables PvP")
send(late, "Deploy", "DeadHarbor")
assert(late.response[1] == "VoteBusy" and not late:GetAttribute("VFDeployReady"), "late player cannot bypass a ballot")
-- A returned player's retained ballot token cannot vote in a later ballot.
assert(not late:GetAttribute("VFVoteId"), "return clears the ballot token")
send(late, "MapVote", { id = expiredVote, map = "DeadHarbor" })
assert(not late:GetAttribute("VFVoteChoice") and store:GetAttribute("VFVotePlayers") == 0, "stale ballot input is rejected")
send(replacement, "ReturnLobby")
assert(not arena and store:GetAttribute("VFHarborPlayers") == 0, "empty arena is released")
assert(not a:GetAttribute("VFTeam") and not replacement:GetAttribute("VFTeam"), "team assignments clear")
-- An abandoned match and solo time cannot count. The next ballot must
-- finish on the server before career matches and the saved profile change.
assert(profiles[a].matches == 0 and profiles[replacement].matches == 0, "aborted matches do not count")
vote(a)
vote(replacement)
now += 12
poll()
game.RunService.Heartbeat:Fire(shared.GameModeConfig.Timing.LobbyCountdown)
assert(parent.MatchService.Spawn(a) and parent.MatchService.Spawn(replacement), "both players spawn after the new ballot")
send(late, "Deploy", "DeadHarbor")
assert(parent.MatchService.Spawn(late))
send(late, "ReturnLobby")
send(a, "RecordMatch", 999)
assert(profiles[a].matches == 0, "Clients cannot report matches")
-- A validated server hit is meaningful participation; an inactive opponent
-- still gets the old completed-match statistic but no XP.
parent.MenuService.RecordShot(a, true)
local prior = dirty[a] or 0
game.RunService.Heartbeat:Fire(parent.MatchService.State().Clock)
assert(store:GetAttribute("VFMatchPhase") == "Results" and store:GetAttribute("VFMatchWinner") == "Draw", "clock ends in a draw")
assert(a:GetAttribute("VFMatches") == 1 and replacement:GetAttribute("VFMatches") == 1, "both finishers receive one career match")
assert(profiles[late].matches == 0 and profiles[a].xp == 73 and profiles[a].credits == 0, "actual participating draw earns bounded XP; no invented credits")
assert(profiles[replacement].xp == 0 and replacement:GetAttribute("VFLastAwardXP") == 0, "AFK finisher has no XP")
assert(a:GetAttribute("VFXP") == 73 and a:GetAttribute("VFLevel") == 1 and a:GetAttribute("VFLastAwardSaveState") == "SessionOnly", "truthful result and existing rank attributes")
assert(a:GetAttribute("VFLastAwardCompletionXP") == 60 and a:GetAttribute("VFLastAwardParticipationXP") == 3 and a:GetAttribute("VFLastAwardOutcomeXP") == 10, "XP receipt preserves the completion, activity and outcome split")
local awardedId = a:GetAttribute("VFLastAwardId")
assert(not parent.MenuService.RecordMatch(a, awardedId, "DOMINATION", "Draw", 1, 0, 0), "duplicate receipt rejected")
send(a, "RecordMatch", {key="match_forged", xp=9999})
assert(profiles[a].xp == 73 and profiles[a].matches == 1, "client remote cannot forge progression")
game.RunService.Heartbeat:Fire(1)
game.RunService.Heartbeat:Fire(shared.GameModeConfig.Timing.PostMatchResults)
assert(profiles[a].matches == 1 and dirty[a] == prior + 1, "result polling cannot count twice")
assert(not a:GetAttribute("VFDeployReady") and store:GetAttribute("VFMatchPhase") == "Waiting", "results return the roster to waiting")
assert(store:GetAttribute("VFNextMap") == "Gridshift", "completed Dead Harbor advances next-map suggestion")
send(a, "Queue", "DOMINATION")
send(replacement, "Queue", "DOMINATION")
assert(a:GetAttribute("VFVoteId") ~= expiredVote, "new ballot has a different ID")
send(a, "MapVote", { id = expiredVote, map = "DeadHarbor" })
assert(not a:GetAttribute("VFVoteChoice") and store:GetAttribute("VFVotes_DeadHarbor") == 0, "expired ballot cannot vote in a live rematch")
now += 12
poll()
assert(arena == "Gridshift", "no-vote follow-up uses the suggested next map without a double advance")
assert(
	store:GetAttribute("VFScoreLumen") == 0 and store:GetAttribute("VFScoreVanta") == 0,
	"follow-up match starts from reset scores"
)
assert(
	a:GetAttribute("VFTeam") and replacement:GetAttribute("VFTeam") and a:GetAttribute("VFTeam") ~= replacement:GetAttribute("VFTeam"),
	"follow-up match rebalances opposing teams"
)
assert(store:GetAttribute("VFVotePlayers") == 0 and store:GetAttribute("VFHarborPlayers") == 2, "no ballot or slot residue across matches")
-- Objective-only participation is scored from actual engine capture and
-- arena occupancy, with no accepted hit or client career mutation in this match.
game.RunService.Heartbeat:Fire(shared.GameModeConfig.Timing.LobbyCountdown)
assert(parent.MatchService.Spawn(a) and parent.MatchService.Spawn(replacement), "rematch spawn")
a.Character = object()
a.Character.FindFirstChildOfClass = function()
	return nil
end
local ally = a:GetAttribute("VFTeam")
testOccupancy = { { team = ally, members = { [a.UserId] = true } }, { team = "" }, { team = "" } }
game.RunService.Heartbeat:Fire(8.2)
assert(a.Character:GetAttribute("VFFlagCaptures") == 1, "real Domination capture")
parent.MatchService.State().Clock = 1
game.RunService.Heartbeat:Fire(1.1)
assert(store:GetAttribute("VFMatchPhase") == "Results" and a:GetAttribute("VFLastAwardObjectiveXP") == 30, "objective-only result earns XP")
assert(a:GetAttribute("VFLastAwardId") ~= awardedId and profiles[a].matches == 2 and profiles[a].xp > 73, "rematch unique receipt; rank progresses")
assert(profiles[replacement].matches == 2 and profiles[replacement].xp == 0, "second AFK completion still earns no XP")
testOccupancy = nil
game.RunService.Heartbeat:Fire(shared.GameModeConfig.Timing.PostMatchResults)
for _, invalid in { 0, 64, -1, 1.5 } do
	send(a, "Queue", invalid)
	assert(not a:GetAttribute("VFVoteId"), "invalid mode mask refused")
end
send(a, "Queue", 7)
assert(not store:GetAttribute("VFVoteEnd") and profiles[a].settings.VFQuickModes == 7, "filter persists before a second player")
send(replacement, "Queue", 8)
assert(not replacement:GetAttribute("VFVoteId"), "disjoint modes refused")
a.PartyId, replacement.PartyId, late.PartyId = "squad", "squad", "squad"
send(replacement, "Queue", 7)
assert(not store:GetAttribute("VFVoteEnd"), "wait for party")
late.PartyId = ""
poll()
local seen, lastMap = {}, arena
for i = 1, 3 do
	local token = a:GetAttribute("VFVoteId")
	local chosen = store:GetAttribute("VFVoteA")
	assert(token and chosen and chosen ~= lastMap and chosen ~= store:GetAttribute("VFVoteB"), "distinct maps and fresh ballot")
	send(a, "MapVote", { id = token - 1, map = chosen })
	assert(not a:GetAttribute("VFVoteChoice"), "stale vote ignored")
	send(a, "MapVote", { id = token, map = chosen })
	assert(a:GetAttribute("VFVoteChoice") == chosen, "current vote recorded")
	now += 12
	poll()
	assert(arena == chosen and bit32.btest(7, shared.GameModeConfig.Bits[mode]) and not seen[mode], "eligible rotation")
	seen[mode], lastMap = true, arena
	assert(parent.MatchService.Spawn(a) and parent.MatchService.Spawn(replacement), "initial spawn")
	send(a, "Loaded", a:GetAttribute("VFDeploymentId"))
	send(replacement, "Loaded", "stale")
	game.RunService.Heartbeat:Fire(20)
	assert(store:GetAttribute("VFWaitingForLoads") == 1 and not store:GetAttribute("VFStartsAt"), "stale load cannot release countdown")
	send(replacement, "Loaded", replacement:GetAttribute("VFDeploymentId"))
	game.RunService.Heartbeat:Fire(0.2)
	assert(store:GetAttribute("VFStartsAt") == now + 7 and not parent.MatchService.CanDamage(a, replacement), "common deadline and locked scoring")
	now += 7
	game.RunService.Heartbeat:Fire(7)
	assert(store:GetAttribute("VFMatchPhase") == "Active", "active after common deadline")
	assert(parent.MatchService.Spawn(a) and parent.MatchService.Spawn(replacement), "live spawn")
	parent.MenuService.RecordShot(a, true)
	local xp = profiles[a].xp
	parent.MatchService.State().Clock = 1
	game.RunService.Heartbeat:Fire(1.1)
	assert(store:GetAttribute("VFMatchPhase") == "Results" and profiles[a].matches == i + 2, "one match credited")
	local receipt = a:GetAttribute("VFLastAwardId")
	assert(profiles[a].xp > xp and receipt ~= awardedId and profiles[replacement].xp == 0, "unique receipt and participation XP")
	assert(not parent.MenuService.RecordMatch(a, receipt, mode, "Draw", 1, 0, 0), "duplicate Quick Play receipt rejected")
	awardedId = receipt
	game.RunService.Heartbeat:Fire(shared.GameModeConfig.Timing.PostMatchResults)
	assert(store:GetAttribute("VFVotePlayers") == 2 and profiles[a].matches == i + 2, "automatic intermission")
	send(a, "CancelQueue", token)
	send(a, "ReturnLobby")
	assert(
		store:GetAttribute("VFVotePlayers") == 2 and a:GetAttribute("VFQuickActive") == 7,
		"previous ballot and deployment callbacks cannot withdraw the next vote"
	)
end
local leavingVote = a:GetAttribute("VFVoteId")
send(a, "CancelQueue", leavingVote)
send(a, "CancelQueue", leavingVote)
assert(not a:GetAttribute("VFQuickActive") and not store:GetAttribute("VFVoteEnd"), "leave stops countdown")
send(a, "Queue", 7)
now += 12
poll()
assert(parent.MatchService.Spawn(a), "survivor spawns")
send(a, "Loaded", a:GetAttribute("VFDeploymentId"))
now += 31
game.RunService.Heartbeat:Fire(31)
assert(not arena and not replacement:GetAttribute("VFQuickActive") and a:GetAttribute("VFQueue") == "queued", "failed client dropped")
send(a, "CancelQueue", a:GetAttribute("VFVoteId"))
assert(store:GetAttribute("VFVotePlayers") == 0 and profiles[a].matches == 5, "no stale queue or awards")
print("Three Quick Play rounds, party wait, selection, readiness, receipts, timeout and leave passed")
parent.MatchService.Stop()
parent.MenuService.Stop()
print(
	"Non-Studio server simulation passed: ballot, disconnect, replacement, active Domination, late join, solo guard, return"
)
