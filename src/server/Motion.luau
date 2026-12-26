--!strict
-- Training locomotion policy. Times are server monotonic seconds.
local Motion = {}
local cfg = if game then require(game.ReplicatedStorage.shared.MovementConfig) else require("../shared/MovementConfig")
type Contact = { speed: number, grade: number, drag: number }
function Motion.slide(contact: Contact, tactical: boolean): (number, number)
	local cap = if tactical then cfg.SlideCap else cfg.Sprint + cfg.SlideBoost
	local entry = math.clamp(contact.speed + cfg.SlideBoost, cfg.Crouch, cap)
	local duration = cfg.SlideTime
		* math.clamp(1 + math.clamp(contact.grade, -0.45, 0.45) * 0.65 - contact.drag, 0.76, 1.25)
	return entry, duration
end
export type State = {
	slideTime: number,
	buffered: number,
	launchTactical: boolean?,
	airSpeed: number,
	airborne: boolean,
	prone: boolean,
	sprint: boolean,
	tactical: boolean,
	crouch: boolean,
	aim: boolean,
	untilTime: number,
	ready: number,
	dodgeEnd: number,
	evadeReady: number,
	slideSpeed: number,
	dive: boolean,
	proneRoll: boolean,
	finishLow: boolean,
	evadeKind: string,
	evadeBuffer: number,
	doubleTime: boolean?,
}
function Motion.new(): State
	return {
		slideTime = cfg.SlideTime,
		buffered = 0,
		airSpeed = cfg.Walk,
		airborne = false,
		prone = false,
		sprint = false,
		tactical = false,
		crouch = false,
		aim = false,
		untilTime = 0,
		ready = 0,
		dodgeEnd = 0,
		evadeReady = 0,
		slideSpeed = 23,
		dive = false,
		proneRoll = false,
		finishLow = false,
		evadeKind = "",
		evadeBuffer = 0,
	}
end
local function startSlide(s: State, t: number, contact: Contact, tactical: boolean)
	s.slideSpeed, s.slideTime = Motion.slide(contact, tactical)
	s.untilTime = t + s.slideTime
	s.ready = s.untilTime + cfg.SlideCooldown
	s.buffered = 0
	s.launchTactical = nil
end
function Motion.input(
	s: State,
	key: string,
	down: boolean,
	t: number,
	grounded: boolean,
	moving: boolean,
	contact: Contact?
)
	if key == "Crouch" then
		s.buffered = 0
		s.launchTactical = nil
	end
	if key == "Prone" and down and s.dive and t < s.dodgeEnd then
		s.finishLow = not s.finishLow
	elseif key == "Prone" and down and grounded and t >= s.dodgeEnd then
		s.finishLow = false
		s.buffered = 0
		s.prone = not s.prone
		s.crouch = false
		s.tactical = false
		s.untilTime = 0
		s.ready = math.max(s.ready, t + 0.36)
	elseif key == "Roll" and down and s.prone and grounded and not s.aim and t >= s.evadeReady and t >= s.dodgeEnd then
		-- Roll out of prone: rise into a roll instead of staying stuck on the floor.
		s.buffered = 0
		s.prone = false
		s.crouch = false
		s.tactical = false
		s.untilTime = 0
		s.finishLow = false
		s.dive = false
		s.proneRoll = true
		s.dodgeEnd = t + cfg.RollProneTime
		s.evadeReady = s.dodgeEnd + cfg.DodgeCooldown
		s.ready = math.max(s.ready, s.dodgeEnd + 0.08)
	elseif
		(key == "Evade" or key == "Roll")
		and down
		and grounded
		and moving
		and not s.aim
		and not s.prone
		and t >= s.evadeReady
		and t >= s.dodgeEnd
	then
		s.buffered = 0
		s.finishLow = false
		s.untilTime = 0
		s.dive = key == "Evade"
		s.proneRoll = false
		s.dodgeEnd = t + (if s.dive then cfg.DiveTime else cfg.RollTime)
		s.evadeReady = s.dodgeEnd + cfg.DodgeCooldown
		s.ready = math.max(s.ready, s.dodgeEnd + 0.08)
	elseif
		(key == "Evade" or key == "Roll")
		and down
		and not grounded
		and moving
		and not s.aim
		and not s.prone
		and t >= s.evadeReady
		and t >= s.dodgeEnd
	then
		-- Latency grace: remember an air press and start it on touchdown.
		s.buffered = 0
		s.evadeKind = key
		s.evadeBuffer = t + cfg.Buffer
	elseif key == "Tactical" then
		s.tactical = down and not s.prone
	elseif key == "Sprint" then
		if down then
			s.prone = false
		end
		s.sprint = down
	elseif key == "Aim" then
		s.aim = down
		if down and s.launchTactical == nil then
			s.buffered = 0
		end
	elseif key == "Crouch" then
		if
			down
			and not s.prone
			and not s.crouch
			and (s.sprint or s.tactical)
			and not s.aim
			and t >= s.dodgeEnd
			and t + cfg.Buffer >= s.ready
		then
			if grounded and t >= s.ready and not moving and contact then
				-- A sprint-start key can beat the first replicated physics packet.
				-- Preserve its order relative to ADS, but never accept client speed.
				s.buffered = t + cfg.Buffer
				s.launchTactical = s.tactical
			elseif moving and (not grounded or t < s.ready) then
				s.buffered = t + cfg.Buffer
			elseif moving and (not contact or contact.speed >= cfg.SlideMin) then
				local entry = contact or { speed = if s.tactical then cfg.Tactical else cfg.Sprint, grade = 0, drag = 0 }
				startSlide(s, t, entry, s.tactical)
			end
		end
		if down then
			s.prone = false
		end
		s.crouch = down
	end
	-- ADS changes the sight picture, not the momentum of an accepted slide.
	-- Release, jumping and loss of ground still cancel it.
	if not s.crouch then
		if t < s.untilTime then
			s.ready = math.min(s.ready, t + cfg.CancelCooldown)
		end
		s.untilTime = 0
	end
