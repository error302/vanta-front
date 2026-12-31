--!strict
-- MENU-01 menu catalog and truthful session profile defaults.
-- Pure Luau: no Roblox APIs. Every value comes from the masterplan or from
-- what exists in this checkout. Items that do not exist are marked as planned
-- instead of being shown as available.
export type Destination = { id: string, label: string, hint: string, primary: boolean }
export type Operator = {
	id: string,
	name: string,
	collection: string,
	brief: string,
	availability: string,
	starter: boolean,
	accent: string,
}
export type MapInfo = {
	id: string,
	name: string,
	mode: string,
	objective: string,
	tip: string,
	status: string,
	playable: boolean,
	accent: string,
}
export type Weapon = {
	id: string,
	name: string,
	slot: string,
	classId: string,
	role: string,
	capacity: number,
	status: string,
}
export type Product = { id: string, name: string, price: number, currency: string }
export type Challenge = { id: string, name: string, description: string, stat: string, target: number }
export type Profile = {
	level: number,
	xp: number,
	credits: number,
	matches: number,
	shots: number,
	hits: number,
	mode: string,
	operator: string,
	primary: string,
	secondary: string,
	queue: string,
	owned: { [string]: boolean },
}

local MenuData = {}

MenuData.Version = 1

-- Tabs shown in the top navigation, matching the lobby reference. CAREER stays
-- a valid destination reached from the rank badge, and SETTINGS keeps its tab.
MenuData.PrimaryTabs = table.freeze({ "play", "loadout", "operators", "challenges", "store", "settings" })

-- Main navigation order. PLAY is first and receives the primary accent.
MenuData.Destinations = table.freeze({
	{ id = "play", label = "PLAY", hint = "Modes, queue and deployment", primary = true },
	{ id = "loadout", label = "LOADOUT", hint = "Weapons, Gunsmith and camo", primary = false },
	{ id = "operators", label = "OPERATORS", hint = "Eight contenders", primary = false },
	{ id = "career", label = "CAREER", hint = "Session record and progression", primary = false },
	{ id = "challenges", label = "CHALLENGES", hint = "Objectives and progress", primary = false },
	{ id = "store", label = "STORE", hint = "Approved cosmetics only", primary = false },
	{ id = "settings", label = "SETTINGS", hint = "Video, audio, input", primary = false },
}) :: { Destination }

-- Masterplan 9.5 roster. Only ZERO and NOVA are free starters.
MenuData.Operators = table.freeze({
	{
		id = "op_zero",
		name = "ZERO",
		collection = "Cyber District",
		brief = "Graphite technical jacket, red visor accent, calm and precise.",
		availability = "Free starter",
		starter = true,
		accent = "FFB454",
	},
	{
		id = "op_nova",
		name = "NOVA",
		collection = "Street Circuit",
		brief = "Violet and teal racer bomber, bright hair accents, energetic.",
		availability = "Free starter",
		starter = true,
		accent = "9B7BFF",
	},
	{
		id = "op_phantom",
		name = "PHANTOM",
		collection = "Outlanders",
		brief = "Hooded charcoal streetwear, graphic mask, subdued blue trim.",
		availability = "Earned",
		starter = false,
		accent = "5C7FA8",
	},
	{
		id = "op_echo",
		name = "ECHO",
		collection = "Elite Society",
		brief = "Cream and black futuristic tailoring with a geometric visor.",
		availability = "Earned",
		starter = false,
		accent = "E8DCC0",
	},
	{
		id = "op_ronin",
		name = "RONIN",
		collection = "Heritage",
		brief = "Asymmetric technical jacket with original textile patterns.",
		availability = "Earned",
		starter = false,
		accent = "D8574F",
	},
	{
		id = "op_kifaru",
		name = "KIFARU",
		collection = "Heritage",
		brief = "Graphite and bronze clothing with geometric textile accents.",
		availability = "Earned",
		starter = false,
		accent = "C98B4A",
	},
	{
		id = "op_protocol09",
		name = "PROTOCOL-09",
		collection = "Synthetic",
		brief = "White and charcoal panels with a restrained red status light.",
		availability = "Earned",
		starter = false,
		accent = "F0F2F5",
	},
	{
		id = "op_wraith",
		name = "WRAITH",
		collection = "Black Division",
		brief = "Charcoal tactical-inspired outfit with an original face covering.",
		availability = "Earned",
		starter = false,
		accent = "B03A48",
	},
}) :: { Operator }

