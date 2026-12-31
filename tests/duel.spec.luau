-- Run production server lifecycle and damage with synthetic players and a controlled clock.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local rules = require("../src/shared/MatchRules")
local apply = require("../src/server/DuelDamage")
local function signal()
	local s = {}
	function s:Connect(cb)
		self.fire = cb
		return {
			Disconnect = function()
				self.fire = nil
			end,
		}
	end
	return s
end
local function participant(id)
	local p = { UserId = id, changed = signal() }
	function p:GetAttribute(k)
		return self[k]
	end
	function p:SetAttribute(k, v)
		self[k] = v
	end
	function p:GetAttributeChangedSignal()
		return self.changed
	end
	function p:deploy(map)
		self.VFDeployReady = map
		self.changed.fire()
	end
	p.Character = {
		FindFirstChildOfClass = function()
			return nil
		end,
		owner = p,
		IsA = function(_, c)
			return c == "Model"
		end,
		GetAttribute = p.GetAttribute,
		SetAttribute = p.SetAttribute,
	}
	return p
end
local a, b, c = participant(1), participant(2), participant(3)
local roster = { a, b, c }
local services = {
	Players = {
		GetPlayers = function()
			return roster
		end,
		PlayerRemoving = signal(),
		PlayerAdded = signal(),
		GetPlayerFromCharacter = function(_, m)
			return m.owner
		end,
	},
	ReplicatedStorage = {
		VFMap = "DeadHarbor",
		SetAttribute = a.SetAttribute,
		GetAttribute = a.GetAttribute,
		WaitForChild = function(self)
			return self
		end,
	},
	RunService = { Heartbeat = signal() },
}
local rs = services.ReplicatedStorage
local beat = services.RunService.Heartbeat
local arena = {
	clear = function() end,
	forget = function() end,
	build = function() end,
	occupancy = function()
		return {}
	end,
	spawn = function(team)
		return rb.CFrame.new(0, 4, if team == "Lumen" then 76 else -76)
	end,
}
local rotated = 0
local completed = {}
rs.shared = { MatchRules = rules, GameModeConfig = require("../src/shared/GameModeConfig") }
local parent = {
	MatchArena = arena,
	HarborOpponents = {
		Threats = function()
			return {}
		end,
	},
	ModeEngine = require("../src/server/ModeEngine"),
	MenuService = {
		NewMatchKey = function() return "match_duel" end,
		CareerHits = function() return 0 end,
		RecordMatch = function(player)
			completed[player] = (completed[player] or 0) + 1
		end,
		Continue = function() end,
		Rotate = function()
			rotated += 1
		end,
	},
}
local match = luau.load(
	"return function(game, require, script)\n" .. fs.readFile("src/server/MatchService.luau") .. "\nend"
)()({
	GetService = function(_, k)
		return services[k]
	end,
}, function(m)
	return m
end, { Parent = parent })
match.Start()
assert(rs.VFMatchPhase == "Waiting" and not rs.VFPvP, "Starts waiting")
a:deploy("DeadHarbor")
b:deploy("TrainingFacility")
beat.fire(5)
assert(rs.VFMatchPhase == "Active" and not rs.VFPvP and b.VFTeam == nil, "Practice excluded")
assert(not match.AddScore(a.VFTeam, 3), "Solo cannot affect team points")
b:deploy("DeadHarbor")
assert(
	rs.VFPvP and a.VFTeam ~= b.VFTeam and rs.VFScoreLumen == 0 and not match.CanDamage(a, b),
	"Team countdown resets score"
)
assert(match.Spawn(a).Position.Z == 76 and match.Spawn(b).Position.Z == -76, "Opposed spawns")
beat.fire(15)
assert(match.Spawn(a) and match.Spawn(b), "Both players enter active play")
c:deploy("DeadHarbor")
assert(match.CanDamage(a, b) and not match.CanDamage(a, a) and not match.CanDamage(a, c), "Hostile players only")
local sessions = {}
local function body(p)
	local h = { Health = 100, Parent = p.Character }
	function h:TakeDamage(n)
		self.Health = math.max(0, self.Health - n)
	end
	sessions[p] = { body = h, shieldUntil = 3, round = match.Round() }
	return h
end
local target = body(b)
body(c)
local function hit(p, now)
	return apply(services.Players, match, sessions, a, { Parent = p.Character }, now)
