local schema = require("../src/shared/ProfileSchema")

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

local profile = schema.New()
check(profile.version == schema.Version, "new profile has the current version")
check(profile.xp == 0 and profile.credits == 0 and profile.matches == 0, "no invented progression")
check(profile.shots == 0 and profile.hits == 0, "no invented stats")
check(profile.operator == "op_zero" and profile.primary == "ar_01" and profile.secondary == "side_01", "starter kit")
check(profile.owned.op_zero and profile.owned.op_nova and not profile.owned.op_phantom, "only starters owned")
check(profile.arcBuild == 0, "factory attachment build")
local settingCount = 0
for id, value in schema.DefaultSettings do
	check(profile.settings[id] == value, "default setting " .. id)
	settingCount += 1
end
check(settingCount == 20, "twenty persisted settings")
check(schema.Settings({}).VFQuickModes == 63, "existing profiles default to every available mode")
for _, mask in {0, 7, 39, 63} do
	check(schema.Settings({VFQuickModes = mask}).VFQuickModes == mask, "playlist filter round trip")
end
for _, invalid in {-1, 0.5, 64} do
	check(not schema.SetSetting(profile, "VFQuickModes", invalid), "reject invalid saved mode mask")
end
local other = schema.New()
other.settings.VFTextScale = 130
other.owned.op_phantom = true
check(schema.New().settings.VFTextScale == 100, "settings tables are independent")
check(not schema.New().owned.op_phantom, "owned tables are independent")

-- One validated value.
check(schema.Setting("VFGraphicsPreset", "High") == "High", "known option accepted")
check(schema.Setting("VFGraphicsPreset", "Ultra") == nil, "unknown option rejected")
check(schema.Setting("VFReducedFlash", true) == true, "flashes can be reduced independently")
check(schema.Setting("VFReducedFlash", 0) == false, "flash reduction can be restored")
check(schema.Setting("VFReducedFlash", "on") == nil, "invalid flash state rejected")
check(schema.Setting("VFReducedMotion", true) == true, "boolean toggle accepted")
check(schema.Setting("VFReducedMotion", 1) == true, "numeric toggle accepted")
check(schema.Setting("VFReducedMotion", "yes") == nil, "bad toggle rejected")
check(schema.Setting("VFReduceShake", "Low") == "Low", "reduce camera shake accepts Low")
check(schema.Setting("VFReduceShake", "Max") == nil, "reduce camera shake rejects unknown level")
check(schema.Setting("VFReduceFlash", "Full") == "Full", "reduce flash accepts Full")
check(schema.Setting("VFReduceFlash", 0) == nil, "reduce flash rejects a number")
check(schema.Setting("VFVolumeMaster", 250) == 100, "number clamps to max")
check(schema.Setting("VFVolumeMaster", -20) == 0, "number clamps to min")
check(schema.Setting("VFVolumeMaster", 0 / 0) == nil, "NaN rejected")
check(schema.Setting("VFTextScale", 118) == 118, "number rounds inside range")
check(schema.Setting("VFNope", 1) == nil, "unknown setting rejected")

-- Sanitizing a saved payload.
local dirty = {
	xp = -4,
	credits = "lots",
	matches = 3.9,
	shots = 10,
	hits = 99,
	operator = "bad id!",
	primary = "sr_01",
	arcBuild = -2,
	settings = { VFTextScale = 500, VFColorblind = 1, VFGraphicsPreset = "Ultra", VFVolumeMusic = "loud" },
	remaps = { Pulse = "F", Aim = "W", Roll = "F", Nope = "G", View = "bad key" },
}
local clean = schema.Sanitize(dirty)
check(clean.xp == 0 and clean.matches == 3, "bad numbers sanitize")
check(clean.hits == 10, "hits never exceed shots")
check(clean.operator == "op_zero", "invalid operator falls back")
check(clean.primary == "sr_01", "valid weapon id kept")
check(clean.arcBuild == 0, "negative build clamps")
check(clean.settings.VFTextScale == 130, "setting clamps to max")
check(clean.settings.VFColorblind == true, "saved 1 becomes true")
check(clean.settings.VFGraphicsPreset == "Medium", "invalid option falls back")
check(clean.settings.VFVolumeMusic == 70, "invalid number falls back")
check((clean.remaps.Pulse == "F") ~= (clean.remaps.Roll == "F"), "duplicate key kept exactly once")
check(clean.remaps.Aim == nil, "reserved movement key dropped")
check(clean.remaps.View == nil and clean.remaps.Nope == nil, "invalid remaps dropped")
check(schema.Sanitize(nil).operator == "op_zero", "missing payload uses defaults")

