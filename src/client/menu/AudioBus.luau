--!strict
-- MENU-07. Registered cues take precedence over the built-in instrument.
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BrandAssets = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("BrandAssets"))
local mixer = require(ReplicatedStorage.shared.AudioMixer)

type BusName = "Music" | "Ambience" | "Interface"
type Group = { group: SoundGroup, attribute: string, base: number }

local player = Players.LocalPlayer
local groups: { [BusName]: Group } = {
	Music = { group = Instance.new("SoundGroup"), attribute = "VFVolumeMusic", base = 0.55 },
	Ambience = { group = Instance.new("SoundGroup"), attribute = "VFVolumeAmbience", base = 0.4 },
	Interface = { group = Instance.new("SoundGroup"), attribute = "VFVolumeInterface", base = 0.6 },
}
for name, spec in groups do
	spec.group.Name = "VF_" .. name
	spec.group.Parent = SoundService
	local function apply()
		local value = player:GetAttribute(spec.attribute)
		local amount = if typeof(value) == "number" then value else 70
		local master = player:GetAttribute("VFVolumeMaster")
		spec.group.Volume = spec.base
			* mixer.Clamp01(amount / 100)
			* mixer.Clamp01(if typeof(master) == "number" then master / 100 else 1)
	end
	apply()
	player:GetAttributeChangedSignal(spec.attribute):Connect(apply)
	player:GetAttributeChangedSignal("VFVolumeMaster"):Connect(apply)
end

local AudioBus = {}
local activeMusic: Sound? = nil
local tap = "rbxassetid://81370736504691" -- existing Vanta Kenney click, AUDIO-43
local tone = "rbxasset://sounds/volume_slider.ogg"
local land = "rbxasset://sounds/action_jump_land.mp3"
type Fallback = { file: string, pitch: number, volume: number }
local fallbacks: { [string]: Fallback } = {
	hover = { file = tap, pitch = 1.44, volume = 0.17 },
	confirm = { file = tap, pitch = 1, volume = 0.46 },
	back = { file = tap, pitch = 0.74, volume = 0.33 },
	queue = { file = tone, pitch = 1.122, volume = 0.38 },
	deploy = { file = land, pitch = 0.86, volume = 1.75 },
}
local accent: { [string]: { pitch: number, gain: number } } = {
	confirm = { pitch = 1.498, gain = 0.23 },
	back = { pitch = 0.75, gain = 0.14 },
	queue = { pitch = 1.682, gain = 0.16 },
	deploy = { pitch = 0.375, gain = 0.58 },
}
local duckUntil = 0
local function oneShot(name: string, group: SoundGroup, file: string, pitch: number, gain: number)
	local sound = Instance.new("Sound")
	sound.Name = "VF_Cue_" .. name
	sound.SoundId, sound.SoundGroup = file, group
	sound.Volume, sound.PlaybackSpeed = gain, pitch
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	game:GetService("Debris"):AddItem(sound, 8)
	sound:Play()
end

local nextHover, nextConfirm = 0, 0

function AudioBus.Cue(name: string, bus: BusName?): boolean
	local id = BrandAssets.Audio[name]
	local uploaded = typeof(id) == "number" and id > 0
	local fallback = fallbacks[name]
	if not uploaded and not fallback then
		return false
	end
	if name == "hover" then
		if os.clock() < nextHover then
			return false
		end
		nextHover = os.clock() + 0.12
	elseif name == "confirm" then
		-- A selection and its menu callback can acknowledge the same input.
		local now = os.clock()
		if now < nextConfirm then
			return false
		end
		nextConfirm = now + 0.06
		nextHover = now + 0.12
	end
	local group = groups[bus or "Interface"].group
	if name ~= "hover" then
		duckUntil = os.clock() + (if name == "deploy" then 0.45 else 0.22)
	end
	if uploaded then
		oneShot(name, group, "rbxassetid://" .. tostring(id), 1, 1)
	elseif fallback then
		oneShot(name, group, fallback.file, fallback.pitch, fallback.volume)
		local second = accent[name]
		if second then
			oneShot(name .. "Accent", group, tone, second.pitch, second.gain)
		end
	end
	return true
