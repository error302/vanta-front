#!/usr/bin/env python3
"""LOBBY-03 Play verification on the open PlaceId 0 review session. Does not save."""

from __future__ import annotations

import base64
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, McpError, StudioMcp  # noqa: E402

LIVE_PLACE = 85291622942077
EVIDENCE = Path(__file__).resolve().parent
LOG = EVIDENCE / "studio-verify.log"


class ReviewMcp(StudioMcp):
    def call_raw(self, name: str, arguments: dict, timeout: float = 120.0) -> dict:
        result = self.request("tools/call", {"name": name, "arguments": arguments}, timeout=timeout)
        if result.get("isError"):
            content = result.get("content") or []
            text = " ".join(c.get("text", "") for c in content if isinstance(c, dict))
            raise McpError(f"{name} failed: {text[:1500]}")
        return result


def save_capture(result: dict, dest: Path) -> str:
    for item in result.get("content") or []:
        if isinstance(item, dict) and item.get("type") == "image" and item.get("data"):
            dest.write_bytes(base64.b64decode(item["data"]))
            return f"saved {dest.name} ({dest.stat().st_size} bytes)"
    return f"no image for {dest.name}"


def studios(mcp: ReviewMcp) -> list[dict]:
    raw = mcp.call("list_roblox_studios", {})
    data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
    return data if isinstance(data, list) else data.get("studios", [])


def click_path(mcp: ReviewMcp, studio_id: str, path: str) -> str:
    return mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "instance_path": path, "mouse_button": "left"}],
        },
    )


def focus_view(mcp: ReviewMcp, studio_id: str) -> None:
    mcp.call(
        "user_mouse_input",
        {
            "studio_id": studio_id,
            "datamodel_type": "Client",
            "actions": [{"action": "mouseButtonClick", "x": 436, "y": 240, "mouse_button": "left"}],
        },
    )


PROBE = r"""
local cam = workspace.CurrentCamera
local gui = game.Players.LocalPlayer.PlayerGui:FindFirstChild("VF_Menu")
local root = gui and gui:FindFirstChild("Root")
local topBar = root and root:FindFirstChild("TopBar")
local nav = root and root:FindFirstChild("Nav")
local brand = topBar and topBar:FindFirstChild("BrandMark")
local credit = root and root:FindFirstChild("StudioCredit")
local stage = workspace:FindFirstChild("VF_LobbyStage")
local zero = stage and stage:FindFirstChild("HumanZeroPreview")
local user = game:GetService("UserInputService")
local inset = game:GetService("GuiService"):GetGuiInset()
local rows = {}
table.insert(rows, "viewport=" .. tostring(cam and cam.ViewportSize))
table.insert(rows, "menuOpen=" .. tostring(game.Players.LocalPlayer:GetAttribute("VFMenuOpen")))
table.insert(rows, "deploy=" .. tostring(game.Players.LocalPlayer:GetAttribute("VFDeployReady")))
table.insert(rows, string.format("mouseIcon=%s behavior=%s", tostring(user.MouseIconEnabled), tostring(user.MouseBehavior)))
table.insert(rows, "guiInset=" .. tostring(inset))
if brand and brand:IsA("ImageLabel") then
  table.insert(rows, string.format("brand content=%s children=%d", tostring(brand.ImageContent), #brand:GetChildren()))
end
if credit then
  local deck = credit:FindFirstChild("StudioDeck", true)
  local procedural = credit:FindFirstChild("Monogram", true)
  table.insert(rows, string.format("studioCredit vis=%s deck=%s procedural=%s", tostring(credit.Visible), tostring(deck ~= nil), tostring(procedural ~= nil)))
end
local navBottomGui = 0
if topBar and topBar:IsA("GuiObject") then
  navBottomGui = math.max(navBottomGui, topBar.AbsolutePosition.Y + topBar.AbsoluteSize.Y)
end
if nav and nav:IsA("GuiObject") then
  navBottomGui = math.max(navBottomGui, nav.AbsolutePosition.Y + nav.AbsoluteSize.Y)
end
local navBottomView = navBottomGui + inset.Y
table.insert(rows, string.format("navBottomGui=%.1f navBottomView=%.1f", navBottomGui, navBottomView))
if cam and zero then
  local highest = -math.huge
  local hx, hy = 0, 0
  local lowest = math.huge
  local lx, ly = 0, 0
  for _, item in zero:GetDescendants() do
    if item:IsA("MeshPart") and item.Transparency < 0.95 then
      local sx, sy, sz = item.Size.X * 0.5, item.Size.Y * 0.5, item.Size.Z * 0.5
      for _, ox in { -sx, sx } do
        for _, oy in { -sy, sy } do
          for _, oz in { -sz, sz } do
            local world = item.CFrame:PointToWorldSpace(Vector3.new(ox, oy, oz))
            local screen = cam:WorldToViewportPoint(world)
            if world.Y > highest then
              highest = world.Y
              hx, hy = screen.X, screen.Y
            end
            if world.Y < lowest then
              lowest = world.Y
              lx, ly = screen.X, screen.Y
            end
          end
        end
      end
    end
  end
  table.insert(rows, string.format("helmTop screen=%.1f,%.1f gap=%.1f", hx, hy, hy - navBottomView))
  table.insert(rows, string.format("sole screen=%.1f,%.1f worldY=%.3f", lx, ly, lowest))
  table.insert(rows, "zeroLook=" .. tostring(zero:GetPivot().LookVector))
  table.insert(rows, "deckY=" .. tostring(stage:GetAttribute("DeckY")))
end
local back = root and root:FindFirstChild("Back", true)
if back and back:IsA("GuiObject") then
  table.insert(rows, string.format("back vis=%s abs=%s size=%s", tostring(back.Visible), tostring(back.AbsolutePosition), tostring(back.AbsoluteSize)))
end
return table.concat(rows, "\n")
"""


