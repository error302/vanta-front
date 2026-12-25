--!strict
local MatchRules = require("../src/shared/MatchRules")

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

local config = MatchRules.DefaultConfig()
check(config.ScoreLimit == 75, "default score limit")
check(config.DurationSeconds == 480, "default duration")
check(config.TeamSize == 6, "default team size")

local state = MatchRules.New()
check(state.Phase == "Waiting", "starts waiting")
check(state.Scores.Lumen == 0 and state.Scores.Vanta == 0, "scores start at zero")

-- Team assignment balances.
local t1 = MatchRules.AssignTeam(state, 101)
local t2 = MatchRules.AssignTeam(state, 102)
local t3 = MatchRules.AssignTeam(state, 103)
check(t1 == "Lumen", "first player goes to Lumen")
check(t2 == "Vanta", "second player balances to Vanta")
check(t3 == "Lumen", "third player balances to Lumen")
check(MatchRules.AssignTeam(state, 101) == t1, "assignment is stable")
check(MatchRules.PlayerCount(state) == 3, "player count tracks assignments")

-- Countdown/start gate.
local empty = MatchRules.New()
check(MatchRules.StartCountdown(empty, config) == false, "cannot start with no players")
check(empty.Phase == "Waiting", "empty match stays waiting")

check(MatchRules.StartCountdown(state, config) == true, "countdown starts with players")
check(state.Phase == "Countdown", "phase is countdown")
check(state.Clock == config.CountdownSeconds, "countdown clock set")
check(MatchRules.StartCountdown(state, config) == false, "cannot restart countdown mid-match")

-- Countdown -> Active.
MatchRules.Tick(state, 2, config)
check(state.Phase == "Countdown", "still counting down")
check(config.CountdownSeconds == 15 and config.ResultsSeconds == 10, "lobby and post-match durations")
MatchRules.Tick(state, 13, config)
check(state.Phase == "Active", "countdown becomes active")
check(state.Clock == config.DurationSeconds, "active clock set")
check(state.Scores.Lumen == 0 and state.Scores.Vanta == 0, "scores reset on active start")

-- Scoring.
check(MatchRules.AddScore(state, "Lumen", 1, config) == true, "score accepted")
check(state.Scores.Lumen == 1, "lumen score increments")
check(MatchRules.AddScore(state, "Vanta", 2, config) == true, "vanta score accepted")
check(state.Scores.Vanta == 2, "vanta score increments")
check(MatchRules.AddScore(state, "Lumen", 0, config) == false, "zero score rejected")
check(MatchRules.AddScore(state, "Lumen", -1, config) == false, "negative score rejected")
check(MatchRules.AddScore(state, "Lumen", 0 / 0, config) == false, "NaN score rejected")

-- Time end.
local timed = MatchRules.New()
MatchRules.AssignTeam(timed, 1)
MatchRules.StartCountdown(timed, config)
MatchRules.Tick(timed, config.CountdownSeconds, config)
timed.Scores.Lumen = 10
timed.Scores.Vanta = 8
MatchRules.Tick(timed, config.DurationSeconds, config)
check(timed.Phase == "Results", "time ends match")
check(timed.Result ~= nil and timed.Result.Winner == "Lumen", "winner by score")
check(timed.Result ~= nil and timed.Result.Reason == "Time", "time reason")

-- Draw.
local draw = MatchRules.New()
MatchRules.AssignTeam(draw, 1)
MatchRules.StartCountdown(draw, config)
MatchRules.Tick(draw, config.CountdownSeconds, config)
draw.Scores.Lumen = 7
draw.Scores.Vanta = 7
MatchRules.Tick(draw, config.DurationSeconds, config)
check(draw.Result ~= nil and draw.Result.Winner == "Draw", "draw is reported")

-- Score limit.
local limit = MatchRules.New()
MatchRules.AssignTeam(limit, 1)
MatchRules.StartCountdown(limit, config)
MatchRules.Tick(limit, config.CountdownSeconds, config)
check(MatchRules.AddScore(limit, "Vanta", config.ScoreLimit, config) == true, "score limit hit")
check(limit.Phase == "Results", "score limit ends match")
check(limit.Result ~= nil and limit.Result.Winner == "Vanta", "score limit winner")
check(limit.Result ~= nil and limit.Result.Reason == "ScoreLimit", "score limit reason")
check(MatchRules.AddScore(limit, "Lumen", 1, config) == false, "cannot score after results")

-- Remove/reset.
MatchRules.RemovePlayer(state, 101)
check(MatchRules.PlayerCount(state) == 2, "remove player updates count")
MatchRules.Reset(state)
check(state.Phase == "Waiting", "reset returns to waiting")
check(state.Scores.Lumen == 0 and state.Scores.Vanta == 0, "reset clears scores")
check(state.Result == nil, "reset clears result")

-- Invalid dt is ignored.
local before = timed.Clock
MatchRules.Tick(timed, -1, config)
check(timed.Clock == before, "negative dt ignored")
MatchRules.Tick(timed, 0 / 0, config)
check(timed.Clock == before, "NaN dt ignored")

print(`match.spec.luau: {count} checks passed`)
