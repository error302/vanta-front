"""FEEL-PASS-34 Studio check, part 2: damage marker capture and death/respawn.

Same harness as verify_feel.py. Starts solo Play, deploys Dead Harbor, waits
for a real guard hit, holds the same hit stamp locally for a few seconds so
the screenshot can catch the marker at full opacity, then stands still until
the player is eliminated and redeployed to catch the death and spawn cues.
"""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

D = Path(__file__).resolve().parent
ROOT = D.parents[2]
sys.path.insert(0, str(ROOT / "local-work" / "GAMEFEEL-33"))
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
import mcp  # noqa: E402
from sync_studio_mcp import MCP_BAT, StudioMcp  # noqa: E402

UI = r"""
local p = game.Players.LocalPlayer
local uis = game:GetService("UserInputService")
local vi = uis:CreateVirtualInput()
vi.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
local function click(b)
	local v = b.AbsolutePosition + b.AbsoluteSize / 2
	vi:SendMousePosition(v) task.wait(0.06)
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, true) task.wait(0.06)
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, false) task.wait(0.35)
end
"""

DEPLOY = UI + r"""
local menu = p:WaitForChild("PlayerGui"):WaitForChild("VF_Menu", 15)
local nav = menu:FindFirstChild("Nav_play", true)
if nav then click(nav) end
task.wait(0.4)
local deploy = menu:FindFirstChild("Btn_DEPLOY", true)
assert(deploy, "deploy button missing")
click(deploy)
local st = os.clock()
repeat
	task.wait(0.2)
	local c = p.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
until (p:GetAttribute("VFDeployReady") == "DeadHarbor" and h and h.Health > 0) or os.clock() - st > 25
task.wait(1.5)
local c = p.Character
local h = c:FindFirstChildOfClass("Humanoid")
return { deploy = tostring(p:GetAttribute("VFDeployReady")), health = h.Health, charge = h:GetAttribute("VFCharge") }
"""

HIT = UI + r"""
local run = game:GetService("RunService")
local cam = workspace.CurrentCamera
local h = p.Character:FindFirstChildOfClass("Humanoid")
local c = p.Character
local aim = p.PlayerGui:FindFirstChild("VF_AimLayer")
local function bearing(look, origin, source)
	local fx, fz = look.X, look.Z
	local dx, dz = source.X - origin.X, source.Z - origin.Z
	local flat = math.sqrt(fx * fx + fz * fz)
	local gap = math.sqrt(dx * dx + dz * dz)
	if flat < 1e-4 or gap < 1e-4 then
		return 0
	end
	return math.deg(math.atan2((-fz * dx + fx * dz) / (flat * gap), (fx * dx + fz * dz) / (flat * gap)))
end
local lastAt = c:GetAttribute("VFHitAt")
local st = os.clock()
local moved = false
local function read()
	local from = c:GetAttribute("VFHitFrom")
	local root = h.RootPart
	local origin = if root then root.Position + Vector3.new(0, 1.5, 0) else cam.CFrame.Position
	local res: any = {
		health = h.Health,
		expectedRotation = string.format("%.1f", bearing(cam.CFrame.LookVector, origin, from)),
		from = tostring(from),
	}
	for i = 1, 2 do
		local pv = aim and aim:FindFirstChild("HurtDirection" .. i)
		if pv then
			local arc = pv:FindFirstChild("Arc")
			local halo = pv:FindFirstChild("Halo")
			res["slot" .. i] = {
				visible = pv.Visible,
				rotation = string.format("%.1f", pv.Rotation),
				arcT = arc and string.format("%.2f", arc.BackgroundTransparency) or "nil",
				haloT = halo and string.format("%.2f", halo.BackgroundTransparency) or "nil",
			}
		end
	end
	return res
end
while os.clock() - st < 45 do
	if h.Health <= 0 then
		return { died = true, health = h.Health }
	end
	if not moved and os.clock() - st > 4 then
		moved = true
		vi:SendKey(true, Enum.KeyCode.W)
		task.wait(1.3)
		vi:SendKey(false, Enum.KeyCode.W)
	end
	local at = c:GetAttribute("VFHitAt")
	if at ~= lastAt then
		task.wait(0.06)
		lastAt = at
		local res = read()
		-- Presentation capture aid: keep the same recorded source position and
		-- refresh the stamp locally for a few seconds so the screenshot lands
		-- while the marker is at full opacity.
		p:SetAttribute("VFTestHoldHurt", true)
		task.spawn(function()
			local from = c:GetAttribute("VFHitFrom")
			while p:GetAttribute("VFTestHoldHurt") and h.Parent do
				c:SetAttribute("VFHitFrom", from)
				c:SetAttribute("VFHitAt", workspace:GetServerTimeNow())
				task.wait(0.15)
			end
		end)
		res.held = true
		return res
	end
	run.Heartbeat:Wait()
end
return { timeout = true, health = h.Health }
"""

