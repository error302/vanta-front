local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local function module(name)
	return load(fs.readFile("src/client/" .. name .. ".luau"), { environment = rb })()
end
local finish, ring = module("ArcFinish"), module("ObjectiveRing")
local model = rb.Instance.new("Model")
local field = finish(model, rb.CFrame.identity, 1)
local base = rb.CFrame.new(2, 3, 4) * rb.CFrame.Angles(0.1, 1.1, 0.6)
local preview = finish(model, base, 1.32)
local cosmetics = field:GetChildren()
assert(#cosmetics > 8 and #cosmetics <= 45, "finish must stay within the cosmetic budget")
local other = preview:GetChildren()
for i, part in cosmetics do
	assert(
		part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch,
		"finish must have no physical or raycast interaction"
	)
	assert(
		(part.CFrame.Position * 1.32 - base:PointToObjectSpace(other[i].CFrame.Position)).Magnitude < 0.001,
		"lobby and field mounting must match at scale"
	)
	local m, size = part.CFrame, part.Size
	local half = (
		math.abs(m.RightVector.Y) * size.X
		+ math.abs(m.UpVector.Y) * size.Y
		+ math.abs(m.LookVector.Y) * size.Z
	) * 0.5
	assert(m.Position.Y + half < 0.61, "obstructed sight " .. part.Name)
end
local pad = rb.Instance.new("Part")
local ink = rb.Color3.fromHex("FFA931")
ring(pad, true, ink, 0, false)
local dial = pad.VF_ZoneDial
assert(#dial:GetChildren() == 32 and dial:GetAttribute("Filled") == 0, "empty dial must have 32 idle sectors")
ring(pad, true, ink, 50, false)
assert(
	dial == pad.VF_ZoneDial and #pad:GetChildren() == 1 and dial:GetAttribute("Filled") == 16,
	"half progress must reuse the dial and fill 16 sectors"
)
ring(pad, true, ink, 100, false)
assert(dial:GetAttribute("Filled") == 32, "full progress must fill every sector")
ring(pad, true, ink, 0, true)
assert(
	dial:GetAttribute("Contested") and dial["1"].BackgroundColor3 ~= dial["2"].BackgroundColor3,
	"contested sectors must alternate colors"
)
ring(pad, false, ink, 0, false)
assert(not dial.Enabled and pad.LocalTransparencyModifier == 1, "hidden zone must hide dial and base")
ring(pad, true, ink, 0, true)
assert(dial.Enabled and pad.LocalTransparencyModifier < 1, "reactivation must restore dial and base")
print("ARC-7 fit, camera clearance, collision flags and capture states passed", #cosmetics)
