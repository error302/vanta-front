--!strict
-- Control coordinates inside the Roblox device safe area. Negative axes
-- measure from the far edge. Keep the right camera swipe lane open.
local M = {}
-- Share the native top bar only where Roblox reports room for both
-- the wordmark and career action. A changed inset restores stacked layout.
function M.lobbyLift(width: number, height: number, inset: number, free: number): number
	if width >= 760 or height >= 420 or height > width or inset < 50 or free < 292 then
		return 0
	end
	return 52
end
-- A ready charge stays reachable, and an active one keeps its countdown.
-- Locked costs and consumed tokens are only needed during feedback.
function M.showTier(status: string, summary: boolean, justSpent: boolean): boolean
	return status == "READY"
		or status == "ACTIVE"
		or (status == "LOCKED" and summary)
		or (status == "USED" and justSpent)
end
function M.nextTarget(score: number, tiers: { number }): number?
	for _, cost in ipairs(tiers) do
		if score < cost then
			return cost
		end
	end
	return nil
end
function M.fit(x: number, y: number, largeJump: boolean?, topInset: number?)
	local scale = math.clamp(math.min(y / 375, x / 690), 0.76, 1.20)
	local h = y / scale
	local tight = scale < 0.88
	local bar = math.min(x / 1672, 0.65)
	local kitScale = math.min(bar * 1.12, y / 660)
	local radar = math.clamp(math.min(y * 0.217, x * 0.134), 70, 278)
	-- Match RangeMap's lens and minimum footer, including small landscapes.
	local d = math.floor(math.clamp(math.min(y * 0.201, x * 0.213), 76, 218))
	local footerScale = math.max(0.44, d / 224)
	local mapRight = math.floor(math.max(8, d * 0.104)) + 224 * footerScale
	local column = math.max(8 + 249 * bar * 0.93, radar * 1.11) + 35 * scale
	local run = math.max(y * 0.53, 58 + 100 * scale)
	local fire = math.max(58 + 32 * scale, run - 74 * scale)
	-- Inset short screens from the view and shoulder switches.
	local topRow = math.min(218, h - 140)
	local jumpGap = math.max(143, 95 / scale + 37)
	local fit = {
		scale = scale,
		bar = bar,
		kitScale = kitScale,
		radar = radar,
		mapRight = mapRight,
		mapBottom = d + 56 * footerScale,
		controls = {
			MENU = { -36, 34, 54, true },
			View = { -97, 84, 52, true },
			Shoulder = { -36, 84, 54, true },
			Reload = if tight then { -214, 99, 52 } else { -136, -topRow, 52 },
			FOCUS = if tight then { -155, 99, 56 } else { -55, -topRow, 56 },
			PULSE = { -55, -jumpGap, 74 },
			Evade = { if tight then -155 else -144, -math.max(147, 88 + (5 + 102 * kitScale) / scale), 54 },
			Roll = { -214, if tight then -137 else -116, 52 },
			LOW = { -math.max(131, 99 / scale + 27), -math.max(58, 30 + (5 + 102 * kitScale) / scale), 54 },
			RUN = { column / scale, run / scale, 54 },
			LeftFire = { math.max(column, mapRight + 5 + 30 * scale) / scale, fire / scale, 60 },
		} :: { [string]: { any } },
	}
	if x < y then
		-- Keep camera actions together on the open side of the compass.
		local c = fit.controls
		local top = topInset or 58
		local row = top + 3 + 21 * scale
		c.View = { -26 - 5 / scale, row / scale, 52, true }
		c.Shoulder = { -79 - 10 / scale, row / scale, 54, true }
		c.FOCUS = { -40 / scale, (top + (if x < 360 then 160 else 127)) / scale, 56 }
		c.Reload = { -42 / scale, -215 / scale, 52 }
		c.LeftFire = { 42 / scale, c.LeftFire[2], 60 }
		c.LOW = { -122 / scale, -100 / scale, 54 }
		c.Evade = { -105 / scale, -155 / scale, 54 }
		c.Roll = { -165 / scale, -155 / scale, 52 }
	end
	-- The larger Roblox jump target occupies the area 170 to 50 px
	-- from the right and 210 to 90 px from the bottom. Wrap around it.
	if largeJump then
		local c = fit.controls
		c.PULSE = { -58 / scale, -264 / scale, 74 }
		c.Reload = { -142 / scale, -264 / scale, 52 }
		c.Evade = { -213 / scale, -194 / scale, 54 }
		c.LOW = { -213 / scale, -118 / scale, 54 }
		c.Roll = { -289 / scale, -132 / scale, 52 }
		if x >= y then
			c.FOCUS = { -58 / scale, -358 / scale, 56 }
		end
	end
	return fit
