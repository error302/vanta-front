--!strict
-- Gameplay audio runtime. Prefer registered WAVs, otherwise use local Roblox clips.
local SoundService = game:GetService("SoundService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AudioMixer = require(ReplicatedStorage:WaitForChild("shared"):WaitForChild("AudioMixer"))

local player = Players.LocalPlayer

export type Source = {
	bus: AudioMixer.BusName,
	volume: number,
	priority: number,
	pitch: number,
	spread: number,
	files: { string },
	ids: { number },
}

export type Options = { speed: number?, volume: number?, position: Vector3? }

local function cue(bus: AudioMixer.BusName, volume: number, priority: number, spread: number, files: { string }): Source
	local ids: { number } = table.create(#files, 0)
	return { bus = bus, volume = volume, priority = priority, pitch = 1, spread = spread, files = files, ids = ids }
end

-- Source paths mirror assets/audio/weapons/manifest.json. The id arrays stay
-- zero until upload; GameAudio.Register fills one slot after owner approval.
local Sources: { [string]: Source } = {
	HudThrow = cue("FOLEY", 0.53, 2, 0.015, { "rbxasset://sounds/action_get_up.mp3" }),
	EquipmentBurst = cue("WEAPON_WORLD", 0.84, 4, 0.025, { "rbxasset://sounds/impact_explosion_03.mp3" }),
	HudReady = cue("UI", 0.56, 3, 0, { "rbxasset://sounds/volume_slider.ogg" }),
	HudActivate = cue("UI", 0.58, 3, 0, { "rbxasset://sounds/action_get_up.mp3" }),
	HudScore = cue("WEAPON_LOCAL", 0.69, 4, 0.02, { "rbxasset://sounds/action_jump_land.mp3" }),
	HudClick = cue("UI", 0.47, 3, 0, { "rbxasset://sounds/action_jump.mp3" }),
	HarborDrop = cue("UI", 0.58, 3, 0, { "rbxasset://sounds/action_get_up.mp3" }),
	Elimination = cue("WEAPON_LOCAL", 0.68, 4, 0.025, { "rbxasset://sounds/action_jump_land.mp3" }),
	SlideStart = cue("FOLEY", 0.54, 2, 0.04, { "rbxasset://sounds/action_get_up.mp3" }),
	GearLift = cue("FOLEY", 0.45, 2, 0.04, { "rbxasset://sounds/action_jump.mp3" }),
	RelayLink = cue("UI", 0.56, 3, 0, { "rbxasset://sounds/volume_slider.ogg" }),
	-- FEEL-PASS-34: jump, landing, sprint, respawn, death and pickup cues.
	JumpTakeoff = cue("FOLEY", 0.36, 1, 0.05, { "rbxasset://sounds/action_jump.mp3" }),
	LandThud = cue("FOLEY", 0.58, 2, 0.04, { "rbxasset://sounds/action_jump_land.mp3" }),
	SprintStart = cue("FOLEY", 0.3, 1, 0.04, { "rbxasset://sounds/action_get_up.mp3" }),
	SpawnReady = cue("FOLEY", 0.5, 2, 0.02, { "rbxasset://sounds/action_get_up.mp3" }),
	DeathDown = cue("FOLEY", 0.62, 3, 0.02, { "rbxasset://sounds/action_jump_land.mp3" }),
	HudPickup = cue("UI", 0.5, 3, 0, { "rbxasset://sounds/action_get_up.mp3" }),
	ConfirmHit = cue("WEAPON_LOCAL", 0.5, 4, 0, { "rbxasset://sounds/volume_slider.ogg" }),
	ConfirmHeadshot = cue("WEAPON_LOCAL", 0.65, 4, 0, { "rbxasset://sounds/volume_slider.ogg" }),
	Arc7FireLocal = cue("WEAPON_LOCAL", 0.9, 3, 0.02, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_fire_local_v001_01.wav",
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_fire_local_v001_02.wav",
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_fire_local_v001_03.wav",
	}),
	Arc7FireWorld = cue("WEAPON_WORLD", 0.8, 2, 0.02, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_fire_world_v001_01.wav",
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_fire_world_v001_02.wav",
	}),
	Arc7ReloadStart = cue("FOLEY", 0.7, 2, 0.01, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_reload_start_v001_01.wav",
	}),
	Arc7ReloadMagOut = cue("FOLEY", 0.8, 2, 0.01, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_reload_magout_v001_01.wav",
	}),
	Arc7ReloadMagIn = cue("FOLEY", 0.8, 2, 0.01, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_reload_magin_v001_01.wav",
	}),
	Arc7ReloadSeat = cue("FOLEY", 0.85, 2, 0.01, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_reload_seat_v001_01.wav",
	}),
	Arc7Equip = cue("FOLEY", 0.75, 2, 0.01, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_equip_v001_01.wav",
	}),
	Arc7AimIn = cue("FOLEY", 0.45, 1, 0.01, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_aim_in_v001_01.wav",
	}),
	Arc7AimOut = cue("FOLEY", 0.4, 1, 0.01, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_aim_out_v001_01.wav",
	}),
	Arc7Inspect = cue("FOLEY", 0.7, 1, 0.01, {
		"assets/audio/weapons/arc7/vf_sfx_ar_arc7_inspect_v001_01.wav",
	}),
	FootstepConcrete = cue("FOOTSTEPS", 0.8, 1, 0.03, {
		"assets/audio/weapons/footsteps/vf_sfx_step_concrete_v001_01.wav",
		"assets/audio/weapons/footsteps/vf_sfx_step_concrete_v001_02.wav",
	}),
	FootstepMetal = cue("FOOTSTEPS", 0.7, 1, 0.03, {
		"assets/audio/weapons/footsteps/vf_sfx_step_metal_v001_01.wav",
		"assets/audio/weapons/footsteps/vf_sfx_step_metal_v001_02.wav",
	}),
	FootstepGrass = cue("FOOTSTEPS", 0.75, 1, 0.03, {
		"assets/audio/weapons/footsteps/vf_sfx_step_grass_v001_01.wav",
		"assets/audio/weapons/footsteps/vf_sfx_step_grass_v001_02.wav",
	}),
	FootstepWood = cue("FOOTSTEPS", 0.8, 1, 0.03, {
		"assets/audio/weapons/footsteps/vf_sfx_step_wood_v001_01.wav",
		"assets/audio/weapons/footsteps/vf_sfx_step_wood_v001_02.wav",
	}),
	FootstepWater = cue("FOOTSTEPS", 0.65, 1, 0.03, {
		"assets/audio/weapons/footsteps/vf_sfx_step_water_v001_01.wav",
	}),
	FootstepDefault = cue("FOOTSTEPS", 0.7, 1, 0.03, {
		"assets/audio/weapons/footsteps/vf_sfx_step_default_v001_01.wav",
		"assets/audio/weapons/footsteps/vf_sfx_step_default_v001_02.wav",
	}),
}

