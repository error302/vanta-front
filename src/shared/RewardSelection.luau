--!strict
-- Stable IDs for the player's three ordered activation slots.
-- Existing FieldKit is still authoritative for score, expiry and availability.
local Selection = {}
export type SlotIds = { string }
export type Entry = { id: string, name: string, legacyIndex: number?, selectable: boolean }
local defaults = table.freeze({ "signal_sweep", "relay_drone", "shield_relay" })
local catalog: { [string]: Entry } = table.freeze({
	signal_sweep = table.freeze({ id = "signal_sweep", name = "SIGNAL SWEEP", legacyIndex = 1, selectable = true }),
	relay_drone = table.freeze({ id = "relay_drone", name = "RELAY DRONE", legacyIndex = 2, selectable = true }),
	shield_relay = table.freeze({ id = "shield_relay", name = "SHIELD RELAY", legacyIndex = 3, selectable = true }),
	-- Gallery concept only. No threshold, availability, unlock, or effect yet.
	haven_beacon = table.freeze({ id = "haven_beacon", name = "HAVEN BEACON", selectable = false }),
})
Selection.Order = table.freeze({ "signal_sweep", "relay_drone", "shield_relay", "haven_beacon" })
Selection.Catalog = catalog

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

-- FieldKit keeps its fixed cost order. Only the activation bindings move.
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
	local old = table.find(result, defaults[reward]) :: number
	result[slot], result[old] = result[old], result[slot]
	return result
end
return table.freeze(Selection)
