--!strict
-- Stable IDs for the player's three ordered activation slots.
local Selection = {}
export type SlotIds = { string }
export type Entry = { id: string, name: string, legacyIndex: number?, selectable: boolean }
local defaults = table.freeze({ "signal_sweep", "relay_drone", "shield_relay" })
local catalog: { [string]: Entry } = {}
local order, names, cost, duration, description = {}, {}, {}, {}, {}
local function add(id: string, name: string, points: number, seconds: number, hint: string)
	local i = #order + 1
	order[i], names[i], cost[i], duration[i], description[i] = id, name, points, seconds, hint
	catalog[id] = table.freeze({ id = id, name = name, legacyIndex = i, selectable = true })
end
-- Preserve the first three indices for existing clients and profiles.
add("signal_sweep", "UAV", 300, 9, "Reveal contacts on squad radar.")
add("relay_drone", "Care Package", 550, 12, "Restocks the squad and marks the drop on radar.")
add("shield_relay", "Guardian", 850, 8, "Reduce incoming damage by 25% for nearby allies.")
add("volt_bug", "RC-XD", 250, 3, "Rolls straight ahead and bursts at cover or at range.")
add("dart_ray", "Hunter Killer", 400, 3, "Send a dart after the nearest visible rival. Break sight to evade.")
add("static_fin", "Counter-UAV", 600, 7, "Scramble rival radar and interrupt guard attacks.")
add("rift_seed", "Hellstorm Missile", 650, 4, "Plant a delayed pulse ahead. A second wave hits a wider area.")
add("arc_trio", "Lightning Strike", 700, 4, "Cast three staggered bursts in a fan ahead of you.")
add("flux_drive", "Death Machine", 750, 7, "Emit rapid forward pulses as you move and turn.")
add("watch_spire", "Sentry Gun", 800, 12, "Leave a sentry that pulses at one visible rival at a time.")
add("quake_core", "War Machine", 900, 6, "Release three close-range shockwaves as you move.")
add("halo_wisp", "Dragonfire", 950, 10, "Orbits you, scanning and tagging visible rivals.")
add("forge_tread", "A.G.R.", 1000, 10, "Send an armored rover forward to hold a lane with pulses.")
add("veil_kite", "Stealth Chopper", 1050, 12, "Hides your squad from scans and guards your position.")
add("sky_lens", "Orbital VSAT", 1100, 18, "Clear interference and keep squad radar scanning through jams.")
add("aegis_wing", "Escort Drone", 1150, 12, "Shield and repair allies traveling beside you.")
add("surge_rail", "Warthog", 1200, 5, "Sweep a line of six bursts forward until it meets cover.")
add("null_star", "EMP Systems", 1250, 10, "Disrupt rival radar, shields and scans. Silence arena guards.")
add("nova_prism", "Lodestar", 1300, 9, "Guide three delayed bursts by turning to face a new lane.")
add("tide_bastion", "VTOL Warship", 1350, 14, "Deploy a squad repair and resupply zone with defensive pulses.")
add("echo_pack", "K9 Unit", 1400, 12, "Release a pair of trackers that chase visible rivals.")
add("glint_cloud", "Swarm", 1500, 14, "Sends sparks at up to four visible rivals per wave.")
catalog.haven_beacon = table.freeze({ id = "haven_beacon", name = "HAVEN BEACON", selectable = false })
Selection.Order = table.freeze(order)
Selection.names = table.freeze(names)
Selection.cost = table.freeze(cost)
Selection.duration = table.freeze(duration)
Selection.description = table.freeze(description)
Selection.Catalog = table.freeze(catalog)
Selection.DisplayOrder = table.freeze({ 4, 1, 5, 2, 6, 3, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22 })

function Selection.State(score: number, index: number, expiry: number?, now: number): string
	if expiry then
		return if expiry > now then "ACTIVE" else "USED"
	end
	return if score >= cost[index] then "READY" else "LOCKED"
end

function Selection.NextCost(score: number, slots: { number }): number?
	local target = nil
	for _, index in slots do
		local points = cost[index]
		if points > score and (not target or points < target) then
			target = points
		end
	end
	return target
end

function Selection.Default(): SlotIds
	return table.clone(defaults)
end

-- Do not use # to validate sparse tables. No extra string/numeric keys.
-- Returns a validated independent copy, never partially modifies a profile.
function Selection.Validate(raw: any): (SlotIds?, string?)
	if type(raw) ~= "table" then
		return nil, "shape"
	end
	local seen: { [string]: boolean } = {}
	local count = 0
	local result: SlotIds = {}
	for key in raw do
		if type(key) ~= "number" or key % 1 ~= 0 or key < 1 or key > 3 then
			return nil, "shape"
		end
		count += 1
	end
	if count ~= 3 then
		return nil, "shape"
	end
	for i = 1, 3 do
		local id = raw[i]
		if type(id) ~= "string" then
			return nil, "shape"
		end
		local item = catalog[id]
		if not item then
			return nil, "unknown"
		end
		if not item.selectable then
			return nil, "unavailable"
		end
		if seen[id] then
			return nil, "duplicate"
		end
		seen[id] = true
		result[i] = id
	end
	return result, nil
end

-- Save-load repair is separate from request validation. An invalid or legacy
-- stored array is atomically repaired to defaults; a bad write is rejected.
function Selection.MigrateStored(raw: any): SlotIds
	local result = Selection.Validate(raw)
	return result or Selection.Default()
end

-- Profile write gate supplied from server-owned state.
-- This deliberately cannot imply the effect implementation exists in a mode.
function Selection.CanRequest(
	raw: any,
	context: { ready: boolean, available: boolean, deployed: boolean, queued: boolean }
): (SlotIds?, string?)
	if not context.ready or not context.available or context.deployed or context.queued then
		return nil, "context"
	end
	return Selection.Validate(raw)
end

-- One atomic attribute avoids transient duplicate slots during replication.
function Selection.Decode(encoded: any): SlotIds
	return Selection.MigrateStored(if type(encoded) == "string" then string.split(encoded, ",") else nil)
end

-- The inverse is sparse. Unselected rewards have no activation token.
function Selection.Indices(encoded: any): ({ number }, { number })
	local bySlot, byReward = {}, {}
	for slot, id in Selection.Decode(encoded) do
		local reward = catalog[id].legacyIndex :: number
		bySlot[slot] = reward
		byReward[reward] = slot
	end
	return table.freeze(bySlot), table.freeze(byReward)
end

function Selection.Move(encoded: any, reward: number, slot: number): SlotIds
	local result = Selection.Decode(encoded)
	local id = order[reward]
	if not id or not result[slot] then
		return result
	end
	local old = table.find(result, id)
	if old then
		result[old] = result[slot]
	end
	result[slot] = id
	return result
end
return table.freeze(Selection)