local groups: { [AudioMixer.BusName]: SoundGroup } = {}
for _, name in AudioMixer.BusOrder do
	local group = Instance.new("SoundGroup")
	group.Name = "VF_Audio_" .. name
	group.Parent = SoundService
	groups[name] = group
end

local watched = {
	"VFVolumeMaster",
	"VFVolumeWeapons",
	"VFVolumeFoley",
	"VFVolumeFootsteps",
	"VFVolumeAmbience",
	"VFVolumeInterface",
	"VFVolumeMusic",
}
local function slider(attribute: string): number
	local value = player:GetAttribute(attribute)
	if typeof(value) == "number" and value == value then
		return value
	end
	return 100
end
local function apply()
	local master = slider("VFVolumeMaster")
	for _, name in AudioMixer.BusOrder do
		-- MASTER is the scalar every other bus already multiplies in, so it
		-- must not apply its own slider twice.
		local sliderValue = 100
		if name ~= "MASTER" then
			local attribute = AudioMixer.Attribute[name]
			sliderValue = if attribute then slider(attribute) else 100
		end
		groups[name].Volume = AudioMixer.Gain(name, master, sliderValue)
	end
end
apply()
for _, attribute in watched do
	player:GetAttributeChangedSignal(attribute):Connect(apply)
end

type Active = {
	sound: Sound,
	anchor: BasePart?,
	bus: AudioMixer.BusName,
	priority: number,
	startedAt: number,
}

local active: { Active } = {}
local rotation: { [string]: number } = {}
local silent: { [string]: boolean } = {}
local VoiceCap = 24

local function remove(sound: Sound)
	for index, voice in active do
		if voice.sound == sound then
			table.remove(active, index)
			return
		end
	end
end

-- Custom clips can be fetched lazily on a client's first use. For the
-- restricted trial, keep the existing audible fallback until preload succeeds.
local trialPreload: { [number]: boolean } = {}
local GameAudio = {}

