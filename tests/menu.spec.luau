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
for _, width in { 122, 144, 214, 267, 268, 380 } do
	local function detail(disabled: boolean, vote: boolean)
		return theme.ModeDetail(width, "Capture and defend three flags.", "Control the flags", disabled, vote)
	end
	check(
		detail(false, false) == (if width >= 268 then "Capture and defend three flags." else "Control the flags"),
		"mode objective"
	)
	check(detail(true, true) == "UNAVAILABLE", "locked vote cannot be joined")
	check(detail(false, true) == "JOIN VOTE", "active ballot on narrow screen")
end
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
local tabs: { [string]: boolean } = {}
for _, id in data.PrimaryTabs do
	check(ids[id] == true and not tabs[id], "unique valid tab " .. id)
	tabs[id] = true
end
check(#data.PrimaryTabs == 6 and tabs.play and not tabs.career, "career is reached from the rank badge")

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

local starterRoster = data.OperatorRoster(true)
local earnedRoster = data.OperatorRoster(false)
check(#starterRoster == 2 and #earnedRoster == 6, "operator tabs group two starters and six earned")
check(starterRoster[1].id == "op_zero" and starterRoster[2].id == "op_nova", "starter order is stable")
local grouped: { [string]: boolean } = {}
for _, op in starterRoster do
	check(op.starter and not grouped[op.id], "starter group: " .. op.id)
	grouped[op.id] = true
end
for _, op in earnedRoster do
	check(not op.starter and not grouped[op.id], "earned group: " .. op.id)
	grouped[op.id] = true
end
for _, op in data.Operators do
	check(grouped[op.id], "no operator omitted from roster: " .. op.id)
end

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
check(
	#data.Weapons == 11 and data.Weapon("ar_01") ~= nil and data.Weapon("side_01") ~= nil,
	"eleven ranged kit entries"
)
check(data.Weapon("sr_01") ~= nil and data.Weapon("sr_01").classId == "Sniper", "sniper family is present")
check(data.GunsmithImplemented == 6 and #data.GunsmithSlots == 9, "six working Gunsmith sockets with three planned")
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
do
	local saved = { op_zero = true, op_nova = true, op_echo = true, op_phantom = true, op_fake = true, camo = true }
	local selected, earned = data.OperatorSnapshot("op_echo", saved)
	check(selected == "op_echo" and earned == "op_phantom,op_echo", "only real earned operators are displayed")
	check(data.OperatorSnapshot("op_fake", saved) == "op_zero", "retired IDs cannot select a field rig")
	check(data.OperatorSnapshot("op_ronin", saved) == "op_zero", "stale locked selection falls back to ZERO")
	check(data.OperatorSnapshot("op_nova", saved) == "op_nova", "NOVA remains a valid starter")
	local waiting = data.NewProfile()
	data.ReadOperators(waiting, selected, nil)
	check(waiting.operator == "op_zero" and not waiting.owned.op_echo, "selected ID alone never unlocks a kit")
	local loaded = data.NewProfile()
	data.ReadOperators(loaded, selected, earned .. ",op_fake,camo,op_ronin_alt")
	check(loaded.operator == "op_echo" and loaded.owned.op_phantom, "saved operator and other entitlements restored")
	check(not loaded.owned.op_fake and not loaded.owned.camo and not loaded.owned.op_ronin, "reject non-roster IDs")
	local menuState = state.New(loaded.operator, table.clone(loaded.owned))
	check(state.SelectOperator(menuState, "op_phantom"), "switch to another earned operator")
	check(not state.SelectOperator(menuState, "op_ronin"), "locked operator cannot be equipped")
	check(saved.op_fake and saved.camo and saved.op_echo, "display does not mutate the saved inventory")
end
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

check(state.HarborAction(0, false, "Waiting", false) == "solo", "solo direct deploy")
check(state.HarborAction(0, false, "Waiting", true) == "choose", "two players see the mode choice")
check(state.HarborAction(1, false, "Active", true) == "busy", "protect an occupied solo session")
check(state.HarborAction(2, true, "Active", true) == "join", "late join existing match")
check(state.HarborAction(12, true, "Active", true) == "busy", "respect the arena limit")
check(state.HarborAction(3, true, "Results", true) == "busy", "wait through results")

-- Queue status is truthful.
check(data.QueueStatus("unavailable", false):find("not active") ~= nil, "disabled queue tells the truth")
check(data.QueueStatus("queued", true):find("Searching") ~= nil, "enabled queue reports searching")

-- Navigation state machine.
local s = state.New()
check(s.destination == "play" and s.operator == "op_zero", "state starts on PLAY with ZERO")
check(s.playlistExpanded == false, "playlist starts collapsed on PLAY")
check(s.squadExpanded == false, "squad starts collapsed on PLAY")
check(
	table.concat(state.VisibleTabs(0), " ") == "play loadout operators challenges store settings",
	"empty store retains a discoverable tab"
)
check(
	table.concat(state.VisibleTabs(1), " ") == table.concat(data.PrimaryTabs, " "),
	"approved catalog keeps stable navigation"
)
for _, dims in { { 286, 44 }, { 360, 38 }, { 800, 44 }, { 1260, 74 } } do
	local width, height = table.unpack(dims)
	local tab, gear = state.NavWidths(width, height, 8, 6)
	check(gear <= tab and gear >= 36, "gear is compact with usable hit area")
	check(math.abs(tab * 5 + gear + 40 - width) < 0.001, "six tabs fit the available width")
end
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
check(state.DeployStep("DeadHarbor", nil, nil, false) == "wait", "profile still loading")
check(state.DeployStep("DeadHarbor", nil, "idle", false) == "request", "send after profile")
check(state.DeployStep("DeadHarbor", nil, "idle", true) == "wait", "never repeat remote")
check(state.DeployStep("DeadHarbor", nil, "queued", false) == "wait", "ballot owns admission")
check(state.DeployStep("DeadHarbor", "DeadHarbor", "queued", false) == "enter", "admission wins")
check(state.DeployStep("DeadHarbor", "TrainingFacility", "idle", false) == "wait", "never switch silently")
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

-- Shared navigation labels, surface tokens and header wordmark (UI polish pass).
check(theme.Font.Condensed == "RobotoCondensed", "condensed font token")
check(theme.FontAsset.Condensed == "rbxasset://fonts/families/RobotoCondensed.json", "condensed font asset path")
check(
	theme.Color.Glass == "10161D" and theme.Color.GlassDeep == "121920" and theme.Color.Overlay == "0C1117",
	"surface tokens for lobby cards"
)
check(
	theme.Color.Glass ~= theme.Color.Panel and theme.Color.Overlay ~= theme.Color.Void,
	"surface tokens stay distinct from existing panels"
)
check(
	theme.Chrome.CardTransparency < 0.3 and theme.Chrome.HeaderTransparency < 0.3,
	"lobby chrome is quiet and near-black so type stays readable"
)
check(theme.FontSize.Caption >= 12, "caption text stays at a readable minimum")
local navSeen: { [string]: boolean } = {}
for _, id in data.PrimaryTabs do
	local label = data.NavLabel(id)
	local destination = data.Find(data.Destinations, id)
	check(destination ~= nil and label == destination.label, "tab label matches destination " .. id)
	check(label ~= "" and not navSeen[label], "unique tab label " .. label)
	navSeen[label] = true
	local short = data.ShortNavLabel(id)
	check(#short >= 3 and #short <= 6, "short tab label fits narrow header " .. id)
	check(label ~= "TRIALS", "challenges tab is named CHALLENGES, not weapon TRIALS")
end
local categoryRoster = {}
local arsenal = require("../src/shared/TrialArsenal")
for _, category in data.WeaponCategories do
	for _, id in category.items do
		check(arsenal.valid(id) and not categoryRoster[id], "unique valid category item " .. id)
		categoryRoster[id] = true
		check(data.CategoryFor(id) == category.id, "category reverse lookup " .. id)
	end
end
for _, id in arsenal.order do
	check(categoryRoster[id] == true, "every available weapon has a browser category " .. id)
end
check(data.CategoryFor("sr_02") == "MARKSMAN", "existing Parallax is in marksman presentation group")
check(data.NavLabel("challenges") == "CHALLENGES", "challenges tab label")
check(data.ShortNavLabel("challenges") == "TASKS", "challenges short label")
check(
	data.NavLabel("unknown") == "UNKNOWN" and data.ShortNavLabel("unknown") == "UNKNOWN",
	"unknown nav label fallback"
)
check(state.BrandText(750, 728) == "VANTA FRONT", "compact landscape keeps the full wordmark")
check(state.BrandText(1344, 900) == "VANTA FRONT", "1344x756 header keeps the full wordmark")
check(state.BrandText(480, 460) == "VANTA", "narrow header shortens the wordmark")

-- Page header and scroll canvas (LOADOUT/OPERATORS + SETTINGS pass).
local header100 = theme.HeaderHeight(theme.TextSize(28, 0.84, 100), theme.TextSize(12, 0.84, 100))
local header115 = theme.HeaderHeight(theme.TextSize(28, 0.84, 115), theme.TextSize(12, 0.84, 115))
local header130 = theme.HeaderHeight(theme.TextSize(28, 0.84, 130), theme.TextSize(12, 0.84, 130))
check(header115 > header100 and header130 > header115, "page header grows with text scale")
check(theme.HeaderHeight(24, 11) == 63, "header height from title and subtitle")
check(theme.HeaderHeight(24, 11, 70) == 70, "header minimum height is honoured")
local laptopLayout = theme.Layout(1344, 756, nil)
local compactLayout = theme.Layout(750, 381, nil)
check(theme.ContentHeight(laptopLayout) == 588, "1344x756 content height")
check(theme.ContentHeight(compactLayout) == 257, "compact landscape reserves the full 44px tab row")
for _, viewport in { { 573, 314 }, { 677, 280 }, { 1080, 752 }, { 1251, 426 }, { 1919, 1021 } } do
	local w, h = table.unpack(viewport)
	local bar = theme.ChromeLayout(w, h)
	local navTop = if bar.wide then 6 + math.floor((bar.topBar - bar.navH) / 2) else bar.topBar + bar.stackGap
	check(bar.navH >= 44 and bar.navH <= 56, "landscape navigation has a consistent hit height")
	check(navTop + bar.navH <= bar.contentY, "tabs end before the challenge rail")
	local tab, gear = state.NavWidths(w - 2 * bar.margin, bar.navH, 8, 6)
	check(tab >= 44 and gear >= 44, "landscape tabs and settings remain tappable")
	local fit = theme.SelectionLayout(w - 2 * bar.margin, h - 18)
	check(fit.target * fit.canvas >= 43.99, "selection header, tabs and actions keep touch height")
	check(fit.tile * fit.canvas >= 43.99, "selection tiles keep touch height")
	check(fit.listTop + 3 * fit.tile + 2 * fit.gap <= 1, "all three melee choices fit")
	check(fit.status > fit.listTop + 0.18 and fit.footer + fit.target <= 1, "preview and equip fit between rows")
end
check(theme.FontSize.Body >= 14 and theme.FontSize.Caption >= 13, "LOBBY-06 type scale stays readable")
check(theme.Space.md >= 16 and theme.ChromeLayout(873, 484).margin >= 16, "LOBBY-06 chrome keeps open margins")
check(theme.ChromeLayout(873, 484).bottomSafe >= 44, "desktop footer keeps a clear credit band")
for _, dims in { { 479, 191, 52 }, { 677, 280, 52 }, { 890, 315, 0 }, { 1280, 600, 0 } } do
	local w, h, lift = table.unpack(dims)
	local top, bottom = theme.PageBand(w, h, lift)
	check(top >= theme.ChromeLayout(w, h).contentY - lift and bottom < h, "roster clears navigation")
	check(theme.PageBodyHeight(bottom - top, 128, 100) == bottom - top, "equip row fits without scroll")
end
check(theme.ChromeLayout(573, 314).contentY <= 96, "short landscape keeps a usable content start")
check(theme.HeaderHeight(22, 11, nil, true) == 49, "compact page header uses tighter padding")
check(theme.Form(1344, 756).laptop and theme.Form(573, 372).phone, "form flags cover laptop and phone landscape")
check(theme.Form(873, 484).compact and theme.Form(873, 484).wide, "873x484 stays compact wide landscape")
check(theme.Form(573, 372).short and theme.Form(573, 372).phone, "narrow short landscape stays phone and short")
check(theme.Form(480, 800).portrait and theme.Form(1920, 1080).wide, "form flags cover portrait and desktop")
check(theme.PageBodyHeight(208, 360, 100) == 360, "compact armory canvas keeps readable minimum")
check(theme.PageBodyHeight(208, 360, 130) == 468, "armory canvas grows at 130 percent")
check(theme.PageBodyHeight(573, 360, 130) == 573, "desktop armory canvas fills without scrolling")
check(
	theme.PageBodyHeight(208, 360, 500) == theme.PageBodyHeight(208, 360, 130),
	"page body scale clamps above 130 percent"
)

local lobbyEnv = require("../src/shared/Config/LobbyEnvironment")
local lobbyOp = require("../src/shared/Config/LobbyOperator")
check(lobbyEnv.AssetId == 112379228547797, "curated harbor asset id")
check(lobbyEnv.Enabled == true, "curated harbor remains enabled")
check(lobbyEnv.InteriorGallery == true, "lobby terminal gallery is enabled")
check(lobbyOp.AssetId == 117912996699104, "human ZERO lobby asset id")
check(lobbyOp.Enabled == true, "human ZERO lobby preview remains enabled")
check(lobbyOp.TargetHeight > 5 and lobbyOp.TargetHeight < 6, "human ZERO lobby height stays in camera frame")

print(`menu.spec.luau: {count} checks passed`)
