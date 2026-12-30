--!strict
local kit = require("../src/shared/FieldKit")
local controls = require("../src/client/ControlMath")
assert(kit.callout("HEADSHOT", "ELIMINATION", true) == "HEADSHOT", "head bonus first")
assert(kit.callout("ELIMINATION", "HEADSHOT", true) == "HEADSHOT", "elimination first")
assert(kit.callout("HEADSHOT", "CROSSFLOW", true) == "CROSSFLOW", "multi takes priority")
assert(kit.callout("BREAKWATER", "HEADSHOT", true) == "BREAKWATER", "highlight preserved")
assert(kit.callout("HEADSHOT", "CAPTURE", false) == "CAPTURE", "new tally resets")
assert(kit.nextSlot("Gun", false) == "Fists", "Gun cycle skips Knife when disabled")
assert(kit.nextSlot("Gun", true) == "Knife", "Gun cycle to Knife when enabled")
assert(kit.nextSlot("Knife", true) == "Fists", "Knife cycle to Fists")
assert(kit.nextSlot("Fists", true) == "Gun", "Fists cycle to Gun")
assert(kit.damage("Fists", 5.1) == 0 and kit.damage("Fists", 4) == 100, "Fists range")
assert(kit.damage("Knife", 6) == 100 and kit.damage("Knife", 6.1) == 0, "Knife range")
assert(kit.damage("Smoke", 0) == 0, "Smoke no damage")
assert(kit.damage("Frag", 14) == 0 and kit.damage("Frag", 7) == 53, "Frag falloff")
assert(kit.damage("Frag", -1) == 0, "Frag negative distance")
for i, threshold in kit.tiers do
	assert(not kit.ready(threshold - 1, i - 1), "below threshold not ready")
	assert(kit.ready(threshold, i - 1) == i, "at threshold ready")
	assert(not kit.ready(threshold, i), "past threshold unused")
end
assert(not kit.ready(10000, 3), "capped at three tiers")
assert(controls.touchRadar(338, 677, 58) == 104, "touchRadar cap 338/677")
assert(controls.touchRadar(270, 530, 58) <= 60, "touchRadar cap 270/530")
assert(controls.touchRadar(900, 1600, 58) == 142, "touchRadar cap 900/1600")
print("FieldKit cycle, ranges, tiers and touch radar passed")

local attrs = { VFPracticeDowns = 3, VFHeadBonuses = 1, VFRelayCaptures = 1, VFTagPoints = 150 }
local actor = {
	GetAttribute = function(_, key)
		return attrs[key]
	end,
}
assert(kit.points(actor) == 550, "server counter sum")
attrs.VFFlagCaptures = 2
assert(kit.points(actor) == 850, "two objective captures")
for i, n in kit.tiers do
	assert(kit.state(n - 1, i, nil, 1) == "LOCKED", "streak locked")
	assert(kit.state(n, i, nil, 1) == "READY", "streak ready")
	assert(kit.state(n, i, 11, 10) == "ACTIVE", "streak active")
	assert(kit.state(n, i, 11, 11) == "USED", "streak consumed")
	assert(kit.canSpend(n, i, nil, 9) and not kit.canSpend(n, i, 11, 18), "no second spend")
end
for _, n in { "1", 1.5, -1, 0, 4, math.huge, 0 / 0 } do
	assert(not kit.canSpend(900, n, nil, 1), "invalid request")
end
assert(kit.highlight(1, 1, 9, 0.30) == "BREAKWATER", "critical health")
assert(kit.highlight(1, 1, 9, 0.31) == nil, "critical boundary")
assert(kit.highlight(2, 1, 4, 1) == "CROSSFLOW", "combo window")
assert(kit.highlight(2, 1, 4.01, 1) == nil, "combo expired")
assert(kit.highlight(2, 2, 9, 1) == "CROSSFLOW", "coalesced hits")
assert(kit.highlight(2, 1, 3, 0) == nil, "dead")
print("Score, highlights, thresholds and token lifecycle passed")
