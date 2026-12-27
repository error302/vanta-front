--!strict
-- Landscape coordinates inside the Roblox device safe area. Negative axes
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
	return status == "READY" or status == "ACTIVE"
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
function M.fit(x: number, y: number)
	local scale = math.clamp(math.min(y / 375, x / 690), 0.76, 1.20)
	local h = y / scale
	local tight = scale < 0.88
	local bar = math.min(x / 1672, 0.65)
	local kitScale = math.min(bar * 1.12, y / 660)
	local radar = math.clamp(math.min(y * 0.217, x * 0.134), 70, 278)
	local column = math.max(8 + 249 * bar * 0.93, radar * 1.11) + 35 * scale
	local run = math.max(y * 0.53, 58 + 100 * scale)
	local fire = math.max(58 + 32 * scale, run - 74 * scale)
	-- Inset short screens from the view and shoulder switches.
	local topRow = math.min(218, h - 140)
	local jumpGap = math.max(143, 95 / scale + 37)
	return {
		scale = scale,
		bar = bar,
		kitScale = kitScale,
		radar = radar,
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
			LeftFire = { column / scale, fire / scale, 60 },
		} :: { [string]: { any } },
	}
end
return table.freeze(M)