end
-- Reserve the native dynamic-thumbstick activation band. The default RUN
-- and left shortcut can cover a moving native thumb on tall landscapes.
-- Only move them into a measured clear strip when it can hold two targets
-- of at least 44 actual GUI pixels. Nothing changes their input bindings.
function M.leftRail(fit: any, w: number, h: number, topInset: number, nativeTop: number): boolean
	if w < h or nativeTop <= topInset then
		return false
	end
	local s = fit.scale
	local gap = 6
	local top = topInset + gap
	local bottom = math.min(nativeTop - gap, h * 0.4 - gap)
	local available = bottom - top
	if available < 44 then
		return false
	end
	local d = math.min(54, available / s)
	local diameter = d * s
	local left = math.max(fit.mapRight, 8 + 249 * fit.bar * 0.93, fit.radar * 1.11) + gap
	local right = left + diameter * 2 + gap
	if right > w * 0.42 then
		return false
	end
	local y = (top + bottom) * 0.5 / s
	fit.controls.RUN = { (left + diameter / 2) / s, y, d }
	fit.controls.LeftFire = { (left + diameter * 1.5 + gap) / s, y, d }
	return true
end
-- Rest artwork only. Use the reported safe rect and the native ring radius.
-- Keep the ring below the sprint shortcut, or beside it on short screens.
function M.stickHint(w: number, h: number, radius: number): (number, number)
	local fit = M.fit(w, h)
	local run = fit.controls.RUN
	local half = run[3] * fit.scale / 2
	local x = math.clamp(w * (if w < h then 0.21 else 0.115), 74, 112)
	local lift = math.min(h * (if w < h then 0.20 else 0.28), 154)
	local below = h - run[2] * fit.scale - half - radius - 8
	if below >= radius + 40 then
		lift = math.min(lift, below)
	end
	-- RUN appears during a forward drag. Leave a vertical swipe lane for
	-- the moving thumb, even when the shortcut is hidden at rest.
	if w >= h or below < radius + 40 then
		x = math.min(x, run[1] * fit.scale - half - radius - 5)
	end
	return math.round(math.max(radius + 3, x)), math.round(h - math.max(radius + 40, lift))
end
-- Reserve RangeMap's conditional footer even while hidden. The header
-- fits beside it and below both the compass and the camera switches.
function M.portraitBands(x: number, y: number, originY: number, insetY: number, match: boolean?)
	local fit = M.fit(x, y)
	local top = math.max(58, -originY, insetY)
	local perksY = top + fit.mapBottom + 6
	local left = fit.mapRight + 6
	local width = math.max(1, x - 8 - left)
	local headerX = math.max(x / 2, left + math.min(width, 620 * 0.48) / 2)
	local headerY = top + (if x < 360 then 8 else 10) + 42 * fit.scale
	local matchScale = math.min(0.48, width / 620)
	local soloScale = math.min(0.58, width / 426)
	local pillScale = math.min(0.72, width / 204)
	local rewardScale = math.min(0.56, x / 941) * 0.92
	local rewardX = x / 2
	local rewardTop = perksY + 76 * fit.bar * 0.93 + 6
	if x < 360 and 582 * rewardScale <= width then
		rewardX = headerX
		-- In a match the diamonds replace the solo notice. Reserve only
		-- the active row so capture progress stays above the reticle.
		rewardTop = headerY + (if match then 99 * matchScale + 3 else 48 * soloScale + 24 * pillScale + 6)
	end
	-- A transient award must fit between the objective and the tier row.
	-- Narrow phones already show the icon, status and timer on the row itself.
	local noticeTop = headerY + (if match then 99 * matchScale else 48 * soloScale + 24 * pillScale) + 5
	local free = x - 40 - 28 * fit.scale - 6 - left
	local noticeScale = math.min(0.56, free / 452, (rewardTop - 4 - noticeTop) / 68)
	local rewardBottom = rewardTop + 139 * rewardScale
	local captureScale = math.clamp(math.min(x / 1610, y / 870), 0.56, 1.04)
	return {
		perksY = perksY,
		rewardBottom = rewardBottom,
		noticeTop = noticeTop,
		noticeCenter = left + free / 2,
		noticeScale = if noticeScale >= 0.45 then noticeScale else 0,
		captureY = math.max(y * 0.342, rewardBottom + 5 + 21 * captureScale),
		rewardX = rewardX,
		headerX = headerX,
		headerY = headerY,
		matchScale = matchScale,
		soloScale = soloScale,
		soloPillScale = pillScale,
	}
end
return table.freeze(M)
