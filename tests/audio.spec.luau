--!strict
-- Pure audio mix math: bus gains, voice budget, spatial falloff, variant
-- selection, surface tagging and reload-phase helpers. No Roblox instances.
-- Also checks the CC0 source mapping under assets/audio/cc0.
local mixer = require("../src/shared/AudioMixer")

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

-- Bus table.
check(#mixer.BusOrder == 8, "eight named buses")
local seen: { [string]: boolean } = {}
for _, name in mixer.BusOrder do
	check(not seen[name], "bus " .. name .. " is unique")
	seen[name] = true
	check(mixer.BaseGain[name] ~= nil, "bus " .. name .. " has a base gain")
end
check(mixer.BaseGain.MASTER == 1, "master is unity")
check(mixer.BaseGain.WEAPON_LOCAL > mixer.BaseGain.WEAPON_WORLD, "local weapon louder than world")
check(mixer.BaseGain.WEAPON_WORLD > mixer.BaseGain.FOOTSTEPS, "world weapon over footsteps")
check(mixer.BaseGain.FOOTSTEPS > mixer.BaseGain.ENVIRONMENT, "footsteps over ambience")
check(mixer.BaseGain.MUSIC < mixer.BaseGain.UI, "music sits under UI")
-- Starting relative mix from animation bible 5.8.4.
check(
	mixer.BaseGain.MASTER == 1
		and mixer.BaseGain.WEAPON_LOCAL == 0.7
		and mixer.BaseGain.WEAPON_WORLD == 0.55
		and mixer.BaseGain.FOLEY == 0.35
		and mixer.BaseGain.FOOTSTEPS == 0.4
		and mixer.BaseGain.ENVIRONMENT == 0.18
		and mixer.BaseGain.UI == 0.45
		and mixer.BaseGain.MUSIC == 0.15,
	"bible starting mix is preserved"
)
for _, name in mixer.BusOrder do
	local attribute = mixer.Attribute[name]
	check(attribute ~= nil and string.sub(attribute, 1, 8) == "VFVolume", "bus " .. name .. " has a volume attribute")
end

-- Gain composition.
check(mixer.Gain("WEAPON_LOCAL", 100, 100) == mixer.BaseGain.WEAPON_LOCAL, "full gain is the base")
check(mixer.Gain("WEAPON_LOCAL", 50, 100) == mixer.BaseGain.WEAPON_LOCAL * 0.5, "master halves")
check(mixer.Gain("WEAPON_LOCAL", 100, 0) == 0, "slider zero is silent")
check(mixer.Gain("MASTER", 80, 100) == 0.8, "master bus follows the master slider")
check(mixer.Gain("FOOTSTEPS", 100, 150) == mixer.BaseGain.FOOTSTEPS, "slider above 100 clamps")
check(mixer.Gain("FOOTSTEPS", 100, -20) == 0, "negative slider clamps to silence")
check(mixer.Gain("FOOTSTEPS", 0 / 0, 100) == 0, "NaN master fails silent")
check(mixer.Gain("FOOTSTEPS", 100, 0 / 0) == 0, "NaN slider fails silent")
check(mixer.Gain("NOPE" :: any, 100, 100) == 0, "unknown bus is silent")
check(mixer.Clamp01(2) == 1 and mixer.Clamp01(-2) == 0 and mixer.Clamp01(0 / 0) == 0, "clamp01 is safe")

-- Decibels.
check(mixer.Decibels(1) == 0, "unity is zero dB")
check(math.abs(mixer.Decibels(0.5) - -6.0206) < 0.001, "half gain is about -6 dB")
check(mixer.Decibels(0) == -math.huge, "silence is negative infinity")

-- Voice budget.
local function voice(priority: number, startedAt: number): mixer.Voice
	return { bus = "WEAPON_LOCAL", priority = priority, startedAt = startedAt }
end
check(mixer.SelectVoice({}, 24, 1, 0) == 1, "empty pool takes the first slot")
check(mixer.SelectVoice({ voice(1, 0), voice(1, 1) }, 24, 1, 2) == 3, "under cap appends")
check(mixer.SelectVoice({}, 0, 1, 0) == nil, "zero cap refuses")
local pool = { voice(3, 0), voice(1, 0.5), voice(2, 0.9) }
check(mixer.SelectVoice(pool, 3, 2, 2) == 2, "steals the lowest priority")
local tied = { voice(1, 0.8), voice(1, 0.2), voice(2, 0.4) }
check(mixer.SelectVoice(tied, 3, 1, 2) == 2, "ties steal the oldest")
local loud = { voice(5, 0), voice(5, 1) }
check(mixer.SelectVoice(loud, 2, 1, 2) == nil, "never steals a much louder voice")
check(mixer.SelectVoice(pool, 3, 3, 2) ~= nil, "equal priority may recycle")

-- Event dedupe.
check(mixer.Accept(-1, 0, 7, 10, 0.25), "first event accepted")
check(not mixer.Accept(7, 10, 7, 10.1, 0.25), "duplicate inside the window rejected")
check(mixer.Accept(7, 10, 7, 10.3, 0.25), "late repeat accepted")
check(mixer.Accept(7, 10, 8, 10.1, 0.25), "new event accepted")
check(not mixer.Accept(7, 10, 0 / 0, 10.1, 0.25), "NaN event rejected")

-- Distance attenuation.
local near, far, range = 20, 80, 220
check(mixer.DistanceGain(0, near, far, range) == 1, "at the listener is full")
check(mixer.DistanceGain(near, near, far, range) == 1, "near zone is full")
check(math.abs(mixer.DistanceGain(far, near, far, range) - 0.45) < 1e-9, "far zone starts at 0.45")
check(mixer.DistanceGain(range, near, far, range) == 0, "range is silent")
check(mixer.DistanceGain(range + 50, near, far, range) == 0, "beyond range is silent")
check(mixer.DistanceGain(0 / 0, near, far, range) == 0, "NaN distance is silent")
local previous = 2
for distance = 0, range, 10 do
	local gain = mixer.DistanceGain(distance, near, far, range)
	check(gain <= previous + 1e-9, "distance gain never rises at " .. distance)
	previous = gain
end
check(mixer.DistanceGain(50, 20, 80, 0) == 0, "zero range is silent")

-- Deterministic pitch variation.
check(mixer.Pitch(5, 1, 0) == 1, "zero spread is unity")
local pitchA = mixer.Pitch(1234, 3, 0.02)
local pitchB = mixer.Pitch(1234, 3, 0.02)
check(pitchA == pitchB, "pitch is deterministic")
check(pitchA >= 0.98 and pitchA <= 1.02, "pitch stays inside the spread")
check(mixer.Pitch(1234, 4, 0.02) ~= pitchA, "pitch changes per variant")
check(math.abs(mixer.Pitch(9, 2, -1) - 1) < 1e-9, "negative spread clamps")
check(mixer.Pitch(0 / 0, 0 / 0, 0.02) >= 0.98, "NaN seed stays bounded")

-- Material to surface family.
check(mixer.Surface("Concrete") == "Concrete", "concrete surface")
check(mixer.Surface("Metal") == "Metal", "metal surface")
check(mixer.Surface("DiamondPlate") == "Metal", "diamond plate is metal")
check(mixer.Surface("Grass") == "Grass", "grass surface")
check(mixer.Surface("Mud") == "Grass", "mud is soft ground")
check(mixer.Surface("WoodPlanks") == "Wood", "wood planks")
check(mixer.Surface("Water") == "Water", "water surface")
check(mixer.Surface("Plastic") == "Default", "unknown material falls back")
check(mixer.Surface("") == "Default", "empty material falls back")

-- Footstep loudness and spacing.
check(mixer.FootstepVolume(20, false) > mixer.FootstepVolume(4, false), "faster steps are louder")
check(mixer.FootstepVolume(10, true) < mixer.FootstepVolume(10, false), "crouch is quieter")
check(mixer.FootstepVolume(0 / 0, false) >= 0.2, "NaN speed stays bounded")
check(mixer.StepInterval(20) < mixer.StepInterval(2), "faster speed tightens spacing")
check(mixer.StepInterval(1000) == 0.18, "spacing floor")
check(mixer.StepInterval(0) == 0.55, "spacing ceiling")
check(mixer.StepInterval(0 / 0) == 0.55, "NaN speed uses the ceiling")

-- Phase marks advance only while the phase moves forward.
check(mixer.Crossed(0.1, 0.2, 0.15), "crosses upward")
check(not mixer.Crossed(0.2, 0.3, 0.15), "does not recross")
check(not mixer.Crossed(0.98, 0.02, 0.99), "a wrap is not a crossing")
check(not mixer.Crossed(0.98, 0.02, 0.01), "a wrap does not fire the new cycle")
check(not mixer.Crossed(0.4, 0.3, 0.5), "no mark on a plain backstep")
check(mixer.Crossed(0.1, 0.15, 0.15), "exactly on the mark counts")

local bassCount, leadCount = 0, 0
for tick = 0, 63 do
	local bass, lead = mixer.Score(tick)
	local b, l = mixer.Score(tick + 64)
	check(bass == b and lead == l, "phrase repeats")
	if bass then
		bassCount += 1
		check(bass >= 0.19 and bass <= 0.4, "bass register")
	end
	if lead then
		leadCount += 1
		check(lead >= 0.5 and lead <= 2, "lead register")
	end
end
check(bassCount == 16 and leadCount == 20, "eight-bar phrase density")
for _, action in
	{
		"FireLocal",
		"FireWorld",
		"ReloadStart",
		"ReloadMagOut",
		"ReloadMagIn",
		"ReloadSeat",
		"Equip",
		"AimIn",
		"AimOut",
		"Inspect",
	}
do
	check(mixer.LocalClips["Arc7" .. action] ~= nil, action)
end
for _, surface in { "Concrete", "Wood", "Grass", "Metal", "Water", "Default" } do
	check(mixer.LocalClips["Footstep" .. surface] ~= nil, surface)
end
for _, clip in mixer.LocalClips do
	check(
		clip.file:match("^rbxasset://sounds/")
			and clip.speed > 0
			and clip.speed <= 4
			and clip.gain > 0
			and clip.offset >= 0,
		"bounded built-in clip"
	)
end

check(mixer.LocalClips.EquipmentBurst ~= nil, "positional equipment burst cue")

-- CC0 source mapping for the tracks under assets/audio/cc0.
local cc0 = require("../src/shared/Cc0Audio")
check(cc0.Sources ~= nil, "cc0 source map is present")
local expected: { [string]: string } = {
	menuMusic = "assets/audio/cc0/vf_cc0_title.mp3",
	ambience = "assets/audio/cc0/vf_cc0_airy.mp3",
	hover = "assets/audio/cc0/vf_cc0_hover.mp3",
	victory = "assets/audio/cc0/vf_cc0_victory.mp3",
}
for name, path in pairs(expected) do
	check(cc0.Sources[name] ~= nil and cc0.Sources[name][1] == path, "cc0 " .. name .. " maps to " .. path)
end
check(#cc0.Sources.gameplayBed == 4, "cc0 gameplayBed has four files")
for _, path in ipairs(cc0.Sources.gameplayBed) do
	check(path:match("^assets/audio/cc0/vf_cc0_") ~= nil, "cc0 gameplayBed path is under assets/audio/cc0: " .. path)
end
local fs = require("@lune/fs")
for _, list in pairs(cc0.Sources) do
	for _, path in ipairs(list) do
		check(fs.isFile(path), "cc0 source file exists: " .. path)
	end
end

print(`audio.spec.luau: {count} checks passed`)
