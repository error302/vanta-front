--!strict
-- Fictional avatar support inventory. Pure catalog: no Roblox services,
-- remotes, targets, physics, input changes or actual game-side effects.
export type Entry = {
	id: string,
	name: string,
	short: string,
	icon: string,
	description: string,
}
local Catalog = {}
Catalog.default = "Smoke"
Catalog.order = table.freeze({ "Smoke", "RepairPatch" })
local entries: { [string]: Entry } = table.freeze({
	Smoke = table.freeze({
		id = "Smoke",
		name = "Smoke",
		short = "SMOKE",
		icon = "Smoke",
		description = "Creates a temporary obscuring cloud in the game arena.",
	}),
	RepairPatch = table.freeze({
		id = "RepairPatch",
		name = "Repair Patch",
		short = "REPAIR",
		icon = "RepairPatch",
		description = "Restore a portion of your avatar's missing health.",
	}),
})
function Catalog.Get(value: unknown): Entry?
	if type(value) ~= "string" then
		return nil
	end
	return entries[value]
end
function Catalog.Sanitize(value: unknown): string
	local entry = Catalog.Get(value)
	return if entry then entry.id else Catalog.default
end
export type Eligibility = { ready: boolean, available: boolean, deployed: boolean, queued: boolean }
function Catalog.CanSelect(value: unknown, state: Eligibility): boolean
	return Catalog.Get(value) ~= nil and state.ready and state.available and not state.deployed and not state.queued
end
local function finite(value: unknown): number?
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil
	end
	return value
end
-- A nil result means the item must NOT be consumed. The caller owns the
-- existing authoritative slot/count/session checks and applying avatar health.
function Catalog.RepairHealth(current: unknown, maximum: unknown): number?
	local health, maxHealth = finite(current), finite(maximum)
	if not health or not maxHealth or health <= 0 or maxHealth <= 0 or health >= maxHealth then
		return nil
	end
	return math.min(maxHealth, health + math.min(30, maxHealth * 0.30))
end
return table.freeze(Catalog)
