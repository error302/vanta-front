-- FEEL-PASS-34: offline checks for the damage direction indicator, the
-- server/client attribute contract and the new gameplay feedback cues.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local levels = require("../src/shared/EffectLevels")
local hurt = require("../src/shared/HurtDirection")

local count = 0
local function check(ok: boolean, label: string)
	assert(ok, label)
	count += 1
end
local function near(a: number, b: number, eps: number?): boolean
	return math.abs(a - b) <= (eps or 1e-6)
end
local V = rb.Vector3.new
local look = V(0, 0, -1)
local origin = V(0, 0, 0)

check(hurt.LocalStart(10, 10.25, 40) == 39.75, "late packet retains age")
check(hurt.LocalStart(10.01, 10, 40) == 40, "minor clock skew starts now")
check(hurt.LocalStart(12, 10, 40) == nil, "invalid future timestamp")
check(hurt.LocalStart(10, 12, 40) == nil, "expired packet cannot replay")
check(hurt.LocalStart(0 / 0, 10, 40) == nil, "invalid time")
local direction = V(13, 7, -5) - V(3, 0, -5)
for _, sample in { { look, 90 }, { V(1, 0, 0), 0 }, { V(0, 0, 1), -90 } } do
	check(near(hurt.Bearing(sample[1], origin, direction), sample[2]), "turn past an incoming hit")
end

-- Attribute and timing contract.
check(hurt.FromAttr == "VFHitFrom", "attacker position attribute")
check(hurt.AtAttr == "VFHitAt", "hit stamp attribute")
check(hurt.Life == 1.15, "marker life")
check(hurt.Hold > 0 and hurt.Hold < 1, "hold share inside the life")
check(hurt.MinOpacity == 0.65, "minimum opacity at Full")

-- Bearing: 0 ahead, +90 right, -90 left, 180 behind, clockwise.
check(near(hurt.Bearing(look, origin, V(0, 0, -10)), 0, 1e-4), "source ahead is 0")
check(near(hurt.Bearing(look, origin, V(10, 0, 0)), 90, 1e-4), "source right is +90")
check(near(hurt.Bearing(look, origin, V(-10, 0, 0)), -90, 1e-4), "source left is -90")
check(near(math.abs(hurt.Bearing(look, origin, V(0, 0, 10))), 180, 1e-4), "source behind is 180")
check(near(hurt.Bearing(V(1, 0, 0), origin, V(0, 0, -10)), -90, 1e-4), "east heading, north source is left")
check(near(hurt.Bearing(V(1, 0, 0), origin, V(0, 0, 10)), 90, 1e-4), "east heading, south source is right")
-- Vertical offset and camera pitch do not change the bearing.
check(near(hurt.Bearing(V(0, 0.7, -0.7), origin, V(0, 0, -10)), 0, 1e-4), "pitch is ignored")
check(
	near(hurt.Bearing(look, origin, V(5, 20, -5)), 45, 1e-4),
	"height of the source is ignored, only the ground bearing counts"
)
-- Degenerate inputs stay safe and centre the marker ahead.
check(hurt.Bearing(V(0, 1, 0), origin, V(0, 0, -10)) == 0, "vertical look falls back ahead")
check(hurt.Bearing(look, origin, origin) == 0, "same position falls back ahead")
check(hurt.Bearing(V(0, 0, 0), origin, V(1, 0, 0)) == 0, "zero look falls back ahead")
-- Opposite headings mirror the angle.
check(near(hurt.Bearing(V(0, 0, 1), origin, V(10, 0, 0)), -90, 1e-4), "south heading mirrors right to left")
-- Every finite bearing stays inside the rotation range.
for degrees = -180, 175, 5 do
	local rad = math.rad(degrees)
	local source = V(math.sin(rad) * 20, 0, -math.cos(rad) * 20)
	local got = hurt.Bearing(look, origin, source)
	check(near(got, degrees, 1e-3), "round trip " .. degrees)
	check(got >= -180.01 and got <= 180.01, "bounded " .. degrees)
end

-- Opacity: hidden before and after the life, held then eased out.
check(hurt.Opacity(-0.01) == 0, "hidden before the hit")
check(hurt.Opacity(0) == 1, "full at the hit")
check(hurt.Opacity(hurt.Life * hurt.Hold) == 1, "held at full opacity")
check(hurt.Opacity(hurt.Life) == 0, "gone at the end of life")
check(hurt.Opacity(hurt.Life + 0.5) == 0, "stays gone")
check(hurt.Opacity(0, 0) == 0 and hurt.Opacity(0, -1) == 0, "bad life is hidden")
local previous = 1
for step = 1, 20 do
	local age = hurt.Life * hurt.Hold + (hurt.Life * (1 - hurt.Hold)) * step / 20
	local value = hurt.Opacity(age)
	check(value <= previous + 1e-9 and value >= 0, "fade never rises " .. step)
	previous = value