-- Masterplan 8. Training Facility is playable. Dead Harbor exists only as the
-- local DH-01 study. Sector Zero and The Grid are not built yet.
MenuData.Maps = table.freeze({
	{
		id = "TrainingFacility",
		name = "Training Facility",
		mode = "Training",
		objective = "Warm up on the Foundry range. Test movement and ARC-7 handling on practice targets.",
		tip = "Hold Shift to sprint, press C to slide, then Z to roll or X to dive.",
		status = "Playable",
		playable = true,
		accent = "FFB454",
	},
	{
		id = "DeadHarbor",
		name = "Dead Harbor",
		mode = "Relay / Team Deathmatch",
		objective = "Capture three relays solo. When a second player deploys here, face off in Team Deathmatch.",
		tip = "Solo, hold each pad for two seconds. In a match, use the cargo lanes for cover.",
		status = "Playable",
		playable = true,
		accent = "4FD8E8",
	},
	{
		id = "SectorZero",
		name = "Sector Zero",
		mode = "TDM (planned)",
		objective = "Contest the energy district plazas and service corridors.",
		tip = "Map not built yet.",
		status = "Planned",
		playable = false,
		accent = "FF8A5C",
	},
	{
		id = "TheGrid",
		name = "The Grid",
		mode = "Gridshift (planned)",
		objective = "Control the hydro-electric research facility through rotating grid states.",
		tip = "Map not built yet.",
		status = "Planned",
		playable = false,
		accent = "5FE3A1",
	},
}) :: { MapInfo }

-- Loadout information that matches the current DEV_ONLY training build.
MenuData.WeaponFamilies = table.freeze({
	{ name = "Assault rifle", code = "AR", detail = "ARC-7 available" },
	{ name = "Submachine gun", code = "SMG", detail = "FLICKER / PULSEFIN trial" },
	{ name = "Light machine gun", code = "LMG", detail = "BASTION / DYNAMO trial" },
	{ name = "Shotgun", code = "SG", detail = "BREAKWATER / SHATTER trial" },
	{ name = "Sniper", code = "SR", detail = "ZENITH / PARALLAX trial" },
	{ name = "Sidearm", code = "SIDE", detail = "Spark preview / NIMBUS trial" },
})

-- Ranged kit entries. ARC-7 and Spark are the shipped loadout; everything else
-- is a Studio-only trial preset from TrialArsenal, and says so.
MenuData.Weapons = table.freeze({
	{
		id = "ar_01",
		name = "ARC-7",
		slot = "Primary",
		classId = "Assault rifle",
		role = "Flexible starter",
		capacity = 24,
		status = "In training build",
	},
	{
		id = "sr_01",
		name = "ZENITH",
		slot = "Primary",
		classId = "Sniper",
		role = "Long-range marksman",
		capacity = 5,
		status = "Studio trial preset",
	},
	{
		id = "sr_02",
		name = "PARALLAX",
		slot = "Primary",
		classId = "Marksman rifle",
		role = "Fast-follow-up marksman",
		capacity = 8,
		status = "Studio trial preset",
	},
	{
		id = "lmg_01",
		name = "BASTION",
		slot = "Primary",
		classId = "Light machine gun",
		role = "Sustained fire",
		capacity = 64,
		status = "Studio trial preset",
	},
	{
		id = "lmg_02",
		name = "DYNAMO",
		slot = "Primary",
		classId = "Light machine gun",
		role = "Deep belt",
		capacity = 80,
		status = "Studio trial preset",
	},
	{
		id = "smg_01",
		name = "FLICKER",
		slot = "Primary",
		classId = "Submachine gun",
		role = "Close-quarter speed",
		capacity = 32,
		status = "Studio trial preset",
	},
	{
		id = "smg_02",
		name = "PULSEFIN",
		slot = "Primary",
		classId = "Submachine gun",
		role = "Quiet handling",
		capacity = 26,
		status = "Studio trial preset",
	},
	{
		id = "sg_01",
		name = "BREAKWATER",
		slot = "Primary",
		classId = "Shotgun",
		role = "Close-range punch",
		capacity = 6,
		status = "Studio trial preset",
	},
	{
		id = "sg_02",
		name = "SHATTER",
		slot = "Primary",
		classId = "Shotgun",
		role = "Fast pump",
		capacity = 9,
		status = "Studio trial preset",
	},
	{
		id = "side_01",
		name = "Spark",
		slot = "Secondary",
		classId = "Sidearm",
		role = "Universal fallback",
		capacity = 12,
		status = "Not implemented yet",
	},
	{
		id = "side_02",
		name = "NIMBUS",
		slot = "Secondary",
		classId = "Sidearm",
		role = "Quiet sidearm",
		capacity = 16,
		status = "Studio trial preset",
	},
}) :: { Weapon }

