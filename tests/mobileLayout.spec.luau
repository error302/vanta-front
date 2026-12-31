local layout = require("../src/shared/MobileLayout")
local landscapeOnly = require("@lune/process").args[1] == "landscape"
assert(layout.lobbyLift(479, 191, 58, 315) == 52, "compact uses safe header")
assert(layout.lobbyLift(677, 280, 58, 513) == 52, "phone shares top bar")
assert(layout.lobbyLift(677, 280, 58, 241) == 0, "avoid native actions")
assert(layout.lobbyLift(677, 280, 36, 513) == 0, "shallow inset stacks")
assert(layout.lobbyLift(1280, 720, 58, 1040) == 0, "desktop stays wide")
for _, status in { "READY", "ACTIVE" } do
	assert(layout.showTier(status, false, false), "usable and running tiers stay available")
end
local costs = { 300, 550, 850 }
assert(layout.nextTarget(100, costs) == 300, "next score target should be 300")
assert(layout.nextTarget(300, costs) == 550, "next score target should be 550")
assert(layout.nextTarget(550, costs) == 850, "next score target should be 850")
assert(layout.nextTarget(850, costs) == nil, "next score target should be nil")
assert(not layout.showTier("USED", true, false), "a score gain never revives a consumed token")
assert(not layout.showTier("LOCKED", false, false), "no idle locked tiles")
assert(layout.showTier("LOCKED", true, false), "progress reveals the threshold")
assert(layout.showTier("USED", false, true), "consumption acknowledgement")
assert(not layout.showTier("USED", false, false), "expired tile clears")
local screens = {
	{ 479, 249 },
	{ 530, 270 },
	{ 568, 320 },
	{ 640, 320 },
	{ 677, 338 },
	{ 844, 390 },
	{ 960, 432 },
	{ 1024, 768 },
	{
		1280,
		720,
	},
	{
		1366,
		1024,
	},
}
local count = 0
for _, size in screens do
	local w, h = size[1], size[2]
	local fit = layout.fit(w, h)
	local scale = fit.scale
	local rects = {}
	local function add(name, x, y, width, height)
		local function verify(ok, reason)
			count += 1
			assert(ok, w .. "x" .. h .. " " .. name .. " " .. reason)
		end
		local l, t, r, b = x - width / 2, y - height / 2, x + width / 2, y + height / 2
		verify(l >= 0 and r <= w and t >= 0 and b <= h, "off screen")
		for other, box in rects do
			verify(r <= box[1] or l >= box[3] or b <= box[2] or t >= box[4], "overlaps " .. other)
		end
		rects[name] = { l, t, r, b }
	end
	if h < 510 then
		add("jump", w - 60, h - 55, 70, 70)
	end
	add("sight", w / 2, h / 2, 0.22 * w, 0.20 * h)
	add(
		"perks",
		8 + 249 * fit.bar * 0.93 / 2,
		61 + fit.radar * 1.25 + 76 * fit.bar * 0.93 / 2,
		249 * fit.bar * 0.93,
		76 * fit.bar * 0.93
	)
	add("radar", 8 + fit.radar / 2, 58 + fit.radar * 1.25 / 2, fit.radar, fit.radar * 1.25)
	add("gear", w * 0.770 - 106 * fit.kitScale, h - 5 - 51 * fit.kitScale, 212 * fit.kitScale, 102 * fit.kitScale)
	add("magazine", w * 0.618 - 99.5 * fit.kitScale, h - 5 - 51 * fit.kitScale, 199 * fit.kitScale, 102 * fit.kitScale)
	add("streaks", w * 0.302, h - 3 - 51.5 * fit.bar * 0.87, 582 * fit.bar * 0.87, 103 * fit.bar * 0.87)
	for name, control in fit.controls do
		local x, y, d, wide = table.unpack(control)
		add(
			name,
			(if x < 0 then w else 0) + x * scale,
			(if y < 0 then h else 0) + y * scale,
			d * scale,
			(if wide then layout.wideHeight(h, scale) else d) * scale
		)
	end