end

-- Reduce flash softens but never removes the indicator.
check(hurt.Visual(0, levels.Flash("Off")) == 1, "off keeps full opacity")
check(near(hurt.Visual(0, levels.Flash("Low")), 0.825, 1e-9), "low keeps 0.825")
check(near(hurt.Visual(0, levels.Flash("Full")), 0.65, 1e-9), "full keeps 0.65")
check(hurt.Visual(0, nil) == 1, "missing level falls back to full opacity")
check(near(hurt.Visual(0, 5), 1, 1e-9), "level above one clamps")
check(near(hurt.Visual(0, -2), 0.65, 1e-9), "negative level clamps")
check(hurt.Visual(hurt.Life, 0) == 0, "faded marker is gone at every level")
-- The indicator is never fully removed by any shipped setting.
for _, name in levels.Values do
	check(hurt.Visual(0, levels.Flash(name)) >= hurt.MinOpacity, "visible at " .. name)
end

-- Server contract: every damage source marks the victim character.
local function text(path: string): string
	return fs.readFile(path)
end
local function find(source: string, needle: string): number?
	return string.find(source, needle, 1, true)
end
for _, path in
	{
		"src/server/HarborOpponents.luau",
		"src/server/PracticeBot.luau",
		"src/server/DuelDamage.luau",
	}
do
	local source = text(path)
	local fromAt = find(source, 'SetAttribute("VFHitFrom"')
	local hitAt = find(source, 'SetAttribute("VFHitAt"')
	check(fromAt ~= nil and hitAt ~= nil, "marks hit source: " .. path)
	check(fromAt < hitAt, "position is written before the stamp: " .. path)
end

-- Client contract: the HUD reads the shared module and keeps the edge tint
-- only when no direction is shown.
local hud = text("src/client/HudEvents.luau")
check(find(hud, "HurtDirection.AtAttr") ~= nil, "hud reads the hit stamp")
check(find(hud, "HurtDirection.FromAttr") ~= nil, "hud reads the hit source")
check(find(hud, "HurtDirection.Bearing(") ~= nil, "hud places the marker by bearing")
check(find(hud, "HurtDirection.Visual(") ~= nil, "hud fades with Reduce flash")
check(find(hud, 'pivot.Name = "HurtDirection"') ~= nil, "pooled marker frames")

-- New feedback cues exist in both the source list and the local clip table.
local audio = text("src/client/GameAudio.luau")
local mixer = text("src/shared/AudioMixer.luau")
for _, name in { "JumpTakeoff", "LandThud", "SprintStart", "SpawnReady", "DeathDown", "HudPickup" } do
	check(find(audio, "\t" .. name .. " = cue(") ~= nil, "source cue " .. name)
	check(find(mixer, 'clip("' .. name .. '"') ~= nil, "local clip " .. name)
end

-- Each cue is wired to its gameplay site.
check(find(text("src/client/MovementFX.luau"), 'audio.Play("JumpTakeoff")') ~= nil, "jump takeoff wired")
check(find(text("src/client/MovementFX.luau"), 'audio.Play("LandThud"') ~= nil, "landing wired")
check(find(text("src/client/MovementFX.luau"), 'audio.Play("SprintStart")') ~= nil, "sprint start wired")
-- HudEvents is the HUD wired by CombatHUD; FieldHUD is not loaded by any client script.
check(find(hud, 'audio.Play("SpawnReady")') ~= nil, "spawn cue wired")
check(find(hud, 'audio.Play("DeathDown")') ~= nil, "death cue wired")
check(find(hud, 'audio.Play("HudPickup"') ~= nil, "heal pickup wired")
check(find(text("src/client/Pulse.luau"), "require(script.Parent.CombatHUD)") ~= nil, "CombatHUD is the active HUD")
check(find(text("src/client/KitDisplay.luau"), 'events.sound("Pickup")') ~= nil, "resupply pickup wired")
check(find(text("src/client/Pulse.luau"), "motionFX.punch(-0.3)") ~= nil, "reload seat tap wired")

-- Match start and results pop follow Reduce camera shake.
local overlay = text("src/client/MatchOverlay.luau")
check(find(overlay, "EffectLevels.Shake(") ~= nil, "match pop uses the shake level")
check(find(overlay, "startedAt = now") ~= nil, "start pop stamped on countdown to active")
check(find(overlay, "resultAt = now") ~= nil, "results pop stamped when the card appears")

print(`hurtDirection.spec.luau: {count} checks passed`)
