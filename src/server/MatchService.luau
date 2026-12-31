--!strict
-- Server adapter for team membership, map lifecycle and objective samples.
local Players = game:GetService("Players")
local rs = game:GetService("ReplicatedStorage")
local run = game:GetService("RunService")
local rules = require(rs.shared.MatchRules)
local config = require(rs.shared.GameModeConfig)
local engine = require(script.Parent.ModeEngine)
local arena = require(script.Parent.MatchArena)
local menu = require(script.Parent.MenuService)
local MatchService = { Name = "MatchService" }
local s: any = rules.New()
local watchers: { [Player]: RBXScriptConnection } = {}
local connections: { RBXScriptConnection } = {}
local active, pvp, returning = false, false, false
local round, elapsed = 0, 0
local loadingUntil: number? = nil
local startsAt: number? = nil
local roster: { Player } = {}
local spawned: { [number]: number } = {}
-- Survives a halftime or round transition, but never a new match.
type Contribution = { startingHits: number, eliminations: number, objectives: number }
local participants: { [Player]: Contribution } = {}
local matchKey: string? = nil
local generation = 0
local function objective(player: Player, units: number)
	local progress = participants[player]
	if progress then
		progress.objectives = math.clamp(progress.objectives + units, 0, 12)
	end
end
local function send(key: string, value: any)
	if rs:GetAttribute(key) ~= value then
		rs:SetAttribute(key, value)
	end
end
local function publish()
	send("VFPvP", pvp)
	send("VFMatchMode", if pvp then s.mode.id else "SOLO")
	send("VFMatchClock", math.ceil(math.max(0, s.Clock) - 1e-6))
	send("VFScoreLimit", if pvp then s.mode.scoreLimit else 75)
	send("VFScoreLumen", s.Scores.Lumen)
	send("VFScoreVanta", s.Scores.Vanta)
	send("VFMatchWinner", if s.Result then s.Result.Winner else "")
	send("VFMatchStatus", if pvp then s.status else "")
	send("VFZone", if pvp then s.zone else 0)
	send("VFHolder", if pvp then s.holder else "")
	send("VFAttack", if pvp then s.attack else "")
	send("VFRound", if pvp then s.roundNumber else 0)
	send("VFChargeSite", if pvp then s.site else 0)
	for i = 1, 3 do
		local f = if pvp then s.flags[i] else nil
		-- Presentation-only readback: contest/capture never erases authoritative ownership.
		send("VFFlagOwner" .. i, if f then f.owner else "")
		send(
			"VFFlag" .. i,
			if not f
				then ""
				elseif f.contested then "Contested"
				elseif f.by ~= "" then f.by .. " " .. math.floor(f.progress * 100 / s.mode.flagCaptureSeconds) .. "%"
				else f.owner
		)
	end
	-- Both score-limit and clock paths publish here. Consume the roster once
	-- before the results screen opens, even if a player leaves immediately.
	if pvp and s.Phase == "Results" and s.Result and matchKey and next(participants) then
		local receipt = matchKey
		for _, player in roster do
			local progress = participants[player]
			local team = s.Players[player.UserId]
			if progress and team and player:GetAttribute("VFDeployReady") == "DeadHarbor" then
				local outcome = if s.Result.Winner == "Draw"
					then "Draw"
					elseif s.Result.Winner == team then "Win"
					else "Loss"
				menu.RecordMatch(
					player,
					receipt,
					s.mode.id,
					outcome,
					math.max(0, menu.CareerHits(player) - progress.startingHits),
					progress.eliminations,
					progress.objectives
				)
			end
		end
		table.clear(participants)
	end
	send("VFMatchPhase", s.Phase)
end
local spawnDeadline = 0
local function invalidate()
	spawnDeadline = os.clock() + 6
	round += 1
	table.clear(spawned)
	for _, p in roster do
		p:SetAttribute("VFOut", nil)
	end
