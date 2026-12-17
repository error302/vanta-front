--!strict
local clips = require("../src/shared/ZeroMotion")
local count = 0
local function check(ok: boolean)
	assert(ok, tostring(count + 1))
	count += 1
end
check(clips.sprint(14) == 0)
check(clips.sprint(20) > 0 and clips.sprint(20) < 1)
check(clips.sprint(24) == 1)
for _, fps in { 30, 60, 120 } do
	local last = 0
	for frame = 0, fps do
		local t = frame / fps
		local reach, contact, lift = clips.dive(t, true)
		assert(contact >= last and contact <= reach and reach <= 1 and lift >= 0 and lift <= 1, "invalid dive channels")
		assert(contact - last < 4 / fps, "contact discontinuity")
		last = contact
	end
	check(last == 1)
end
local reach, land, lift = clips.dive(0, false)
check(reach == 0 and land == 0 and lift == 0)
reach, land, lift = clips.dive(0.26, false)
check(reach > 0 and land == 0 and lift == 1)
reach, land, lift = clips.dive(1, false)
check(reach > 0 and reach < 0.5 and land == reach and lift == 0)
reach, land, lift = clips.dive(1, true)
check(reach == 1 and land == 1 and lift == 0)
check(not clips.outside(0, 0, -25, 0.75, 2))
check(not clips.outside(30, 0, -10, 0.75, 2))
check(clips.outside(-31, 0, -10, 0.75, 2))
check(clips.outside(31, 0, -10, 0.75, 2))
check(not clips.outside(0, 18, -10, 0.75, 2))
check(clips.outside(0, -19, -10, 0.75, 2))
check(clips.outside(0, 0, 7, 0.75, 2))
check(not clips.outside(0, 0, 5, 0.75, 2))
check(not clips.outside(30, 0, 5, 0.75, 0))
check(clips.outside(15, 0, -10, 0.75, 0.5))
print("ZERO checks", count)
