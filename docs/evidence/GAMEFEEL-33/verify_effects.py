"""FEEL-PASS-33 Studio check: effect levels in real Dead Harbor gameplay.

Run from the repository root while canonical Studio is in Play. Step 1 sets both
settings back to Low through the real SETTINGS buttons, then deploys Dead Harbor
through the lobby DEPLOY button. Step 2 fires one ARC-7 burst per level and
measures muzzle flash, light, sparks and camera pitch.
"""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

D = Path(__file__).resolve().parent
ROOT = D.parents[2]
sys.path.insert(0, str(ROOT / "local-work" / "GAMEFEEL-33"))
import mcp  # noqa: E402

UI = r"""
local p = game.Players.LocalPlayer
local uis = game:GetService("UserInputService")
local menu = p:WaitForChild("PlayerGui"):WaitForChild("VF_Menu", 10)
local vi = uis:CreateVirtualInput()
vi.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
local function click(b)
	local v = b.AbsolutePosition + b.AbsoluteSize / 2
	vi:SendMousePosition(v) task.wait(0.06)
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, true) task.wait(0.06)
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, false) task.wait(0.35)
end
local function findRow(title)
	for _, d in ipairs(menu:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text == title then return d.Parent end
	end
end
"""

TO_LOW = UI + r"""
if not p:GetAttribute("VFMenuOpen") then return "menu closed" end
for _, title in { "Reduce camera shake", "Reduce flash" } do
	local card = findRow(title)
	if not card then return "row missing " .. title end
	local scroll = card:FindFirstAncestorWhichIsA("ScrollingFrame")
	if scroll then
		local rel = card.AbsolutePosition.Y - scroll.AbsolutePosition.Y + scroll.CanvasPosition.Y
		scroll.CanvasPosition = Vector2.new(0, math.clamp(rel - 90, 0, math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteSize.Y)))
		task.wait(0.2)
		card = findRow(title)
	end
	for _ = 1, 4 do
		local value = card:FindFirstChild("Value", true)
		if value and value.Text == "LOW" then break end
		local minus
		for _, c in ipairs(card:GetDescendants()) do
			if c:IsA("GuiButton") and c.Visible and c.Text == "-" then minus = c end
		end
		if not minus then break end
		click(minus)
		card = findRow(title)
	end
end
local nav = menu:FindFirstChild("Nav_play", true)
if nav then click(nav) end
task.wait(0.4)
local deploy = menu:FindFirstChild("Btn_DEPLOY", true)
assert(deploy, "deploy button missing")
click(deploy)
local st = os.clock()
repeat task.wait(0.25) until p:GetAttribute("VFDeployReady") == "DeadHarbor" and p.Character and p.Character:FindFirstChildOfClass("Humanoid") and p.Character:FindFirstChildOfClass("Humanoid").Health > 0 or os.clock() - st > 25
task.wait(1.5)
local h = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
return {
	shake = tostring(p:GetAttribute("VFReduceShake")),
	flash = tostring(p:GetAttribute("VFReduceFlash")),
	deploy = tostring(p:GetAttribute("VFDeployReady")),
	health = h and h.Health or -1,
	mode = h and tostring(h:GetAttribute("VFMode")) or "none",
	charge = h and h:GetAttribute("VFCharge") or -1,
	view = tostring(p:GetAttribute("VFMenuPerspective")),
	cameraType = workspace.CurrentCamera and workspace.CurrentCamera.CameraType.Name or "none",
	viewport = workspace.CurrentCamera and tostring(workspace.CurrentCamera.ViewportSize) or "none",
}
"""

BURST = r"""
local p = game.Players.LocalPlayer
local uis = game:GetService("UserInputService")
local vi = uis:CreateVirtualInput()
vi.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
local run = game:GetService("RunService")
local cam = workspace.CurrentCamera
local effects = workspace:WaitForChild("VF_PulseEffects", 5)
local flashPart = effects and effects:FindFirstChild("PulseMuzzleFlash")
local light = flashPart and flashPart:FindFirstChild("VF_MuzzleLight")
local sparks = {}
if effects then
	for _, c in ipairs(effects:GetChildren()) do
		if c.Name == "PulseSpark" then table.insert(sparks, c) end
	end
end
local function pitch()
	local d = cam.CFrame.LookVector
	return math.deg(math.asin(math.clamp(d.Y, -1, 1)))
end
local results = {}
local v = cam.ViewportSize * 0.5
for _, level in { "Off", "Low", "Full" } do
	p:SetAttribute("VFReduceShake", level)
	p:SetAttribute("VFReduceFlash", level)
	task.wait(0.6)
	local h = p.Character:FindFirstChildOfClass("Humanoid")
	local before = h:GetAttribute("VFCharge")
	local base = pitch()
	local samples = { flashFrames = 0, flashMinTransparency = 1, lightFrames = 0, lightMaxBrightness = 0, sparkFrames = 0, sparkMinTransparency = 1, peakPitch = 0, minPitch = 0 }
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, true)
	local t0 = os.clock()
	while os.clock() - t0 < 0.56 do
		run.Heartbeat:Wait()
		local pt = pitch() - base
		if flashPart then
			if flashPart.Transparency < 0.99 then samples.flashFrames += 1 end
			samples.flashMinTransparency = math.min(samples.flashMinTransparency, flashPart.Transparency)
		end
		if light and light.Enabled then
			samples.lightFrames += 1
			samples.lightMaxBrightness = math.max(samples.lightMaxBrightness, light.Brightness)
		end
		local any = false
		for _, s in ipairs(sparks) do
			if s.Transparency < 0.99 then any = true end
			samples.sparkMinTransparency = math.min(samples.sparkMinTransparency, s.Transparency)
			if s.Transparency > 0 and s.Transparency < 1 then end
		end
		if any then samples.sparkFrames += 1 end
		samples.peakPitch = math.max(samples.peakPitch, pt)
		samples.minPitch = math.min(samples.minPitch, pt)
	end
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, false)
	local release = os.clock()
	local atRelease = pitch() - base
	task.wait(0.5)
	local after = pitch() - base
	local charge = h:GetAttribute("VFCharge")
	table.insert(results, {
		level = level,
		shots = before - charge,
		flashFrames = samples.flashFrames,
		flashMinTransparency = string.format("%.2f", samples.flashMinTransparency),
		lightFrames = samples.lightFrames,
		lightMaxBrightness = string.format("%.2f", samples.lightMaxBrightness),
		sparkFrames = samples.sparkFrames,
		sparkMinTransparency = string.format("%.2f", samples.sparkMinTransparency),
		peakPitchDeg = string.format("%.3f", samples.peakPitch),
		pitchAtReleaseDeg = string.format("%.3f", atRelease),
		pitchAfterDeg = string.format("%.3f", after),
	})
end
p:SetAttribute("VFReduceShake", "Low")
p:SetAttribute("VFReduceFlash", "Low")
return results
"""


def main() -> int:
    out = {"to_low": mcp.run(TO_LOW, "Client")}
    print("to_low", out["to_low"])
    out["capture_deploy"] = Path(mcp.shot("deploy", D)).name
    time.sleep(1.0)
    out["burst"] = mcp.run(BURST, "Client")
    print("burst", out["burst"])
    out["server_attrs"] = mcp.run(
        "local p=game.Players:GetPlayers()[1] return {shake=tostring(p:GetAttribute('VFReduceShake')), flash=tostring(p:GetAttribute('VFReduceFlash'))}",
        "Server",
    )
    print("server_attrs", out["server_attrs"])
    (D / "effects-check.json").write_text(json.dumps(out, indent=2), encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
