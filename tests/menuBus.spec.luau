--!nocheck
-- Run from the project root with Lune.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local song = require("../src/client/menu/Breakwater")
local config = { Audio = {} }
local now, events, made = 0, {}, {}
local attrs = { VFVolumeMaster = 100, VFVolumeMusic = 100 }
local observers = {}
local player = {
	GetAttribute = function(_, k)
		return attrs[k]
	end,
	GetAttributeChangedSignal = function(_, k)
		return {
			Connect = function(_, f)
				observers[k] = observers[k] or {}
				table.insert(observers[k], f)
			end,
		}
	end,
}
local function change(k, v)
	attrs[k] = v
	for _, cb in observers[k] do
		cb()
	end
end
local shared = { AudioMixer = {
	Clamp01 = function(a)
		return math.clamp(a, 0, 1)
	end,
} }
function shared:WaitForChild(k)
	return if k == "BrandAssets" then config else self
end
local services = {
	SoundService = {},
	Players = { LocalPlayer = player },
	ReplicatedStorage = {
		shared = shared,
		WaitForChild = function()
			return shared
		end,
	},
	ContentProvider = {
		PreloadAsync = function()
			error("simulate offline click")
		end,
	},
	Debris = {
		AddItem = function(_, v, seconds)
			assert(seconds <= 8 and v.Parent, "cue cleanup")
		end,
	},
}
local instance = {}
function instance.new(kind)
	local item = { ClassName = kind, IsLoaded = true, Ended = { Once = function() end } }
	function item:Play()
		assert(self.SoundGroup and self.Parent and self.SoundId, "voice unbound")
		assert(not self.SoundId:find("bass.mp3") and not self.SoundId:find("electronicping"), "retired fallback")
		table.insert(events, { self.Name, now })
	end
	function item:Destroy()
		self.Parent = nil
		for _, v in made do
			if v.Parent == self then
				v:Destroy()
			end
		end
	end
	table.insert(made, item)
	return item
end
local jobs = {}
local function run(co)
	local ok, msg = coroutine.resume(co)
	assert(ok, tostring(msg))
	if coroutine.status(co) == "suspended" then
		table.insert(jobs, co)
	end
end
local function advance(dt)
	now += dt
	local old = jobs
	jobs = {}
	for _, co in old do
		run(co)
	end
end
local env = {
	game = {
		GetService = function(_, k)
			return services[k]
		end,
	},
	Instance = instance,
	require = function(m)
		return m
	end,
	script = { Parent = { Breakwater = song } },
	os = {
		clock = function()
			return now
		end,
	},
	task = {
		spawn = function(f)
			run(coroutine.create(f))
		end,
		wait = coroutine.yield,
	},
}
local bus = luau.load(fs.readFile("src/client/menu/AudioBus.luau"), { environment = env, injectGlobals = true })()
assert(bus.Ambience() == nil and not bus.Cue("missing"), "missing cue handling")
assert(bus.Cue("hover") and not bus.Cue("hover"), "hover repeated")
assert(bus.Cue("confirm") and not bus.Cue("confirm") and not bus.Cue("hover"), "confirm repeated")
assert(bus.Cue("deploy") and bus.Cue("queue") and bus.Cue("back"), "missing action cue")
local music = bus.Music()
assert(music.Name == "VF_MenuMusic" and music.SoundGroup.Volume == 0.55, "music bus")
local budget = #made
local start = #events
advance(1)
assert(#events - start <= 7 and #jobs == 1, "late burst")
change("VFVolumeMaster", 0)
local silent = #events
for _ = 1, 32 do
	advance(song.Step)
end
assert(#events == silent, "master mute")
change("VFVolumeMusic", 0)
change("VFVolumeMaster", 100)
advance(1)
assert(#events == silent, "music mute")
change("VFVolumeMusic", 100)
for _ = 1, 1024 do
	advance(song.Step)
end
assert(#events - silent == 1724 and #made == budget, "voice budget or dropped beat")
music:Destroy()
advance(1)
assert(#jobs == 0, "job survived close")
for _ = 1, 6 do
	local reopened = bus.Music()
	advance(0.125)
	reopened:Destroy()
	advance(0.125)
	assert(#jobs == 0, "job survived reopen")
end
config.Audio.menuMusic = require("../src/shared/Config/BrandAssets").Audio.menuMusic
local created, plays = #made, #events
local master = bus.Music()
assert(master.SoundId == "rbxassetid://106387592230229" and master.Looped, "wrong Breakwater master")
assert(master.SoundGroup.Name == "VF_Music" and master.Parent == services.SoundService, "wrong output")
assert(bus.Music() == master and #made == created + 1 and #events == plays + 1, "stacked music")
change("VFVolumeMusic", 0)
assert(master.SoundGroup.Volume == 0, "music mute on master")
change("VFVolumeMaster", 50)
change("VFVolumeMusic", 80)
assert(math.abs(master.SoundGroup.Volume - 0.22) < 1e-6, "combined gain")
master:Destroy()
local restarted = bus.Music()
assert(restarted ~= master and restarted.SoundId == master.SoundId and #jobs == 0, "reopen master")
restarted:Destroy()
config.Audio.menuMusic = 123
config.Audio.ambience = 456
assert(
	bus.Music().SoundId == "rbxassetid://123" and bus.Ambience().SoundId == "rbxassetid://456",
	"registered overrides"
)
assert(#jobs == 0, "unexpected fallback scheduler")
print(
	"Menu bus passed mute, two cycles, fixed pool, six reopens, cue debounce, missing ambience, late frames, preload failure and overrides"
)
