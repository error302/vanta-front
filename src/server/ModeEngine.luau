--!strict
-- Deterministic multiplayer clock. The adapter supplies live server occupancy.
local Engine = {}

local function other(t: string): string
	return if t == "Lumen" then "Vanta" else "Lumen"
end
local function clearObjectives(s: any)
	s.flags = {}
	for i = 1, 3 do
		s.flags[i] = { owner = "", by = "", progress = 0, held = 0 }
	end
	s.zone = 1
	s.zoneTime = 0
	s.held = 0
	s.holder = ""
	s.site = 0
	s.action = 0
	s.actor = nil
	s.target = 0
	s.out = {}
	s.status = ""
end
local function transition(s: any, phase: string, seconds: number)
	assert(s.config.CanTransition(s.Phase, phase), "Invalid match transition " .. s.Phase .. " -> " .. phase)
	s.Phase = phase
	s.Clock = seconds
end
function Engine.start(s: any, config: any, id: string)
	s.config = config
	s.mode = config.Get(id)
	s.Phase = "ReturnLobby"
	s.Result = nil
	s.Scores = { Lumen = 0, Vanta = 0 }
	s.half = false
	s.roundNumber = 1
	s.attack = "Lumen"
	s.epoch = 0
	clearObjectives(s)
	transition(s, "LobbyCountdown", config.Timing.LobbyCountdown)
end
local function finish(s: any, reason: string, winnerOverride: string?)
	local l, v = s.Scores.Lumen, s.Scores.Vanta
	local winner = winnerOverride
	if winner == nil then
		if l == v then
			winner = "Draw"
		elseif l > v then
			winner = "Lumen"
		else
			winner = "Vanta"
		end
	end
	s.Result = { Winner = winner, Reason = reason }
	transition(s, "Results", s.config.Timing.PostMatchResults)
end
local function totalAlive(o: any): number?
	if not o or not o.alive then
		return nil
	end
	return (o.alive.Lumen or 0) + (o.alive.Vanta or 0)
end
local function award(s: any, l: number, v: number)
	-- Resolve both teams on the same tick, even if multiple flags pay out together.
	local limit = if s.mode.halftimeScore and not s.half then s.mode.halftimeScore else s.mode.scoreLimit
	s.Scores.Lumen = math.min(limit, s.Scores.Lumen + l)
	s.Scores.Vanta = math.min(limit, s.Scores.Vanta + v)
	local high = math.max(s.Scores.Lumen, s.Scores.Vanta)
	if high >= s.mode.scoreLimit then
		finish(s, "ScoreLimit")
	elseif s.mode.halftimeScore and not s.half and high >= s.mode.halftimeScore then
		s.half = true
		s.left = s.Clock
		transition(s, "Halftime", s.config.Timing.Halftime)
	end
end
function Engine.point(s: any, team: string, value: number): boolean
	if s.Phase ~= "Active" or (team ~= "Lumen" and team ~= "Vanta") or not (value > 0 and value < math.huge) then
		return false
	end
	if s.mode.id ~= "TDM" and s.mode.id ~= "KILL CONFIRMED" then
		return false
	end
	award(s, if team == "Lumen" then value else 0, if team == "Vanta" then value else 0)
	return true
end
local function winRound(s: any, team: string, reason: string)
	s.status = reason
	award(s, if team == "Lumen" then 1 else 0, if team == "Vanta" then 1 else 0)
	if s.Phase == "Active" then
		transition(s, "RoundTransition", s.config.Timing.RoundTransition)
	end
