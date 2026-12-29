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
-- Built-in client clips keep the lobby audible until original cues are uploaded.
-- Each cue has its own pitch and level so hover, confirm and deploy stay distinct.
type Fallback = { file: string, pitch: number, volume: number }
local fallbacks: { [string]: Fallback } = {
	hover = { file = "electronicpingshort.wav", pitch = 2.35, volume = 0.14 },
	confirm = { file = "electronicpingshort.wav", pitch = 1.5, volume = 0.5 },
	back = { file = "snap.mp3", pitch = 0.72, volume = 0.42 },
	queue = { file = "electronicpingshort.wav", pitch = 1.05, volume = 0.46 },
	deploy = { file = "bass.mp3", pitch = 0.9, volume = 0.85 },
}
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
	local target = groups[bus or "Interface"]
	local sound = Instance.new("Sound")
	sound.Name = "VF_Cue_" .. name
	sound.SoundId = if uploaded then "rbxassetid://" .. tostring(id) else "rbxasset://sounds/" .. fallback.file
	sound.SoundGroup = target.group
	sound.Volume = if uploaded then 1 else fallback.volume
	sound.PlaybackSpeed = if uploaded then 1 else fallback.pitch
	sound.Parent = SoundService
	sound.Ended:Once(function()
		sound:Destroy()
	end)
	sound:Play()
	task.delay(12, function()
		if sound.Parent then
			sound:Destroy()
		end
	end)
	return true
end

local function score(): Sound
	local bass = Instance.new("Sound")
	bass.Name = "VF_MenuMusic"
	bass.SoundId = "rbxasset://sounds/bass.mp3"
	bass.SoundGroup = groups.Music.group
	bass.Volume = 0.85
	bass.Parent = SoundService
	local delay = Instance.new("EchoSoundEffect")
	delay.Delay = mixer.Tick
	delay.Feedback = 0.21
	delay.WetLevel = -13
	delay.Parent = bass
	local lead = bass:Clone()
	lead.Name = "Lead"
	lead.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	lead.Volume = 0.32
	lead.Parent = bass
	-- Both voices die with MenuApp's music handle. Skip late beats instead of
	-- replaying a burst of stale events on a slow frame.
	task.spawn(function()
		local start = os.clock()
		while bass.Parent do
			local tick = math.floor((os.clock() - start) / mixer.Tick)
			local root, note = mixer.Score(tick)
			if root then
				bass.PlaybackSpeed = root * 1.35
				bass.TimePosition = 0
				bass:Play()
			end
			if note then
				lead.PlaybackSpeed = note
				lead.TimePosition = 0
				lead:Play()
			end
			task.wait(math.max(0, start + (tick + 1) * mixer.Tick - os.clock()))
		end
	end)
	return bass
end

function AudioBus.Music(): Sound?
	local id = BrandAssets.Audio.menuMusic
	if typeof(id) ~= "number" or id <= 0 then
		return score()
	end
	local sound = Instance.new("Sound")
	sound.Name = "VF_MenuMusic"
	sound.SoundId = "rbxassetid://" .. tostring(id)
	sound.SoundGroup = groups.Music.group
	sound.Looped = true
	sound.Volume = 1
	sound.Parent = SoundService
	sound:Play()
	return sound
end

function AudioBus.Ambience(): Sound?
	local id = BrandAssets.Audio.ambience
	local uploaded = typeof(id) == "number" and id > 0
	local sound = Instance.new("Sound")
	sound.Name = "VF_MenuAmbience"
	sound.SoundId = if uploaded then "rbxassetid://" .. tostring(id) else "rbxasset://sounds/action_falling.ogg"
	sound.PlaybackSpeed = if uploaded then 1 else 0.67
	sound.SoundGroup = groups.Ambience.group
	sound.Looped = true
	sound.Volume = 1
	sound.Parent = SoundService
	sound:Play()
	return sound
end

return AudioBus
