local a = require("../src/shared/TrialArsenal")
assert(a.available(true, 0, 0), "Offline Studio trials")
assert(a.available(true, 85291622942077, 10787650062), "Canonical Studio trials")
assert(a.available(false, 85291622942077, 10787650062), "Canonical session selection")
assert(not a.available(false, 85291622942077, 10787650062, true), "Factory-only rehearsal")
assert(not a.available(false, 85291622942077, 99), "Different universe remains closed")
assert(not a.available(false, 0, 0), "Studio required")
assert(not a.available(true, 85291622942077, 1), "Universe mismatch")
assert(not a.available(true, 1, 10787650062), "Place mismatch")
for _, id in { "Knife", "Baton", "Fists" } do
	local item = a.get(id)
	assert(item.kind == "MELEE" and item.damage == 100, id .. " should eliminate an eligible full-health guard")
	assert(a.damage(item, item.range + 0.01, false) == 0, id .. " still checks range")
end
local seen, counts = {}, {}
for _, id in a.order do
	assert(a.valid(id) and not seen[id], "Unique preset")
	seen[id] = true
	local w = a.get(id)
	counts[w.kind] = (counts[w.kind] or 0) + 1
	local gun, side, melee, start = a.select(id, "ar_01", "side_01", "Knife")
	assert(({ Gun = gun, Secondary = side, Melee = melee })[start] == id, "Slot assignment")
	assert(a.damage(w, w.range + 0.01, true) == 0 and a.damage(w, 2, false) == w.damage, "Range or base damage")
	assert(a.damage(w, 2, true) > w.damage and w.interval > 0, "Head multiplier or interval")
	if w.kind ~= "MELEE" then
		local mag, stock = a.refill(w, w.capacity - 3, 2)
		assert(mag == w.capacity - 1 and stock == 0, "Partial reload")
		mag, stock = a.refill(w, 0, w.capacity * 4)
		assert(mag == w.capacity and stock == w.capacity * 3, "Stock conservation")
	end
end
for _, kind in { "LMG", "SHOTGUN", "HANDGUN", "SNIPER", "SMG", "MELEE" } do
	assert(counts[kind] >= 2, "Missing options")
end
assert(a.get("smg_02").quiet and not a.get("smg_01").quiet, "Sound signature")
assert(a.damage(a.get("sg_01"), 40, false) < a.damage(a.get("sg_01"), 5, false), "Falloff")
for _, bad in { false, 0, {}, "unknown", "" } do
	assert(not a.valid(bad), "Invalid ID accepted")
end
