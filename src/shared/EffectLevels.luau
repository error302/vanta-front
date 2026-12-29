--!strict
-- FEEL-PASS-33: shared accessibility levels for camera shake and screen flash.
-- Pure Luau (no Roblox APIs) so Lune specs can verify every rule.
-- "Off" keeps the full effect. "Low" is the default mild reduction. "Full" is
-- the strongest reduction. These settings only scale presentation; they never
-- change damage, aim, cadence, rewards or input.
local EffectLevels = {}

EffectLevels.Values = table.freeze({ "Off", "Low", "Full" })
EffectLevels.Default = "Low"

local ShakeScale = table.freeze({ Off = 1, Low = 0.5, Full = 0 })
local FlashScale = table.freeze({ Off = 1, Low = 0.5, Full = 0 })
-- Weapon kick is never removed: the viewmodel still reads as firing, and
-- recoil never moves the aim point.
local KickScale = table.freeze({ Off = 1, Low = 0.8, Full = 0.55 })

-- Accepts only the three named levels. Anything else falls back to the
-- supplied fallback, then to the shipped default.
function EffectLevels.Sanitize(value: any, fallback: string?): string
	if type(value) == "string" and ShakeScale[value] ~= nil then
		return value
	end
	if type(fallback) == "string" and ShakeScale[fallback] ~= nil then
		return fallback
	end
	return EffectLevels.Default
end

-- One stepper move: -1 goes toward Off (more effect), +1 toward Full (more
-- reduction). It clamps at both ends so the setting never wraps silently.
function EffectLevels.Step(value: any, direction: number): string
	local index = table.find(EffectLevels.Values, EffectLevels.Sanitize(value)) or 2
	local step = if direction > 0 then 1 elseif direction < 0 then -1 else 0
	return EffectLevels.Values[math.clamp(index + step, 1, #EffectLevels.Values)]
end

-- A valid new level always wins, so the SETTINGS row shows what plays. The
-- legacy boolean "Reduce flashes" toggle (VFReducedFlash = true) still means
-- Full, but only when the new attribute is missing. A missing level then uses
-- the fallback level.
function EffectLevels.Resolve(level: any, legacy: any, fallback: string?): string
	if type(level) == "string" and ShakeScale[level] ~= nil then
		return level
	end
	if legacy == true then
		return "Full"
	end
	return EffectLevels.Sanitize(level, fallback)
end

-- 1 = full effect, 0 = removed. Multiplies camera punch, reload tap, landing
-- weight and HUD pop/punch motion. The legacy flash toggle does not change it;
-- head bob and sway stay under Camera motion.
function EffectLevels.Shake(level: any, fallback: string?): number
	return ShakeScale[EffectLevels.Sanitize(level, fallback)]
end

-- 1 = full effect, 0 = removed. Multiplies muzzle flash, tracer sparks, hit
-- marker pop and the red damage edge.
function EffectLevels.Flash(level: any, legacy: any?, fallback: string?): number
	return FlashScale[EffectLevels.Resolve(level, legacy, fallback)]
end

-- Opacity of the HUD damage flash: the red top line and the red edge frames.
-- Off keeps it (1), Low softens it (0.675), Full removes it (0) so only the
-- low-health veil can show. The legacy toggle maps to Full and returns 0.
function EffectLevels.HitFlash(level: any, legacy: any?, fallback: string?): number
	local flash = EffectLevels.Flash(level, legacy, fallback)
	if flash <= 0 then
		return 0
	end
	return 0.35 + 0.65 * flash
end

-- Viewmodel recoil multiplier. Always above zero.
function EffectLevels.Kick(level: any, fallback: string?): number
	return KickScale[EffectLevels.Sanitize(level, fallback)]
end

return table.freeze(EffectLevels)
