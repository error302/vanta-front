--!strict
-- MENU-01/07 pure checks: tokens, truthful catalog, navigation and responsive layout.
local theme = require("../src/shared/Config/MenuTheme")
local data = require("../src/shared/MenuData")
local state = require("../src/shared/MenuState")

local count = 0
local function check(condition: boolean, name: string)
	assert(condition, name)
	count += 1
end

-- Theme and layout.
check(theme.Version == 1, "theme version")
check(
	theme.Motion.Intro <= 2.5 and theme.Motion.IntroReduced < theme.Motion.Intro,
	"intro is short and reduced motion is shorter"
)
for _, view in
	{
		theme.Viewports.Desktop,
		theme.Viewports.Laptop,
		theme.Viewports.MobileLandscape,
		theme.Viewports.NotchedLandscape,
	}
do
	local layout = theme.Layout(view.width, view.height, { top = 0, bottom = 0, left = 0, right = 0 })
	check(layout.scale > 0.4 and layout.scale <= 1.25, "scale bounded at " .. view.width .. "x" .. view.height)
	check(layout.width == view.width and layout.height == view.height, "safe size kept")
end
local desktop = theme.Layout(1920, 1080, nil)
check(not desktop.compact and desktop.navWidth > desktop.topBar, "desktop uses side navigation")
check(desktop.columns == 3, "1920 uses three columns")
local laptop = theme.Layout(1366, 768, nil)
check(not laptop.compact and laptop.scale < desktop.scale, "laptop scales down without compact mode")
check(laptop.columns == 2, "1366 uses two columns")
local mobile = theme.Layout(844, 390, nil)
check(mobile.compact and mobile.navWidth == 0, "mobile landscape uses compact top navigation")
local notched = theme.Layout(873, 401, { top = 0, bottom = 21, left = 44, right = 44 })
check(notched.compact and notched.width == 785, "safe-area insets reduce the canvas")
check(theme.Ease(0, 0, 0.2) == 0 and theme.Ease(0.2, 0, 0.2) == 1 and theme.Ease(1, 0, 0) == 1, "ease boundaries")
check(theme.Timeout.Startup == 14 and theme.Timeout.Deploy == 8, "timeouts match startup 14 s and deploy 8 s")
check(theme.Timeout.Deploy < theme.Timeout.Startup, "deploy failure precedes startup timeout")
local tiny = theme.Layout(320, 200, nil)
check(tiny.compact and tiny.scale >= 0.45 and tiny.columns == 2, "minimum viewport stays usable")
local wide = theme.Layout(3840, 2160, nil)
check(wide.scale <= 1.25 and wide.columns == 3 and not wide.compact, "large viewport clamps scale")
local clamped = theme.Layout(1000, 400, { top = 50, bottom = 50, left = 300, right = 300 })
check(clamped.width == 400 and clamped.height == 300, "insets clamp to minimum canvas")
check(theme.Ease(0, 1, 1) == 0 and theme.Ease(2, 1, 0) == 1, "ease before start and zero duration")

-- Accessibility: HUD/menu text scale and colour-independent status.
check(
	theme.TextScale.Default == 100
		and theme.TextScale.Min == 100
		and theme.TextScale.Max == 130
		and theme.TextScale.Step == 15,
	"text scale bounds are 100..130 in 15 point steps"
)
check(
	#theme.TextScale.Options == 3 and theme.TextScale.Options[1] == 100 and theme.TextScale.Options[3] == 130,
	"text scale offers three steps"
)
local textBase = theme.TextSize(13, 1, 100)
check(textBase == 13, "100 percent text keeps the reference size")
check(
	theme.TextSize(13, 1, 115) > textBase and theme.TextSize(13, 1, 130) > theme.TextSize(13, 1, 115),
	"text scale grows monotonically"
)
check(theme.TextSize(13, 1, 130) == 17, "130 percent rounds 13 to 17")
check(theme.TextSize(13, 1, 500) == theme.TextSize(13, 1, 130), "text scale clamps above the maximum")
check(theme.TextSize(13, 1, 10) == textBase, "text scale clamps below the minimum")
check(theme.TextSize(9, 0.45, 100) == 11, "small text keeps the readable minimum")
check(theme.TextSize(13, 0.45, 100) == theme.TextSize(13, 0.76, 100), "layout scale floors at 0.76")
check(theme.TextSize(9, 0.45, 100, 8) == 8, "custom minimum is honoured")