end
local function startMatch()
	loadingUntil, startsAt = nil, nil
	send("VFStartsAt", nil)
	send("VFWaitingForLoads", nil)
	table.clear(participants)
	matchKey = if pvp then menu.NewMatchKey() else nil
	generation += 1
	send("VFSession", if pvp then generation else nil)
	invalidate()
	elapsed = 0
	arena.clear()
	rules.Reset(s)
	if pvp then
		local id = roster[1]:GetAttribute("VFPlaylist") or "TDM"
		engine.start(s, config, id)
		if roster[1]:GetAttribute("VFQuickActive") then
			loadingUntil = workspace:GetServerTimeNow() + 30
			s.Clock = 7
			send("VFWaitingForLoads", #roster)
		end
		arena.build(rs:GetAttribute("VFRotationMap") or "DeadHarbor", s.mode.id)
	elseif #roster == 1 then
		s.Phase = "Active"
		local explore = roster[1]:GetAttribute("VFExploreMap")
		if type(explore) == "string" then
			arena.build(explore, "EXPLORE")
		end
	end
	for _, p in roster do
		p:SetAttribute("VFRoundKills", 0)
		p:SetAttribute("VFRoundDeaths", 0)
	end
	publish()
end
local function sync(leaving: Player?)
	if not active or returning then
		return
	end
	local nextRoster = {}
	local first = roster[1]
	for _, p in Players:GetPlayers() do
		if p ~= leaving and p:GetAttribute("VFDeployReady") == "DeadHarbor" and #nextRoster < 12 then
			table.insert(nextRoster, p)
		else
			rules.RemovePlayer(s, p.UserId)
			participants[p] = nil
			spawned[p.UserId] = nil
			arena.forget(p.UserId)
			p:SetAttribute("VFTeam", nil)
			p:SetAttribute("VFOut", nil)
		end
	end
	if leaving then
		participants[leaving] = nil
		rules.RemovePlayer(s, leaving.UserId)
	end
	if first then
		local idx = table.find(nextRoster, first)
		if idx and idx > 1 then
			table.remove(nextRoster, idx)
			table.insert(nextRoster, 1, first)
		end
	end
	local previous = roster[1]
	roster = nextRoster
	send("VFHarborPlayers", #roster)
	for _, p in roster do
		if not s.Players[p.UserId] and pvp and s.mode.livesPerRound and s.Phase == "Active" then
			s.out[p.UserId] = true
			p:SetAttribute("VFOut", true)
		end
		rules.AssignTeam(s, p.UserId)
	end
	local rebalance = #roster >= 2 and (rules.TeamCount(s, "Lumen") == 0 or rules.TeamCount(s, "Vanta") == 0)
	if rebalance then
		table.clear(s.Players)
	end
	for _, p in roster do
		p:SetAttribute("VFTeam", rules.AssignTeam(s, p.UserId))
	end
	if pvp and s.Phase == "Results" then
		return
	end
	-- A departing opponent must never turn the last playlist player into
	-- a solo mission. Return the survivor to matchmaking without a receipt.
	if pvp and #roster == 1 and roster[1]:GetAttribute("VFQuickActive") then
		local survivor = roster[1]
		returning = true
		survivor:SetAttribute("VFDeployReady", nil)
		returning = false
		rules.RemovePlayer(s, survivor.UserId)
		survivor:SetAttribute("VFTeam", nil)
		roster = {}
		send("VFHarborPlayers", 0)
		menu.Continue({ survivor }, s.mode.id)
	end
	local multi = #roster >= 2
	if multi ~= pvp or rebalance or #roster == 0 or s.Phase == "Waiting" or (not multi and previous ~= roster[1]) then
		pvp = multi
		startMatch()
	end
end
local function peers(except: Player?): { any }
	local list = {}
	for _, p in roster do
		if p == except or spawned[p.UserId] ~= round or s.out[p.UserId] then
			continue
		end
		local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
		if h and h.Health > 0 and h.RootPart then
			table.insert(list, { uid = p.UserId, team = s.Players[p.UserId], pos = h.RootPart.Position })
		end
	end
	return list
end
function MatchService.Round(): number
	return round
end
function MatchService.IsPvP(): boolean
	return pvp
end
function MatchService.State()
	return s
end
function MatchService.Spawn(p: Player): CFrame?
	local team = s.Players[p.UserId]
	if not team or (pvp and s.out[p.UserId]) then
		return nil
	end
	local explore = p:GetAttribute("VFExploreMap") ~= nil
	local others = if pvp then peers(p) elseif explore then {} else require(script.Parent.HarborOpponents).Threats()
	local cf, sector = arena.spawn(
		team,
		s.half or s.attack == "Vanta",
		not pvp or s.mode.flipSpawns,
		others,
		p.UserId,
		if pvp or explore then nil else rs:GetAttribute("RelayIndex") or 1
	)
	p:SetAttribute("VFEntry", sector)
	spawned[p.UserId] = round
	if pvp and s.Phase == "Active" and not participants[p] then
		participants[p] = { startingHits = menu.CareerHits(p), eliminations = 0, objectives = 0 }
	end
	return cf
end
function MatchService.CanDamage(p: Player, v: Player): boolean
	return active
		and pvp
		and not s.out[p.UserId]
		and not s.out[v.UserId]
		and p:GetAttribute("VFDeployReady") == "DeadHarbor"
		and v:GetAttribute("VFDeployReady") == "DeadHarbor"
		and rules.CanDamage(s, p.UserId, v.UserId)
end
function MatchService.AddScore(team: string, value: number): boolean
	if not active or not pvp then
		return false
	end
	local ok = engine.point(s, team, value)
	if ok then
		publish()
	end
	return ok
end
function MatchService.Out(victim: Player)
	if not pvp or not s.mode.livesPerRound or s.Phase ~= "Active" or not s.Players[victim.UserId] then
		return
	end
	s.out[victim.UserId] = true
	victim:SetAttribute("VFOut", true)
end
function MatchService.Elimination(shooter: Player, victim: Player, pos: Vector3)
	if not MatchService.CanDamage(shooter, victim) then
		return
	end
	local progress = participants[shooter]
	if progress then
		progress.eliminations = math.min(40, progress.eliminations + 1)
	end
	shooter:SetAttribute("VFRoundKills", (shooter:GetAttribute("VFRoundKills") or 0) + 1)
	victim:SetAttribute("VFRoundDeaths", (victim:GetAttribute("VFRoundDeaths") or 0) + 1)
	local team = s.Players[shooter.UserId]
	local lost = s.Players[victim.UserId]
	local m = s.mode
	if m.killPoints > 0 then
		MatchService.AddScore(team, m.killPoints)
	elseif m.tagConfirmPoints then
		local token = round
		arena.tag(pos, lost, function(p: Player)
			local side = s.Players[p.UserId]
			local c = p.Character
			if
				token ~= round
				or not side
				or not c
				or s.Phase ~= "Active"
				or p:GetAttribute("VFDeployReady") ~= "DeadHarbor"
			then
				return false
			end
			local confirm = side ~= lost
			-- The score-limit point can publish Results immediately.
			-- Credit the validated tag before that publication.
			local claimProgress = participants[p]
			local oldObjectives = if claimProgress then claimProgress.objectives else 0
			objective(p, 1)
			if confirm and not MatchService.AddScore(side, m.tagConfirmPoints) then
				if claimProgress then
					claimProgress.objectives = oldObjectives
				end
				return false
			end
			c:SetAttribute(
				"VFTagPoints",
				(c:GetAttribute("VFTagPoints") or 0) + (if confirm then m.tagConfirmStreak else m.tagDenyStreak)
			)
			return true
		end)
	else
		MatchService.Out(victim)
	end
end
local function heartbeat(dt: number)
	if not active or not pvp then
		return
	end
	elapsed += dt
	if elapsed < 0.1 then
		return
	end
	local step = elapsed
	elapsed = 0
	if s.Phase == "LobbyCountdown" and (loadingUntil or startsAt) then
		local now = workspace:GetServerTimeNow()
		if loadingUntil then
			local missing = {}
			for _, p in roster do
				if p:GetAttribute("VFLoadedId") ~= p:GetAttribute("VFDeploymentId") or spawned[p.UserId] ~= round then
					table.insert(missing, p)
				end
			end
			send("VFWaitingForLoads", #missing)
			if #missing > 0 then
				if now >= loadingUntil then
					returning = true
					for _, p in missing do
						p:SetAttribute("VFQuickActive", nil)
						p:SetAttribute("VFDeployReady", nil)
					end
					returning = false
					sync(nil)
				end
				return
			end
			loadingUntil = nil
			startsAt = now + 7
			send("VFStartsAt", startsAt)
		end
		step = math.max(0, s.Clock - math.max(0, (startsAt :: number) - now))
		if step <= 0 then
			return
		end
	end
	local epoch = s.epoch
	local o = nil
	if s.Phase == "Active" then
		o = arena.occupancy(peers(nil))
		if s.mode.livesPerRound then
			for _, p in roster do
				if not s.out[p.UserId] and spawned[p.UserId] ~= round then
					if os.clock() < spawnDeadline then
						return
					end
					MatchService.Out(p)
				end
			end
		end
	end
	local owners = if o and s.mode.id == "DOMINATION"
		then { s.flags[1].owner, s.flags[2].owner, s.flags[3].owner }
		else nil
	local relayZone = if o and s.mode.id == "RELAY" then o[s.zone] else nil
	local scoreL, scoreV = s.Scores.Lumen, s.Scores.Vanta
	local searchActor = if o and s.mode.id == "SEARCH & DESTROY" then s.actor else nil
	local searchSite, searchStatus = s.site, s.status
	engine.tick(s, step, o)
	-- Credit only score-bearing objective occupancy, not merely spawn time.
	if relayZone and relayZone.members then
		local gain = if relayZone.team == "Lumen"
			then s.Scores.Lumen - scoreL
			elseif relayZone.team == "Vanta" then s.Scores.Vanta - scoreV
			else 0
		if gain > 0 then
			for _, p in roster do
				if relayZone.members[p.UserId] and s.Players[p.UserId] == relayZone.team then
					objective(p, gain)
				end
			end
		end
	end
	if searchActor and ((searchSite == 0 and s.site > 0) or (searchStatus ~= "DEFUSED" and s.status == "DEFUSED")) then
		for _, p in roster do
			if p.UserId == searchActor then
				objective(p, 3)
			end
		end
	end
	if owners and o and s.epoch == epoch then
		for i, prev in owners do
			local current = s.flags[i].owner
			if current ~= "" and current ~= prev and o[i].members then
				for _, p in roster do
					local c = p.Character
					if c and o[i].members[p.UserId] and s.Players[p.UserId] == current then
						objective(p, 3)
						c:SetAttribute("VFFlagCaptures", (c:GetAttribute("VFFlagCaptures") or 0) + 1)
					end
				end
			end
		end
	end
	if s.epoch ~= epoch then
		invalidate()
	end
	publish()
	if s.Phase == "ReturnLobby" then
		local completed = s.mode.id
		local previous = table.clone(roster)
		returning = true
		menu.Rotate()
		for _, p in roster do
			p:SetAttribute("VFDeployReady", nil)
		end
		returning = false
		sync(nil)
		menu.Continue(previous, completed)
	end
end
function MatchService.Start(_kernel)
	if rs:GetAttribute("VFMap") ~= "DeadHarbor" then
		send("VFMatchPhase", "Disabled")
		return
	end
	active = true
	pvp = false
	s = rules.New()
	local function watch(p: Player)
		watchers[p] = p:GetAttributeChangedSignal("VFDeployReady"):Connect(function()
			sync(nil)
		end)
	end
	table.insert(
		connections,
		Players.PlayerRemoving:Connect(function(p)
			if watchers[p] then
				watchers[p]:Disconnect()
				watchers[p] = nil
			end
			sync(p)
		end)
	)
	table.insert(connections, Players.PlayerAdded:Connect(watch))
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	sync(nil)
	table.insert(connections, run.Heartbeat:Connect(heartbeat))
end
function MatchService.Stop(_kernel)
	for _, c in connections do
		c:Disconnect()
	end
	for _, c in watchers do
		c:Disconnect()
	end
	table.clear(connections)
	table.clear(watchers)
	table.clear(participants)
	matchKey = nil
	table.clear(roster)
	send("VFHarborPlayers", 0)
	active = false
	pvp = false
	arena.clear()
	rules.Reset(s)
	publish()
	send("VFMatchPhase", "Disabled")
end
return MatchService
