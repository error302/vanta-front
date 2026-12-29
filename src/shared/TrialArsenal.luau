--!strict
-- Session presets are available in the canonical experience; explicit factory-only rehearsals still use fixed slots.
local A = {}
-- The owner requested selectable session presets in the canonical private game.
-- Factory-only rehearsal remains an explicit opt-out. Never open other experiences.
function A.available(isStudio: boolean, placeId: number, universeId: number, standardOnly: boolean?): boolean
	return not standardOnly
		and ((isStudio and placeId == 0 and universeId == 0)
			or (placeId == 85291622942077 and universeId == 10787650062))
end

local function profile(
	name: string,
	kind: string,
	capacity: number,
	interval: number,
	damage: number,
	range: number,
	reload: number,
	spread: number,
	tone: number,
	quiet: boolean?
)
	return table.freeze({
		name = name,
		kind = kind,
		capacity = capacity,
		interval = interval,
		damage = damage,
		range = range,
		reload = reload,
		spread = spread,
		tone = tone,
		quiet = quiet == true,
	})
end
A.order = {
	"ar_01",
	"sr_01",
	"sr_02",
	"lmg_01",
	"lmg_02",
	"smg_01",
	"smg_02",
	"sg_01",
	"sg_02",
	"side_01",
	"side_02",
	"Knife",
	"Baton",
	"Fists",
}
A.items = table.freeze({
	ar_01 = profile("ARC-7", "ASSAULT", 30, 0.10, 25, 180, 1.35, 0.92, 1),
	sr_01 = profile("ZENITH", "SNIPER", 5, 0.88, 95, 220, 1.75, 0.16, 0.72),
	sr_02 = profile("PARALLAX", "SNIPER", 8, 0.60, 75, 210, 1.54, 0.24, 0.82),
	lmg_01 = profile("BASTION", "LMG", 64, 0.112, 28, 170, 2.25, 1.12, 0.86),
	lmg_02 = profile("DYNAMO", "LMG", 80, 0.092, 21, 160, 2.55, 1.28, 0.91),
	smg_01 = profile("FLICKER", "SMG", 32, 0.072, 20, 108, 1.12, 1.15, 1.15),
	smg_02 = profile("PULSEFIN", "SMG", 26, 0.084, 22, 124, 1.22, 0.92, 1.08, true),
	sg_01 = profile("BREAKWATER", "SHOTGUN", 6, 0.62, 108, 52, 1.55, 1.25, 0.67),
	sg_02 = profile("SHATTER", "SHOTGUN", 9, 0.40, 84, 42, 1.4, 1.38, 0.78),
	side_01 = profile("SPARK", "HANDGUN", 12, 0.175, 34, 110, 1.0, 0.82, 1.24),
	side_02 = profile("NIMBUS", "HANDGUN", 16, 0.135, 26, 94, 0.92, 0.92, 1.31, true),
	Knife = profile("EDGE", "MELEE", 0, 0.46, 100, 6, 0, 0, 1),
	Baton = profile("RELAY ROD", "MELEE", 0, 0.63, 100, 7, 0, 0, 1),
	Fists = profile("FISTS", "MELEE", 0, 0.33, 100, 5, 0, 0, 1),
})
export type Weapon = typeof(A.items.ar_01)
local items: { [string]: Weapon } = A.items
function A.get(id: string?): Weapon
	return items[id or "ar_01"] or items.ar_01
end
function A.valid(id: unknown): boolean
	return type(id) == "string" and items[id] ~= nil
end
function A.refill(w: Weapon, ammo: number, reserve: number): (number, number)
	local transfer = math.min(w.capacity - ammo, reserve)
	return ammo + transfer, reserve - transfer
end
function A.select(id: string, primary: string, secondary: string, melee: string): (string, string, string, string)
	local kind = A.get(id).kind
	if kind == "HANDGUN" then
		return primary, id, melee, "Secondary"
	end
	if kind == "MELEE" then
		return primary, secondary, id, "Melee"
	end
	return id, secondary, melee, "Gun"
end

export type Selection = {
	primary: string,
	secondary: string,
	melee: string,
	start: string,
}
export type RequestFlags = {
	available: boolean,
	ready: boolean?,
	deployReady: boolean?,
}
export type Acknowledgement = {
	ok: boolean,
	reason: string?,
	requested: string?,
	token: number?,
	selection: Selection,
}