HOLD_STOP = UI + r"""
p:SetAttribute("VFTestHoldHurt", false)
local run = game:GetService("RunService")
for _ = 1, 95 do
	run.Heartbeat:Wait()
end
local aim = p.PlayerGui:FindFirstChild("VF_AimLayer")
local res: any = {}
for i = 1, 2 do
	local pv = aim and aim:FindFirstChild("HurtDirection" .. i)
	if pv then
		res["slot" .. i] = { visible = pv.Visible }
	end
end
return res
"""

DIE = UI + r"""
local run = game:GetService("RunService")
local ss = game:GetService("SoundService")
local seen = {}
local watching = true
task.spawn(function()
	while watching do
		for _, s in ipairs(ss:GetChildren()) do
			if s:IsA("Sound") and s.Name:sub(1, 3) == "VF_" then
				seen[s.Name] = true
			end
		end
		run.Heartbeat:Wait()
	end
end)
local function body()
	local c = p.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
local st = os.clock()
local deadAt = nil
while os.clock() - st < 75 do
	local h = body()
	if h and h.Health <= 0 then
		deadAt = os.clock()
		break
	end
	run.Heartbeat:Wait()
end
local deadSounds = {}
for k in seen do
	table.insert(deadSounds, k)
end
table.sort(deadSounds)
local respawnedAt = nil
if deadAt then
	local r0 = os.clock()
	while os.clock() - r0 < 14 do
		local h = body()
		if h and h.Health > 0 then
			respawnedAt = os.clock()
			break
		end
		run.Heartbeat:Wait()
	end
	for _ = 1, 45 do
		run.Heartbeat:Wait()
	end
end
watching = false
task.wait(0.1)
local names = {}
for k in seen do
	table.insert(names, k)
	end
table.sort(names)
local h = body()
return {
	died = deadAt ~= nil,
	deadAfter = if deadAt then string.format("%.1f", deadAt - st) else "timeout",
	respawned = respawnedAt ~= nil,
	respawnAfter = if respawnedAt then string.format("%.1f", respawnedAt - deadAt) else "none",
	health = h and h.Health or -1,
	soundsAtDeath = deadSounds,
	sounds = names,
}
"""


def main() -> int:
    out: dict = {}
    print("play:", mcp.set_play(True))
    time.sleep(9)
    out["deploy"] = json.loads(mcp.run(DEPLOY, "Client"))
    print("deploy:", out["deploy"])
    hit = json.loads(mcp.run(HIT, "Client"))
    out["hit"] = hit
    print("hit:", hit)
    if hit.get("held"):
        out["shot_ahead"] = Path(mcp.shot("hurt-ahead", D)).name
        # Synthetic bearing check for the picture only: 90 degrees to the right.
        out["synthetic_right"] = mcp.run(
            UI
            + r"""
local c = p.Character
local h = c:FindFirstChildOfClass("Humanoid")
local cam = workspace.CurrentCamera
local root = h.RootPart
p:SetAttribute("VFTestHoldHurt", false)
task.wait(0.1)
local side = cam.CFrame.RightVector * 20 + cam.CFrame.LookVector * 6
c:SetAttribute("VFHitFrom", root.Position + Vector3.new(side.X, 4, side.Z))
c:SetAttribute("VFHitAt", workspace:GetServerTimeNow())
task.wait(0.08)
local aim = p.PlayerGui:FindFirstChild("VF_AimLayer")
local res: any = {}
for i = 1, 2 do
	local pv = aim and aim:FindFirstChild("HurtDirection" .. i)
	if pv and pv.Visible then
		res.visibleSlot = i
		res.rotation = string.format("%.1f", pv.Rotation)
	end
end
p:SetAttribute("VFTestHoldSynthetic", true)
task.spawn(function()
	while p:GetAttribute("VFTestHoldSynthetic") and h.Parent do
		c:SetAttribute("VFHitFrom", root.Position + Vector3.new(side.X, 4, side.Z))
		c:SetAttribute("VFHitAt", workspace:GetServerTimeNow())
		task.wait(0.15)
	end
end)
return res
""",
            "Client",
        )
        print("synthetic:", out["synthetic_right"])
        out["shot_right"] = Path(mcp.shot("hurt-right-synthetic", D)).name
        out["hold_stop"] = json.loads(mcp.run("p:SetAttribute('VFTestHoldSynthetic', false)\n" + HOLD_STOP, "Client"))
        print("hold_stop:", out["hold_stop"])
        out["die"] = json.loads(mcp.run(DIE, "Client"))
        print("die:", out["die"])
    m = StudioMcp(MCP_BAT)
    try:
        sid = mcp.canonical(m)["id"]
        log = m.call("get_console_output", {"studio_id": sid})
        errs = [
            line
            for line in log.splitlines()
            if any(t in line for t in ("Stack Begin", "attempt to", "has no member", "is not a valid", "Infinite yield", "unexpected error"))
        ]
        (D / "session2-console-errors.txt").write_text("\n".join(errs[-40:]), encoding="utf-8")
        out["console_error_lines"] = len(errs)
        print("console error lines:", len(errs))
        for line in errs[-4:]:
            print("  ", line[:170])
    finally:
        m.close()
    print("stop:", mcp.set_play(False))
    (D / "hurt-death-check.json").write_text(json.dumps(out, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
