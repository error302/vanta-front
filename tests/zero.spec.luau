--!strict
local clips = require("../src/shared/ZeroMotion")
local count = 0
local function check(ok: boolean)
	assert(ok, tostring(count + 1))
	count += 1
end
check(clips.sprint(14) == 0)
-- The camera, local contact sound and suit consume one stride clock.
for _, speed in { 6, 11, 18, 26, 31 } do
	for _, fps in { 20, 30, 60, 120, 144 } do
		local phase, contacts = 0, 0
		for _ = 1, fps * 2 do
			local nextPhase, planted = clips.advance(phase, speed, 1 / fps)
			phase = nextPhase
			if planted then
				contacts += 1
			end
		end
		local cycles = 2 * speed / clips.stride(speed)
		check(math.abs(phase - cycles % 1) < 1e-6)
		check(contacts == math.floor(2 * cycles))
	end
end
local idle, cue = clips.advance(0.48, 0, 0.2)
check(idle == 0.48 and not cue)
for _, fps in { 20, 30, 60, 120 } do
	local y, velocity = 0, 0
	for _ = 1, fps / 5 do
		local prior = y
		y, velocity = clips.spring(y, velocity, -1.35, 1 / fps, 34)
		check(y <= prior and y >= -1.35)
	end
	check(math.abs(y + 1.35) < 0.013)
	for _ = 1, fps / 5 do
		y, velocity = clips.spring(y, velocity, 0, 1 / fps, 30)
	end
	check(math.abs(y) < 0.025)
end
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
for _, state in { { 0, 0 }, { 1, 0 }, { 0, 1 } } do
	local run, crouch = state[1], state[2]
	local h, pitch = clips.body(0, run, crouch)
	local endH, endPitch = clips.body(1, run, crouch)
	check(math.abs(h - endH) < 1e-6 and math.abs(pitch - endPitch) < 1e-6)
	check(clips.foot(0, run, crouch) == 0 and math.abs(clips.foot(1, run, crouch)) < 1e-6)
	local peak = 0
	for i = 0, 120 do
		local z, angle = clips.foot(i / 120, run, crouch)
		check(z >= 0 and z < 0.35 and math.abs(angle) < 0.6)
		peak = math.max(peak, z)
	end
	check(peak > (if run == 1 then 0.3 elseif crouch == 1 then 0.06 else 0.12))
end
check(clips.body(0, 0, 1) < clips.body(0, 0, 0))
check(52 / clips.stride(26) < 5.2 and 52 / clips.stride(26) > 5)
for _, hz in { 20, 30, 60, 120 } do
	local dt = 1 / hz
	local angle = 2 / hz
	local left = clips.corner(math.sin(angle), math.cos(angle), 31, dt)
	check(math.abs(left - 2 / 2.8) < 0.003)
	check(clips.corner(-math.sin(angle), math.cos(angle), 31, dt) == -left)
	check(clips.corner(1, 0, 31, dt) == 1)
	check(clips.corner(0.4, -0.9, 31, dt) == 0)
	check(clips.corner(0.8, 0.6, 2, dt) == 0)
	local y, dy, peak = 0, 5.5, 0
	for _ = 1, hz do
		y, dy = clips.spring(y, dy, 0, dt, 22)
		peak = math.max(y, peak)
	end
	check(peak < 0.10 and peak > 0.08 and math.abs(y) < 1e-6)
end
print("ZERO checks", count)
