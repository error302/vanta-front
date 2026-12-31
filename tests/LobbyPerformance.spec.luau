local P = require("../src/client/menu/LobbyPerformance")
assert(not P.reusePose(-1, 0, 0, 0), "time reversal")
assert(not P.reusePose(1 / 30, 0, 0, 0), "idle deadline")
assert(not P.reusePose(0.01, 0.02, 0, 0), "breathing limit")
assert(not P.reusePose(0.01, 0, -0.006, 0), "glance limit")
assert(not P.reusePose(0.01, 0, 0, 0.003), "inspect limit")
for _, hz in { 20, 30, 60, 90, 120, 144 } do
	local last, b, g, i, skipped = -math.huge, 0, 0, 0, 0
	for frame = 0, 17 * hz - 1 do
		local time = frame / hz
		local breath, glance, inspect = P.sample(time, false, true)
		if P.reusePose(time - last, breath - b, glance - g, inspect - i) then
			skipped += 1
			assert(time - last < 1 / 30, "bounded age")
		else
			last, b, g, i = time, breath, glance, inspect
		end
	end
	assert(if hz <= 30 then skipped == 0 else skipped > 0, "reuse only above 30 Hz")
	print(hz, "Hz poses reused", skipped, "of", 17 * hz)
end
for _, nova in { false, true } do
	local period = if nova then 13 else 17
	for i = 0, 2400 do
		local t = i / 120
		local b, g, d = P.sample(t, nova, true)
		assert(math.abs(b) <= 1 and math.abs(g) <= 1 and d >= 0 and d <= 1, "bounded motion")
		local b2, g2, d2 = P.sample(t + 1 / 120, nova, true)
		assert(math.abs(b - b2) < 0.10 and math.abs(g - g2) < 0.10 and math.abs(d - d2) < 0.10, "continuous motion")
	end
	local b, g, d = P.sample(period - 0.00001, nova, true)
	local c, h, e = P.sample(period + 0.00001, nova, true)
	assert(math.abs(b - c) < 0.001 and math.abs(g - h) < 0.001 and math.abs(d - e) < 0.001, "loop continuity")
	local x, y, z = P.sample(42, nova, false)
	assert(x == 0 and y == 0 and z == 0, "reduced motion is still")
end
print("PASS: loop continuity, bounded motion, reduced motion, both operator timings")
