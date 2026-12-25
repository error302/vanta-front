--!strict
-- Rank ladder for the menu rank badge. Pure Luau: no Roblox APIs.
-- Level and XP math stays owned by MenuData.Progress (1000 XP per level, the
-- value CAREER displays); this module only names the bands and adds the
-- presentation facts the header badge needs.
local MenuData = require("./MenuData")

export type Rank = {
	index: number,
	name: string,
	short: string,
	minLevel: number,
	minXP: number,
	accent: string,
	rings: number,
	motto: string,
}

export type Progress = {
	level: number,
	xp: number,
	into: number,
	span: number,
	fraction: number,
	rank: Rank,
	next: Rank?,
	xpToNext: number,
}

export type Detail = "full" | "compact" | "minimal"

local RankData = {}

RankData.Version = 1

-- Original VANTA FRONT presentation per band. Names and thresholds come from
-- MenuData so the header can never disagree with the CAREER card.
local META = table.freeze({
	{ short = "REC", accent = "9FB1C6", motto = "First shift on the floor." },
	{ short = "CNT", accent = "4FD8E8", motto = "Holding your lane." },
	{ short = "RUN", accent = "5FE3A1", motto = "Fast hands, clean reads." },
	{ short = "SPC", accent = "FFB454", motto = "The kit becomes an extension." },
	{ short = "VGD", accent = "FF8A5C", motto = "First through the gap." },
	{ short = "MRD", accent = "F0E6C8", motto = "The standard others measure." },
})

local LADDER: { Rank } = {}
for index, name in MenuData.TierNames do
	local meta = META[index] or META[#META]
	LADDER[index] = table.freeze({
		index = index,
		name = string.upper(name),
		short = meta.short,
		minLevel = index,
		minXP = (index - 1) * MenuData.TierXP,
		accent = meta.accent,
		rings = math.min(3, 1 + math.floor((index - 1) / 2)),
		motto = meta.motto,
	})
end
RankData.Ladder = table.freeze(LADDER)

-- Detail thresholds are in safe-area pixels, not reference pixels: the badge
-- drops text based on the room it actually has.
RankData.DetailWidth = table.freeze({ full = 1100, compact = 640 })

-- Header geometry shared with MenuApp: the brand block owns the left 260 px,
-- the badge is right-anchored 16 px in, and an 8 px gap keeps the profile line
-- clear of it.
RankData.BrandReserve = 260
RankData.BadgeMargin = 16
RankData.BadgeGap = 8

local BASE_WIDTH = table.freeze({ full = 252, compact = 180, minimal = 112 })

function RankData.Count(): number
	return #LADDER
end

function RankData.RankForLevel(level: number): Rank
	local safe = math.max(1, math.floor(level))
	return LADDER[math.min(safe, #LADDER)]
end

function RankData.RankForXP(xp: number): Rank
	return RankData.RankForLevel(MenuData.Progress(xp).level)
end

function RankData.Next(rank: Rank): Rank?
	return LADDER[rank.index + 1]
end

function RankData.Promoted(fromLevel: number, toLevel: number): boolean
	return RankData.RankForLevel(toLevel).index > RankData.RankForLevel(fromLevel).index
end

function RankData.Progress(xp: number): Progress
	local base = MenuData.Progress(xp)
	local rank = RankData.RankForLevel(base.level)
	return {
		level = base.level,
		xp = base.xp,
		into = base.into,
		span = base.span,
		fraction = base.fraction,
		rank = rank,
		next = RankData.Next(rank),
		xpToNext = math.max(0, base.span - base.into),
	}
end

-- Header display resolves the published level attribute with cumulative XP.
-- XP that is already past the attribute level wins (the bar must never sit
-- full on an old level); an attribute level ahead of XP is kept and the bar
-- restarts inside that level. Both inputs are session attributes.
function RankData.Resolve(level: number, xp: number): Progress
	local derived = RankData.Progress(xp)
	local safeLevel = math.max(derived.level, math.max(1, math.floor(level)))
	if safeLevel == derived.level then
		return derived
	end
	local span = MenuData.TierXP
	local into = math.clamp(derived.xp - (safeLevel - 1) * span, 0, span)
	local rank = RankData.RankForLevel(safeLevel)
	return {
		level = safeLevel,
		xp = derived.xp,
		into = into,
		span = span,
		fraction = into / span,
		rank = rank,
		next = RankData.Next(rank),
		xpToNext = span - into,
	}
end

function RankData.Detail(width: number): Detail
	if width >= RankData.DetailWidth.full then
		return "full"
	elseif width >= RankData.DetailWidth.compact then
		return "compact"
	end
	return "minimal"
end

function RankData.BadgeWidth(detail: Detail, scale: number): number
	local clamped = math.clamp(scale, 0.75, 1.1)
	return math.round(BASE_WIDTH[detail] * clamped)
end

export type HeaderSpace = { badge: number, profile: number }

-- Split a header row into the right-anchored badge and the profile line to its
-- left. The profile width is never negative, and badge + gap + profile always
-- fits inside the brand reserve.
function RankData.HeaderSpace(width: number, scale: number): HeaderSpace
	local badge = RankData.BadgeWidth(RankData.Detail(width), scale)
	local profile = math.max(0, width - (RankData.BrandReserve + badge + RankData.BadgeGap))
	return { badge = badge, profile = profile }
end

function RankData.LevelLabel(level: number): string
	return string.format("LV %d", math.max(1, math.floor(level)))
end

function RankData.FormatXP(into: number, span: number): string
	local cap = math.max(1, math.floor(span))
	local value = math.clamp(math.floor(into), 0, cap)
	return string.format("%d / %d XP", value, cap)
end

return table.freeze(RankData)
