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
local pvp = false
local round = 0
local resultsTime = 0
local watchers: { [Player]: RBXScriptConnection } = {}

local function isDeadHarbor(): boolean
	return ReplicatedStorage:GetAttribute("VFMap") == "DeadHarbor"
end

local function publish()
	ReplicatedStorage:SetAttribute("VFPvP", pvp)
	ReplicatedStorage:SetAttribute("VFMatchPhase", state.Phase)
	ReplicatedStorage:SetAttribute("VFMatchClock", math.ceil(math.max(0, state.Clock)))
	ReplicatedStorage:SetAttribute("VFScoreLimit", config.ScoreLimit)
	ReplicatedStorage:SetAttribute("VFScoreLumen", state.Scores.Lumen)
	ReplicatedStorage:SetAttribute("VFScoreVanta", state.Scores.Vanta)
	ReplicatedStorage:SetAttribute("VFMatchWinner", if state.Result then state.Result.Winner else "")
end

local function restart()
	round += 1
	resultsTime = 0
	accumulator = 0
	MatchRules.Reset(state)
	MatchRules.StartCountdown(state, config)
	publish()
end

local function syncPlayers(leaving: Player?)
	if not active then
		return
	end
	local roster = {}
	for _, player in Players:GetPlayers() do
		if player ~= leaving and player:GetAttribute("VFDeployReady") == "DeadHarbor" then
			table.insert(roster, player)
		else
			MatchRules.RemovePlayer(state, player.UserId)
			player:SetAttribute("VFTeam", nil)
		end
	end
	if leaving then
		MatchRules.RemovePlayer(state, leaving.UserId)
	end
	for _, player in roster do
		MatchRules.AssignTeam(state, player.UserId)
	end
	-- If one entire side left, re-seed rather than continue a one-sided round.
	local rebalance = #roster >= 2
		and (MatchRules.TeamCount(state, "Lumen") == 0 or MatchRules.TeamCount(state, "Vanta") == 0)
	if rebalance then
		table.clear(state.Players)
	end
	for _, player in roster do
		player:SetAttribute("VFTeam", MatchRules.AssignTeam(state, player.UserId))
	end
	local nextPvP = #roster >= 2
	if nextPvP ~= pvp or rebalance or #roster == 0 or state.Phase == "Waiting" then
		pvp = nextPvP
		restart()
	end
end

function MatchService.Round(): number
	return round
end

function MatchService.IsPvP(): boolean
	return pvp
end

function MatchService.Spawn(player: Player): CFrame?
	local team = state.Players[player.UserId]
	if not team or not pvp then
		return nil
	end
	local slot = 1
	for id, other in state.Players do
		if other == team and id < player.UserId then
			slot += 1
		end
	end
	local x, z, forward = MatchRules.Spawn(team, slot)
	local pos = Vector3.new(x, 4, z)
	return CFrame.lookAt(pos, pos + Vector3.new(0, 0, forward))
end

function MatchService.CanDamage(player: Player, victim: Player): boolean
	return active
		and pvp
		and player:GetAttribute("VFDeployReady") == "DeadHarbor"
		and victim:GetAttribute("VFDeployReady") == "DeadHarbor"
		and MatchRules.CanDamage(state, player.UserId, victim.UserId)
end

function MatchService.Start(_kernel)
	if not isDeadHarbor() then
		active = false
		ReplicatedStorage:SetAttribute("VFMatchPhase", "Disabled")
		return
	end
	active = true
	state = MatchRules.New()
	pvp = false

	local function watch(player: Player)
		watchers[player] = player:GetAttributeChangedSignal("VFDeployReady"):Connect(function()
			syncPlayers(nil)
		end)
	end
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(player)
			local connection = watchers[player]
			if connection then
				connection:Disconnect()
			end
			watchers[player] = nil
			syncPlayers(player)
		end)
	)
	table.insert(connections, Players.PlayerAdded:Connect(watch))
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	syncPlayers(nil)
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
			if state.Phase == "Results" then
				resultsTime += step
				if resultsTime >= config.ResultsSeconds then
					restart()
				end
			end
		end)
	)
end

function MatchService.Stop(_kernel)
	active = false
	for _, c in connections do
		c:Disconnect()
	end
	table.clear(connections)
	for _, c in watchers do
		c:Disconnect()
	end
	table.clear(watchers)
	pvp = false
	ReplicatedStorage:SetAttribute("VFPvP", false)
	MatchRules.Reset(state)
	ReplicatedStorage:SetAttribute("VFMatchPhase", "Disabled")
	ReplicatedStorage:SetAttribute("VFMatchWinner", "")
end

-- Called only after a confirmed server elimination.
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