def capture(mcp: ReviewMcp, studio_id: str, capture_id: str, dest: Path) -> str:
    focus_view(mcp, studio_id)
    time.sleep(0.35)
    raw = mcp.call_raw(
        "screen_capture",
        {"studio_id": studio_id, "datamodel_type": "Client", "capture_id": capture_id},
    )
    return save_capture(raw, dest)


def main() -> int:
    lines: list[str] = []

    def log(msg: str) -> None:
        print(msg, flush=True)
        lines.append(msg)

    mcp = ReviewMcp(MCP_BAT)
    started = False
    try:
        found = studios(mcp)
        log("STUDIOS=" + json.dumps(found))
        local = None
        for entry in found:
            if entry.get("placeId") == LIVE_PLACE:
                raise McpError("live place is open; aborting")
            if "RECOVERY-02" in json.dumps(entry) or "LOBBY-03" in json.dumps(entry):
                local = entry
        if not local:
            raise McpError("review studio not listed")
        studio_id = local["id"]
        ident = mcp.call(
            "execute_luau",
            {
                "code": 'return string.format("placeId=%s name=%s", tostring(game.PlaceId), tostring(game.Name))',
                "datamodel_type": "Edit",
                "studio_id": studio_id,
            },
        )
        log("IDENTITY=" + ident)
        if "placeId=0" not in ident:
            raise McpError("PlaceId is not 0")
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": True}, timeout=180)
        started = True
        time.sleep(12)
        log("LOBBY_PROBE=\n" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        log(capture(mcp, studio_id, "lobby03_play", EVIDENCE / "01_lobby.png"))
        for dest, shot in (("operators", "02_operators.png"), ("settings", "03_settings.png")):
            log(dest.upper() + "=" + click_path(mcp, studio_id, f"LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_{dest}"))
            time.sleep(1.2)
            log(dest.upper() + "_PROBE=\n" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
            log(capture(mcp, studio_id, "lobby03_" + dest, EVIDENCE / shot))
        log("BACK=" + click_path(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.ScreenScroll.Header.Back"))
        time.sleep(0.8)
        # Settings header name may differ; fall back to PLAY tab.
        log("PLAYTAB=" + click_path(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Nav.Nav_play"))
        time.sleep(1.0)
        log(capture(mcp, studio_id, "lobby03_play_return_tab", EVIDENCE / "04_play_after_tabs.png"))
        log("DEPLOY=" + click_path(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Menu.Root.Content.Btn_DEPLOY"))
        time.sleep(8)
        log("DEPLOYED_PROBE=\n" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        log(capture(mcp, studio_id, "lobby03_deployed", EVIDENCE / "05_deployed.png"))
        mcp.call(
            "user_keyboard_input",
            {
                "studio_id": studio_id,
                "datamodel_type": "Client",
                "actions": [{"action": "keyPress", "key_code": "F2"}, {"action": "wait", "wait_time_ms": 700}],
            },
        )
        time.sleep(0.8)
        log(capture(mcp, studio_id, "lobby03_pause", EVIDENCE / "06_pause.png"))
        # Prefer the visible return control if present.
        returned = False
        for path in (
            "LocalPlayer.PlayerGui.VF_Pause.Frame.Frame.Leave",
            "LocalPlayer.PlayerGui.VF_Pause.Leave",
        ):
            try:
                log("LEAVE_TRY " + path + "=" + click_path(mcp, studio_id, path))
                returned = True
                break
            except McpError as error:
                log("LEAVE_MISS " + path + " " + str(error)[:200])
        if not returned:
            log("LEAVE_FALLBACK search")
        time.sleep(0.6)
        log(capture(mcp, studio_id, "lobby03_leave_confirm", EVIDENCE / "07_leave_confirm.png"))
        try:
            log("RETURN=" + click_path(mcp, studio_id, "LocalPlayer.PlayerGui.VF_Pause.Frame.Frame.Leave"))
        except McpError as error:
            log("RETURN_MISS=" + str(error)[:200])
        time.sleep(4)
        log("RETURN_PROBE=\n" + mcp.call("execute_luau", {"code": PROBE, "datamodel_type": "Client", "studio_id": studio_id}))
        log(capture(mcp, studio_id, "lobby03_return", EVIDENCE / "08_return_lobby.png"))
        mcp.call("start_stop_play", {"studio_id": studio_id, "is_start": False}, timeout=120)
        started = False
        log("PLAY_STOPPED_NO_SAVE")
    except Exception as error:
        log("ERROR=" + str(error))
        if started:
            try:
                mcp.call("start_stop_play", {"studio_id": local["id"], "is_start": False}, timeout=120)
            except Exception:
                pass
        LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
        mcp.close()
        return 1
    LOG.write_text("\n".join(lines) + "\n", encoding="utf-8")
    mcp.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