end
local function search(s: any, dt: number, o: any)
	local m = s.mode
	local defenders = other(s.attack)
	if o.alive[defenders] == 0 then
		winRound(s, s.attack, "DEFENDERS OUT")
		return
	end
	if s.site == 0 and o.alive[s.attack] == 0 then
		winRound(s, defenders, "ATTACKERS OUT")
		return
	end
	local planting = s.site == 0
	local team = if planting then s.attack else defenders
	local actor, target = nil, 0
	for _, i in { 1, 3 } do
		local zone = o[i]
		if (planting or i == s.site) and zone.team == team then
			actor = zone.actor
			target = i
			break
		end
	end
	if actor ~= s.actor or target ~= s.target then
		s.action = 0
	end
	s.actor, s.target = actor, target
	if actor then
		s.action += dt
		if s.action + 1e-6 >= (if planting then m.bombPlantSeconds else m.bombDefuseSeconds) then
			if planting then
				s.site = target
				s.Clock = m.bombFuseSeconds
				s.action = 0
				s.actor = nil
			else
				winRound(s, defenders, "DEFUSED")
				return
			end
		end
	end
	local site = if (if s.site > 0 then s.site else target) == 1 then "A" else "B"
	s.status = if s.actor
		then (if planting then "PLANT " else "DEFUSE ") .. site .. "  " .. math.floor(s.action) .. "/5"
		elseif s.site > 0 then "CHARGE LIVE  /  " .. site
		else "HOLD A OR B TO PLANT"
	if s.Clock <= 0 then
		winRound(s, if s.site > 0 then s.attack else defenders, if s.site > 0 then "DETONATED" else "TIME EXPIRED")
	end
end
local function objectives(s: any, dt: number, o: any)
	local m = s.mode
	if m.id == "RELAY" then
		local owner = o[s.zone].team
		if owner ~= s.holder then
			s.held = 0
			s.holder = owner
		end
		if owner == "Lumen" or owner == "Vanta" then
			s.held += dt
			if s.held >= 1 - 1e-6 then
				award(s, if owner == "Lumen" then 1 else 0, if owner == "Vanta" then 1 else 0)
				s.held -= 1
			end
		end
		s.zoneTime += dt
		if s.zoneTime >= m.zoneInterval - 1e-6 then
			s.zone = s.zone % 3 + 1
			s.zoneTime = 0
			s.held = 0
			s.holder = o[s.zone].team
		end
		s.status = string.upper(m.zones[s.zone]) .. "  /  " .. math.ceil(m.zoneInterval - s.zoneTime - 1e-6) .. "s"
	elseif m.id == "DOMINATION" then
		local points = { Lumen = 0, Vanta = 0 }
		for i, f in s.flags do
			local t = o[i].team
			if t == "Contested" then
				f.contested = true
			else
				f.contested = false
				if t == "" or t == f.owner then
					f.progress = 0
					f.by = ""
				else
					if t ~= f.by then
						f.progress = 0
						f.by = t
					end
					f.progress += dt
					if f.progress >= m.flagCaptureSeconds - 1e-6 then
						f.owner = t
						f.by = ""
						f.progress = 0
						f.held = 0
						continue
					end
				end
			end
			if f.owner ~= "" then
				f.held += dt
				if f.held >= m.flagTickSeconds - 1e-6 then
					points[f.owner] += 1
					f.held -= m.flagTickSeconds
				end
			end
		end
		award(s, points.Lumen, points.Vanta)
	elseif m.id == "SEARCH & DESTROY" then
		search(s, dt, o)
	end
end
function Engine.tick(s: any, dt: number, occupancy: any)
	if not (dt > 0 and dt < math.huge) or s.Phase == "ReturnLobby" then
		return
	end
	if s.Phase ~= "Active" then
		s.Clock -= dt
		if s.Clock <= 1e-6 then
			if s.Phase == "Results" then
				transition(s, "ReturnLobby", 0)
				return
			end
			local duration = if s.Phase == "Halftime" then s.left else s.mode.timeLimit
			if s.Phase == "RoundTransition" then
				s.attack = other(s.attack)
				s.roundNumber += 1
			end
			clearObjectives(s)
			s.epoch += 1
			transition(s, "Active", duration)
		end
		return
	end
	while dt > 1e-7 and s.Phase == "Active" do
		local step = math.min(0.1, dt, s.Clock)
		s.Clock = math.max(0, s.Clock - step)
		if s.Clock < 1e-6 then
			s.Clock = 0
		end
		objectives(s, step, occupancy)
		if s.Clock == 0 and s.Phase == "Active" then
			finish(s, "Time")
		end
		local total = totalAlive(occupancy)
		if s.mode.id == "FREE FOR ALL" and total ~= nil and total <= 1 then
			local winner: string = "Draw"
			if occupancy.alive.Lumen > 0 and occupancy.alive.Vanta == 0 then
				winner = "Lumen"
			elseif occupancy.alive.Vanta > 0 and occupancy.alive.Lumen == 0 then
				winner = "Vanta"
			end
			finish(s, "LAST STANDING", winner)
		end
		dt -= step
	end
end
return Engine
