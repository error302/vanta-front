--!strict
-- Pure audio mix math shared by the client audio runtime and Lune tests.
-- No Roblox instances here: bus gains, voice budgeting, spatial falloff,
-- deterministic variant selection and surface tagging are plain functions.
local AudioMixer = {}

export type BusName =
	"MASTER"
	| "WEAPON_LOCAL"
	| "WEAPON_WORLD"
	| "FOLEY"
	| "FOOTSTEPS"
	| "ENVIRONMENT"
	| "UI"
	| "MUSIC"

local order: { BusName } = {
	"MASTER",
	"WEAPON_LOCAL",
	"WEAPON_WORLD",
	"FOLEY",
	"FOOTSTEPS",
	"ENVIRONMENT",
	"UI",
	"MUSIC",
}
AudioMixer.BusOrder = table.freeze(order)

-- Linear starting gains from the animation bible 5.8.4. These are relative
-- mix values, not measured loudness or hearing-safety claims.
local base: { [BusName]: number } = {
	MASTER = 1,
	WEAPON_LOCAL = 0.7,
	WEAPON_WORLD = 0.55,
	FOLEY = 0.35,
	FOOTSTEPS = 0.4,
	ENVIRONMENT = 0.18,
	UI = 0.45,
	MUSIC = 0.15,
}
AudioMixer.BaseGain = table.freeze(base)

-- Player attributes already used by the menu and settings desk where possible.
local attributes: { [BusName]: string } = {
	MASTER = "VFVolumeMaster",
	WEAPON_LOCAL = "VFVolumeWeapons",
	WEAPON_WORLD = "VFVolumeWeapons",
	FOLEY = "VFVolumeFoley",
	FOOTSTEPS = "VFVolumeFootsteps",
	ENVIRONMENT = "VFVolumeAmbience",
	UI = "VFVolumeInterface",
	MUSIC = "VFVolumeMusic",
}
AudioMixer.Attribute = table.freeze(attributes)

local function clamp01(value: number): number
	-- NaN must fail silent instead of poisoning a SoundGroup volume.
	if value ~= value then
		return 0
	end
	return math.clamp(value, 0, 1)
end
AudioMixer.Clamp01 = clamp01

-- Effective linear gain for one bus. master and slider are percentages
-- (0-100); a missing slider means 100. Unknown buses are silent.
function AudioMixer.Gain(bus: BusName, master: number, slider: number?): number
	local weight = base[bus]
	if not weight then
		return 0
	end
	local amount = if slider == nil then 1 else clamp01(slider / 100)
	return weight * clamp01(master / 100) * amount
end

-- Decibel conversion for meters and logs. Silence stays negative infinity
-- instead of a large negative lie.
function AudioMixer.Decibels(gain: number): number
	if not (gain > 0) then
		return -math.huge
	end
	return 20 * math.log10(gain)
end

export type Voice = {
	bus: BusName,
	priority: number,
	startedAt: number,
}

-- Pick a slot for a new voice. Under the cap the next index is free. At the
-- cap the oldest voice of the lowest priority is recycled, but a new quiet
-- cue never steals a voice more than one priority level above it.
function AudioMixer.SelectVoice(voices: { Voice }, cap: number, priority: number, _now: number?): number?
	if cap <= 0 then
		return nil
	end
	if #voices < cap then
		return #voices + 1
	end
	local best: number? = nil
	for index, voice in voices do
		if best == nil then
			best = index
		else
			local current = voices[best]
			if
				voice.priority < current.priority
				or (voice.priority == current.priority and voice.startedAt < current.startedAt)
			then
				best = index
			end
		end
	end
	if best == nil then
		return nil
	end
	if voices[best].priority > priority then
		return nil
	end
	return best
end

-- One cue per accepted event: the same event id inside the window is a
-- duplicate, a new id or a late repeat after the window is accepted.
function AudioMixer.Accept(lastId: number, lastAt: number, id: number, now: number, window: number): boolean
	if id ~= id or now ~= now then
		return false
	end
	return not (id == lastId and now - lastAt < window)
end

-- Smooth distance attenuation in studs: full inside near, reduced through
-- far, fading to silence at range. Negative distances clamp to full.
function AudioMixer.DistanceGain(distance: number, near: number, far: number, range: number): number
	if distance ~= distance or not (range > 0) then
		return 0
	end
	local d = math.max(0, distance)
	if d <= near then
		return 1
	end
	if d >= range then
		return 0
	end
	if d <= far then
		local span = math.max(0.001, far - near)
		return 1 - 0.55 * ((d - near) / span)
	end
	local u = (d - far) / math.max(0.001, range - far)
	return 0.45 * (1 - u) * (1 - u)
end

-- Deterministic playback-speed variation. Same seed and index always give
-- the same value inside 1 -/+ spread.
function AudioMixer.Pitch(seed: number, index: number, spread: number): number
	local a = math.abs(math.floor(if seed == seed then seed else 0))
	local b = math.max(1, math.floor(if index == index then index else 1))
	local u = ((a * 73856093 + b * 19349663) % 104729) / 104729
	return 1 + (u * 2 - 1) * math.clamp(if spread == spread then spread else 0, 0, 0.5)
end

-- Map a Roblox material name to a footstep surface family.
function AudioMixer.Surface(material: string): string
	local key = string.lower(material)
	if string.find(key, "metal", 1, true) or key == "iron" or key == "aluminum" or key == "diamondplate" then
		return "Metal"
	end
	if key == "water" then
		return "Water"
	end
	if key == "wood" or key == "woodplanks" then
		return "Wood"
	end
	if key == "grass" or key == "leafygrass" or key == "mud" then
		return "Grass"
	end
	if
		key == "concrete"
		or key == "cement"
		or key == "brick"
		or key == "cobblestone"
		or key == "pavement"
		or key == "granite"
		or key == "basalt"
		or key == "slate"
	then
		return "Concrete"
	end
	return "Default"