local function gunSlot(id: any): boolean
	return type(id) == "string" and items[id] ~= nil and items[id].kind ~= "HANDGUN" and items[id].kind ~= "MELEE"
end
local function sideSlot(id: any): boolean
	return type(id) == "string" and items[id] ~= nil and items[id].kind == "HANDGUN"
end
local function meleeSlot(id: any): boolean
	return type(id) == "string" and items[id] ~= nil and items[id].kind == "MELEE"
end

-- Sanitize a replicated or saved selection. Unknown or wrong-slot ids fall
-- back to the factory preset instead of trusting stale session state.
function A.resolve(primary: any, secondary: any, melee: any, start: any): Selection
	return {
		primary = if gunSlot(primary) then primary else "ar_01",
		secondary = if sideSlot(secondary) then secondary else "side_01",
		melee = if meleeSlot(melee) then melee else "Knife",
		start = if start == "Secondary" or start == "Melee" then start else "Gun",
	}
end

local function selectionOf(current: any): Selection
	if type(current) == "table" then
		return A.resolve(current.primary, current.secondary, current.melee, current.start)
	end
	return A.resolve(nil, nil, nil, nil)
end

local function finiteToken(value: any): number?
	if type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge then
		return value
	end
	return nil
end

-- What TrialInventory equips on match entry and on every respawn.
-- Outside the allowed session, the standard factory kit remains the fallback.
function A.spawn(available: boolean, primary: any, secondary: any, melee: any, start: any): Selection
	if not available then
		return {
			primary = "ar_01",
			secondary = "side_01",
			melee = "Knife",
			start = "Gun",
		}
	end
	return A.resolve(primary, secondary, melee, start)
end

-- One atomic, acknowledged selection request. Accepts a single weapon id or a
-- full slot preset. A denied request returns the reason and the unchanged
-- effective selection so the caller can stay truthful.
function A.request(value: any, current: any, flags: any): Acknowledgement
	local base = selectionOf(current)
	local token: number? = nil
	local requested: string? = nil
	local kind = "invalid"
	local id: string? = nil
	local preset: Selection? = nil
	if type(value) == "string" then
		requested = value
		if A.valid(value) then
			kind = "id"
			id = value
		end
	elseif type(value) == "table" then
		token = finiteToken(value.token)
		if type(value.id) == "string" then
			requested = value.id
			if A.valid(value.id) then
				kind = "id"
				id = value.id
			end
		elseif type(value.preset) == "table" then
			local pre = value.preset
			if gunSlot(pre.primary) and sideSlot(pre.secondary) and meleeSlot(pre.melee) then
				local startId = if pre.start == "Gun"
					then pre.primary
					elseif pre.start == "Secondary" then pre.secondary
					elseif pre.start == "Melee" then pre.melee
					else nil
				if type(startId) == "string" then
					requested = startId
					kind = "preset"
					preset = { primary = pre.primary, secondary = pre.secondary, melee = pre.melee, start = pre.start }
				end
			end
		end
	end
	local function deny(reason: string): Acknowledgement
		return { ok = false, reason = reason, requested = requested, token = token, selection = base }
	end
	if type(flags) ~= "table" or flags.available ~= true then
		return deny("Unavailable")
	end
	if flags.ready == false then
		return deny("NotReady")
	end
	if flags.deployReady == true then
		return deny("InMatch")
	end
	if kind == "invalid" then
		return deny("Invalid")
	end
	if kind == "id" then
		local a, b, m, start = A.select(id :: string, base.primary, base.secondary, base.melee)
		return { ok = true, requested = requested, token = token, selection = A.resolve(a, b, m, start) }
	end
	return { ok = true, requested = requested, token = token, selection = preset :: Selection }
end
function A.damage(w: Weapon, distance: number, head: boolean): number
	if distance > w.range then
		return 0
	end
	local power = if w.kind == "SHOTGUN" then math.clamp(1 - (distance - 10) / w.range, 0.22, 1) else 1
	return math.round(w.damage * power * (if head then 1.5 else 1))
end
return table.freeze(A)