end
print("Mobile landscape checks", count)
-- DeviceSafeInsets rectangles, all controls visible (layout editor).
-- Native jump footprint is conservative and must still be measured in Studio.
local portraitChecks = 0
for _, size in { { 320, 568 }, { 360, 740 }, { 390, 760 }, { 429, 835 }, { 600, 960 } } do
	if landscapeOnly then
		break
	end
	local w, h = size[1], size[2]
	local fit = layout.fit(w, h)
	local s = fit.scale
	local rects = {}
	local function add(name, x, y, width, height)
		local l, t, r, b = x - width / 2, y - height / 2, x + width / 2, y + height / 2
		assert(l >= 0 and r <= w and t >= 0 and b <= h, name .. " offscreen " .. w)
		portraitChecks += 1
		for other, box in rects do
			assert(
				r <= box[1] or l >= box[3] or b <= box[2] or t >= box[4],
				name .. " overlaps " .. other .. " on " .. w
			)
			portraitChecks += 1
		end
		rects[name] = { l, t, r, b }
	end
	add("jump", w - 60, h - 55, 70, 70)
	for name, control in fit.controls do
		local x, y, d, wide = table.unpack(control)
		add(
			name,
			(if x < 0 then w else 0) + x * s,
			(if y < 0 then h else 0) + y * s,
			d * s,
			(if wide then layout.wideHeight(h, s) else d) * s
		)
	end
end
if not landscapeOnly then
	print("Mobile portrait checks", portraitChecks)
end
-- Native mobile movement tutorial observed at 74 px in Studio. The
-- touch region itself stays with PlayerModule, including its overscan.
for _, size in
	{
		{ 542, 374 },
		{ 568, 320 },
		{ 677, 338 },
		{ 807, 429 },
		{ 844, 390 },
		{ 320, 568 },
		{ 390, 760 },
		{ 429, 835 },
		{
			600,
			960,
		},
		{
			1024,
			768,
		},
	}
do
	local w, h = size[1], size[2]
	if landscapeOnly and w < h then
		continue
	end
	local fit = layout.fit(w, h)
	local r = 37
	local x, y = layout.stickHint(w, h, r)
	local function check(ok, what)
		assert(ok, "stick " .. w .. "x" .. h .. " " .. what)
	end
	local portrait = w < h
	local top = 58 + (h - 58) * (if portrait then 0.6 else 1 / 3)
	check(x - r >= 0 and x + r <= w * 0.40 and y - r >= top and y + r <= h, "outside native left zone")
	check(h - y - r >= 40, "health clearance")
	if not portrait then
		local run = fit.controls.RUN
		local left = (run[1] - run[3] / 2) * fit.scale
		-- Reproduce the Studio swipe (5 right, 74 up, 45 px moving disc).
		check(x + 5 + 22.5 + 8 < left, "forward swipe crosses RUN")
	end
	check(y - r >= 61 + fit.radar * 1.25 + 76 * fit.bar * 0.93, "perk clearance")
	for name, control in fit.controls do
		local dx, dy, d, wide = table.unpack(control)
		local cx = (if dx < 0 then w else 0) + dx * fit.scale
		local cy = (if dy < 0 then h else 0) + dy * fit.scale
		check(
			math.abs(cx - x) >= r + d * fit.scale / 2
				or math.abs(cy - y) >= r + (if wide then layout.wideHeight(h, fit.scale) else d) * fit.scale / 2,
			name
		)
	end
end
print(if landscapeOnly then "Idle thumb hint checked on six landscape layouts" else "Idle thumb hint checked on 10 layouts")

-- Real Studio landscape native thumb frame starts at y=123.67, not
-- at the idle ring center. Move both default shortcuts outside that band.
for _, size in { { 807, 429, 123.67 }, { 844, 390, 130 }, { 960, 432, 142 }, { 1024, 768, 256 } } do
	local w, h, nativeTop = table.unpack(size)
	local fit = layout.fit(w, h)
	assert(layout.leftRail(fit, w, h, 58, nativeTop), "measured free thumb rail " .. w)
	local lastRight = 0
	for _, name in { "RUN", "LeftFire" } do
		local c = fit.controls[name]
		local d = c[3] * fit.scale
		local x, y = c[1] * fit.scale, c[2] * fit.scale
		assert(d >= 43.99 and y - d / 2 >= 63.99 and y + d / 2 <= nativeTop - 5.99, "touch clearance " .. name)
		assert(x - d / 2 >= lastRight - 0.01 and x + d / 2 <= w * 0.42 + 0.01, "left rail separation")
		lastRight = x + d / 2
	end
end
for _, size in { { 479, 249, 94 }, { 677, 338, 102 }, { 390, 760, 400 } } do
	local w, h, nativeTop = table.unpack(size)
	if landscapeOnly and w < h then
		continue
	end
	local fit = layout.fit(w, h)
	local original = fit.controls.RUN
	assert(not layout.leftRail(fit, w, h, 58, nativeTop), "fallback when no safe strip")
	assert(fit.controls.RUN == original, "fallback keeps default")
end
print("Measured native thumb exclusion checked")