-- Presentation groups, using only existing server-confirmed catalog IDs.
MenuData.WeaponCategories = table.freeze({
	{ id = "AR", label = "ASSAULT RIFLES", short = "AR", slot = "Gun", items = { "ar_01" } },
	{ id = "SMG", label = "SMGS", short = "SMG", slot = "Gun", items = { "smg_01", "smg_02" } },
	{ id = "SHOTGUN", label = "SHOTGUNS", short = "SHOTGUN", slot = "Gun", items = { "sg_01", "sg_02" } },
	{ id = "LMG", label = "LMGS", short = "LMG", slot = "Gun", items = { "lmg_01", "lmg_02" } },
	{ id = "MARKSMAN", label = "MARKSMAN RIFLES", short = "MARKSMAN", slot = "Gun", items = { "sr_02" } },
	{ id = "SNIPER", label = "SNIPER RIFLES", short = "SNIPER", slot = "Gun", items = { "sr_01" } },
	{ id = "HANDGUN", label = "HANDGUNS", short = "HANDGUN", slot = "Secondary", items = { "side_01", "side_02" } },
	{ id = "MELEE", label = "MELEE", short = "MELEE", slot = "Melee", items = { "Knife", "Baton", "Fists" } },
})
function MenuData.CategoryFor(id: string): string
	for _, category in MenuData.WeaponCategories do
		if table.find(category.items, id) then
			return category.id
		end
	end
	return "AR"
end

-- Gunsmith categories from masterplan 5.2. The first six are implemented by
-- ArcBuild in this session; the rest stay listed as planned, never as working.
MenuData.GunsmithSlots = table.freeze({
	"Optic",
	"Barrel exterior",
	"Muzzle exterior",
	"Underbarrel",
	"Magazine exterior",
	"Stock exterior",
	"Rear grip",
	"Laser or indicator",
	"Camo, reticle, charm",
})
MenuData.GunsmithImplemented = 6

MenuData.ReticleOptions = table.freeze({ "Clearline", "Halo", "Frame", "Horizon" })

-- Approved cosmetic products. The store stays off until products are approved.
MenuData.Products = {} :: { Product }

MenuData.Challenges = table.freeze({
	{
		id = "ch_hits",
		name = "Range calibration",
		description = "Land confirmed ARC-7 hits in this session.",
		stat = "hits",
		target = 5,
	},
	{
		id = "ch_shots",
		name = "Trigger time",
		description = "Fire accepted ARC-7 shots in this session.",
		stat = "shots",
		target = 24,
	},
}) :: { Challenge }

-- Progression tiers. Level is derived only from XP.
MenuData.TierXP = 1000
MenuData.TierNames = table.freeze({
	"Recruit",
	"Contender",
	"Runner",
	"Specialist",
	"Vanguard",
	"Meridian",
})

-- Session-only values. A persistent profile service arrives with M7-01.
MenuData.DefaultProfile = table.freeze({
	level = 1,
	xp = 0,
	credits = 0,
	matches = 0,
	shots = 0,
	hits = 0,
	mode = "Training",
	operator = "op_zero",
	primary = "ar_01",
	secondary = "side_01",
	queue = "unavailable",
})

function MenuData.NewProfile(): Profile
	return {
		level = 1,
		xp = 0,
		credits = 0,
		matches = 0,
		shots = 0,
		hits = 0,
		mode = "Training",
		operator = "op_zero",
		primary = "ar_01",
		secondary = "side_01",
		queue = "unavailable",
		owned = { op_zero = true, op_nova = true },
	}
end

function MenuData.Find(list: { any }, id: string): any?
	for _, item in list do
		if item.id == id then
			return item
		end
	end
	return nil
end

-- Keep the original roster identities; group only by acquisition route.
function MenuData.OperatorRoster(starter: boolean): { Operator }
	local roster: { Operator } = {}
	for _, operator in MenuData.Operators do
		if operator.starter == starter then
			table.insert(roster, operator)
		end
	end
	return roster
end

function MenuData.Operator(id: string): Operator?
	return MenuData.Find(MenuData.Operators, id)
end

-- Project only roster entries. A saved item key is not an operator entitlement.
function MenuData.OperatorSnapshot(selected: string, owned: { [string]: boolean }): (string, string)
	local earned = {}
	local equipped = MenuData.DefaultProfile.operator
	for _, operator in MenuData.Operators do
		if owned[operator.id] == true then
			if not operator.starter then
				table.insert(earned, operator.id)
			end
			if selected == operator.id then
				equipped = selected
			end
		end
	end
	return equipped, table.concat(earned, ",")
end

-- readProfile starts with the two starters. Only accept exact roster IDs from
-- the local player's snapshot, even if the selected ID arrives first.
function MenuData.ReadOperators(profile: Profile, selected: any, earned: any)
	if type(earned) == "string" then
		for id in string.gmatch(earned, "[^,]+") do
			if MenuData.Operator(id) then
				profile.owned[id] = true
			end
		end
	end
	if type(selected) == "string" and profile.owned[selected] and MenuData.Operator(selected) then
		profile.operator = selected
	end
