--!strict
local U = require("../src/shared/UtilityCatalog")
local n = 0
local function check(ok: boolean, name: string)
	assert(ok, name)
	n += 1
end
check(U.default == "Smoke", "legacy default")
check(#U.order == 2 and U.order[1] == "Smoke" and U.order[2] == "RepairPatch", "only two supported utilities")
for _, id in U.order do
	local e = U.Get(id)
	assert(e, "catalog entry exists")
	check(
		e.id == id and #e.name > 0 and #e.short > 0 and #e.icon > 0 and #e.description > 0,
		"truthful display metadata"
	)
	check(U.Sanitize(id) == id, "valid choice preserved")
end
local repair = assert(U.Get("RepairPatch"), "repair entry exists")
local smoke = assert(U.Get("Smoke"), "smoke entry exists")
check(repair.name == "Repair Patch", "display name")
check(repair.icon ~= smoke.icon, "identity differs")
for _, input in { "", "Unknown", "repairpatch", "Frag", 0, true, {}, 0 / 0, math.huge } do
	check(U.Get(input) == nil, "reject non-catalog ID")
	check(U.Sanitize(input) == "Smoke", "invalid stored values migrate to Smoke")
end
check(U.Sanitize(nil) == "Smoke", "missing old profile field defaults Smoke")
local allowed = { ready = true, available = true, deployed = false, queued = false }
check(U.CanSelect("Smoke", allowed), "Smoke always remains a selectable utility")
check(U.CanSelect("RepairPatch", allowed), "repair selectable in available lobby")
check(not U.CanSelect("Frag", allowed), "fixed first slot cannot replace utility")
for _, field in { "ready", "available", "deployed", "queued" } do
	local state = table.clone(allowed)
	state[field] = not state[field]
	check(not U.CanSelect("RepairPatch", state), "selection forbidden: " .. field)
end
check(U.RepairHealth(10, 100) == 40, "bounded fictional avatar restoration")
check(U.RepairHealth(95, 100) == 100, "never exceeds maximum")
check(U.RepairHealth(5, 20) == 11, "small avatar health pool scales")
check(U.RepairHealth(80, 200) == 110, "large health pool bounded")
check(U.RepairHealth(100, 100) == nil, "full health does not consume")
check(U.RepairHealth(0, 100) == nil, "no resurrection")
check(U.RepairHealth(101, 100) == nil, "invalid above max")
check(U.RepairHealth(10, 0) == nil, "invalid max")
for _, invalid in { -1, 0 / 0, math.huge, -math.huge, "bad", true, {} } do
	check(U.RepairHealth(invalid, 100) == nil, "invalid current")
	check(U.RepairHealth(10, invalid) == nil, "invalid maximum")
end
check(U.RepairHealth(nil, 100) == nil and U.RepairHealth(10, nil) == nil, "missing attributes")
print("UtilityCatalog: " .. n .. " checks passed")