end
function Motion.sample(s: State, t: number, grounded: boolean, moving: boolean, contact: Contact?): (string, number)
	if s.launchTactical ~= nil then
		if t > s.buffered or not s.crouch or not grounded or s.prone or t < s.dodgeEnd then
			s.launchTactical = nil
			s.buffered = 0
		elseif moving and contact and contact.speed >= cfg.SlideMin and t >= s.ready then
			startSlide(s, t, contact, s.launchTactical)
		else
			-- A partial velocity update can be nonzero but still too slow.
			-- Hold the existing cap until a valid sample or buffer expiry.
			return if moving then "Walk" else "Idle", if s.launchTactical then cfg.Tactical else cfg.Sprint
		end
	elseif s.buffered > 0 and t <= s.buffered and t >= s.ready and grounded and moving and s.crouch and not s.aim then
		s.crouch = false
		Motion.input(s, "Crouch", true, t, true, true, contact)
	end
	if s.evadeBuffer > 0 then
		if t <= s.evadeBuffer and grounded and moving and not s.prone and not s.aim then
			local kind = s.evadeKind
			s.evadeKind, s.evadeBuffer = "", 0
			Motion.input(s, kind, true, t, true, moving)
		elseif t > s.evadeBuffer then
			s.evadeKind, s.evadeBuffer = "", 0
		end
	end
	if t < s.dodgeEnd then
		local launch = if s.dive then cfg.DiveSpeed elseif s.proneRoll then cfg.ProneRollSpeed else cfg.RollSpeed
		local exit = if s.finishLow
			then cfg.Prone
			elseif s.aim then cfg.Focus
			elseif s.tactical then cfg.Tactical
			elseif s.sprint then cfg.Sprint
			else cfg.Walk
		local u = math.clamp(1 - (s.dodgeEnd - t) / cfg.Recovery, 0, 1)
		return if s.dive then "Dive" else "Roll", launch + (exit - launch) * u * u * (3 - 2 * u)
	end
	if s.finishLow then
		s.finishLow = false
		s.prone = grounded
		s.crouch = false
		s.tactical = false
		s.untilTime = 0
	end
	if t >= s.dodgeEnd then
		s.proneRoll = false
	end
	if not grounded and t < s.untilTime then
		-- Jump-cancel consumes the slide, even if the button stays down.
		s.crouch = false
		s.ready = math.min(s.ready, t + cfg.CancelCooldown)
	end
	if not grounded or not moving then
		s.untilTime = 0
	end
	if not grounded then
		s.prone = false
		if not s.airborne then
			s.airSpeed = math.clamp(if contact then contact.speed else cfg.Walk, cfg.Walk, cfg.Tactical)
		end
		s.airborne = true
		return "Airborne", s.airSpeed
	end
	s.airborne = false
	if s.prone then
		return "Prone", cfg.Prone
	end
	if t < s.untilTime then
		return "Slide", cfg.Crouch + (s.slideSpeed - cfg.Crouch) * (s.untilTime - t) / s.slideTime
	end
	if s.crouch then
		return "Crouch", cfg.Crouch
	end
	if s.aim then
		return "Focus", cfg.Focus
	end
	-- Replicated velocity can trail the input edge by several ticks. Arm the
	-- server speed cap immediately, leaving the pose idle until actual travel.
	if s.tactical then
		return if moving then "Tactical" else "Idle", cfg.Tactical
	end
	if s.sprint then
		return if moving then "Sprint" else "Idle", cfg.Sprint
	end
	return if moving then "Walk" else "Idle", cfg.Walk
end
-- One speed cap for all headings. Ease starts, stops and cancellations independently of update rate.
function Motion.ease(speed: number, goal: number, dt: number): number
	local response = if speed < goal then cfg.Acceleration else cfg.Deceleration
	local nextSpeed = speed + (goal - speed) * (1 - math.exp(-response * dt))
	return if math.abs(nextSpeed - goal) < 0.08 then goal else nextSpeed
end
return Motion
