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

return table.freeze(AudioMixer)