-- The same voice budget covers positional and non-positional playback.
function GameAudio.Play(name: string, options: Options?): boolean
	local spec = Sources[name]
	if not spec or player:GetAttribute("VFMenuOpen") or groups[spec.bus].Volume == 0 then
		return false
	end
	local variant = (rotation[name] or 0) % #spec.ids + 1
	rotation[name] = variant
	local id = spec.ids[variant]
	local uploaded = typeof(id) == "number" and id > 0 and trialPreload[id] ~= false
	local clip = if uploaded then nil else AudioMixer.LocalClips[name]
	if not uploaded and not clip then
		silent[name] = true
		return false
	end
	local now = os.clock()
	local slot = AudioMixer.SelectVoice(active, VoiceCap, spec.priority, now)
	if not slot then
		return false
	end
	local previous = active[slot]
	if previous then
		-- Recycle the chosen voice, keeping active a dense array so the next
		-- SelectVoice call sees the real count.
		table.remove(active, slot)
		if previous.anchor then
			previous.anchor:Destroy()
		end
		previous.sound:Destroy()
	end
	local sound = Instance.new("Sound")
	sound.Name = "VF_" .. name
	sound.SoundId = if clip then clip.file else "rbxassetid://" .. tostring(id)
	sound.SoundGroup = groups[spec.bus]
	sound.Volume = spec.volume * (if options and options.volume then options.volume else 1)
	sound.PlaybackSpeed = spec.pitch
		* (if options then options.speed or 1 else 1)
		* AudioMixer.Pitch(string.len(name), variant, spec.spread)
	if clip then
		sound.PlaybackSpeed *= clip.speed
		sound.Volume *= clip.gain
		sound.TimePosition = clip.offset
	end
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 18
	sound.RollOffMaxDistance = 220
	local anchor: BasePart? = nil
	local position = options and options.position
	if position then
		local part = Instance.new("Part")
		part.Name = "VF_AudioAnchor"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.CastShadow = false
		part.Transparency = 1
		part.Size = Vector3.one * 0.2
		part.CFrame = CFrame.new(position)
		part.Parent = workspace
		sound.Parent = part
		anchor = part
	else
		sound.Parent = SoundService
	end
	active[#active + 1] = { sound = sound, anchor = anchor, bus = spec.bus, priority = spec.priority, startedAt = now }
	local function cleanup()
		if not sound.Parent then
			return
		end
		remove(sound)
		if anchor then
			anchor:Destroy()
		end
		sound:Destroy()
	end
	sound.Ended:Once(cleanup)
	task.delay(8, cleanup)
	sound:Play()
	if clip and (name == "Arc7FireLocal" or name == "Arc7FireWorld") then
		-- Cut the stock explosion rumble before the next impulse builds up.
		local tail = game:GetService("TweenService"):Create(
			sound,
			TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.035),
			{ Volume = 0 }
		)
		tail.Completed:Once(cleanup)
		tail:Play()
	end
	return true
end

player:GetAttributeChangedSignal("VFMenuOpen"):Connect(function()
	if player:GetAttribute("VFMenuOpen") then
		for _, voice in active do
			if voice.anchor then
				voice.anchor:Destroy()
			end
			voice.sound:Destroy()
		end
		table.clear(active)
	end
end)

function GameAudio.Footstep(surface: string, speed: number, crouch: boolean, position: Vector3?): boolean
	local name = "Footstep" .. surface
	if not Sources[name] then
		name = "FootstepDefault"
	end
	return GameAudio.Play(name, { volume = AudioMixer.FootstepVolume(speed, crouch), position = position })
end

function GameAudio.Bus(name: AudioMixer.BusName): SoundGroup
	return groups[name]
end

function GameAudio.Configured(): boolean
	for _, spec in Sources do
		for _, id in spec.ids do
			if typeof(id) == "number" and id > 0 then
				return true
			end
		end
	end
	return false
end

-- Names whose source files exist but no Roblox asset ID is registered yet.
function GameAudio.Missing(): { string }
	local names: { string } = {}
	for name, spec in Sources do
		local found = false
		for _, id in spec.ids do
			if typeof(id) == "number" and id > 0 then
				found = true
				break
			end
		end
		if not found then
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

function GameAudio.SilenceNote(): string
	return if next(silent) then "AUDIO CUE UNAVAILABLE" else ""
end

-- Owner-approved upload registration. Rejects anything that is not a
-- positive integer so a placeholder can never masquerade as a real asset.
function GameAudio.Register(name: string, variant: number, id: number): boolean
	local spec = Sources[name]
	if not spec or variant < 1 or variant > #spec.ids then
		return false
	end
	if typeof(id) ~= "number" or id <= 0 or id % 1 ~= 0 then
		return false
	end
	spec.ids[variant] = id
	silent[name] = nil
	return true
end