end

function MenuData.InBuild(id: string, loaded: string?, practiceAvailable: boolean?): boolean
	if id == "TrainingFacility" and loaded == "DeadHarbor" and practiceAvailable == true then
		return true
	end
	return id == (loaded or "TrainingFacility") and (id == "DeadHarbor" or id == "TrainingFacility")
end

-- What the lobby may say about a map. The server stages one runtime map per
-- server session (see MainMap), so a playable map that is not active can be
-- listed but not deployed until the session restarts with it.
export type MapAccess = "active" | "standby" | "unavailable" | "planned"

-- Server-published pool: a comma-separated list of staged map ids.
function MenuData.IsStaged(pool: string?, id: string): boolean
	if not pool then
		return false
	end
	for entry in string.gmatch(pool, "[^,]+") do
		if entry == id then
			return true
		end
	end
	return false
end

function MenuData.MapAccess(map: MapInfo, activeMap: string?, pool: string?): MapAccess
	if not map.playable then
		return "planned"
	end
	if map.id == activeMap then
		return "active"
	end
	if MenuData.IsStaged(pool, map.id) then
		return "standby"
	end
	return "unavailable"
end

function MenuData.MapAccessLabel(access: MapAccess): string
	if access == "active" then
		return "ACTIVE"
	elseif access == "standby" then
		return "STAGED"
	elseif access == "unavailable" then
		return "UNAVAILABLE"
	end
	return "PLANNED"
end

function MenuData.MapAccessHint(map: MapInfo, access: MapAccess, activeMap: string?): string
	if access == "active" then
		return map.tip
	elseif access == "standby" then
		local current = MenuData.Map(activeMap or "")
		return string.format(
			"Staged here. This session runs %s; restart Play with PreviewMap %s to deploy.",
			if current then current.name else (activeMap or "the active map"),
			map.id
		)
	elseif access == "unavailable" then
		return "Not staged in this build."
	end
	return map.tip
end

-- Selecting a map only changes the lobby readout. Planned maps are not
-- selectable; a standby map can be inspected but not deployed.
function MenuData.SelectMap(current: string?, requested: string): string?
	local map = MenuData.Map(requested)
	if map and map.playable then
		return map.id
	end
	return current
end

function MenuData.CanDeploy(selected: string?, activeMap: string?): boolean
	local map = if selected then MenuData.Map(selected) else nil
	return map ~= nil and map.playable and map.id == (activeMap or "TrainingFacility")
end

function MenuData.Map(id: string): MapInfo?
	return MenuData.Find(MenuData.Maps, id)
end

-- Short tab labels for narrow headers. One source so the tab strip, the page
-- title and the tests cannot drift apart.
local SHORT_NAV: { [string]: string } = {
	loadout = "GEAR",
	operators = "OPS",
	challenges = "TASKS",
	settings = "SETUP",
}

function MenuData.NavLabel(id: string): string
	local destination = MenuData.Find(MenuData.Destinations, id)
	return if destination then destination.label else string.upper(id)
end

function MenuData.ShortNavLabel(id: string): string
	return SHORT_NAV[id] or MenuData.NavLabel(id)
end

function MenuData.Weapon(id: string): Weapon?
	return MenuData.Find(MenuData.Weapons, id)
end

export type Progress = {
	level: number,
	tier: string,
	xp: number,
	into: number,
	span: number,
	fraction: number,
}

function MenuData.Progress(xp: number): Progress
	local safe = math.max(0, math.floor(xp))
	local level = 1 + math.floor(safe / MenuData.TierXP)
	-- The final tier is a cap, not an exclusive bound: level 6 is MERIDIAN.
	local tierIndex = math.min(level, #MenuData.TierNames)
	local from = (level - 1) * MenuData.TierXP
	local into = safe - from
	return {
		level = level,
		tier = MenuData.TierNames[tierIndex],
		xp = safe,
		into = into,
		span = MenuData.TierXP,
		fraction = math.clamp(into / MenuData.TierXP, 0, 1),
	}
end

function MenuData.ChallengeProgress(challenge: Challenge, profile: Profile): number
	local raw: { [string]: number } = profile :: any
	local value = raw[challenge.stat] or 0
	return math.clamp(math.floor(value), 0, challenge.target)
end

function MenuData.QueueStatus(queue: string, enabled: boolean): string
	if not enabled then
		return "Matchmaking is not active yet."
	end
	if queue == "queued" then
		return "Searching for a match..."
	end
	return "Ready to search."
end

return table.freeze(MenuData)
