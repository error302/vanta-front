--!strict
local Motion = require("../src/server/Motion")
local cfg = require("../src/shared/MovementConfig")
local floor = { speed = cfg.Tactical, grade = 0, drag = 0 }
for _, hz in { 30, 60, 120 } do
	local s = Motion.new()
	Motion.input(s, "Sprint", true, 0, true, true)
	Motion.input(s, "Tactical", true, 0.1, true, true)
	local idle, armed = Motion.sample(s, 0.11, true, false)
	assert(idle == "Idle" and armed == cfg.Tactical, "input arms speed before velocity replicates")
	Motion.input(s, "Crouch", true, 1, true, true, floor)
	local finish = s.untilTime
	assert(Motion.sample(s, 1, true, true) == "Slide", "tactical entry")
	Motion.input(s, "Aim", true, 1.04, true, true)
	Motion.input(s, "Tactical", false, 1.05, true, true)
	local last = cfg.SlideCap
	for i = 2, math.floor(cfg.SlideTime * hz) do
		local t = 1 + i / hz
		if t >= finish then
			break
		end
		local mode, speed = Motion.sample(s, t, true, true)
		assert(mode == "Slide" and s.aim, "ADS cancelled the slide at " .. t)
		assert(speed <= last and speed >= cfg.Crouch, "monotonic speed decay")
		last = speed
	end
	Motion.input(s, "Crouch", false, finish, true, true)
	assert(Motion.sample(s, finish, true, true) == "Focus", "hold aim through exit")
	Motion.input(s, "Aim", false, finish + 0.01, true, true)
	assert(Motion.sample(s, finish + 0.01, true, true) == "Sprint", "recover sprint")
	Motion.input(s, "Crouch", true, finish + cfg.SlideCooldown + 0.1, true, true, floor)
	Motion.input(s, "Aim", true, finish + cfg.SlideCooldown + 0.15, true, true)
	Motion.input(s, "Crouch", false, finish + cfg.SlideCooldown + 0.3, true, true)
	assert(Motion.sample(s, finish + cfg.SlideCooldown + 0.31, true, true) == "Focus", "intentional cancel")
end
local function quickStart()
	local s = Motion.new()
	Motion.input(s, "Sprint", true, 0, true, false)
	Motion.input(s, "Tactical", true, 0.04, true, false)
	Motion.input(s, "Crouch", true, 0.22, true, false, { speed = 0, grade = 0, drag = 0 })
	Motion.input(s, "Aim", true, 0.28, true, false)
	Motion.input(s, "Tactical", false, 0.3, true, false)
	return s
end
local waiting = quickStart()
local beforeReplication, cap = Motion.sample(waiting, 0.33, true, false, floor)
assert(beforeReplication == "Idle" and cap == cfg.Tactical, "no slide or crouch brake before velocity arrives")
local slow, slowCap = Motion.sample(waiting, 0.34, true, true, { speed = 2, grade = 0, drag = 0 })
assert(slow == "Walk" and slowCap == cfg.Tactical, "partial update cannot initiate a slide or crouch brake")
assert(Motion.sample(waiting, 0.38, true, true, floor) == "Slide" and waiting.aim, "early slide lost to latency")
assert(waiting.slideSpeed == cfg.SlideCap, "preserve tactical entry")
local expired = quickStart()
assert(Motion.sample(expired, 0.6, true, true, floor) == "Crouch", "stale press")
local cancel = quickStart()
Motion.input(cancel, "Crouch", false, 0.31, true, false)
assert(Motion.sample(cancel, 0.38, true, true, floor) == "Focus", "cancel buffered slide")
print("Slide / ADS / release / sprint recovery passed at 30, 60 and 120 Hz")
