local Selection = require("../src/shared/RewardSelection")
local n = 0
local function same(a, b)
	assert(a and b and #a == #b, "slot count")
	for i, v in b do
		assert(a[i] == v, "slot " .. i)
	end
	n += 1
end
local function reject(raw, why)
	local value, reason = Selection.Validate(raw)
	assert(value == nil and reason == why, tostring(reason) .. " expected " .. why)
	n += 1
end
local defaults = { "signal_sweep", "relay_drone", "shield_relay" }
same(Selection.Default(), defaults)
same(Selection.MigrateStored(nil), defaults)
same(Selection.MigrateStored({}), defaults)
same(Selection.MigrateStored({ "signal_sweep", "signal_sweep", "shield_relay" }), defaults)
same(Selection.MigrateStored({ "signal_sweep", "relay_drone", "haven_beacon" }), defaults)
local swapped = { "shield_relay", "signal_sweep", "relay_drone" }
same(Selection.Validate(swapped), swapped)
same(Selection.MigrateStored(swapped), swapped)
local copy = Selection.Validate(swapped)
copy[1] = "tampered"
same(swapped, { "shield_relay", "signal_sweep", "relay_drone" })
local repaired = Selection.MigrateStored(nil)
repaired[1] = "tampered"
same(Selection.Default(), defaults)
reject(nil, "shape")
reject("signal_sweep", "shape")
reject({ defaults[1], defaults[2] }, "shape")
reject({ defaults[1], defaults[2], defaults[3], "other" }, "shape")
reject({ [1] = defaults[1], [3] = defaults[3] }, "shape")
reject({ [0] = defaults[1], [1] = defaults[2], [2] = defaults[3] }, "shape")
reject({ [1] = defaults[1], [2] = defaults[2], [2.5] = defaults[3] }, "shape")
reject({ [1] = defaults[1], [2] = defaults[2], [3] = defaults[3], score = 9999 }, "shape")
reject({ defaults[1], defaults[2], false }, "shape")
reject({ defaults[1], defaults[2], {} }, "shape")
reject({ defaults[1], defaults[2], "SIGNAL SWEEP" }, "unknown")
reject({ defaults[1], defaults[2], "missing" }, "unknown")
reject({ defaults[1], defaults[1], defaults[3] }, "duplicate")
reject({ defaults[1], defaults[2], "haven_beacon" }, "unavailable")
for i, id in defaults do
	assert(Selection.Catalog[id].legacyIndex == i and Selection.Catalog[id].selectable, "stable id")
	n += 1
end
assert(
	not Selection.Catalog.haven_beacon.selectable and Selection.Catalog.haven_beacon.legacyIndex == nil,
	"unavailable concept"
)
n += 1
local context = { ready = true, available = true, deployed = false, queued = false }
same(Selection.CanRequest(swapped, context), swapped)
for _, key in { "ready", "available", "deployed", "queued" } do
	local blocked = table.clone(context)
	blocked[key] = not blocked[key]
	local slots, reason = Selection.CanRequest(defaults, blocked)
	assert(slots == nil and reason == "context", "blocked state")
	n += 1
end
local unavailable, reason = Selection.CanRequest({ defaults[1], defaults[2], "haven_beacon" }, context)
assert(unavailable == nil and reason == "unavailable", "disabled slot")
n += 1
for a = 1, 3 do
	for b = 1, 3 do
		if a == b then
			continue
		end
		local order = { defaults[a], defaults[b], defaults[6 - a - b] }
		local encoded = table.concat(order, ",")
		local slots, rewards = Selection.Indices(encoded)
		for slot, id in order do
			assert(slots[slot] == Selection.Catalog[id].legacyIndex and rewards[slots[slot]] == slot, "inverse mapping")
			for target = 1, 3 do
				local moved = Selection.Move(encoded, slots[slot], target)
				assert(
					moved[target] == id and moved[slot] == order[target] and Selection.Validate(moved),
					"swap result"
				)
				n += 1
			end
		end
	end
end
print("RewardSelection: " .. n .. " checks passed")
