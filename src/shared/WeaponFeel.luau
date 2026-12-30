--!strict
-- ARC-7 virtual fire feel. Pure math shared by the server cadence check and
-- the local presentation. Values are game tuning, not real ballistics.
local WeaponFeel = {}

WeaponFeel.Version = 1
WeaponFeel.Capacity = 24
WeaponFeel.FireInterval = 0.1
WeaponFeel.ReloadTime = 1.45
WeaponFeel.BurstReset = 0.34

-- Camera and viewmodel kick. Pitch is radians per shot.
WeaponFeel.Recoil = table.freeze({
	Pitch = 0.0115,
	Yaw = 0.0052,
	Kick = 1.22,
	Return = 13.5,
	ViewClimb = 0.62,
})

-- Base spread in degrees for each stance, plus bloom added per shot.
WeaponFeel.Spread = table.freeze({
	Idle = 0.3,
	Focus = 0.05,
	Moving = 0.72,
	Sprint = 1.85,
	Airborne = 1.45,
	Prone = 0.18,
	PerShot = 0.18,
	MaxBloom = 2.2,
	BloomDecay = 8.5,
})

-- Local frame tolerance. The server validates arrival times separately.
WeaponFeel.Tolerance = 0.001

-- Server aim validation for the Pulse payload. The client reports the camera
-- ray direction; the server re-derives the target direction from the
-- authoritative head position and rejects anything outside these cones.
WeaponFeel.AimCone = table.freeze({
	-- Widest legal scatter is 4.5 degrees (sprint 2.1 + max bloom 2.4). The
	-- remainder covers camera-to-head parallax in third person and head drift
	-- over one round trip while moving.
	Shot = math.rad(18),
	-- Third-person free look, fast mobile flicks and steep vertical aim stay usable,
	-- while shots outside the front hemisphere around character facing are rejected.
	View = math.rad(92),
})

-- True when toTarget, normalized, lies within maxAngle radians of look.
-- Zero-length, NaN or negative-angle inputs never pass, so a malformed or
-- empty payload fails closed.
function WeaponFeel.AimWithinCone(look: Vector3, toTarget: Vector3, maxAngle: number): boolean
	if not (maxAngle >= 0) then
		return false
	end
	local lookLength = look.Magnitude
	local targetLength = toTarget.Magnitude
	if not (lookLength > 0) or not (targetLength > 0) then
		return false
	end
	local dot = look:Dot(toTarget) / (lookLength * targetLength)
	if dot ~= dot then
		return false
	end
	return math.acos(math.clamp(dot, -1, 1)) <= maxAngle + 1e-6
end

function WeaponFeel.CanFire(lastShot: number, now: number, intervalScale: number?): boolean
	return now - lastShot >= WeaponFeel.FireInterval * (intervalScale or 1) - WeaponFeel.Tolerance
end

-- Preserve the scheduled cycle across small frame overruns. Never bank a
-- missed shot after a pause, and never advance multiple shots in one frame.
function WeaponFeel.NextPulse(due: number, now: number, scale: number): number
	local late = now - due
	local anchor = if late > 1 / 30 + 1e-6 then now else math.max(due, now - 0.020)
	return anchor + WeaponFeel.FireInterval * scale
end

-- Index restarts when the trigger pauses longer than BurstReset.
function WeaponFeel.ShotIndex(count: number, sinceLast: number): number
	if sinceLast > WeaponFeel.BurstReset then
		return 1
	end
	return count + 1
end

-- Deterministic recoil curve so tests and QA can replay the same sequence.
function WeaponFeel.Kick(shot: number): (number, number)
	local index = math.max(1, math.floor(shot))
	local climb = 0.82 + 0.18 * math.sin(index * 1.7)
	local sideways = math.sin(index * 2.31) * 0.65 + (if index % 2 == 0 then 0.25 else -0.25)
	return WeaponFeel.Recoil.Pitch * climb, WeaponFeel.Recoil.Yaw * sideways
end

function WeaponFeel.BaseSpread(stance: string, focus: boolean, moving: boolean): number
	local s = WeaponFeel.Spread
	if stance == "Airborne" then
		return s.Airborne
	end
	if stance == "Prone" then
		return if focus then s.Focus else s.Prone
	end
	if focus then
		return s.Focus
	end
	if stance == "Sprint" or stance == "Tactical" then
		return s.Sprint
	end
	return if moving then s.Moving else s.Idle
end

-- Bloom rises with sustained fire and decays after the trigger pauses.
function WeaponFeel.Bloom(bloom: number, fired: boolean, dt: number): number
	local s = WeaponFeel.Spread
	if fired then
		return math.min(s.MaxBloom, bloom + s.PerShot)
	end
	return math.max(0, bloom - s.BloomDecay * bloom * dt - 0.05 * dt)
end

function WeaponFeel.SpreadDegrees(base: number, bloom: number): number
	return base + bloom
end

