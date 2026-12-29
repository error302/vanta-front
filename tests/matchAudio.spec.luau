-- Offline validation of the real MatchOverlay updater and the solo stage transition.
local fs, luau, r = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local function source(name)
	local file = "src/client/" .. name .. ".luau"
	local text = fs.readFile(file)
	assert(luau.compile(text), "syntax " .. file)
	return text
end
local checks = 0
local function check(v, why)
	checks += 1
	assert(v, why)
end
local signal = {
	Connect = function()
		return {}
	end,
	Once = function() end,
}
local gui = {
	AbsoluteSize = r.Vector2.new(1251, 484),
	GetPropertyChangedSignal = function()
		return signal
	end,
	Destroying = signal,
}
local labels = {}
local anchors = {}
local function make()
	return {}, {}
end
local function anchor(_, name)
	local f, s = {}, {}
	anchors[name] = s
	return f, s
end
local A = {
	white = "white",
	cyan = "cyan",
	amber = "amber",
	box = make,
	anchor = anchor,
	wash = function()
		return {
			FindFirstChildOfClass = function()
				return nil
			end,
		}
	end,
	diamond = make,
	label = function(_, _, _, _, _, size)
		local l = {}
		labels[size] = l
		return l
	end,
}
local cues, muted = {}, false
local audio = {
	Play = function(name, opt)
		check(name == "RelayLink", "registered interface cue")
		if not muted then
			table.insert(cues, opt.speed)
		end
		return not muted
	end,
}
local levels = require("../src/shared/EffectLevels")
local rs = {
	shared = { EffectLevels = levels, ModeHudText = require("../src/shared/ModeHudText") },
	GetAttribute = function(self, k)
		return self[k]
	end,
	VFMatchMode = "TDM",
}
local p = { GetAttribute = rs.GetAttribute, VFTeam = "Lumen" }
local game = {
	Players = {
		LocalPlayer = p,
		GetPlayers = function()
			return {}
		end,
	},
	ReplicatedStorage = rs,
	GetService = function()
		return gui
	end,
	GuiService = gui,
}
local mockEnv = {
	game = game,
	workspace = {
		FindFirstChild = function()
			return nil
		end,
	},
	script = { Parent = { GameAudio = audio, HudArt = A } },
	require = function(module)
		return module
	end,
	Instance = { new = make },
	Vector2 = r.Vector2,
	UDim2 = r.UDim2,
	Enum = r.Enum,
}
local update = luau.load(source("MatchOverlay"), { environment = mockEnv, injectGlobals = true })()(gui, {})
local now = 0
local function show(phase, winner)
	now += 0.1
	rs.VFMatchPhase, rs.VFMatchWinner = phase, winner
	update(phase ~= nil, {}, now)
end
show("Active")
show("Halftime")
show("Active")
show("RoundTransition")
show("Active")
check(#cues == 0, "late join and round transitions stay quiet")
-- FEEL-PASS-34: match start and results pop follow Reduce camera shake.
local zoomBase = anchors.Match.Scale
local resultBase = anchors.RoundResults.Scale
show("LobbyCountdown")
show("Active")
local lowPop = anchors.Match.Scale - zoomBase
check(lowPop > 0, "match start pops at the default level")
check(#cues == 1 and cues[1] == 1.15, "start only once")
show("Active")
show("Active")
show("Active")
check(math.abs(anchors.Match.Scale - zoomBase) < 1e-9, "start pop settles")
show("Results", "")
check(anchors.RoundResults.Scale > resultBase, "results card pops")
show("Results", "bogus")
check(labels[46].Text == "RESULTS" and #cues == 1, "winner must resolve")
p.VFTeam = nil
show("Results", "Vanta")
check(labels[46].Text == "RESULTS" and #cues == 1, "wait for local team")
p.VFTeam = "Lumen"
show("Results", "Vanta")
show("Results", "Vanta")
check(labels[46].Text == "DEFEAT" and #cues == 2 and cues[2] == 0.72, "defeat fires only once")
check(math.abs(anchors.RoundResults.Scale - resultBase) < 1e-9, "results pop settles")
show("Active")
show("Results", "Draw")
show("Results", "Draw")
check(labels[46].Text == "DRAW" and #cues == 3 and cues[3] == 1, "draw stays neutral")
show("Active")
show("Results", "Lumen")
check(labels[46].Text == "VICTORY" and #cues == 4 and cues[4] == 1.6, "win")
show(nil)
muted = true
show("Results", "Lumen")
muted = false
show("Results", "Lumen")
check(labels[46].Text == "VICTORY" and #cues == 4, "muted result does not replay")
show(nil)
show("Active")
p.VFReduceShake = "Off"
show("LobbyCountdown")
show("Active")
local offPop = anchors.Match.Scale - zoomBase
check(math.abs(offPop - lowPop * 2) < 1e-9, "off doubles the default start pop")
show("Active")
show("Active")
show("Active")
show(nil)
show("Active")
p.VFReduceShake = "Full"
show("LobbyCountdown")
show("Active")
check(math.abs(anchors.Match.Scale - zoomBase) < 1e-9, "full removes the start pop")
p.VFReduceShake = nil
local solo = source("RelayDisplay")
local block = assert(solo:match("(if stage ~= last then.-)stageAt = now"), "stage transition")
local real = luau.load(
	"return function(audio,last,stage,result) local complete=result=='ALL RELAYS ONLINE' local config={relays={{},{},{name='P3'}}} local linked,now,finish,best={},0,12,13 local record,linkedUntil\n"
		.. block
		.. "end return last end"
)()
local base = #cues
check(base > 4 and cues[1] == 1.15, "start cue stays the existing interface cue")
local prev = real(audio, 3, 0, "TIME EXPIRED")
real(audio, prev, 0, "TIME EXPIRED")
real(audio, -1, 0, "TIME EXPIRED")
check(#cues == base + 1 and cues[base + 1] == 0.72, "timeout sounds once and does not replay on resume")
real(audio, 3, 0, "ALL RELAYS ONLINE")
check(#cues == base + 2 and cues[base + 2] == 1.6, "completion keeps existing relay cue")
print("Match audio checks passed", checks)
