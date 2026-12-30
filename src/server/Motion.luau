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
	coast: boolean,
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
		coast = false,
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
-- Only an accepted slide (or a valid queued press) may change its exit.
-- The client supplies no velocity, duration, cooldown or direction.
function Motion.tap(s: State, t: number)
	if s.crouch and (t < s.untilTime or (s.buffered > 0 and t <= s.buffered)) then
		s.coast = true
	end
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
		s.coast = false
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
		s.coast = false
		if t < s.untilTime then
			s.ready = math.min(s.ready, t + cfg.CancelCooldown)
		end
		s.untilTime = 0
	end
end
function Motion.sample(s: State, t: number, grounded: boolean, moving: boolean, contact: Contact?): (string, number)
	if s.launchTactical ~= nil then
		if t > s.buffered or not s.crouch or not grounded or s.prone or t < s.dodgeEnd then
			-- A delayed velocity packet cannot authorize a slide. A released
			-- tap also cannot be treated as an intentional crouch hold.
			if s.coast then
				s.coast, s.crouch = false, false
			end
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
		local tapped = s.coast
		s.crouch = false
		Motion.input(s, "Crouch", true, t, true, true, contact)
		if tapped then
			Motion.tap(s, t)
		end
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
		if s.coast and s.untilTime > 0 then
			s.coast, s.crouch = false, false
		end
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
		local remaining = math.clamp((s.untilTime - t) / s.slideTime, 0, 1)
		local speed = cfg.Crouch + (s.slideSpeed - cfg.Crouch) * remaining
		if s.coast then
			-- Keep the entry identical. Round off the falling speed into a
			-- running exit instead of making every tap brake to a crouch.
			-- Never grant a weak entry extra speed or extend the slide.
			local floor = math.min(s.slideSpeed, if s.sprint or s.tactical then cfg.Sprint else cfg.Walk)
			local band = math.min(5, s.slideSpeed - floor)
			if band > 0 and speed < floor + band then
				local u = math.clamp((speed - floor + band) / (2 * band), 0, 1)
				speed = floor + band * u * u
			else
				speed = math.max(speed, floor)
			end
		end
		return "Slide", speed
	end
	if s.coast and s.untilTime > 0 then
		-- The key-up packet can trail the server clock by a frame. Do not
		-- emit a one-frame crouch between an accepted tap and the next run.
		s.coast, s.crouch, s.untilTime = false, false, 0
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
-- Use the actual Humanoid scale. Keep the root above the floor even on
-- the smallest rigs, and bound each update on slow servers.
function Motion.stanceHeight(base: number, mode: string): number
	local drop = if mode == "Prone" then 2.24 elseif mode == "Crouch" or mode == "Slide" then 1 else 0
	return math.min(base, math.max(0.25, base - drop))
end

-- A changing HipHeight can briefly lose FloorMaterial while the character's
-- owner is still applying the descent. Never bridge a drop, jump or steep face.
function Motion.onSameFloor(vertical: number, normalY: number, heightDelta: number, running: boolean?): boolean
	-- Replicated root velocity can briefly rebound while the capsule lowers.
	-- Allow this only while native locomotion is still in Running.
	local rebound = if running then 3 else 1.5
	return vertical <= rebound and vertical >= -16 and normalY >= 0.7 and math.abs(heightDelta) <= 0.26
end

-- Lowering HipHeight can transiently put the native controller into freefall.
-- Only allow a floor probe for an already accepted stance, never a new entry.
function Motion.canProbeProne(prone: boolean, jumping: boolean, state: string, remaining: number): boolean
	return prone and not jumping and remaining >= 0 and remaining <= 0.62
		and (state == "Running" or state == "Freefall" or state == "Landed")
end

function Motion.stepHeight(current: number, target: number, dt: number): number
	local step = 6 * math.clamp(dt, 0, 0.06)
	return current + math.clamp(target - current, -step, step)
end

-- Keep scheduling credit separate from the real elapsed time used by
-- movement and reconciliation. A slow frame gets one solve, never a burst.
function Motion.due(credit: number, dt: number): (boolean, number)
	local period = 1 / 30
	local total = credit + dt
	if total + 1e-7 < period then
		return false, total
	end
	return true, math.max(0, total - period) % period
end

-- One speed cap for all headings. Ease starts, stops and cancellations independently of update rate.
function Motion.ease(speed: number, goal: number, dt: number): number
	local response = if speed < goal then cfg.Acceleration else cfg.Deceleration
	local nextSpeed = speed + (goal - speed) * (1 - math.exp(-response * dt))
	return if math.abs(nextSpeed - goal) < 0.08 then goal else nextSpeed
end
return Motion