end

-- One menu-owned voice pool. Never allocate a Sound or a task on each beat.
local function breakwater(): Sound
	local score = require(script.Parent.Breakwater)
	local voices: { [string]: Sound } = {}
	local handle = Instance.new("Sound")
	handle.Name = "VF_MenuMusic"
	handle.SoundGroup = groups.Music.group
	handle.SoundId = tone
	voices.Bass = handle
	for _, name in { "Kick", "Sub", "Clap", "Rim", "Hat", "Fifth", "Third", "Colour", "Keys", "Answer", "Pickup" } do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = if name == "Kick"
			then land
			elseif name == "Clap" then "rbxasset://sounds/action_jump.mp3"
			elseif name == "Hat" or name == "Rim" then tap
			else tone
		sound.SoundGroup = groups.Music.group
		sound.Parent = handle
		voices[name] = sound
	end
	-- Warm octave support, soft attack. Leave room in the upper band for UI.
	for _, key in { "Keys", "Answer", "Fifth", "Third", "Colour" } do
		local eq = Instance.new("EqualizerSoundEffect")
		eq.HighGain, eq.MidGain = -10, -2
		eq.Parent = voices[key]
	end
	local delay = Instance.new("EchoSoundEffect")
	delay.Delay, delay.Feedback, delay.WetLevel = 0.375, 0.23, -13
	delay.Parent = voices.Keys
	handle.Parent = SoundService
	task.spawn(function()
		-- Preloading is isolated from both the scheduler and deployment.
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync({ handle, voices.Kick, voices.Clap, voices.Hat })
		end)
	end)
	local duck = 1
	local function emit(name: string, ratio: number, gain: number)
		local voice = voices[name]
		if voice.IsLoaded then
			voice.PlaybackSpeed = ratio
			voice.Volume = gain * duck * 0.83
			voice.TimePosition = if name == "Clap" then 0.08 else 0
			voice:Play()
		end
	end
	task.spawn(function()
		-- Let local samples decode together. Never block PLAY or wait for a
		-- remote click to arrive. Missing layers join on the next live beat.
		local deadline = os.clock() + 0.55
		while handle.Parent and not handle.IsLoaded and os.clock() < deadline do
			task.wait(0.03)
		end
		local start = os.clock()
		local previous = -1
		while handle.Parent do
			local now = os.clock()
			local tick = math.floor((now - start) / score.Step)
			if tick > previous then
				previous = tick
				duck = if now < duckUntil then 0.48 else math.min(1, duck + 0.24)
				if groups.Music.group.Volume > 0 then
					score.Play(tick, emit)
				end
			end
			task.wait(math.max(0, start + (tick + 1) * score.Step - os.clock()))
		end
	end)
	return handle
end

function AudioBus.Music(): Sound?
	-- Repeated open requests share the current loop. MenuApp destroys it on exit.
	local current = activeMusic
	if current and current.Parent == SoundService then
		return current
	end
	local id = BrandAssets.Audio.menuMusic
	if typeof(id) ~= "number" or id <= 0 then
		activeMusic = breakwater()
		return activeMusic
	end
	local sound = Instance.new("Sound")
	sound.Name = "VF_MenuMusic"
	sound.SoundId = "rbxassetid://" .. tostring(id)
	sound.SoundGroup = groups.Music.group
	activeMusic = sound
	sound.Looped = true
	sound.Volume = 1
	sound.Parent = SoundService
	sound:Play()
	return sound
end

function AudioBus.Ambience(): Sound?
	local id = BrandAssets.Audio.ambience
	if typeof(id) ~= "number" or id <= 0 then
		return nil -- Silence until a real ambience loop is registered.
	end
	local sound = Instance.new("Sound")
	sound.Name = "VF_MenuAmbience"
	sound.SoundId = "rbxassetid://" .. tostring(id)
	sound.SoundGroup = groups.Ambience.group
	sound.Looped = true
	sound.Volume = 1
	sound.Parent = SoundService
	sound:Play()
	return sound
end

return AudioBus
