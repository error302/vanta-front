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
local lost = quickStart()
Motion.tap(lost, 0.31)
assert(Motion.sample(lost, 0.6, true, false) == "Focus", "expired tap never forces crouch")
assert(not lost.coast and not lost.crouch and lost.untilTime == 0, "no unverified boost")
local late = Motion.new()
Motion.input(late, "Sprint", true, 0, true, false)
Motion.input(late, "Crouch", true, 0.1, true, false, { speed = 0, grade = 0, drag = 0 })
Motion.tap(late, 0.17)
local lateMode, lateSpeed = Motion.sample(late, 0.38, true, false)
assert(lateMode == "Idle" and lateSpeed == cfg.Sprint, "preserve the authorized speed until replication")
assert(Motion.sample(late, 0.42, true, true, floor) == "Sprint", "late movement cannot restart the slide")
for _, rate in { 20, 30, 40, 45, 60, 75, 90, 120, 144 } do
	local credit, updates = 0, 0
	for _ = 1, rate * 4 do
		local due, nextCredit = Motion.due(credit, 1 / rate)
		credit = nextCredit
		if due then
			updates += 1
		end
	end
	assert(updates == 4 * math.min(rate, 30), "movement cadence at " .. rate)
end
local cancel = quickStart()
Motion.input(cancel, "Crouch", false, 0.31, true, false)
assert(Motion.sample(cancel, 0.38, true, true, floor) == "Focus", "cancel buffered slide")
-- Verify both sides of the configured threshold. Below it there was never
-- an accepted slide, so a tap cannot grant coasting or a speed boost.
local below = Motion.new()
Motion.input(below, "Sprint", true, 0, true, true)
Motion.input(below, "Crouch", true, 1, true, true, { speed = cfg.SlideMin - 0.01, grade = 0, drag = 0 })
Motion.tap(below, 1.07)
assert(not below.coast and below.untilTime == 0, "reject entry below the slide threshold")
for _, hz in { 20, 30, 60, 120 } do
	for _, speed in { cfg.SlideMin, 15, 22, 31, 60 } do
		for _, drag in { 0, 0.17, -0.16 } do
			local s = Motion.new()
			Motion.input(s, "Sprint", true, 0, true, true)
			Motion.input(s, "Tactical", true, 0.1, true, true)
			Motion.input(s, "Crouch", true, 1, true, true, { speed = speed, grade = 0, drag = drag })
			local finish, ready, entry = s.untilTime, s.ready, s.slideSpeed
			assert(finish > 1, "accept a slide at and above the configured threshold")
			Motion.tap(s, 1.07)
			local last = entry
			for i = 1, math.ceil((finish - 1) * hz) - 1 do
				local t = 1 + i / hz
				if t >= finish then break end
				local mode, value = Motion.sample(s, t, true, true)
				assert(mode == "Slide" and value <= last + 1e-5 and value <= cfg.SlideCap, "bounded tap speed")
				assert(value >= math.min(cfg.Sprint, entry), "no crouch brake on tap")
				last = value
			end
			assert(Motion.sample(s, finish, true, true) == "Tactical", "no stray crouch")
			assert(s.ready == ready and not s.coast and not s.crouch, "keep cooldown")
			Motion.tap(s, finish + 0.01)
			assert(not s.coast, "ignore stale tap")
			Motion.input(s, "Crouch", true, ready + 0.1, true, true, floor)
			assert(Motion.sample(s, s.untilTime, true, true) == "Crouch", "deliberate hold stays low")
		end
	end
end
local early = quickStart()
Motion.tap(early, 0.32)
assert(Motion.sample(early, 0.35, true, true, floor) == "Slide" and early.coast, "queued tap after acceleration")
assert(Motion.sample(early, early.untilTime, true, true) == "Focus", "aim through a buffered tap")
local landing = Motion.new()
Motion.tap(landing, 0)
assert(not landing.coast, "a tap alone cannot start motion")
Motion.input(landing, "Sprint", true, 0, true, true)
Motion.input(landing, "Crouch", true, 1, false, true)
Motion.tap(landing, 1.05)
assert(Motion.sample(landing, 1.1, true, true, floor) == "Slide" and landing.coast, "tap before landing")
Motion.input(landing, "Crouch", false, 1.25, true, true)
assert(not landing.coast and Motion.sample(landing, 1.26, true, true) == "Sprint", "explicit cancellation")
print("Slide, ADS, tap and hold recovery passed at 20, 30, 60 and 120 Hz")