-- Approved restricted Vanta Front audio trial, verified in canonical Studio.
-- One candidate per cue; repeat the same verified asset across pre-existing
-- variant slots rather than alternate with the unrelated built-in fallback.
-- Only these five assets are registered; all other cues retain their fallback.
local trialAudio: { [string]: number } = {
	HudClick = 81370736504691, -- Kenney CC0
	EquipmentBurst = 106141019750028, -- Mixkit SFX
	Arc7FireLocal = 110802701963125, -- Mixkit SFX
	Arc7FireWorld = 110802701963125, -- same cue, positional playback
	ConfirmHit = 96138907052121, -- Mixkit SFX
	ConfirmHeadshot = 96138907052121, -- same approved transient, higher pitched with a separate visual cue
	HudReady = 98427749629930, -- Mixkit SFX
}
for name, id in trialAudio do
	trialPreload[id] = false
	for variant = 1, #Sources[name].ids do
		GameAudio.Register(name, variant, id)
	end
end
task.spawn(function()
	local content = game:GetService("ContentProvider")
	local pending: { Sound } = {}
	local byAsset: { [string]: number } = {}
	for id in trialPreload do
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. tostring(id)
		byAsset[sound.SoundId] = id
		table.insert(pending, sound)
	end
	-- Fetch the five unique assets once; never block lobby startup.
	pcall(function()
		content:PreloadAsync(pending, function(assetId, status)
			local id = byAsset[assetId]
			if id and status == Enum.AssetFetchStatus.Success then
				trialPreload[id] = true
			end
		end)
	end)
	for _, sound in pending do
		sound:Destroy()
	end
end)

-- Why a cue stayed silent, for the HUD note and Studio checks.
function GameAudio.IsSilent(name: string): boolean
	return silent[name] == true
end

local function report(beam: BasePart)
	if beam.Transparency < 1 then
		GameAudio.Play("Arc7FireWorld", { position = beam.Position - beam.CFrame.LookVector * beam.Size.Z / 2 })
	end
end

local function watch(child: Instance)
	if child.Name == "VF_BotTracer" and child:IsA("BasePart") then
		report(child)
	elseif child.Name == "VF_Opponents" then
		local function bind(part: Instance)
			if part.Name == "HarborTrace" and part:IsA("BasePart") then
				part:GetPropertyChangedSignal("Transparency"):Connect(function()
					report(part)
				end)
			end
		end
		child.DescendantAdded:Connect(bind)
		for _, part in child:GetDescendants() do
			bind(part)
		end
	end
end
workspace.ChildAdded:Connect(watch)
for _, child in workspace:GetChildren() do
	watch(child)
end

local function observe(other: Player)
	if other == player then
		return
	end
	local function bind(character: Model)
		character:GetAttributeChangedSignal("VFShotAt"):Connect(function()
			if other.Character == character and character.Parent then
				GameAudio.Play("Arc7FireWorld", { position = character:GetPivot().Position })
			end
		end)
	end
	other.CharacterAdded:Connect(bind)
	if other.Character then
		bind(other.Character)
	end
end
Players.PlayerAdded:Connect(observe)
for _, other in Players:GetPlayers() do
	observe(other)
end

-- A restrained wind layer bridges the harbor rain between weapon transients.
local wind = Instance.new("Sound")
wind.Name = "VF_HarborWind"
wind.SoundId = "rbxasset://sounds/action_falling.ogg"
wind.Looped = true
wind.PlaybackSpeed = 0.88
wind.SoundGroup = groups.ENVIRONMENT
wind.Volume = 0
wind.Parent = SoundService
local windTween: Tween? = nil
local function updateWind()
	local arena = workspace:FindFirstChild("VF_Arena")
	local map = if arena then arena:GetAttribute("MapId") else "DeadHarbor"
	local exposed = map == "DeadHarbor" or map == "BlackoutPier" or map == "SectorZero"
	local enabled = exposed and player:GetAttribute("VFDeployReady") == "DeadHarbor" and not player:GetAttribute("VFMenuOpen")
	if windTween then
		windTween:Cancel()
	end
	if enabled and not wind.IsPlaying then
		wind:Play()
	elseif not enabled and not wind.IsPlaying then
		return
	end
	local level = if map == "SectorZero" then 1.05 elseif map == "BlackoutPier" then 1.2 else 1.4
	local fade = game:GetService("TweenService"):Create(wind, TweenInfo.new(if enabled then 0.64 else 0.22), {
		Volume = if enabled then level else 0,
	})
	windTween = fade
	fade.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and windTween == fade then
			windTween = nil
			if not enabled then
				wind:Stop()
			end
		end
	end)
	fade:Play()
end
local function updateArena(child: Instance)
	if child.Name == "VF_Arena" then
		task.defer(updateWind)
	end
end
workspace.ChildAdded:Connect(updateArena)
workspace.ChildRemoved:Connect(updateArena)
player:GetAttributeChangedSignal("VFMenuOpen"):Connect(updateWind)
player:GetAttributeChangedSignal("VFDeployReady"):Connect(updateWind)
updateWind()

return GameAudio
