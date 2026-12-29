"""FEEL-PASS-33 Studio check: the two new SETTINGS rows work with real virtual input.

Run from the repository root while canonical Studio is in Play (lobby menu open
or closed):

    python docs/evidence/GAMEFEEL-33/verify_settings.py

It opens SETTINGS with native virtual mouse input, steps "Reduce camera shake"
and "Reduce flash" through every level, reads the visible value label and the
player attribute after each press, checks the server copy, restores Low and
saves captures next to this script.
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

HELPERS = r"""
local p = game.Players.LocalPlayer
local uis = game:GetService("UserInputService")
local pg = p:WaitForChild("PlayerGui")
local menu = pg:WaitForChild("VF_Menu", 10)
local vi = uis:CreateVirtualInput()
vi.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
local log = {}
local function note(s) table.insert(log, s) end
local function click(b)
	vi:SendMousePosition(b.AbsolutePosition + b.AbsoluteSize / 2) task.wait(0.06)
	local v = b.AbsolutePosition + b.AbsoluteSize / 2
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, true) task.wait(0.06)
	vi:SendMouseButton(v, Enum.UserInputType.MouseButton1, false) task.wait(0.38)
end
local function findRow(title)
	for _, d in ipairs(menu:GetDescendants()) do
		if d:IsA("TextLabel") and d.Text == title then
			return d.Parent
		end
	end
end
local function readRow(title)
	local card = findRow(title)
	if not card then return nil end
	local scroll = card:FindFirstAncestorWhichIsA("ScrollingFrame")
	if scroll then
		local rel = card.AbsolutePosition.Y - scroll.AbsolutePosition.Y + scroll.CanvasPosition.Y
		local target = math.clamp(rel - 90, 0, math.max(0, scroll.AbsoluteCanvasSize.Y - scroll.AbsoluteSize.Y))
		if math.abs(scroll.CanvasPosition.Y - target) > 4 then
			scroll.CanvasPosition = Vector2.new(0, target)
			task.wait(0.2)
			card = findRow(title)
		end
	end
	local value = card:FindFirstChild("Value", true)
	local minus, plus
	for _, c in ipairs(card:GetDescendants()) do
		if c:IsA("GuiButton") and c.Visible then
			if c.Text == "-" then minus = c elseif c.Text == "+" then plus = c end
		end
	end
	return card, value, minus, plus
end
"""

ORDER = r"""
local order = {}
local menu = game.Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("VF_Menu", 10)
for i, d in ipairs(menu:GetDescendants()) do
	if d:IsA("TextLabel") and d.Text and string.find(d.Text, "Reduce", 1, true) then
		order[d.Text] = d.Parent.LayoutOrder
	end
end
"""

CYCLE = HELPERS + r"""
if not p:GetAttribute("VFMenuOpen") then
	note("menu closed at start")
end
local nav = menu:FindFirstChild("Nav_settings", true)
assert(nav, "settings tab missing")
click(nav)
task.wait(0.5)
local results = {}
for _, title in { "Reduce camera shake", "Reduce flash" } do
	local card = findRow(title)
	local entry = { title = title, steps = {} }
	if not card then
		entry.missing = true
	else
		local function record(label)
			local _, value, _, _ = readRow(title)
			table.insert(entry.steps, { action = label, shown = value and value.Text or "?", attr = tostring(p:GetAttribute(title == "Reduce flash" and "VFReduceFlash" or "VFReduceShake")) })
		end
		record("start")
		for i = 1, 2 do
			local _, _, minus = readRow(title)
			click(minus)
			record("minus" .. i)
		end
		for i = 1, 3 do
			local _, _, _, plus = readRow(title)
			click(plus)
			record("plus" .. i)
		end
	end
	table.insert(results, entry)
end
local motion = findRow("Reduce motion")
note("reduce motion row present=" .. tostring(motion ~= nil))
local old = findRow("Reduce flashes")
note("old Reduce flashes row present=" .. tostring(old ~= nil))
note("menu open=" .. tostring(p:GetAttribute("VFMenuOpen")))
return results
"""

RESTORE = HELPERS + r"""
local out = {}
for _, title in { "Reduce camera shake", "Reduce flash" } do
	for i = 1, 3 do
		local _, _, minus = readRow(title)
		if not minus then break end
		click(minus)
	end
	local _, value = readRow(title)
	table.insert(out, title .. "=" .. tostring(value and value.Text) .. " attr=" .. tostring(p:GetAttribute(title == "Reduce flash" and "VFReduceFlash" or "VFReduceShake")))
end
return table.concat(out, "; ")
"""

SERVER_READ = r"""
local p = game.Players:GetPlayers()[1]
local s = game.ServerScriptService:FindFirstChild("server", true)
return {
	shake = tostring(p:GetAttribute("VFReduceShake")),
	flash = tostring(p:GetAttribute("VFReduceFlash")),
	legacy = tostring(p:GetAttribute("VFReducedFlash")),
}
"""


def main() -> int:
    out: dict = {}
    out["cycle"] = mcp.run(CYCLE, "Client")
    out["capture_full"] = Path(mcp.shot("settings-full", D)).name
    out["server_after_full"] = mcp.run(SERVER_READ, "Server")
    out["restore"] = mcp.run(RESTORE, "Client")
    out["capture_low"] = Path(mcp.shot("settings-low", D)).name
    out["server_after_restore"] = mcp.run(SERVER_READ, "Server")
    out["client_final"] = mcp.run(
        "local p=game.Players.LocalPlayer return {shake=tostring(p:GetAttribute('VFReduceShake')), flash=tostring(p:GetAttribute('VFReduceFlash'))}",
        "Client",
    )
    (D / "settings-check.json").write_text(json.dumps(out, indent=2), encoding="utf-8")
    print(out["cycle"])
    print("server_after_full", out["server_after_full"])
    print("restore", out["restore"])
    print("server_after_restore", out["server_after_restore"])
    print("client_final", out["client_final"])
    print("captures", out["capture_full"], out["capture_low"])
    time.sleep(1)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
