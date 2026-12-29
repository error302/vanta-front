local levels = require("../src/shared/EffectLevels")
local schema = require("../src/shared/ProfileSchema")

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

-- FEEL-PASS-33: three named levels, Low by default.
check(#levels.Values == 3, "three effect levels")
check(levels.Values[1] == "Off" and levels.Values[2] == "Low" and levels.Values[3] == "Full", "level order")
check(levels.Default == "Low", "default level is Low")

-- Validation.
check(levels.Sanitize("Off") == "Off", "off accepted")
check(levels.Sanitize("Low") == "Low", "low accepted")
check(levels.Sanitize("Full") == "Full", "full accepted")
check(levels.Sanitize(nil) == "Low", "missing value uses default")
check(levels.Sanitize("off") == "Low", "wrong case rejected")
check(levels.Sanitize(1) == "Low", "number rejected")
check(levels.Sanitize("Max", "Full") == "Full", "invalid value uses explicit fallback")
check(levels.Sanitize(nil, "Bogus") == "Low", "invalid fallback uses default")

-- One stepper move clamps at both ends.
check(levels.Step("Low", 1) == "Full", "plus increases reduction")
check(levels.Step("Low", -1) == "Off", "minus decreases reduction")
check(levels.Step("Off", -1) == "Off", "off clamps low")
check(levels.Step("Full", 1) == "Full", "full clamps high")
check(levels.Step("Off", 0) == "Off", "zero keeps value")
check(levels.Step(nil, 1) == "Full", "missing value steps from default")
check(levels.Step("Low", 1) ~= "Off" and levels.Step("Full", 1) ~= "Off", "stepper never wraps")

-- Scales: Off keeps everything, Low halves, Full removes.
check(levels.Shake("Off") == 1, "shake off keeps full effect")
check(levels.Shake("Low") == 0.5, "shake low halves the effect")
check(levels.Shake("Full") == 0, "shake full removes the effect")
check(levels.Flash("Off") == 1, "flash off keeps full effect")
check(levels.Flash("Low") == 0.5, "flash low halves the effect")
check(levels.Flash("Full") == 0, "flash full removes the effect")
check(levels.Shake(nil) == 0.5 and levels.Flash(nil) == 0.5, "missing attributes default to Low")
check(levels.Kick("Off") == 1 and levels.Kick("Low") == 0.8 and levels.Kick("Full") == 0.55, "weapon kick scales")
check(levels.Kick("Full") > 0, "full shake keeps weapon kick readable")
check(levels.Flash("Low", true) == 0.5, "a valid flash level wins over the legacy toggle")
check(levels.Flash(nil, true) == 0, "legacy toggle means Full when the flash level is missing")
check(levels.Flash("Full", false) == 0, "legacy false keeps the new level")
check(levels.Shake("Off") == 1 and levels.Shake(nil) == 0.5, "shake level ignores the legacy flash toggle")

-- Profile schema stores and validates both settings, with the same level list.
for _, id in { "VFReduceShake", "VFReduceFlash" } do
	local rule = schema.SettingRules[id]
	check(rule ~= nil and rule.kind == "option", id .. " is an option")
	check(#rule.values == #levels.Values, id .. " has the same level count")
	for index, value in levels.Values do
		check(rule.values[index] == value, id .. " level " .. value .. " matches")
	end
end
local profile = schema.New()
check(profile.settings.VFReduceShake == "Low", "new profiles default shake Low")
check(profile.settings.VFReduceFlash == "Low", "new profiles default flash Low")
check(
	schema.SetSetting(profile, "VFReduceShake", "Full") == true and profile.settings.VFReduceShake == "Full",
	"shake level saved"
)
check(
	schema.SetSetting(profile, "VFReduceFlash", "Off") == true and profile.settings.VFReduceFlash == "Off",
	"flash level saved"
)
check(
	schema.SetSetting(profile, "VFReduceShake", "Ultra") == false and profile.settings.VFReduceShake == "Full",
	"bad level rejected"
)
check(schema.SetSetting(profile, "VFReduceFlash", "full") == false, "wrong case level rejected")
check(schema.Setting("VFReduceShake", "Off") == "Off", "schema accepts off")
check(schema.Setting("VFReduceFlash", "Low") == "Low", "schema accepts low")
check(schema.Setting("VFReduceFlash", nil) == nil, "missing setting rejected")
local clean = schema.Sanitize({ settings = { VFReduceShake = "Full", VFReduceFlash = "Max" } })
check(clean.settings.VFReduceShake == "Full", "saved shake level kept")
check(clean.settings.VFReduceFlash == "Low", "saved bad flash level falls back to Low")
local migrated = schema.Migrate({ VFReducedFlash = true, VFTextScale = 115 })
check(migrated.settings.VFReducedFlash == true, "legacy v0 toggle migrates")
check(migrated.settings.VFReduceFlash == "Full", "v0 legacy toggle becomes Reduce flash Full")
check(
	schema.Migrate({ VFReducedFlash = true, VFReduceFlash = "Off" }).settings.VFReduceFlash == "Off",
	"a saved flash level beats the legacy toggle"
)

-- GAMEFEEL-33 fix (29 Dec 2026): the HUD damage flash (top line and red edges) must vanish at Full.
check(levels.HitFlash("Off") == 1, "hit flash off keeps the full damage flash")
check(math.abs(levels.HitFlash("Low") - 0.675) < 1e-9, "hit flash low keeps its partial tint")
check(levels.HitFlash("Full") == 0, "hit flash full removes the damage flash")
check(
	levels.HitFlash("Off", true) == 1 and levels.HitFlash(nil, true) == 0,
	"hit flash level wins; legacy toggle means Full when the level is missing"
)
check(math.abs(levels.HitFlash(nil) - 0.675) < 1e-9, "missing level keeps the default partial tint")
check(levels.HitFlash("Low") > 0 and levels.HitFlash("Low") < levels.HitFlash("Off"), "low softens without hiding")

print(string.format("effectLevels.spec.luau: %d checks passed", count))
