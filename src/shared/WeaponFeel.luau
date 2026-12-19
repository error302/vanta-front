--!strict
-- ARC-7 virtual fire feel. Pure math shared by the server cadence check and
-- the local presentation. Values are game tuning, not real ballistics.
local WeaponFeel = {}

WeaponFeel.Version = 1
WeaponFeel.Capacity = 24
WeaponFeel.FireInterval = 0.108
WeaponFeel.ReloadTime = 1.45
WeaponFeel.BurstReset = 0.34

-- Camera and viewmodel kick. Pitch is radians per shot.
WeaponFeel.Recoil = table.freeze({
	Pitch = 0.0115,
	Yaw = 0.0052,
	Kick = 0.95,
	Return = 10.5,
	ViewClimb = 0.62,
})

-- Base spread in degrees for each stance, plus bloom added per shot.
WeaponFeel.Spread = table.freeze({
	Idle = 0.34,
	Focus = 0.07,
	Moving = 0.82,
	Sprint = 2.1,
	Airborne = 1.65,
	Prone = 0.2,
	PerShot = 0.2,
	MaxBloom = 2.4,
	BloomDecay = 6.4,
})

-- Server cadence tolerance for latency between accepted shots.
WeaponFeel.Tolerance = 0.03

function WeaponFeel.CanFire(lastShot: number, now: number): boolean
	return now - lastShot >= WeaponFeel.FireInterval - WeaponFeel.Tolerance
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

return table.freeze(WeaponFeel)
