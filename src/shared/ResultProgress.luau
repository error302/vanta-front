--!strict
-- Presentation only: a receipt is never synthesized from a score, clock or rank.
local RankData = require("./RankData")
local ResultProgress = {}

local function integer(value: any, max: number): number?
	if type(value) == "number" and value == value and value >= 0 and value <= max and value == math.floor(value) then
		return value
	end
	return nil
end

function ResultProgress.Read(read: (string) -> any, expectedMode: string, expectedOutcome: string?): any?
	local id = read("VFLastAwardId")
	if
		not expectedOutcome
		or type(id) ~= "string"
		or #id > 80
		or not id:match("^match_[%w%-]+$")
		or read("VFLastAwardMode") ~= expectedMode
		or read("VFLastAwardResult") ~= expectedOutcome
	then
		return nil
	end
	local total = integer(read("VFLastAwardXP"), 325)
	local c = integer(read("VFLastAwardCompletionXP"), 325)
	local p = integer(read("VFLastAwardParticipationXP"), 325)
	local o = integer(read("VFLastAwardObjectiveXP"), 325)
	local b = integer(read("VFLastAwardOutcomeXP"), 325)
	local xp = integer(read("VFXP"), 9007199254740991)
	if not total or not c or not p or not o or not b or not xp or c + p + o + b ~= total or xp < total then
		return nil
	end
	-- Read the commit marker again: a changing receipt must not mix two totals.
	if read("VFLastAwardId") ~= id then
		return nil
	end
	local progress = RankData.Progress(xp)
	local states = {
		Saved = "SAVED TO CAREER",
		Pending = "SAVE PENDING",
		Unconfirmed = "SAVE UNCONFIRMED",
		SessionOnly = "SESSION ONLY / NOT SAVED",
	}
	local state = read("VFLastAwardSaveState")
	local nextName = if progress.next then progress.next.name else "NEXT LEVEL"
	return {
		id = id,
		total = total,
		values = { c, p, o, b },
		progress = progress,
		rankText = string.format("LV %d  /  %s", progress.level, progress.rank.name),
		nextText = string.format("%d XP TO %s", progress.xpToNext, nextName),
		status = states[state] or "SAVE STATUS UNKNOWN",
		saved = state == "Saved",
	}
end

-- Existing result panels are passive. Reserve the entire receipt and roster
-- before scaling, with margin for the existing 5% results entrance pop.
function ResultProgress.Layout(width: number, height: number): any
	local stack = height > width * 1.15
	local w, h = if stack then 376 else 1008, if stack then 684 else 366
	local scale = math.max(0.05, math.min((width - 24) / (w * 1.05), (height - 54) / (h * 1.05), 1.28))
	return {
		stack = stack,
		width = w,
		height = h,
		scale = scale,
		receipt = if stack then { x = 12, y = 70, w = 352, h = 146 } else { x = 740, y = 77, w = 256, h = 276 },
		teams = if stack
			then { { x = 12, y = 224 }, { x = 12, y = 449 } }
			else { { x = 12, y = 77 }, { x = 376, y = 77 } },
		teamHeight = if stack then 218 else 276,
		rowTop = 69,
		rowHeight = if stack then 25 else 33,
	}
end

return table.freeze(ResultProgress)
