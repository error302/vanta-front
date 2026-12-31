--!strict
-- Modular, server-authoritative multiplayer game mode configurations and state machine helpers.
-- Pure Luau: no Roblox services required, testable in Lune.

export type ModeId = "TDM" | "RELAY" | "DOMINATION" | "KILL CONFIRMED" | "SEARCH & DESTROY" | "FREE FOR ALL"
export type MatchPhase = "LobbyCountdown" | "Active" | "Halftime" | "RoundTransition" | "Results" | "ReturnLobby"

export type ModeSpec = {
	id: ModeId,
	label: string,
	objective: string,
	teamSize: number,
	scoreLimit: number,
	timeLimit: number,
	killPoints: number,
	flipSpawns: boolean,
	zoneInterval: number?,
	zones: { string }?,
	flags: { string }?,
	flagTickSeconds: number?,
	flagCaptureSeconds: number?,
	halftimeScore: number?,
	tagConfirmPoints: number?,
	tagConfirmStreak: number?,
	tagDenyStreak: number?,
	roundsToWin: number?,
	livesPerRound: number?,
	bombFuseSeconds: number?,
	bombPlantSeconds: number?,
	bombDefuseSeconds: number?,
	sites: { string }?,
}

local GameModeConfig = {}

GameModeConfig.Timing = table.freeze({
	LobbyCountdown = 15,
	PostMatchResults = 10,
	Halftime = 8,
	RoundTransition = 4,
})

local MODES: { [string]: ModeSpec } = {
	TDM = table.freeze({
		id = "TDM",
		objective = "Earn 75 eliminations as a team.",
		label = "TEAM DEATHMATCH",
		teamSize = 6,
		scoreLimit = 75,
		timeLimit = 480,
		killPoints = 1,
		flipSpawns = true,
	}),
	RELAY = table.freeze({
		id = "RELAY",
		objective = "Hold the rotating relay to score.",
		label = "HARDPOINT RELAY",
		teamSize = 6,
		scoreLimit = 200,
		timeLimit = 480,
		killPoints = 0,
		flipSpawns = true,
		zoneInterval = 60,
		zones = { "Quay", "Exchange", "North Shed" },
	}),
	DOMINATION = table.freeze({
		id = "DOMINATION",
		objective = "Capture and defend three flags.",
		label = "DOMINATION",
		teamSize = 6,
		scoreLimit = 200,
		timeLimit = 480,
		killPoints = 0,
		flipSpawns = false,
		flags = { "A", "B", "C" },
		flagTickSeconds = 3,
		flagCaptureSeconds = 8,
		halftimeScore = 100,
	}),
	["KILL CONFIRMED"] = table.freeze({
		id = "KILL CONFIRMED",
		objective = "Collect enemy tags to score.",
		label = "KILL CONFIRMED",
		teamSize = 6,
		scoreLimit = 65,
		timeLimit = 480,
		killPoints = 0,
		flipSpawns = true,
		tagConfirmPoints = 1,
		tagConfirmStreak = 100,
		tagDenyStreak = 50,
	}),
	["SEARCH & DESTROY"] = table.freeze({
		id = "SEARCH & DESTROY",
		objective = "Plant or defuse the charge.",
		label = "SEARCH & DESTROY",
		teamSize = 6,
		scoreLimit = 6,
		timeLimit = 120,
		killPoints = 0,
		flipSpawns = false,
		roundsToWin = 6,
		livesPerRound = 1,
		bombFuseSeconds = 45,
		bombPlantSeconds = 5,
		bombDefuseSeconds = 5,
		sites = { "A", "B" },
	}),
	["FREE FOR ALL"] = table.freeze({
		id = "FREE FOR ALL",
		objective = "Be the last player standing.",
		label = "FREE FOR ALL",
		teamSize = 1,
		scoreLimit = 1,
		timeLimit = 480,
		killPoints = 0,
		flipSpawns = false,
		livesPerRound = 1,
	}),
}

GameModeConfig.Order = table.freeze({
	"TDM",
	"RELAY",
	"DOMINATION",
	"KILL CONFIRMED",
	"SEARCH & DESTROY",
	"FREE FOR ALL",
})

-- Persisted bits are stable even if the presentation order changes.
GameModeConfig.Bits = table.freeze({
	TDM = 1,
	RELAY = 2,
	DOMINATION = 4,
	["KILL CONFIRMED"] = 8,
	["SEARCH & DESTROY"] = 16,
	["FREE FOR ALL"] = 32,
})
GameModeConfig.All = 63
function GameModeConfig.ValidFilter(mask: any): boolean
	return type(mask) == "number" and mask >= 1 and mask <= GameModeConfig.All and mask % 1 == 0
end

-- Draw from the least recently played set. A smaller party intersection
-- never adds a mode that somebody explicitly excluded.
function GameModeConfig.Draw(mask: number, recent: { [string]: number }): string?
	local candidates = {}
	local oldest = math.huge
	for _, id in GameModeConfig.Order do
		if bit32.btest(mask, GameModeConfig.Bits[id]) then
			local age = recent[id] or 0
			if age < oldest then
				oldest = age
				table.clear(candidates)
			end
			if age == oldest then
				table.insert(candidates, id)
			end
		end
	end
	return if #candidates > 0 then candidates[math.random(#candidates)] else nil
end

local TRANSITIONS: { [MatchPhase]: { [MatchPhase]: boolean } } = {
	LobbyCountdown = { Active = true, ReturnLobby = true },
	Active = { Halftime = true, RoundTransition = true, Results = true, ReturnLobby = true },
	Halftime = { Active = true, ReturnLobby = true },
	RoundTransition = { Active = true, Results = true, ReturnLobby = true },
	Results = { ReturnLobby = true },
	ReturnLobby = { LobbyCountdown = true },
}

function GameModeConfig.Get(modeId: string?): ModeSpec
	if typeof(modeId) == "string" and MODES[modeId] then
		return MODES[modeId]
	end
	return MODES.TDM
end

function GameModeConfig.CanTransition(fromPhase: MatchPhase, toPhase: MatchPhase): boolean
	local allowed = TRANSITIONS[fromPhase]
	return allowed ~= nil and allowed[toPhase] == true
end

-- Selects the spawn point farthest from the nearest enemy position to prevent spawn-camping.
function GameModeConfig.PickSafeSpawn(spawns: { Vector3 }, enemies: { Vector3 }): Vector3?
	if #spawns == 0 then
		return nil
	end
	if #enemies == 0 then
		return spawns[1]
	end
	local best: Vector3? = nil
	local bestMinDistSq = -1
	for _, spawn in spawns do
		local minDistSq = math.huge
		for _, enemy in enemies do
			local delta = spawn - enemy
			local distSq = delta.X * delta.X + delta.Z * delta.Z
			if distSq < minDistSq then
				minDistSq = distSq
			end
		end
		if minDistSq > bestMinDistSq then
			bestMinDistSq = minDistSq
			best = spawn
		end
	end
	return best
end

return table.freeze(GameModeConfig)
