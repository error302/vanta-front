-- Static translated current-source geometry; not Studio AbsoluteSize.
-- All transient surfaces shown to locate worst-case conflicts, not assert
-- that every status is visible concurrently.
local layout = require("../src/shared/MobileLayout")
local checks, failures = 0, 0
local function evaluate(w, h, originY, insetY, solo)
	local large = w >= 600
	local fit = layout.fit(w, h, large, math.max(58, -originY, insetY))
	local s = fit.scale
	local bands = layout.portraitBands(w, h, originY, insetY, not solo)
	local k = math.min(0.56, w / 941)
	local rects = {}
	local scenario = string.format("%dx%d originY=%d insetY=%d", w, h, originY, insetY)
		.. (if solo then " solo" else " pvp")
	local function check(ok, why)
		checks += 1
		if not ok then
			failures += 1
			print(scenario .. ": " .. why)
		end
	end
	local function add(name, x, y, width, height, anchorX, anchorY)
		local l, t = x - width * anchorX, y - height * anchorY
		local r, b = l + width, t + height
		check(
			l >= 0 and r <= w and t >= 0 and b <= h,
			string.format("%s offscreen [%.1f,%.1f,%.1f,%.1f]", name, l, t, r, b)
		)
		for _, other in rects do
			local overlapX = math.min(r, other.r) - math.max(l, other.l)
			local overlapY = math.min(b, other.b) - math.max(t, other.t)
			check(
				overlapX <= 0.0001 or overlapY <= 0.0001,
				string.format("%s / %s overlap %.1fx%.1f", name, other.name, overlapX, overlapY)
			)
		end
		table.insert(rects, { name = name, l = l, t = t, r = r, b = b })
	end
	-- RangeMap.luau: actual viewport/conditional footer footprint, not fit.radar.
	local top = math.max(58, -originY, insetY) -- ControlMath.mapTop
	local d = layout.hud(w, h).radar
	local mapX = math.floor(math.max(8, d * 0.104))
	local footerScale = math.max(0.44, d / 224)
	add("radar", mapX, top, d, d, 0, 0)
	add("radar footer (conditional)", mapX, top + d, 224 * footerScale, 56 * footerScale, 0, 0)
	-- KitDisplay.luau portrait compact. Account for action tap extensions:
	-- magazine/gear +12 up; reward card +25 up from card top;
	-- reward meter begins at row top and the full row ends at 139.
	local hs = math.clamp((w * 0.55 - 113) / 232, 0.25, 0.45)
	add("vitals (incl mode label)", 6, h - 9, 232 * hs, 60 * hs, 0, 1)
	local ps = fit.bar * 0.93
	add("perks", 8, bands.perksY, 249 * ps, 76 * ps, 0, 0)
	add("magazine incl tap", w - 222 * k - 101, h - 4, 199 * k, 102 * k, 1, 1)
	add("gear incl tap", w - 101, h - 4, 212 * k, 102 * k, 1, 1)
	add("rewards incl summary", bands.rewardX, bands.rewardBottom, 582 * k * 0.92, 139 * k * 0.92, 0.5, 1)
	if bands.noticeScale > 0 then
		add("reward announcement", bands.noticeCenter, bands.noticeTop, 452 * bands.noticeScale, 68 * bands.noticeScale, 0.5, 0)
	end
	if w >= 429 then
		check(bands.noticeScale >= 0.45, "expected readable award text")
	end
	-- MatchOverlay active panel (actual score row and status). Solo branch
	-- has other text visibility; reserve the maximal continuous footprint.
	local z = bands.matchScale
	if solo then
		-- RelayDisplay card content extends 7 units right and 1 above.
		add(
			"solo card",
			bands.headerX + 3.5 * bands.soloScale,
			bands.headerY - bands.soloScale,
			419 * bands.soloScale,
			49 * bands.soloScale,
			0.5,
			0
		)
		add(
			"solo linked notice",
			bands.headerX,
			bands.headerY + 48 * bands.soloScale,
			204 * bands.soloPillScale,
			24 * bands.soloPillScale,
			0.5,
			0
		)
	else
		add("match score row", bands.headerX, bands.headerY - 5 * z, 518 * z, 56 * z, 0.5, 0)
		-- This row can instead contain the taller set of three mode diamonds.
		add("match status or flags", bands.headerX, bands.headerY + 56 * z, 620 * z, 43 * z, 0.5, 0)
		local captureScale = math.clamp(math.min(w / 1610, h / 870), 0.56, 1.04)
		add("capture", w / 2, bands.captureY, 296 * captureScale, 42 * captureScale, 0.5, 0.5)
	end
	-- CombatHUD compass: marks only visible within +/-88 layout units on
	-- portrait, labels extend 20.5 units. Reserve 217x29 scaled shell.
	if w >= 342 then
		local q = math.clamp(math.min((w - 120) / 336, h / 448), 0.67, 1.22)
		add("compass content envelope", w / 2, top + 2, 217 * q, 29 * q, 0.5, 0)
	end
	-- Roblox Studio emulator bounds, including native toolbar and both jump sizes.
	add("native bar", 0, 0, 164, top, 0, 0)
	if large then
		add("native jump", w - 170, h - 210, 120, 120, 0, 0)
	else
		add("native jump", w - 95, h - 90, 70, 70, 0, 0)
	end
	add("sight (reservation estimate)", w / 2, h / 2, math.round(0.22 * w), math.round(0.20 * h), 0.5, 0.5)
	for name, c in fit.controls do
		local x, y, diameter, wide = table.unpack(c)
		add(
			name,
			(if x < 0 then w else 0) + x * s,
			(if y < 0 then h else 0) + y * s,
			diameter * s,
			(if wide then layout.wideHeight(h, fit.scale) else diameter) * s,
			0.5,
			0.5
		)
	end
