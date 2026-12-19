--!strict
-- MENU-07 audio bus. Three independent volume groups, each controlled by a
-- local player attribute. Cues play only when BrandAssets holds an uploaded
-- asset ID; otherwise the call returns false and the UI stays silent.
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BrandAssets = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("Config"):WaitForChild("BrandAssets"))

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
		spec.group.Volume = spec.base * math.clamp(amount / 100, 0, 1)
	end
	apply()
	player:GetAttributeChangedSignal(spec.attribute):Connect(apply)
end

local AudioBus = {}

function AudioBus.Cue(name: string, bus: BusName?): boolean
	local id = BrandAssets.Audio[name]
	if typeof(id) ~= "number" or id <= 0 then
		return false
	end
	local target = groups[bus or "Interface"]
	local sound = Instance.new("Sound")
	sound.Name = "VF_Cue_" .. name
	sound.SoundId = "rbxassetid://" .. tostring(id)
	sound.SoundGroup = target.group
	sound.Volume = 1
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

function AudioBus.Music(): Sound?
	local id = BrandAssets.Audio.menuMusic
	if typeof(id) ~= "number" or id <= 0 then
		return nil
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
	if typeof(id) ~= "number" or id <= 0 then
		return nil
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