end
assert(not hit(b, 2) and not hit(c, 5), "Shield and team protection")
assert(not apply(services.Players, match, sessions, a, { Parent = {
	IsA = function()
		return false
	end,
} }, 5), "Props cannot take damage")
for i = 1, 5 do
	local accepted, victim = hit(b, 5)
	assert(accepted, "Enemy body takes damage")
	assert(victim == (if i == 5 then b else nil), "Death review is only emitted for a confirmed elimination")
end
local _, duplicateVictim = hit(b, 6)
assert(duplicateVictim == nil, "A downed character cannot receive a duplicate death review")
assert(
	not hit(b, 6) and target.Health == 0 and rs.VFScoreLumen == 1 and a.Character.VFPracticeDowns == 1,
	"Single elimination credit"
)
local replacement = body(b)
assert(not hit(b, 1) and hit(b, 4) and replacement.Health == 80, "Respawn shield expires")
local defender = body(b)
local function strike(p, now)
	return apply(services.Players, match, sessions, a, { Parent = p.Character }, now, 100, true)
end
assert(not strike(b, 2) and not strike(c, 5) and defender.Health == 100, "Protected targets stay protected")
local accepted, victim = strike(b, 5)
assert(accepted and victim == b and defender.Health == 0, "One confirmed melee eliminates")
assert(not strike(b, 5) and rs.VFScoreLumen == 2 and a.Character.VFPracticeDowns == 2, "One melee credit")
assert(match.AddScore(a.VFTeam, 73), "Limit reached")
assert(rs.VFMatchPhase == "Results" and rs.VFMatchWinner == a.VFTeam and not hit(b, 7), "Results deny damage")
assert(completed[a] == 1 and completed[b] == 1 and not completed[c], "Exclude unspawned players")
beat.fire(9)
assert(completed[a] == 1 and completed[b] == 1, "Repeated results do not double-count")
assert(rs.VFMatchPhase == "Results" and rotated == 0, "Scoreboard must stay for ten seconds")
beat.fire(1)
assert(rs.VFMatchPhase == "Waiting" and not a.VFDeployReady and not b.VFDeployReady and rotated == 1, "Return to lobby")
a:deploy("DeadHarbor")
b:deploy("DeadHarbor")
c:deploy("DeadHarbor")
beat.fire(15)
assert(not hit(b, 9), "Previous round body is not eligible")
services.Players.PlayerRemoving.fire(b)
assert(a.VFTeam ~= c.VFTeam and rs.VFPvP, "Teams recover on departure")
roster = { a, c }
c:deploy("TrainingFacility")
assert(not rs.VFPvP and not match.CanDamage(a, c) and match.Spawn(a) ~= nil, "Leave restores solo entry")
a:deploy(nil)
assert(rs.VFMatchPhase == "Waiting", "Waiting after all leave")
a.VFPlaylist = "KILL CONFIRMED"
local pickup
arena.tag = function(_, team, fn)
	assert(team == c.VFTeam, "tag team")
	pickup = fn
end
a:deploy("DeadHarbor")
c:deploy("DeadHarbor")
beat.fire(15)
assert(rs.VFMatchMode == "KILL CONFIRMED", "mode admission")
match.Elimination(a, c, rb.Vector3.zero)
assert(rs.VFScoreLumen == 0 and pickup(c) and c.Character.VFTagPoints == 50 and rs.VFScoreLumen == 0, "deny tag")
match.Elimination(a, c, rb.Vector3.zero)
assert(pickup(a) and a.Character.VFTagPoints == 100 and rs.VFScoreLumen == 1, "confirm tag")
a:deploy(nil)
assert(not pickup(a), "duplicate tag")
c:deploy(nil)
a.VFPlaylist = "SEARCH & DESTROY"
a:deploy("DeadHarbor")
c:deploy("DeadHarbor")
beat.fire(15)
match.Elimination(a, c, rb.Vector3.zero)
assert(c.VFOut and not match.CanDamage(a, c) and not match.Spawn(c), "one life lockout")
match.Stop()
assert(rs.VFMatchPhase == "Disabled" and not a.changed.fire, "Listeners disconnected")
print(
	"Duel passed isolated practice, solo-to-team transition, countdown, opponents, spawn protection, elimination, respawn, rematch and leave"
)
