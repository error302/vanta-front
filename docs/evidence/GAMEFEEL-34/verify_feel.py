"""FEEL-PASS-34 Studio check: gameplay feedback and damage direction indicator.

Run from the repository root with canonical Studio in Edit. The script starts
solo Play, deploys Dead Harbor through the lobby, then measures real client
feedback: spawn cue, jump/land/sprint cues, reload seat camera tap at each
Reduce camera shake level, the damage direction marker, and death/respawn cues.
It stops Play again at the end.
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
local function humanoid()
	local c = p.Character
	return c and c:FindFirstChildOfClass("Humanoid"), c
end
"""

DEPLOY = UI + r"""
local ss = game:GetService("SoundService")
local menu = p:WaitForChild("PlayerGui"):WaitForChild("VF_Menu", 15)
local nav = menu:FindFirstChild("Nav_play", true)
if nav then click(nav) end
task.wait(0.4)
local deploy = menu:FindFirstChild("Btn_DEPLOY", true)
assert(deploy, "deploy button missing")
local heard = {}
local sampling = true
task.spawn(function()
	while sampling do
		for _, s in ipairs(ss:GetChildren()) do
			if s:IsA("Sound") and s.Name:sub(1, 3) == "VF_" then
				heard[s.Name] = true
			end
		end
		task.wait(0.025)
	end
end)
click(deploy)
local st = os.clock()
repeat
	task.wait(0.2)
	local h = humanoid()
until (p:GetAttribute("VFDeployReady") == "DeadHarbor" and h and h.Health > 0) or os.clock() - st > 25
task.wait(3.2)
sampling = false
task.wait(0.1)
local h = humanoid()
local names = {}
for k in heard do
	table.insert(names, k)
end
table.sort(names)
return {
	deploy = tostring(p:GetAttribute("VFDeployReady")),
	entry = tostring(p:GetAttribute("VFEntry")),
	health = h and h.Health or -1,
	mode = h and tostring(h:GetAttribute("VFMode")) or "none",
	charge = h and h:GetAttribute("VFCharge") or -1,
	sounds = names,
}
"""

MOVE = UI + r"""
local ss = game:GetService("SoundService")
local run = game:GetService("RunService")
local function watch(t: number): { [string]: boolean }
	local heard = {}
	local t0 = os.clock()
	while os.clock() - t0 < t do
		for _, s in ipairs(ss:GetChildren()) do
			if s:IsA("Sound") and s.Name:sub(1, 3) == "VF_" then
				heard[s.Name] = true
			end
		end
		run.Heartbeat:Wait()
	end
	return heard
end
local h = humanoid()
-- Jump: takeoff cue on the rise, landing cue on the way down.
local peakY, minY = 0, 0
local heard = {}
local done = false
task.spawn(function()
	heard = watch(1.6)
	done = true
end)
task.wait(0.05)
vi:SendKey(true, Enum.KeyCode.Space) task.wait(0.08) vi:SendKey(false, Enum.KeyCode.Space)
local t0 = os.clock()
local baseY = h.RootPart.Position.Y
local maxRise = 0
while os.clock() - t0 < 1.1 do
	peakY = math.max(peakY, h.RootPart.AssemblyLinearVelocity.Y)
	maxRise = math.max(maxRise, h.RootPart.Position.Y - baseY)
	run.Heartbeat:Wait()
end
while not done do
	run.Heartbeat:Wait()
end
local jumpSounds = {}
for k in heard do
	table.insert(jumpSounds, k)
end
table.sort(jumpSounds)
task.wait(0.3)
-- Sprint: hold forward and Shift, then release.
local sprintHeard = {}
local modes = {}
local done2 = false
task.spawn(function()
	sprintHeard = watch(2.0)
	done2 = true
end)
task.wait(0.05)
vi:SendKey(true, Enum.KeyCode.W)
task.wait(0.1)
vi:SendKey(true, Enum.KeyCode.LeftShift)
local t1 = os.clock()
while os.clock() - t1 < 1.5 do
	local m = tostring(h:GetAttribute("VFMode"))
	modes[m] = (modes[m] or 0) + 1
	run.Heartbeat:Wait()
end
vi:SendKey(false, Enum.KeyCode.LeftShift)
vi:SendKey(false, Enum.KeyCode.W)
while not done2 do
	run.Heartbeat:Wait()
end
local sprintSounds = {}
for k in sprintHeard do
	table.insert(sprintSounds, k)
end
table.sort(sprintSounds)
local modeCounts = {}
for k, v in modes do
	modeCounts[k] = v
end
task.wait(0.4)
return {
	jumpSounds = jumpSounds,
	peakJumpSpeed = string.format("%.1f", peakY),
	maxRise = string.format("%.1f", maxRise),
	sprintSounds = sprintSounds,
	modes = modeCounts,
}
"""