-- ---------------------------------------------------------------------------
-- Viewmodel presentation (client-only). These clocks and poses never change
-- ammo, cadence, spread, damage or the server-owned aim contract.
-- ---------------------------------------------------------------------------

local presentation = {
	EquipTime = 0.16,
	AimInTime = 0.12,
	AimOutTime = 0.1,
	InspectTime = 1.9,
	InspectReturn = 2.4,
	BreathRate = 1.25,
}
WeaponFeel.Presentation = table.freeze(presentation)

export type ViewInput = {
	ready: boolean,
	aim: boolean,
	stowed: boolean,
	blocked: boolean,
	reloading: boolean,
	inspect: boolean,
	fire: boolean,
	reduced: boolean,
}

export type ViewState = {
	equip: number,
	aim: number,
	inspect: number,
	inspecting: boolean,
	breath: number,
}

export type MountPose = {
	x: number,
	y: number,
	z: number,
	pitch: number,
	yaw: number,
	roll: number,
}

export type ReloadPose = {
	roll: number,
	lift: number,
	magOut: number,
	magIn: number,
	travel: number,
	grasp: number,
	seat: number,
}

local function moveToward(value: number, target: number, distance: number): number
	-- The epsilon absorbs float accumulation from many small frame steps so a
	-- finished transition lands on the target instead of 1e-16 short of it.
	if math.abs(target - value) <= distance + 1e-9 then
		return target
	end
	if value < target then
		return value + distance
	end
	return value - distance
end
WeaponFeel.MoveToward = moveToward

function WeaponFeel.NewView(): ViewState
	return { equip = 0, aim = 0, inspect = 0, inspecting = false, breath = 0 }
end

-- Camera and viewmodel sample the same clock before and after native camera input.
function WeaponFeel.NextAim(current: number, aiming: boolean, dt: number): number
	local duration = if aiming then presentation.AimInTime else presentation.AimOutTime
	return moveToward(current, if aiming then 1 else 0, math.max(0, dt) / duration)
end

-- Both cameras and the prop use the same visual clock, including quick reversals.
function WeaponFeel.FocusWeight(aim: number): number
	local a = math.clamp(if aim == aim then aim else 0, 0, 1)
	return a * a * (3 - 2 * a)
end

-- Clip only the far end of a decorative streak. Its near face stays on the prop.
function WeaponFeel.TraceSpan(distance: number): (number, number)
	if not (distance >= 0.05 and distance < math.huge) then
		return 0, 0
	end
	local length = math.min(distance, 240)
	return length, 0.5 * length / distance
end

-- Advance the visual state machine by dt seconds. Every transition is
-- rate-based, so 30, 60 and 120 fps produce the same pose at the same time.
function WeaponFeel.StepView(state: ViewState, input: ViewInput, dt: number): ViewState
	local step = if dt > 0 and dt == dt then dt else 0
	local p = presentation
	local equipTarget = if input.ready and not input.stowed then 1 else 0
	local equip = moveToward(state.equip, equipTarget, step / p.EquipTime)
	local canAim = input.aim and not input.stowed and not input.blocked
	local aim = WeaponFeel.NextAim(state.aim, canAim, step)
	local inspecting = state.inspecting
	local inspect = state.inspect
	if
		input.inspect
		and not inspecting
		and not input.stowed
		and not input.blocked
		and not input.reloading
		and not input.reduced
		and not input.aim
	then
		inspecting = true
		inspect = 0
	end
	if inspecting then
		if input.fire or input.aim or input.stowed or input.blocked or input.reloading or input.reduced then
			inspecting = false
		else
			inspect = math.min(1, inspect + step / p.InspectTime)
			if inspect >= 1 then
				-- The authored sequence ends neutral, so clearing is seamless.
				inspecting = false
				inspect = 0
			end
		end
	elseif inspect > 0 then
		inspect = moveToward(inspect, 0, step * p.InspectReturn)
	end
	local breath = (state.breath + step * p.BreathRate) % (math.pi * 2)
	return { equip = equip, aim = aim, inspect = inspect, inspecting = inspecting, breath = breath }
end

-- Hip-to-aim mount offset. At aim = 1 the eye attachment sits on the camera
-- optical axis: x = 0 and y cancels eyeY, so the M1-04-G sight contract holds.
function WeaponFeel.AimMount(aim: number, eyeY: number): MountPose
	local e = WeaponFeel.FocusWeight(aim)
	-- Keep rotation and height monotonic. The previous pitch arc dipped below
	-- the final pose and rocked the sight back up during the last few frames.
	local travel = e * (1 - e)
	return {
		x = (0.54 - 0.08 * e) * (1 - e),
		y = -0.51 * (1 - e) - eyeY * e,
		z = -1.83 - 0.23 * e,
		pitch = 0.035 * (1 - e),
		yaw = 0.129 * (1 - e),
		roll = -0.035 * (1 - e) + 0.022 * travel,
	}
