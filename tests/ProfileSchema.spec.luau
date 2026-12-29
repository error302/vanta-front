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
check(settingCount == 19, "nineteen persisted settings")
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

print(string.format("%d profile schema checks passed", count))