RELOAD = UI + r"""
local run = game:GetService("RunService")
local cam = workspace.CurrentCamera
local function pitch()
	local d = cam.CFrame.LookVector
	return math.deg(math.asin(math.clamp(d.Y, -1, 1)))
end
local v = cam.ViewportSize * 0.5
local h = humanoid()
local results = {}
local function shots(count: number)
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, true)
	task.wait(0.11 * count + 0.05)
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, false)
	task.wait(0.35)
end
shots(3)
task.wait(0.3)
for _, level in { "Off", "Low", "Full" } do
	local charge = h:GetAttribute("VFCharge")
	if charge == nil or charge >= (h:GetAttribute("VFCapacity") or 30) - 2 then
		shots(3)
	end
	p:SetAttribute("VFReduceShake", level)
	task.wait(0.3)
	local base = pitch()
	local minP = 0
	local minAt = 0
	vi:SendKey(true, Enum.KeyCode.R) task.wait(0.07) vi:SendKey(false, Enum.KeyCode.R)
	local started = os.clock()
	local refilling = false
	local reloadSeen = false
	while os.clock() - started < 5.0 do
		run.Heartbeat:Wait()
		local d = pitch() - base
		if d < minP then
			minP = d
			minAt = os.clock() - started
		end
		local r = h:GetAttribute("VFRefill")
		if r then
			refilling = true
			reloadSeen = true
		elseif refilling then
			break
		end
	end
	task.wait(0.35)
	table.insert(results, {
		level = level,
		reloadObserved = reloadSeen,
		minPitchDeg = string.format("%.3f", minP),
		minPitchAt = string.format("%.2f", minAt),
		seconds = string.format("%.2f", os.clock() - started),
		chargeAfter = h:GetAttribute("VFCharge"),
		pitchAfterDeg = string.format("%.3f", pitch() - base),
	})
end
p:SetAttribute("VFReduceShake", "Low")
task.wait(0.3)
return results
"""

HURT_WAIT = UI + r"""
local run = game:GetService("RunService")
local cam = workspace.CurrentCamera
local h = humanoid()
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
local deaths = 0
while os.clock() - st < 45 do
	if h.Health <= 0 then
		return { died = true, health = h.Health, seconds = string.format("%.1f", os.clock() - st) }
	end
	if not moved and os.clock() - st > 5 then
		moved = true
		vi:SendKey(true, Enum.KeyCode.W)
		task.wait(1.4)
		vi:SendKey(false, Enum.KeyCode.W)
	end
	local at = c:GetAttribute("VFHitAt")
	if at ~= lastAt then
		-- Let the next HUD update place the marker.
		task.wait(0.06)
		local from = c:GetAttribute("VFHitFrom")
		local root = h.RootPart
		local origin = if root then root.Position + Vector3.new(0, 1.5, 0) else cam.CFrame.Position
		local expect = bearing(cam.CFrame.LookVector, origin, from)
		local res: any = {
			health = h.Health,
			expectedRotation = string.format("%.1f", expect),
			look = tostring(cam.CFrame.LookVector),
			from = tostring(from),
			aimSize = aim and tostring(aim.AbsoluteSize) or "no aim layer",
		}
		for i = 1, 2 do
			local pv = aim and aim:FindFirstChild("HurtDirection" .. i)
			if pv then
				local arc = pv:FindFirstChild("Arc")
				local tip = pv:FindFirstChild("Tip")
				res["slot" .. i] = {
					visible = pv.Visible,
					rotation = string.format("%.1f", pv.Rotation),
					arcPos = arc and tostring(arc.Position) or "nil",
					arcT = arc and string.format("%.2f", arc.BackgroundTransparency) or "nil",
					tipT = tip and string.format("%.2f", tip.BackgroundTransparency) or "nil",
				}
			end
		end
		local edges = {}
		for i = 0, 3 do
			local e = aim and aim:FindFirstChild("ImpactEdge" .. i)
			if e then
				edges[i] = string.format("%.2f", e.BackgroundTransparency)
			end
		end
		res.edges = edges
		return res
	end
	run.Heartbeat:Wait()
end
return { timeout = true, health = h.Health, seconds = "45" }
"""