end
for _, size in
	{ { 320, 568 }, { 320, 596 }, { 342, 680 }, { 360, 740 }, { 390, 760 }, { 429, 835 }, { 600, 960 }, { 600, 962 } }
do
	for _, solo in { false, true } do
		evaluate(size[1], size[2], -58, 58, solo)
		evaluate(size[1], size[2], 0, 80, solo)
	end
end
-- Landscape device sizes measured in Studio. Include hidden movement
-- shortcuts and the two stock jump variants during a reflow.
for _, device in { { 542, 374, 70 }, { 807, 429, 70 }, { 961, 600, 120 } } do
	local w, h, d = table.unpack(device)
	local fit = layout.fit(w, h, d == 120)
	local x, y = if d == 120 then w - 170 else w - 95, if d == 120 then h - 210 else h - 90
	local boxes = {}
	local function place(name, l, t, width, height)
		local r, b = l + width, t + height
		assert(l >= 0 and t >= 0 and r <= w and b <= h, name .. " outside safe area")
		checks += 1
		for other, rect in boxes do
			assert(
				r <= rect[1] or l >= rect[3] or b <= rect[2] or t >= rect[4],
				name .. " touches " .. other .. " on " .. w
			)
			checks += 1
		end
		boxes[name] = { l, t, r, b }
	end
	place("jump", x, y, d, d)
	place("map and footer", 8, 58, fit.mapRight - 8, fit.mapBottom)
	place("perks", 8, 58 + math.max(fit.radar * 1.25 + 3, fit.mapBottom + 6), 249 * fit.bar * 0.93, 76 * fit.bar * 0.93)
	place("gear", w * 0.77 - 212 * fit.kitScale, h - 5 - 102 * fit.kitScale, 212 * fit.kitScale, 102 * fit.kitScale)
	place(
		"magazine",
		w * 0.618 - 199 * fit.kitScale,
		h - 5 - 102 * fit.kitScale,
		199 * fit.kitScale,
		102 * fit.kitScale
	)
	place("sight", w * 0.39, h * 0.4, w * 0.22, h * 0.2)
	for name, c in fit.controls do
		local xPos, yPos, diameter, wide = table.unpack(c)
		local width, height = diameter * fit.scale, (if wide then layout.wideHeight(h, fit.scale) else diameter) * fit.scale
		place(
			name,
			(if xPos < 0 then w else 0) + xPos * fit.scale - width / 2,
			(if yPos < 0 then h else 0) + yPos * fit.scale - height / 2,
			width,
			height
		)
	end
end
print(string.format("Mobile combined checks: %d; conflicts: %d", checks, failures))
assert(failures == 0, "portrait combined geometry has conflicts; review before integration")
