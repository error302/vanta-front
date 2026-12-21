--!strict
-- Pure TDM match rules for Dead Harbor. No Roblox services: Lune-testable.

local MatchRules = {}

export type Team = "Lumen" | "Vanta"
export type Phase = "Waiting" | "Countdown" | "Active" | "Results"

export type Config = {
	CountdownSeconds: number,
	DurationSeconds: number,
	ResultsSeconds: number,
	ScoreLimit: number,
	MinPlayersToStart: number,
	TeamSize: number,
}

export type State = {
	Phase: Phase,
	Clock: number,
	Scores: { [Team]: number },
	Players: { [number]: Team },
	Result: { Winner: Team | "Draw", Reason: string }?,
}

MatchRules.Teams = { "Lumen", "Vanta" } :: { Team }

function MatchRules.DefaultConfig(): Config
	return {
		CountdownSeconds = 15,
		DurationSeconds = 480,
		ResultsSeconds = 10,
		ScoreLimit = 75,
		MinPlayersToStart = 1,
		TeamSize = 6,
	}
end

function MatchRules.New(): State
	return {
		Phase = "Waiting",
		Clock = 0,
		Scores = { Lumen = 0, Vanta = 0 },
		Players = {},
		Result = nil,
	}
end

function MatchRules.OtherTeam(team: Team): Team
	return if team == "Lumen" then "Vanta" else "Lumen"
end

function MatchRules.TeamCount(state: State, team: Team): number
	local n = 0
	for _, t in state.Players do
		if t == team then
			n += 1
		end
	end
	return n
end

function MatchRules.AssignTeam(state: State, userId: number): Team?
	if state.Players[userId] then
		return state.Players[userId]
	end
	local lumen = MatchRules.TeamCount(state, "Lumen")
	local vanta = MatchRules.TeamCount(state, "Vanta")
	local team: Team = if lumen <= vanta then "Lumen" else "Vanta"
	state.Players[userId] = team
	return team
end

function MatchRules.RemovePlayer(state: State, userId: number)
	state.Players[userId] = nil
end

function MatchRules.CanDamage(state: State, shooter: number, victim: number): boolean
	local from, to = state.Players[shooter], state.Players[victim]
	return state.Phase == "Active" and from ~= nil and to ~= nil and from ~= to
end

-- Spread teammates across the open quay. First arrivals face the same lane.
function MatchRules.Spawn(team: Team, slot: number): (number, number, number)
	local side = if team == "Lumen" then 1 else -1
	local i = (slot - 1) % 6
	return 55 + ({ 0, 5, -5 })[i % 3 + 1], side * (20 + math.floor(i / 3) * 5), -side
end

function MatchRules.PlayerCount(state: State): number
	local n = 0
	for _ in state.Players do
		n += 1
	end
	return n
end

local function finish(state: State, winner: Team | "Draw", reason: string)
	state.Phase = "Results"
	state.Clock = 0
	state.Result = { Winner = winner, Reason = reason }
end

function MatchRules.StartCountdown(state: State, config: Config)
	if state.Phase ~= "Waiting" then
		return false
	end
	if MatchRules.PlayerCount(state) < config.MinPlayersToStart then
		return false
	end
	state.Phase = "Countdown"
	state.Clock = config.CountdownSeconds
	state.Result = nil
	return true
end

function MatchRules.AddScore(state: State, team: Team, amount: number, config: Config): boolean
	if state.Phase ~= "Active" then
		return false
	end
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 then
		return false
	end
	if team ~= "Lumen" and team ~= "Vanta" then
		return false
	end
	state.Scores[team] = (state.Scores[team] or 0) + amount
	if state.Scores[team] >= config.ScoreLimit then
		finish(state, team, "ScoreLimit")
	end
	return true
end

function MatchRules.WinnerByScore(state: State): Team | "Draw"
	local l = state.Scores.Lumen or 0
	local v = state.Scores.Vanta or 0
	if l > v then
		return "Lumen"
	end
	if v > l then
		return "Vanta"
	end
	return "Draw"
end

function MatchRules.Tick(state: State, dt: number, config: Config)
	if type(dt) ~= "number" or dt ~= dt or dt < 0 then
		return
	end
	if state.Phase == "Countdown" then
		state.Clock -= dt
		if state.Clock <= 0 then
			state.Phase = "Active"
			state.Clock = config.DurationSeconds
			state.Scores.Lumen = 0
			state.Scores.Vanta = 0
		end
		return
	end
	if state.Phase == "Active" then
		state.Clock -= dt
		if state.Clock <= 0 then
			state.Clock = 0
			finish(state, MatchRules.WinnerByScore(state), "Time")
		end
		return
	end
end

function MatchRules.Reset(state: State)
	state.Phase = "Waiting"
	state.Clock = 0
	state.Scores.Lumen = 0
	state.Scores.Vanta = 0
	state.Result = nil
end

return MatchRules