end

local neutral: MountPose = { x = 0, y = 0, z = 0, pitch = 0, yaw = 0, roll = 0 }

-- Weapon rising from below on spawn or re-equip.
function WeaponEquipPose(equip: number): MountPose
	local e = 1 - math.clamp(if equip == equip then equip else 1, 0, 1)
	local k = e * e
	return { x = 0.08 * k, y = -0.36 * k, z = 0.24 * k, pitch = -0.38 * k, yaw = 0.22 * k, roll = 0.28 * k }
end
WeaponFeel.EquipPose = WeaponEquipPose

-- Short authored inspect turn: raise, twist, settle, return. The reduced
-- variant is a smaller readable turn for callers that keep it; StepView
-- cancels inspect when reduced motion is on.
function WeaponFeel.InspectPose(progress: number, reduced: boolean): MountPose
	local p = math.clamp(if progress == progress then progress else 0, 0, 1)
	if p <= 0 or p >= 1 then
		return table.clone(neutral)
	end
	local amp = if reduced then 0.32 else 1
	local envelope = math.sin(math.pi * p)
	local twist = math.sin(math.pi * math.clamp((p - 0.08) / 0.62, 0, 1))
	local settle = math.sin(math.pi * math.clamp((p - 0.55) / 0.4, 0, 1))
	return {
		x = -0.05 * twist * amp,
		y = 0.09 * envelope * amp,
		z = -0.07 * envelope * amp,
		pitch = (-0.22 * twist + 0.08 * settle) * amp,
		yaw = 0.55 * twist * amp,
		roll = 0.42 * twist * amp,
	}
end

-- Normalized refill phase from the server timestamp in VFRefill.
function WeaponFeel.ReloadPhase(startedAt: number, now: number, duration: number?): number
	if startedAt ~= startedAt or now ~= now then
		return 0
	end
	return math.clamp((now - startedAt) / math.max(0.01, duration or WeaponFeel.ReloadTime), 0, 1)
end

-- Reload beats on the server clock: tilt, magazine out, magazine in, seat.
-- Every component is zero at phase 0 and 1 so a finished or cancelled reload
-- returns to the neutral pose without a snap.
function WeaponFeel.ReloadPose(phase: number): ReloadPose
	local p = math.clamp(if phase == phase then phase else 0, 0, 1)
	local function bump(a: number, b: number): number
		if p <= a or p >= b then
			return 0
		end
		return math.sin(math.pi * (p - a) / (b - a))
	end
	local wave = if p <= 0 or p >= 1 then 0 else math.sin(math.pi * p)
	local function ease(a: number, b: number): number
		local t = math.clamp((p - a) / (b - a), 0, 1)
		return t * t * (3 - 2 * t)
	end
	return {
		roll = wave,
		lift = wave,
		magOut = bump(0.14, 0.42),
		magIn = bump(0.44, 0.66),
		-- Acquire the magazine before withdrawal and hold it through seating.
		travel = ease(0.18, 0.41) * (1 - ease(0.45, 0.66)),
		grasp = ease(0.015, 0.18) * (1 - ease(0.74, 0.94)),
		seat = bump(0.62, 0.76),
	}
end

-- Deterministic unit-disc sample in [-1, 1] for a seed and shot number.
function WeaponFeel.Scatter(seed: number, shot: number): (number, number)
	local a = math.abs(math.floor(seed))
	local b = math.max(1, math.floor(shot))
	local u = ((a * 73856093 + b * 19349663) % 104729) / 104729
	local v = ((a * 83492791 + b * 2971215073) % 1299709) / 1299709
	local r = math.sqrt(u)
	local angle = v * math.pi * 2
	return r * math.cos(angle), r * math.sin(angle)
end

-- PvP updates both counters, sometimes on different replication frames.
function WeaponFeel.Elimination(pvp: boolean, downs: number, priorDowns: number, kills: number, priorKills: number): boolean
	return if pvp then kills > priorKills else downs > priorDowns
end

function WeaponFeel.Marker(age: number, elimination: boolean, reduced: boolean, shake: number): (number, number)
	local t = math.clamp(age, 0, 1)
	local scale = if reduced then 1 else 1 + (if elimination then 0.62 else 0.38) * (1 - t) ^ 2 * shake
	return scale, math.clamp((t - 0.55) / 0.45, 0, 1)
end

-- Pooled impact streaks spread along the struck surface and slow as
-- they cool. Local decoration only, independent of hit confirmation.
function WeaponFeel.Spark(t: number, index: number): (number, number, number)
	local age = math.clamp(t, 0, 1)
	local progress = age * (1.65 - 0.65 * age)
	local radius = 0.045 + progress * (0.31 + 0.12 * (index % 4))
	local depth = 0.065 + progress * (0.13 + 0.06 * (index % 3))
	return radius, depth, (1 - age) * (1 + age)
end

return table.freeze(WeaponFeel)
