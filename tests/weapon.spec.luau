--!strict
-- ARC-7 fire cadence, recoil curve, spread and bloom checks.
local roblox = require("@lune/roblox")
local feel = require("../src/shared/WeaponFeel")
local v = roblox.Vector3.new

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

check(feel.Capacity == 24 and feel.ReloadTime == 1.45, "ARC-7 virtual capacity and reload")
check(feel.FireInterval > 0.09 and feel.FireInterval < 0.13, "ARC-7 cycle in a responsive automatic range")

-- Cadence.
check(not feel.CanFire(0, 0.05), "cannot fire before cycle")
check(feel.CanFire(0, feel.FireInterval), "can fire at interval")
check(feel.CanFire(0, feel.FireInterval - feel.Tolerance), "latency tolerance accepted")
check(not feel.CanFire(0, feel.FireInterval - feel.Tolerance - 0.005), "faster than tolerance rejected")
check(feel.CanFire(-100, 0), "first shot allowed")

-- Burst index resets after a pause.
check(feel.ShotIndex(5, 0.1) == 6, "burst continues")
check(feel.ShotIndex(5, feel.BurstReset + 0.01) == 1, "burst resets after pause")

-- Recoil climb is bounded and alternates laterally.
local maxPitch = 0
local minPitch = math.huge
local signSum = 0
for shot = 1, 30 do
	local pitch, yaw = feel.Kick(shot)
	maxPitch = math.max(maxPitch, pitch)
	minPitch = math.min(minPitch, pitch)
	check(pitch > 0 and pitch <= feel.Recoil.Pitch * 1.01, "pitch climbs within bounds at shot " .. shot)
	check(math.abs(yaw) <= feel.Recoil.Yaw * 1.0, "yaw stays within bounds at shot " .. shot)
	signSum += if yaw > 0 then 1 else -1
end
check(maxPitch > minPitch and math.abs(signSum) < 30, "recoil is not constant or one-sided")
local p1, y1 = feel.Kick(7)
local p2, y2 = feel.Kick(7)
check(p1 == p2 and y1 == y2, "recoil curve is deterministic")

-- Stance spread ordering.
check(feel.BaseSpread("Idle", false, false) < feel.BaseSpread("Idle", false, true), "moving spreads more than idle")
check(feel.BaseSpread("Idle", true, true) == feel.Spread.Focus, "focus tightens moving spread")
check(feel.BaseSpread("Idle", true, true) < feel.BaseSpread("Idle", false, false), "ADS is tighter than hip")
check(feel.BaseSpread("Sprint", false, true) > feel.BaseSpread("Idle", false, true), "sprint is least accurate")
check(feel.BaseSpread("Airborne", true, true) == feel.Spread.Airborne, "airborne ignores focus")
check(feel.BaseSpread("Prone", false, false) < feel.BaseSpread("Idle", false, false), "prone is stable")
check(feel.BaseSpread("Prone", true, false) == feel.Spread.Focus, "focused prone is tightest")

-- Bloom grows per shot, caps and decays without firing.
local bloom = 0
for _ = 1, 60 do
	bloom = feel.Bloom(bloom, true, 0.108)
end
check(math.abs(bloom - feel.Spread.MaxBloom) < 1e-9, "bloom caps at max")
local before = bloom
local after = feel.Bloom(bloom, false, 0.5)
check(after < before and after >= 0, "bloom decays when the trigger pauses")
check(feel.Bloom(0, false, 10) == 0, "bloom floor is zero")
local halves = feel.Bloom(1, false, 0.1)
check(halves > 0 and halves < 1, "bloom decay is frame-rate independent and bounded")

-- Deterministic scatter inside the unit disc.
local maxR = 0
for shot = 1, 500 do
	local x, y = feel.Scatter(12345, shot)
	local r = math.sqrt(x * x + y * y)
	if r > maxR then
		maxR = r
	end
	check(r <= 1.0001, "scatter inside unit disc at shot " .. shot)
end
check(maxR > 0.7, "scatter uses the full radius")
local ax, ay = feel.Scatter(999, 3)
local bx, by = feel.Scatter(999, 3)
check(ax == bx and ay == by, "scatter is deterministic")
local cx, cy = feel.Scatter(999, 4)
check(ax ~= cx or ay ~= cy, "scatter changes per shot")
local seedA = feel.Scatter(0, 1)
local seedB = feel.Scatter(0, 1)
check(seedA == seedB, "zero seed stays deterministic")

-- Aim cone: inside, outside, boundary and degenerate inputs.
local forward = v(0, 0, -1)
local function tilt(degrees: number): any
	local r = math.rad(degrees)
	return v(0, math.sin(r), -math.cos(r))
end
check(feel.AimWithinCone(forward, forward, math.rad(10)), "cone accepts identical aim")
check(feel.AimWithinCone(forward, tilt(9.9), math.rad(10)), "cone accepts inside the limit")
check(not feel.AimWithinCone(forward, tilt(10.1), math.rad(10)), "cone rejects outside the limit")
check(feel.AimWithinCone(forward, tilt(10), math.rad(10)), "cone accepts the boundary")
check(not feel.AimWithinCone(forward, -forward, math.rad(179)), "cone rejects the opposite direction")
check(feel.AimWithinCone(v(0, 0, -5), v(0, 0, -0.25), math.rad(1)), "cone normalizes non-unit inputs")
check(feel.AimWithinCone(v(3, 0, 0), v(0, 9, 0), math.rad(90)), "cone normalizes both axes")
check(not feel.AimWithinCone(v(0, 0, 0), forward, math.rad(10)), "cone rejects zero-length look")
check(not feel.AimWithinCone(forward, v(0, 0, 0), math.rad(10)), "cone rejects zero-length target")
check(not feel.AimWithinCone(forward, forward, -0.1), "cone rejects a negative angle")
check(not feel.AimWithinCone(v(0 / 0, 0, 0), forward, math.rad(10)), "cone rejects NaN aim")

print(`weapon.spec.luau: {count} checks passed`)
