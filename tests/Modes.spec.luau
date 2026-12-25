local config = require("../src/shared/GameModeConfig")
local engine = require("../src/server/ModeEngine")
local maps = require("../src/shared/MapRotationConfig")
local layout = require("../src/shared/ArenaLayout")
local s = {}
local o = { { team = "" }, { team = "" }, { team = "" }, alive = { Lumen = 1, Vanta = 1 } }
local function tick(n)
	engine.tick(s, n, o)
end
local function start(id)
	engine.start(s, config, id)
	assert(s.mode.id == id and s.mode.teamSize == 6 and s.Clock == 15)
	tick(14)
	assert(not engine.point(s, "Lumen", 1))
	tick(1)
	assert(s.Phase == "Active")
end
local function finish()
	assert(s.Phase == "Results" and not engine.point(s, "Vanta", 1))
	tick(9)
	assert(s.Phase == "Results")
	tick(1)
	assert(s.Phase == "ReturnLobby")
end
start("TDM")
assert(s.Clock == 480)
for i = 1, 75 do
	assert(engine.point(s, "Lumen", 1) and s.Scores.Lumen == i)
end
finish()
start("TDM")
tick(480)
assert(s.Result.Winner == "Draw")
finish()
start("RELAY")
assert(not engine.point(s, "Lumen", 1))
o[1].team = "Contested"
tick(5)
assert(s.holder == "Contested" and s.Scores.Lumen == 0)
for i = 1, 3 do
	o[i].team = "Lumen"
end
tick(55)
assert(s.zone == 2 and s.Scores.Lumen == 55)
tick(60)
assert(s.zone == 3)
tick(85)
assert(s.Scores.Lumen == 200)
finish()
start("DOMINATION")
tick(7.9)
assert(s.flags[1].owner == "")
tick(0.1)
assert(s.flags[1].owner == "Lumen")
tick(2.9)
assert(s.Scores.Lumen == 0)
tick(0.1)
assert(s.Scores.Lumen == 3)
tick(99)
assert(s.Phase == "Halftime" and s.half and s.Scores.Lumen == 100)
tick(8)
assert(s.Phase == "Active" and s.flags[2].owner == "")
tick(110)
assert(s.Scores.Lumen == 200)
finish()
start("KILL CONFIRMED")
assert(s.mode.tagConfirmStreak == 100 and s.mode.tagDenyStreak == 50)
for _ = 1, 65 do
	assert(engine.point(s, "Vanta", 1))
end
finish()
start("SEARCH & DESTROY")
o[3].team = ""
o[1].actor = 1
tick(4.9)
assert(s.site == 0)
o[1].team = "Contested"
tick(0.2)
assert(s.action == 0)
o[3] = { team = "Lumen", actor = 1 }
tick(5)
assert(s.site == 3 and math.abs(s.Clock - 45) < 0.001)
o.alive.Lumen = 0
o[3] = { team = "Vanta", actor = 2 }
tick(4.9)
assert(s.Phase == "Active")
tick(0.1)
assert(s.Scores.Vanta == 1 and s.Phase == "RoundTransition")
tick(4)
assert(s.attack == "Vanta")
o.alive.Lumen = 1
tick(5)
tick(45)
assert(s.Scores.Vanta == 2)
for i = 3, 6 do
	tick(4)
	o.alive.Lumen = 0
	tick(0.1)
	assert(s.Scores.Vanta == i)
end
finish()
assert(table.find(config.Order, "FREE FOR ALL"), "FREE FOR ALL in mode order")
local ffa = config.Get("FREE FOR ALL")
assert(ffa.id == "FREE FOR ALL" and ffa.teamSize == 1 and ffa.livesPerRound == 1)
engine.start(s, config, "FREE FOR ALL")
assert(s.mode.id == "FREE FOR ALL" and s.Clock == 15)
tick(14)
assert(not engine.point(s, "Lumen", 1))
tick(1)
assert(s.Phase == "Active")
o.alive = { Lumen = 1, Vanta = 0 }
tick(1)
assert(s.Phase == "Results" and s.Result.Reason == "LAST STANDING" and s.Result.Winner == "Lumen")
finish()
assert(#maps.List() == 5)
for _, m in maps.List() do
	assert(maps.Get(m.id).name == m.name and layout.get(m.id).color)
	local count = 0
	layout.each(m.id, function()
		count += 1
	end)
	assert(count >= 5)
end
print("Six mode lifecycles and map footprints passed")
