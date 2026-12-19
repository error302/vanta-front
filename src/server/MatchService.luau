--!strict
-- Minimal server-authoritative TDM lifecycle for Dead Harbor.
-- Teams/scores/phase are owned here; no client outcome authority.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local MatchRules = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("MatchRules"))

local MatchService = {}
MatchService.Name = "MatchService"

local connections: { RBXScriptConnection } = {}
local state = MatchRules.New()
local config = MatchRules.DefaultConfig()
local active = false
local accumulator = 0

local function isDeadHarbor(): boolean
	return ReplicatedStorage:GetAttribute("VFMap") == "DeadHarbor"
end

local function publish()
	ReplicatedStorage:SetAttribute("VFMatchPhase", state.Phase)
	ReplicatedStorage:SetAttribute("VFMatchClock", math.ceil(math.max(0, state.Clock)))
	ReplicatedStorage:SetAttribute("VFScoreLumen", state.Scores.Lumen)
	ReplicatedStorage:SetAttribute("VFScoreVanta", state.Scores.Vanta)
	ReplicatedStorage:SetAttribute("VFMatchWinner", if state.Result then state.Result.Winner else "")
end

local function syncPlayers()
	if not isDeadHarbor() then
		return
	end
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("VFDeployReady") == "DeadHarbor" then
			local team = MatchRules.AssignTeam(state, player.UserId)
			player:SetAttribute("VFTeam", team)
		else
			MatchRules.RemovePlayer(state, player.UserId)
			player:SetAttribute("VFTeam", nil)
		end
	end
end

local function startIfReady()
	if state.Phase ~= "Waiting" then
		return
	end
	syncPlayers()
	MatchRules.StartCountdown(state, config)
	publish()
end

function MatchService.Start(_kernel)
	if not isDeadHarbor() then
		active = false
		ReplicatedStorage:SetAttribute("VFMatchPhase", "Disabled")
		return
	end
	active = true
	MatchRules.Reset(state)
	publish()

	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player)
			MatchRules.RemovePlayer(state, player.UserId)
			player:SetAttribute("VFTeam", nil)
			publish()
		end)
	)

	table.insert(
		connections,
		Players.PlayerAdded:Connect(function(player)
			player:GetAttributeChangedSignal("VFDeployReady"):Connect(function()
				syncPlayers()
				startIfReady()
			end)
		end)
	)

	for _, player in Players:GetPlayers() do
		table.insert(
			connections,
			player:GetAttributeChangedSignal("VFDeployReady"):Connect(function()
				syncPlayers()
				startIfReady()
			end)
		)
		syncPlayers()
	end
	startIfReady()

	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt)
			if not active then
				return
			end
			accumulator += dt
			if accumulator < 0.2 then
				return
			end
			local step = accumulator
			accumulator = 0
			local beforePhase = state.Phase
			local beforeClock = math.ceil(math.max(0, state.Clock))
			MatchRules.Tick(state, step, config)
			local clock = math.ceil(math.max(0, state.Clock))
			if state.Phase ~= beforePhase or clock ~= beforeClock then
				publish()
			end
			-- Results are held until the next deploy cycle/server restart.
		end)
	)
end

function MatchService.Stop(_kernel)
	active = false
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	MatchRules.Reset(state)
	ReplicatedStorage:SetAttribute("VFMatchPhase", "Disabled")
	ReplicatedStorage:SetAttribute("VFMatchWinner", "")
end

-- Server-only hook for future kill/objective wiring.
function MatchService.AddScore(team: string, amount: number): boolean
	if not active or (team ~= "Lumen" and team ~= "Vanta") then
		return false
	end
	local ok = MatchRules.AddScore(state, team :: MatchRules.Team, amount, config)
	if ok then
		publish()
	end
	return ok
end

function MatchService.State()
	return state
end

return MatchService
