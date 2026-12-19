--!strict
-- Rank ladder, threshold and header progress math. Pure checks, no Roblox APIs.
local rank = require("../src/shared/RankData")
local data = require("../src/shared/MenuData")

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

check(rank.Version == 1, "rank data version")

-- Ladder follows the CAREER tier list instead of inventing a second one.
check(rank.Count() == #data.TierNames, "ladder has one band per CAREER tier")
check(rank.Count() == 6, "six rank bands")
local seenName: { [string]: boolean } = {}
local seenShort: { [string]: boolean } = {}
for index, entry in rank.Ladder do
	check(entry.index == index, "index is ordered at " .. index)
	check(entry.name == string.upper(data.TierNames[index]), "band name matches CAREER tier " .. index)
	check(not seenName[entry.name], "unique band name " .. entry.name)
	seenName[entry.name] = true
	check(#entry.short == 3 and not seenShort[entry.short], "unique three-letter code " .. entry.short)
	seenShort[entry.short] = true
	check(entry.minLevel == index, "band starts at level " .. index)
	check(entry.minXP == (index - 1) * data.TierXP, "band threshold follows 1000 XP per level at " .. index)
	check(#entry.accent == 6, "accent is a hex token at " .. index)
	check(entry.rings >= 1 and entry.rings <= 3, "emblem ring count is bounded at " .. index)
	check(#entry.motto > 0, "band has an original motto at " .. index)
	if index > 1 then
		local previous = rank.Ladder[index - 1]
		check(entry.minXP > previous.minXP and entry.minLevel > previous.minLevel, "ladder is monotonic at " .. index)
	end
end
check(rank.Ladder[1].name == "RECRUIT", "level one is RECRUIT")
check(rank.Ladder[#rank.Ladder].name == "MERIDIAN", "top band is MERIDIAN")

-- Level lookup clamps instead of returning nil.
check(rank.RankForLevel(1).name == "RECRUIT", "level 1 rank")
check(rank.RankForLevel(0).name == "RECRUIT", "level below one clamps")
check(rank.RankForLevel(-9).name == "RECRUIT", "negative level clamps")
check(rank.RankForLevel(4).name == "SPECIALIST", "level 4 rank")
check(rank.RankForLevel(6).name == "MERIDIAN", "level 6 rank")
check(rank.RankForLevel(99).name == "MERIDIAN", "level beyond the ladder stays at the top band")

-- XP boundaries use the same 1000 XP step as CAREER.
check(rank.RankForXP(0).name == "RECRUIT", "zero XP is RECRUIT")
check(rank.RankForXP(999).name == "RECRUIT", "999 XP is still RECRUIT")
check(rank.RankForXP(1000).name == "CONTENDER", "1000 XP crosses to CONTENDER")
check(rank.RankForXP(1999).name == "CONTENDER", "1999 XP is still CONTENDER")
check(rank.RankForXP(2000).name == "RUNNER", "2000 XP crosses to RUNNER")
check(rank.RankForXP(5000).name == "MERIDIAN", "5000 XP reaches MERIDIAN")
check(rank.RankForXP(999999).name == "MERIDIAN", "large XP stays at the top band")
check(rank.RankForXP(-50).name == "RECRUIT", "negative XP clamps")

-- Next band chain ends at the top.
check(rank.Next(rank.Ladder[1]).name == "CONTENDER", "next from RECRUIT")
check(rank.Next(rank.Ladder[#rank.Ladder]) == nil, "no band after MERIDIAN")
for index = 1, #rank.Ladder - 1 do
	check(rank.Next(rank.Ladder[index]).index == index + 1, "next chain is ordered at " .. index)
end

-- Progress is the CAREER progress plus rank presentation, never a second formula.
for _, xp in { -50, 0, 1, 499, 999, 1000, 1001, 1500, 1999, 2000, 4321, 5000, 5001, 123456 } do
	local base = data.Progress(xp)
	local progress = rank.Progress(xp)
	check(progress.level == base.level, "progress level matches CAREER at " .. xp)
	check(progress.into == base.into and progress.span == base.span, "progress XP split matches CAREER at " .. xp)
	check(math.abs(progress.fraction - base.fraction) < 1e-9, "progress fraction matches CAREER at " .. xp)
	check(progress.rank.name == string.upper(base.tier), "progress rank matches CAREER tier at " .. xp)
	check(progress.xpToNext == base.span - base.into, "XP remaining is the rest of the level at " .. xp)
	check(progress.fraction >= 0 and progress.fraction <= 1, "fraction stays bounded at " .. xp)
end
local atBoundary = rank.Progress(2000)
check(
	atBoundary.level == 3 and atBoundary.into == 0 and atBoundary.rank.name == "RUNNER",
	"boundary lands on a new band"
)
check(atBoundary.next ~= nil and atBoundary.next.name == "SPECIALIST", "boundary exposes the next band")
check(atBoundary.xpToNext == atBoundary.span, "fresh level needs a full span")
local atTop = rank.Progress(5000)
check(atTop.rank.name == "MERIDIAN" and atTop.next == nil, "top band has no next band")
local negative = rank.Progress(-50)
check(negative.level == 1 and negative.xp == 0 and negative.into == 0, "negative XP clamps in progress")

-- Header resolution trusts the published level attribute but never lets the
-- bar sit full on an old level when XP has already crossed a threshold.
local resolved = rank.Resolve(1, 0)
check(resolved.level == 1 and resolved.into == 0 and resolved.rank.name == "RECRUIT", "resolve starts at RECRUIT")
local ahead = rank.Resolve(5, 0)
check(ahead.level == 5 and ahead.into == 0 and ahead.rank.name == "VANGUARD", "attribute level ahead is kept")
check(ahead.fraction == 0 and ahead.xpToNext == 1000, "attribute level ahead restarts the bar")
local behind = rank.Resolve(1, 5000)
check(behind.level == 6 and behind.rank.name == "MERIDIAN", "XP ahead of the attribute level wins")
local partial = rank.Resolve(3, 2500)
check(partial.level == 3 and partial.into == 500 and partial.fraction == 0.5, "aligned level and XP split normally")
local clampedResolve = rank.Resolve(-4, -50)
check(clampedResolve.level == 1 and clampedResolve.xp == 0 and clampedResolve.fraction == 0, "resolve clamps")
for _, pair in { { 1, 0 }, { 2, 1500 }, { 5, 0 }, { 1, 5000 }, { 9, 9000 } } do
	local progress = rank.Resolve(pair[1], pair[2])
	check(progress.fraction >= 0 and progress.fraction <= 1, `resolve fraction bounded at {pair[1]}/{pair[2]}`)
end

-- Promotion only fires when the band actually changes.
check(rank.Promoted(1, 2), "level 1 to 2 promotes")
check(rank.Promoted(5, 6), "level 5 to 6 promotes to the top band")
check(not rank.Promoted(6, 7), "level 6 to 7 stays in MERIDIAN")
check(not rank.Promoted(4, 4), "same level is not a promotion")
check(not rank.Promoted(9, 8), "a drop is not a promotion")

-- Responsive detail: hide secondary text before the badge truncates.
check(rank.Detail(1920) == "full", "desktop keeps full detail")
check(rank.Detail(1100) == "full", "full detail boundary")
check(rank.Detail(1099) == "compact", "below the full boundary drops to compact")
check(rank.Detail(873) == "compact", "873 wide is compact")
check(rank.Detail(750) == "compact", "750 wide is compact")
check(rank.Detail(640) == "compact", "compact boundary")
check(rank.Detail(639) == "minimal", "below the compact boundary is minimal")
check(rank.Detail(320) == "minimal", "tiny viewport is minimal")

-- Badge widths fit the header at both required viewports.
local smallScale = 0.45
local laptopScale = 0.54
for _, detail in { "full", "compact", "minimal" } do
	local width = rank.BadgeWidth(detail, smallScale)
	check(width > 0, "badge width is positive for " .. detail)
	check(width <= rank.BadgeWidth(detail, 1), "small scale never grows the badge " .. detail)
end
check(
	rank.BadgeWidth("full", 1) > rank.BadgeWidth("compact", 1)
		and rank.BadgeWidth("compact", 1) > rank.BadgeWidth("minimal", 1),
	"more detail reserves more width"
)
check(rank.BadgeWidth("compact", 0.01) == rank.BadgeWidth("compact", 0.75), "scale clamps low")
check(rank.BadgeWidth("full", 99) == rank.BadgeWidth("full", 1.1), "scale clamps high")
check(rank.BadgeWidth("compact", laptopScale) <= 200, "badge leaves room at 873x484")
check(rank.BadgeWidth("compact", smallScale) <= 200, "badge leaves room at 750x381")

-- Header split: the badge is right-anchored with a margin and the profile line
-- sits to its left without overlap.
local header873 = rank.HeaderSpace(873, 0.5378)
check(header873.badge == rank.BadgeWidth("compact", 0.5378), "873 header uses the compact badge")
check(header873.badge + rank.BadgeMargin <= 873, "873 badge stays on-screen with a margin")
check(header873.profile >= 90, "873 profile line stays visible")
check(
	header873.profile + header873.badge + rank.BrandReserve + rank.BadgeGap == 873,
	"873 header split is exact with no overlap"
)
local header750 = rank.HeaderSpace(750, 0.45)
check(header750.badge + rank.BadgeMargin <= 750, "750 badge stays on-screen with a margin")
check(header750.profile >= 90, "750 profile line stays visible")
check(
	header750.profile + header750.badge + rank.BrandReserve + rank.BadgeGap == 750,
	"750 header split is exact with no overlap"
)
local headerTiny = rank.HeaderSpace(320, 0.45)
check(headerTiny.profile == 0, "tiny header never gets a negative profile width")
check(headerTiny.badge + rank.BadgeMargin <= 320, "badge still fits at 320")
local headerWide = rank.HeaderSpace(1920, 1.2)
check(headerWide.badge == rank.BadgeWidth("full", 1.2), "wide header uses the full badge")
check(headerWide.profile > 1000, "wide header leaves room for the profile line")

-- Labels.
check(rank.LevelLabel(1) == "LV 1", "level label")
check(rank.LevelLabel(27) == "LV 27", "two-digit level label")
check(rank.LevelLabel(0) == "LV 1", "level label clamps")
check(rank.FormatXP(0, 1000) == "0 / 1000 XP", "XP label at zero")
check(rank.FormatXP(640, 1000) == "640 / 1000 XP", "XP label mid-level")
check(rank.FormatXP(-5, 1000) == "0 / 1000 XP", "XP label clamps low")
check(rank.FormatXP(5000, 1000) == "1000 / 1000 XP", "XP label clamps to the span")
check(rank.FormatXP(12, 0) == "1 / 1 XP", "XP label keeps a minimum span")

print(`rank.spec.luau: {count} checks passed`)
