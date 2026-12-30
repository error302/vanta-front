--!strict
-- Normalized authored channels for ZERO. Time comes from the server action clock.
local curves = if script then require(script.Parent.ZeroCurves) else require("./ZeroCurves")
local motion = if script then require(script.Parent.OperatorMotion) else require("./OperatorMotion")
type Clip = { { number } }
local function sample(clip: Clip, t: number, k: number): number
	local x = math.clamp(t, 0, 1) * (#clip - 1)
	local i = math.min(math.floor(x) + 1, #clip - 1)
	local a = clip[i][k]
	return a + (clip[i + 1][k] - a) * (x - i + 1)
end
-- Retain live foot plants. Map the free part of each stride to the Blender swing.
local function channel(k: number, phase: number, swing: number, run: number, crouch: number): number
	local foot = k == 1 or k == 4
	if foot and swing <= 0 then
		return 0
	end
	local v = sample(curves.Walk, if foot then 0.52 + 0.48 * swing else phase, k)
	if run > 0 then
		v += (sample(curves.Tactical, if foot then 0.32 + 0.68 * swing else phase, k) - v) * run
	end
	if crouch > 0 then
		v += (sample(curves.Crouch, if foot then 0.56 + 0.44 * swing else phase, k) - v) * crouch
	end
	return v
end
local function body(phase: number, run: number, crouch: number): (number, number)
	local rise = (motion.gait(phase, run, crouch, false) - 0.5) * (0.014 + run * 0.014)
	return channel(2, phase, 0, run, crouch) + rise, channel(3, phase, 0, run, crouch)
end
local function foot(swing: number, run: number, crouch: number): (number, number)
	local lift = channel(1, 0, swing, run, crouch)
	if swing > 0 and swing < 1 then
		local free = motion.gait(swing, run, crouch, true)
		lift *= 0.83 + 0.19 * free
	end
	return lift, channel(4, 0, swing, run, crouch)
end
-- Project the authored toe roll onto the direction of travel. Both axes
-- settle flat against the floor normal before the foot takes weight.
local function ankle(swing: number, pitch: number, forward: number, right: number): (number, number)
	if swing <= 0 or swing >= 1 then
		return 0, 0
	end
	return pitch * forward, math.clamp(pitch * right * 0.38, -0.12, 0.12)
end
local function stride(speed: number): number
	-- Lengthen the stride above sprint speed so tactical travel doesn't
	-- accelerate the authored footfall cycle past its contact window.
	return math.clamp(3.2 + speed * 0.267, 3.2, 10.15) + math.clamp(speed - 26, 0, 6) * 0.36
end
local function ramp(t: number, a: number, b: number): number
	local u = math.clamp((t - a) / (b - a), 0, 1)
	return u * u * (3 - 2 * u)
end
-- Pick the free knee at takeoff and hold the choice through the jump.
-- In the first half of the cycle the left shoe supports the body.
local function takeoff(phase: number): number
	return if phase % 1 < 0.5 then 1 else -1
end

local function jumpLeg(tuck: number, lead: boolean, speed: number): (number, number, number)
	local drive = math.clamp(speed / 24, 0, 1)
	local thigh = tuck * (if lead then 0.39 + 0.18 * drive else 0.28 - 0.17 * drive)
	local knee = -thigh * 1.32 - (if lead then 0 else 0.31 * drive * tuck)
	local toe = tuck * (if lead then 0.11 else -0.15 * drive)
	return thigh, knee, toe
end

local function dive(t: number, hold: boolean): (number, number, number)
	local stretch = sample(curves.Dive, t, 1)
	local land = sample(curves.Dive, t, 2)
	if t <= 0.29 then
		land = 0
	end
	local lift = sample(curves.Dive, if t < 0.26 then t * 0.25 / 0.26 else 0.25 + (t - 0.26) * 0.75 / 0.74, 3)
	local recover = if hold then 0 else ramp(t, 0.73, 1.21)
	return stretch * (1 - recover), land * (1 - recover), lift
end
local function sprint(speed: number): number
	return ramp(speed, 14, 24)
end
-- Test a six-stud box around the rig, including a stretched dive and held prop.
-- Camera space looks along -Z. An invalid viewport must never hide a pose.
local function outside(x: number, y: number, z: number, slope: number, aspect: number): boolean
	if aspect <= 0 or slope <= 0 then
		return false
	end
	local farDepth = 6 - z
	local halfHeight = farDepth * slope
	return farDepth < 0 or math.abs(y) > halfHeight + 6 or math.abs(x) > halfHeight * aspect + 6
end
-- Normalized distance through a pair of steps. A dropped frame can cross a
-- contact once, never replay a backlog. Pause the clock while sliding.
local function advance(phase: number, speed: number, dt: number, distance: number?): (number, boolean)
	if speed < 0.7 or dt <= 0 then
		return phase, false
	end
	local rate = math.min(speed, 32)
	local expected = math.min(dt, 0.1) * rate
	-- Render and physics can sample different amounts of travel. Follow the
	-- actual horizontal distance, excluding spawn corrections and hitches.
	local step = if distance and distance >= 0 and distance <= expected * 1.8 + 0.08
		then math.min(distance, 3.2)
		else expected
	local nextPhase = phase + step / stride(rate)
	return nextPhase % 1, math.floor(phase * 2) ~= math.floor(nextPhase * 2)
end

-- Resolve only the visible gait. Special actions retain their own clocks.
local function presentation(mode: string, ground: boolean, jumping: boolean, moving: boolean): string
	if mode == "Airborne" and ground and not jumping then
		return if moving then "Walk" else "Idle"
	end
	if not ground and jumping and (mode == "Idle" or mode == "Walk" or mode == "Sprint"
		or mode == "Tactical" or mode == "Focus") then
		return "Airborne"
	end
	return mode
end

-- Shorten lateral support to fit the hip span. The fore/aft stagger keeps
-- boots in separate lanes while the centre of mass crosses a fixed ankle.
local function support(length: number, lateral: number): (number, number)
	local side = math.clamp(lateral, 0, 1)
	return math.min(0.52, (2.18 - 0.70 * side) / length), 0.16 - 0.34 * side
end

-- Exact critically damped motion for a constant goal over one render step.
local function spring(x: number, v: number, target: number, dt: number, k: number): (number, number)
	local a = x - target
	local b = v + k * a
	local d = math.exp(-k * dt)
	return target + (a + b * dt) * d, (v - b * k * dt) * d
end

-- Signed curvature of actual travel. Ignore a stationary camera swivel,
-- a near reversal and tiny speed changes. The caller smooths the weight.
local function corner(crossY: number, dot: number, speed: number, dt: number): number
	if dt <= 0 or speed < 5 or dot < -0.35 then
		return 0
	end
	return math.clamp(crossY / (dt * 2.8), -1, 1) * ramp(speed, 5, 25)
end

-- Hands and shoulders trail the hips on impact. The camera already follows
-- the original landing curve, so this offset only belongs on the visible rig.
local function absorb(x: number, v: number, landing: number, dt: number, reduced: boolean): (number, number)
	if reduced or dt > 0.18 then
		return 0, 0
	end
	local goal = math.clamp(landing * 3, 0, 1)
	if goal == 0 and math.abs(x) < 0.001 and math.abs(v) < 0.01 then
		return 0, 0
	end
	return spring(x, v, goal, math.max(dt, 0), 34)
end

return table.freeze({
	stride = stride, body = body, foot = foot, dive = dive, sprint = sprint, outside = outside,
	advance = advance, spring = spring, corner = corner, ankle = ankle, absorb = absorb,
	support = support, presentation = presentation, takeoff = takeoff, jumpLeg = jumpLeg,
})
