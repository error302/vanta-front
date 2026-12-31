#!/usr/bin/env python3
"""Click Don't Save on the measured Studio prompt. Does not write RECOVERY-02."""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, StudioMcp  # noqa: E402

GUI = "rplg_sabuiltin_Dialog.rbxm_Dialog_DataModel:Standalone,_PluginId:PlaceManagement,_Category:Panels,_ItemId:SavePlaceDialog"


def main() -> int:
    mcp = StudioMcp(MCP_BAT)
    try:
        raw = mcp.call("list_roblox_studios", {})
        data = json.loads(raw) if raw.strip().startswith("{") or raw.strip().startswith("[") else {}
        found = data if isinstance(data, list) else data.get("studios", [])
        sid = found[0]["id"]
        # Dialog capture is 700x204. If the plugin window is DPI-scaled, try half coords.
        for x, y in ((465, 155), (232, 78), (466, 156)):
            print(
                f"CLICK {x},{y}="
                + mcp.call(
                    "user_mouse_input",
                    {
                        "studio_id": sid,
                        "datamodel_type": "Edit",
                        "plugin_gui_id": GUI,
                        "actions": [{"action": "mouseButtonClick", "x": x, "y": y, "mouse_button": "left"}],
                    },
                )
            )
            time.sleep(1.2)
            after = mcp.call("list_roblox_studios", {})
            print("STUDIOS=" + after)
            if "RECOVERY-02" not in after:
                return 0
        return 1
    finally:
        mcp.close()


if __name__ == "__main__":
    raise SystemExit(main())
