--!strict
-- Training locomotion policy. Times are server monotonic seconds.
local Motion = {}
export type State = {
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
}
function Motion.new(): State
	return {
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
	}
end
function Motion.input(s: State, key: string, down: boolean, t: number, grounded: boolean, moving: boolean)
	if key == "Prone" and down and grounded and t >= s.dodgeEnd then
		s.prone = not s.prone
		s.crouch = false
		s.tactical = false
		s.untilTime = 0
		s.ready = math.max(s.ready, t + 0.36)
	elseif
		(key == "Evade" or key == "Roll")
		and down
		and grounded
		and moving
		and not s.aim
		and not s.crouch
		and not s.prone
		and t >= s.evadeReady
		and t >= s.dodgeEnd
	then
		s.dive = key == "Evade"
		s.dodgeEnd = t + (if s.dive then 0.78 else 0.61)
		s.evadeReady = s.dodgeEnd + 0.38
		s.ready = math.max(s.ready, s.dodgeEnd + 0.08)
	elseif key == "Tactical" then
		s.tactical = down and not s.prone
	elseif key == "Sprint" then
		if down then
			s.prone = false
		end
		s.sprint = down
	elseif key == "Aim" then
		s.aim = down
	elseif key == "Crouch" then
		if
			down
			and not s.prone
			and not s.crouch
			and (s.sprint or s.tactical)
			and not s.aim
			and moving
			and grounded
			and t >= s.ready
		then
			s.slideSpeed = if s.tactical then 25 else 23
			s.untilTime = t + 0.65
			s.ready = s.untilTime + 1.25
		end
		if down then
			s.prone = false
		end
		s.crouch = down
	end
	if s.aim and s.untilTime > t then
		s.crouch = false
	end
	if s.aim or not s.crouch then
		if t < s.untilTime then
			s.ready = math.min(s.ready, t + 0.49)
		end
		s.untilTime = 0
	end
end
function Motion.sample(s: State, t: number, grounded: boolean, moving: boolean): (string, number)
	if t < s.dodgeEnd then
		local launch = if s.dive then 23 else 18
		local exit = if s.aim then 10 elseif s.tactical then 24 elseif s.sprint then 20 else 14
		local u = math.clamp(1 - (s.dodgeEnd - t) / 0.22, 0, 1)
		return if s.dive then "Dive" else "Roll", launch + (exit - launch) * u * u * (3 - 2 * u)
	end
	if not grounded and t < s.untilTime then
		-- Jump-cancel consumes the slide, even if the button stays down.
		s.crouch = false
		s.ready = math.min(s.ready, t + 0.49)
	end
	if not grounded or not moving then
		s.untilTime = 0
	end
	if not grounded then
		s.prone = false
		return "Airborne", 14
	end
	if s.prone then
		return "Prone", 5
	end
	if t < s.untilTime then
		return "Slide", 9 + (s.slideSpeed - 9) * (s.untilTime - t) / 0.65
	end
	if s.crouch then
		return "Crouch", 9
	end
	if s.aim then
		return "Focus", 10
	end
	if s.tactical and moving then
		return "Tactical", 24
	end
	if s.sprint and moving then
		return "Sprint", 20
	end
	return if moving then "Walk" else "Idle", 14
end
-- One speed cap for all headings. Ease starts, stops and cancellations independently of update rate.
function Motion.ease(speed: number, goal: number, dt: number): number
	local response = if speed < goal then 16 else 21
	local nextSpeed = speed + (goal - speed) * (1 - math.exp(-response * dt))
	return if math.abs(nextSpeed - goal) < 0.08 then goal else nextSpeed
end
return Motion
