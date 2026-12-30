--!strict
-- FEEL-PASS-34: pure math for the damage direction indicator.
-- The server marks the victim character with the attacker position (VFHitFrom)
-- and server time (VFHitAt). The client turns that into a screen bearing
-- relative to the camera heading. No aim, spread or camera state is touched.
local HurtDirection = {}

HurtDirection.FromAttr = "VFHitFrom"
HurtDirection.AtAttr = "VFHitAt"
HurtDirection.Life = 1.15
-- First share of Life that stays at full opacity before the fade.
HurtDirection.Hold = 0.3
-- Reduce flash never removes the marker: it only lowers its opacity, so the
-- direction of a hit stays readable at every level.
HurtDirection.MinOpacity = 0.65

-- Network delivery and a temporarily hidden HUD must not restart a hit.
-- Use server time once on arrival and advance on the existing local clock.
function HurtDirection.LocalStart(stamp: number, serverNow: number, now: number): number?
	local age = serverNow - stamp
	if age ~= age or age < -0.25 or age >= HurtDirection.Life then
		return nil
	end
	return now - math.max(0, age)
end

-- Degrees clockwise from the camera heading: 0 ahead, +90 right, -90 left,
-- 180 behind. The camera pitch is ignored. A source directly above or below
-- the player, or a missing heading, returns 0 (ahead).
function HurtDirection.Bearing(look: Vector3, origin: Vector3, source: Vector3): number
	local fx, fz = look.X, look.Z
	local dx, dz = source.X - origin.X, source.Z - origin.Z
	local flat = math.sqrt(fx * fx + fz * fz)
	local gap = math.sqrt(dx * dx + dz * dz)
	if flat < 1e-4 or gap < 1e-4 then
		return 0
	end
	local ahead = (fx * dx + fz * dz) / (flat * gap)
	local right = (-fz * dx + fx * dz) / (flat * gap)
	return math.deg(math.atan2(right, ahead))
end

-- 1 while held, then an ease-out fade to 0 at the end of the life.
function HurtDirection.Opacity(age: number, life: number?): number
	local span = life or HurtDirection.Life
	if age < 0 or span <= 0 or age >= span then
		return 0
	end
	local hold = span * HurtDirection.Hold
	if age <= hold then
		return 1
	end
	local t = (age - hold) / (span - hold)
	return (1 - t) * (1 - t)
end

-- Opacity after Reduce flash: Off = 1, Low = 0.825, Full = 0.65 at full hold.
function HurtDirection.Visual(age: number, flash: number?): number
	local level = math.clamp((if flash == nil then 1 else flash), 0, 1)
	return HurtDirection.Opacity(age) * (HurtDirection.MinOpacity + (1 - HurtDirection.MinOpacity) * level)
end

return table.freeze(HurtDirection)