end

-- Per-step loudness from planar speed and stance. Bounded, monotonic.
function AudioMixer.FootstepVolume(speed: number, crouch: boolean): number
	local s = if speed == speed then math.clamp((speed - 0.5) / 20, 0, 1) else 0
	local stance = if crouch then 0.55 else 1
	return math.clamp(0.22 + 0.6 * s, 0.2, 0.9) * stance
end

-- Minimum spacing between footstep cues so a fast stride cannot stack.
function AudioMixer.StepInterval(speed: number): number
	local s = if speed == speed then math.max(1, speed) else 1
	return math.clamp(3.2 / s, 0.18, 0.55)
end

-- True when a forward 0..1 phase passed a mark. A backwards jump is a reset
-- or rewind, not a crossing, so it never fires a beat.
function AudioMixer.Crossed(previous: number, current: number, mark: number): boolean
	return current >= previous and previous < mark and current >= mark
end

-- Original eight-bar G minor motif. The client tone peaks near G4 (392 Hz).
-- One tick is an eighth note. A negative space between phrases leaves room for UI.
AudioMixer.Tick = 30 / 84
local roots = { -24, -24, -28, -28, -21, -21, -26, -26 }
local melody = {
	[2] = -5,
	[5] = 2,
	[7] = 3,
	[11] = -2,
	[14] = -5,
	[18] = -4,
	[21] = 3,
	[23] = 7,
	[26] = 2,
	[30] = -2,
	[34] = -2,
	[37] = 5,
	[39] = 7,
	[42] = 10,
	[45] = 7,
	[47] = 5,
	[50] = 2,
	[53] = -2,
	[55] = -5,
	[58] = -7,
}
function AudioMixer.Score(tick: number): (number?, number?)
	local step = tick % 64
	local bass = if step % 8 == 0 or step % 8 == 5 then roots[1 + step // 8] else nil
	local note = melody[step]
	return if bass then 2 ^ (bass / 12) else nil, if note then 2 ^ (note / 12) else nil
end

-- Local Roblox sounds, pitched and trimmed per action while the matching
-- original source has no registered cloud ID. Clip, speed, gain, offset.
local clips: { [string]: { file: string, speed: number, gain: number, offset: number } } = {}
local function clip(name: string, file: string, speed: number, gain: number, offset: number)
	clips[name] = table.freeze({ file = "rbxasset://sounds/" .. file, speed = speed, gain = gain, offset = offset })
end
local snap, thud, rustle = "action_jump.mp3", "action_jump_land.mp3", "action_get_up.mp3"
clip("HudThrow", rustle, 1.26, 1.35, 0.105)
clip("EquipmentBurst", "impact_explosion_03.mp3", 1.0, 0.85, 0)
clip("HudReady", "volume_slider.ogg", 1.59, 0.96, 0)
clip("HudActivate", rustle, 0.73, 1.64, 0.087)
clip("HudScore", thud, 0.85, 1.53, 0.026)
clip("HudClick", snap, 2.07, 1.49, 0.072)
clip("HarborDrop", rustle, 0.84, 1.1, 0.045)
clip("Elimination", thud, 0.79, 1.68, 0.016)
clip("SlideStart", rustle, 0.76, 1.22, 0.06)
clip("GearLift", snap, 1.43, 0.98, 0.063)
clip("RelayLink", "volume_slider.ogg", 1.22, 0.72, 0)
clip("ConfirmHeadshot", "volume_slider.ogg", 1.37, 0.65, 0)
clip("ConfirmHit", "volume_slider.ogg", 1.62, 0.46, 0)
clip("Arc7FireLocal", "impact_explosion_03.mp3", 3.9, 0.8, 0.04)
clip("Arc7FireWorld", "impact_explosion_03.mp3", 3.35, 0.62, 0.04)
clip("Arc7ReloadStart", rustle, 1.7, 1.1, 0.09)
clip("Arc7ReloadMagOut", snap, 1.45, 1.45, 0.075)
clip("Arc7ReloadMagIn", thud, 1.75, 1.2, 0.018)
clip("Arc7ReloadSeat", snap, 2.12, 1.75, 0.075)
clip("Arc7Equip", rustle, 1.15, 1.35, 0.06)
clip("Arc7AimIn", rustle, 2.04, 0.82, 0.13)
clip("Arc7AimOut", rustle, 1.7, 0.74, 0.13)
clip("Arc7Inspect", snap, 0.86, 1, 0.07)
clip("FootstepDefault", thud, 1.18, 1.45, 0.018)
clip("FootstepConcrete", thud, 1.31, 1.55, 0.018)
clip("FootstepMetal", thud, 1.78, 1.6, 0.018)
clip("FootstepGrass", rustle, 1.71, 1.55, 0.11)
clip("FootstepWood", thud, 0.98, 1.45, 0.018)
clip("FootstepWater", "impact_water.mp3", 2.88, 0.48, 0.05)
-- FEEL-PASS-34: jump, landing, sprint, respawn, death and pickup cues.
clip("JumpTakeoff", snap, 1.32, 0.8, 0.06)
clip("LandThud", thud, 0.92, 1.25, 0.02)
clip("SprintStart", rustle, 1.46, 0.8, 0.08)
clip("SpawnReady", rustle, 1.06, 1.1, 0.03)
clip("DeathDown", thud, 0.62, 1.7, 0.03)
clip("HudPickup", rustle, 1.52, 1.1, 0.1)
AudioMixer.LocalClips = table.freeze(clips)
return table.freeze(AudioMixer)