check(theme.StatusColor("Positive", false) == theme.Color.Green, "positive status is green by default")
check(theme.StatusColor("Positive", true) == theme.Color.Cyan, "alternate palette swaps positive to cyan")
check(
	theme.StatusColor("Warning", false) == theme.Color.Amber and theme.StatusColor("Warning", true) == theme.Color.Amber,
	"warning stays amber in both palettes"
)
check(
	theme.StatusColor("Negative", false) == theme.Color.Red and theme.StatusColor("Negative", true) == theme.Color.Text,
	"negative swaps red for white in the alternate palette"
)
check(theme.StatusColor("Neutral", true) == theme.Color.Dim, "neutral stays dim")
check(theme.StatusColor("bogus", true) == theme.Color.Dim, "unknown status falls back to dim")
check(
	theme.StatusColor("Positive", true) ~= theme.StatusColor("Warning", true)
		and theme.StatusColor("Positive", true) ~= theme.StatusColor("Negative", true),
	"alternate palette keeps status hues distinct"
)

-- Destinations.
local ids: { [string]: boolean } = {}
for _, d in data.Destinations do
	ids[d.id] = true
end
check(#data.Destinations == 7, "seven main destinations")
check(
	ids.play and ids.loadout and ids.operators and ids.career and ids.challenges and ids.store and ids.settings,
	"all destinations present"
)
check(data.Destinations[1].id == "play" and data.Destinations[1].primary, "PLAY is first and primary")

-- Roster matches masterplan 9.5.
check(#data.Operators == 8, "eight operators")
local starters = 0
local seen: { [string]: boolean } = {}
for _, op in data.Operators do
	check(not seen[op.id], "unique operator " .. op.id)
	seen[op.id] = true
	if op.starter then
		starters += 1
	end
end
check(starters == 2, "two free starter operators")
check(data.Operator("op_zero") ~= nil and data.Operator("op_zero").name == "ZERO", "ZERO is first starter")
check(data.Operator("missing") == nil, "unknown operator returns nil")

-- Maps.
check(#data.Maps == 4, "four map entries")
check(data.Map("TrainingFacility").playable, "training is playable")
check(data.Map("DeadHarbor").playable, "harbor prototype is deployable when present")
check(data.InBuild("TrainingFacility", nil), "default build loads Training")
check(data.InBuild("DeadHarbor", "DeadHarbor"), "dedicated package loads Dead Harbor")
check(not data.InBuild("DeadHarbor", nil), "no harbor in Training")
check(not data.InBuild("TrainingFacility", "DeadHarbor"), "no practice deployment in harbor")
check(data.InBuild("TrainingFacility", "DeadHarbor", true), "mounted practice is reachable")
check(not data.InBuild("SectorZero", "DeadHarbor", true), "practice flag cannot unlock other maps")
check(not data.InBuild("SectorZero", "SectorZero"), "unknown packages remain closed")
check(not data.Map("SectorZero").playable and not data.Map("TheGrid").playable, "unbuilt maps are not playable")
check(#data.Weapons == 2 and data.Weapon("ar_01") ~= nil and data.Weapon("side_01") ~= nil, "two loadout weapons")
local arc = data.Weapon("ar_01")
local spark = data.Weapon("side_01")
check(arc ~= nil and arc.name == "ARC-7" and arc.capacity == 24, "ARC-7 facts are truthful")
check(spark ~= nil and spark.status:find("Not implemented") ~= nil, "Spark marked not implemented")
check(data.Weapon("missing") == nil, "unknown weapon returns nil")
check(#data.GunsmithSlots == 9 and table.find(data.GunsmithSlots, "Optic") ~= nil, "nine Gunsmith categories")

-- Loadout screen contracts: the active-slot switch only accepts Primary and
-- Secondary, every default weapon fills its own slot, and the planning lists
-- the screen renders contain no blanks or duplicates.
local weaponIds: { [string]: boolean } = {}
for _, weapon in data.Weapons do
	check(not weaponIds[weapon.id], "unique weapon " .. weapon.id)
	weaponIds[weapon.id] = true
	check(weapon.slot == "Primary" or weapon.slot == "Secondary", "weapon slot is selectable " .. weapon.id)
	check(weapon.capacity > 0 and weapon.role ~= "", "weapon readout is complete " .. weapon.id)
end
local defaultPrimary = data.Weapon(data.DefaultProfile.primary)
local defaultSecondary = data.Weapon(data.DefaultProfile.secondary)
check(defaultPrimary ~= nil and defaultPrimary.slot == "Primary", "default primary fills the primary slot")
check(defaultSecondary ~= nil and defaultSecondary.slot == "Secondary", "default secondary fills the secondary slot")
local reticleSeen: { [string]: boolean } = {}
for _, reticle in data.ReticleOptions do
	check(not reticleSeen[reticle], "unique reticle " .. reticle)
	reticleSeen[reticle] = true
end
check(reticleSeen[state.New().reticle] == true, "default reticle is a listed option")
local gunsmithSeen: { [string]: boolean } = {}
for _, name in data.GunsmithSlots do
	check(name ~= "" and not gunsmithSeen[name], "unique Gunsmith slot " .. name)
	gunsmithSeen[name] = true
end

-- Truthful profile defaults.
local profile = data.NewProfile()
for key, value in data.DefaultProfile do
	local actual = (profile :: any)[key] or (profile.owned :: any)[key]
	check(actual ~= nil or key == "owned", "profile keeps " .. key)
	if key ~= "mode" and type(value) == "number" then
		check(actual == value, "default " .. key .. " is truthful zero or starter value")
	end
end
check(profile.xp == 0 and profile.shots == 0 and profile.hits == 0 and profile.matches == 0, "no fabricated stats")
check(profile.owned.op_zero and profile.owned.op_nova and not profile.owned.op_ghost, "only starters are owned")
local freshProfile = data.NewProfile()
freshProfile.owned.op_nova = false
check(data.NewProfile().owned.op_nova == true, "profile owned tables are independent")
check(#data.Products == 0, "store has no unapproved products")
check(#data.Challenges == 2, "challenge list present")

-- Progression.
local p0 = data.Progress(0)
check(p0.level == 1 and p0.into == 0 and p0.fraction == 0 and p0.tier == "Recruit", "zero XP is level 1 recruit")
local p1500 = data.Progress(1500)
check(p1500.level == 2 and p1500.into == 500 and p1500.fraction == 0.5, "XP splits into levels")
check(p1500.tier == "Contender", "level 2 displays Contender tier")
local pNear = data.Progress(999)
check(pNear.level == 1 and pNear.into == 999 and pNear.fraction < 1, "XP below threshold stays level 1")
local pBig = data.Progress(999999)
check(pBig.level > 1 and pBig.fraction >= 0 and pBig.fraction <= 1, "large XP stays bounded")
local pneg = data.Progress(-50)
check(pneg.level == 1 and pneg.xp == 0, "negative XP clamps")

-- Challenge progress uses real session stats.
check(data.ChallengeProgress(data.Challenges[1], profile) == 0, "challenge starts at zero")
profile.hits = 7
check(data.ChallengeProgress(data.Challenges[1], profile) == 5, "challenge caps at target")
profile.hits = 3
check(data.ChallengeProgress(data.Challenges[1], profile) == 3, "challenge tracks session hits")

-- Queue status is truthful.
check(data.QueueStatus("unavailable", false):find("not active") ~= nil, "disabled queue tells the truth")
check(data.QueueStatus("queued", true):find("Searching") ~= nil, "enabled queue reports searching")

-- Navigation state machine.
local s = state.New()
check(s.destination == "play" and s.operator == "op_zero", "state starts on PLAY with ZERO")
check(state.IsDestination("play") and not state.IsDestination("nope"), "destination validation")
local s2 = state.New("op_nova")
s2.owned.op_nova = false
check(
	s2.operator == "op_nova" and state.New().owned.op_nova == true,
	"new state uses supplied operator and fresh owned"
)
check(not state.Select(s2, "nope") and s2.destination == "play" and #s2.history == 0, "invalid select leaves state")
check(state.Owns(s2, "op_zero") and not state.Owns(s2, "op_phantom"), "ownership checks")
s2.history = { "ghost" }
check(state.Back(s2) == "play" and s2.destination == "play" and #s2.history == 0, "back resets invalid history")
check(not state.Select(s, "nope"), "unknown destination rejected")
check(state.Select(s, "loadout") and s.destination == "loadout" and s.history[1] == "play", "select pushes history")
check(state.Select(s, "loadout") and #s.history == 1, "repeat select does not duplicate history")
check(state.Select(s, "operators"), "select operators")
check(state.Back(s) == "loadout", "back pops history")
check(state.Back(s) == "play" and #s.history == 0, "back returns to play")
check(state.Back(s) == "play", "back at play stays at play")
check(state.SelectOperator(s, "op_nova") and s.operator == "op_nova", "owned operator equip")
check(not state.SelectOperator(s, "op_phantom") and s.operator == "op_nova", "locked operator rejected")
check(
	state.CanDeploy("TrainingFacility") and not state.CanDeploy("SectorZero"),
	"deploy allowed only for playable maps"
)
check(state.BeginDeploy(s, "TrainingFacility") and s.deployMap == "TrainingFacility", "deploy begin")
state.EndDeploy(s)
check(s.deployMap == nil, "deploy end")
check(not state.BeginDeploy(s, "TheGrid") and s.deployMap == nil, "unbuilt map cannot deploy")
check(not state.Queue(s, "queue", false) and s.queue == "unavailable", "queue refused while disabled")
check(state.Queue(s, "queue", true) and s.queue == "queued", "queue when enabled")
check(state.Queue(s, "cancel", true) and s.queue == "idle", "cancel queue clears state")
check(not state.Queue(s, "bogus", true) and s.queue == "idle", "unknown queue action ignored")

-- Lobby lifecycle: the menu is open exactly when the player is not deployed.
check(state.MenuAction(false, false, false, false) == "open", "undeployed with menu closed opens it")
check(state.MenuAction(false, true, false, false) == "none", "undeployed with menu open does nothing")
check(state.MenuAction(true, true, false, false) == "close", "deployed with menu open closes it")
check(state.MenuAction(true, false, false, false) == "none", "deployed with menu closed does nothing")
check(state.MenuAction(false, false, true, false) == "none", "deploy in flight is never interrupted")
check(state.MenuAction(true, true, true, false) == "none", "deploy in flight blocks closing")
check(state.MenuAction(false, false, false, true) == "none", "destroyed menu never opens")
check(state.MenuAction(true, true, false, true) == "none", "destroyed menu never closes")

-- Focus ring: index 0 means nothing is selected, so a backward step must land
-- on the last item instead of the second-to-last.
check(state.FocusIndex(0, 1, 7) == 1, "focus forward from nothing starts at first")
check(state.FocusIndex(0, -1, 7) == 7, "focus backward from nothing starts at last")
check(state.FocusIndex(1, -1, 7) == 7, "focus wraps backward")
check(state.FocusIndex(7, 1, 7) == 1, "focus wraps forward")
check(state.FocusIndex(3, -1, 7) == 2, "focus steps backward")
check(state.FocusIndex(3, 1, 7) == 4, "focus steps forward")
check(state.FocusIndex(99, 1, 7) == 1, "out-of-range focus restarts at first")
check(state.FocusIndex(2, 1, 0) == 0, "empty focus ring has no index")

-- Header wordmark degrades instead of overlapping the profile block.
check(state.BrandText(1920, 182) == "VANTA FRONT", "wide header keeps the full wordmark")
check(state.BrandText(560, 182) == "VANTA FRONT", "560 px header keeps the full wordmark")
check(state.BrandText(470, 182) == "VANTA", "narrow header shortens the wordmark")
check(state.BrandText(399, 182) == nil, "tiny header hides the wordmark")
check(state.BrandText(900, 80) == "VANTA", "tight room shortens the wordmark")
check(state.BrandText(900, 60) == nil, "no room hides the wordmark")

print(`menu.spec.luau: {count} checks passed`)