HURT_LATER = UI + r"""
local run = game:GetService("RunService")
local aim = p.PlayerGui:FindFirstChild("VF_AimLayer")
for _ = 1, 85 do
	run.Heartbeat:Wait()
end
local res: any = {}
for i = 1, 2 do
	local pv = aim and aim:FindFirstChild("HurtDirection" .. i)
	if pv then
		local arc = pv:FindFirstChild("Arc")
		res["slot" .. i] = {
			visible = pv.Visible,
			arcT = arc and string.format("%.2f", arc.BackgroundTransparency) or "nil",
		}
	end
end
local h = humanoid()
res.health = h and h.Health or -1
return res
"""

DEATH_WAIT = UI + r"""
local run = game:GetService("RunService")
local ss = game:GetService("SoundService")
local heard = {}
local watching = true
task.spawn(function()
	while watching do
		for _, s in ipairs(ss:GetChildren()) do
			if s:IsA("Sound") and s.Name:sub(1, 3) == "VF_" then
				heard[s.Name] = true
			end
		end
		run.Heartbeat:Wait()
	end
end)
local st = os.clock()
local deadAt = nil
local h, c = humanoid()
while os.clock() - st < 40 do
	h, c = humanoid()
	if h and h.Health <= 0 then
		deadAt = os.clock()
		break
	end
	run.Heartbeat:Wait()
end
local respawned = false
if deadAt then
	local r0 = os.clock()
	while os.clock() - r0 < 12 do
		h, c = humanoid()
		if h and h.Health > 0 then
			respawned = true
			break
		end
		run.Heartbeat:Wait()
	end
	for _ = 1, 40 do
		run.Heartbeat:Wait()
	end
end
watching = false
task.wait(0.1)
local names = {}
for k in heard do
	table.insert(names, k)
end
table.sort(names)
h = humanoid()
return {
	died = deadAt ~= nil,
	respawned = respawned,
	health = h and h.Health or -1,
	sounds = names,
	seconds = string.format("%.1f", os.clock() - st),
}
"""


def main() -> int:
    out: dict = {}
    m = StudioMcp(MCP_BAT)
    try:
        mcp.canonical(m)  # assert canonical studio present in Edit
    finally:
        m.close()
    print("play:", mcp.set_play(True))
    time.sleep(9)
    out["deploy"] = json.loads(mcp.run(DEPLOY, "Client"))
    print("deploy:", out["deploy"])
    out["move"] = json.loads(mcp.run(MOVE, "Client"))
    print("move:", out["move"])
    out["reload"] = json.loads(mcp.run(RELOAD, "Client"))
    print("reload:", out["reload"])
    hurt = json.loads(mcp.run(HURT_WAIT, "Client"))
    out["hurt"] = hurt
    print("hurt:", hurt)
    if hurt.get("slot1") or hurt.get("slot2"):
        out["hurt_shot"] = Path(mcp.shot("hurt-direction", D)).name
        out["hurt_later"] = json.loads(mcp.run(HURT_LATER, "Client"))
        print("hurt_later:", out["hurt_later"])
    if not hurt.get("died"):
        out["death"] = json.loads(mcp.run(DEATH_WAIT, "Client"))
        print("death:", out["death"])
    m = StudioMcp(MCP_BAT)
    try:
        sid = mcp.canonical(m)["id"]
        log = m.call("get_console_output", {"studio_id": sid})
        errs = [
            line
            for line in log.splitlines()
            if any(t in line for t in ("Stack Begin", "attempt to", "has no member", "is not a valid", "Infinite yield", "unexpected error"))
        ]
        (D / "session-console-errors.txt").write_text("\n".join(errs[-40:]), encoding="utf-8")
        out["console_error_lines"] = len(errs)
        out["console_errors_tail"] = errs[-6:]
        print("console error lines:", len(errs))
        for line in errs[-4:]:
            print("  ", line[:170])
    finally:
        m.close()
    print("stop:", mcp.set_play(False))
    (D / "feel-check.json").write_text(json.dumps(out, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