-- v0 migration: flat attributes become settings, arcBuild moves in.
local migrated = schema.Migrate({
	xp = 1500,
	credits = 40,
	level = 9,
	operator = "op_nova",
	VFArcBuild = 13,
	VFTextScale = 130,
	VFMenuPerspective = "TPS",
})
check(migrated.xp == 1500 and migrated.credits == 40, "v0 progression kept")
check(migrated.arcBuild == 13, "v0 attachment build kept")
check(migrated.settings.VFTextScale == 130 and migrated.settings.VFMenuPerspective == "TPS", "v0 settings kept")
check(migrated.operator == "op_nova", "v0 operator kept")

-- Idempotent awards.
local award = schema.New()
check(schema.Award(award, "match-1", 120, 10), "first award applies")
check(not schema.Award(award, "match-1", 120, 10), "duplicate award rejected")
check(award.xp == 120 and award.credits == 10 and award.matches == 1, "duplicate did not double count")
check(schema.Award(award, "match-2", -50, -5), "negative award is accepted as zero")
check(award.xp == 120 and award.credits == 10 and award.matches == 2, "negative values never subtract")
check(not schema.Award(award, "", 1, 1), "empty key rejected")

-- Match progression: real participation, objective contribution, bounded win
-- bonuses, no rewards for idle players/unsupported modes, preserved legacy XP.
local loss = schema.MatchBreakdown("TDM", "Loss", 1, 0, 0)
check(loss.total == 63 and loss.outcome == 0, "participating loss earns XP")
check(schema.MatchBreakdown("TDM", "Win", 0, 0, 0).total == 0, "idle win no XP")
check(schema.MatchBreakdown("DOMINATION", "Win", 0, 0, 3).total == 115, "objective-only participation earns XP")
check(schema.MatchBreakdown("RELAY", "Win", 999999, 999999, 999999).total == 325, "bounded award")
check(schema.MatchBreakdown("SOLO RELAY", "Complete", 0, 0, 3).total == 160, "complete solo run")
check(schema.MatchBreakdown("SOLO RELAY", "Expired", 0, 0, 1).total == 65, "partial solo run")
check(schema.MatchBreakdown("SOLO RELAY", "Expired", 0, 0, 0).total == 0, "idle solo timeout")
for _, args in {
	{ "EXPLORE", "Complete", 0, 0, 3 }, { "TDM", "Complete", 0, 0, 0 },
	{ "SOLO RELAY", "Complete", 0, 0, 1 }, { "SOLO RELAY", "Expired", 0, 0, 3 },
	{ "TDM", "Loss", 0 / 0, 0, 1 }, { "TDM", "Loss", -2, 0, 1 }, { "TDM", "Win", 0, math.huge, 0 },
} do
	check(schema.MatchBreakdown(table.unpack(args)) == nil, "invalid match evidence rejected")
end
local legacy = schema.Migrate({ version = 2, xp = 990, matches = 5, credits = 17, awarded = { old = true } })
local one, two = schema.Sanitize(legacy), schema.Sanitize(legacy)
check(schema.ApplyMatchAward(one, "match_server-1", loss.total), "new valid receipt")
check(not schema.ApplyMatchAward(one, "match_server-1", 325), "receipt replay rejected")
check(not schema.ApplyMatchAward(one, "wrong", 50) and not schema.ApplyMatchAward(one, "match_invalid", 9999), "invalid receipt rejected")
check(one.xp == 1053 and one.matches == 6 and one.credits == 17, "XP crosses rank threshold while preserving credits")
check(schema.ApplyMatchAward(two, "match_server-2", 160), "independent server receipt")
check(schema.ApplyMatchAward(two, "match_server-1", 63), "same receipt arrives from another session")
schema.MergeMatchProgress(one, two)
check(one.xp == 1213 and one.matches == 7 and one.awarded.old and one.credits == 17, "merge receipts once across servers")
schema.MergeMatchProgress(one, two)
check(one.xp == 1213 and one.matches == 7, "merge idempotence")
local corrupt = schema.Migrate({ xp = 9, matches = 0, matchAwards = { match_corrupt = 160 } })
check(not next(corrupt.matchAwards) and corrupt.xp == 9 and corrupt.matches == 0, "malformed stored receipt cannot fabricate progression")
local loaded = schema.Migrate(schema.Sanitize(one))
check(not schema.ApplyMatchAward(loaded, "match_server-1", 63) and loaded.xp == 1213, "persisted replay rejected")
check(schema.ApplyMatchAward(loaded, "match_idle", 0) and loaded.matches == 8 and loaded.xp == 1213, "zero-XP receipt preserves completed-match count")
print(string.format("%d profile schema checks passed", count))
