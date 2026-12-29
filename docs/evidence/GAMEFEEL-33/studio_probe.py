"""Read-only runtime audit of the canonical VANTA FRONT Studio session.

Records the Studio mode, client and server LogService errors, a short frame-time
sample and one viewport capture. It never stops Play, edits source, saves or
publishes. Run from the repository root:

    python docs/evidence/GAMEFEEL-33/studio_probe.py [label]
"""

from __future__ import annotations

import base64
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "scripts" / "studio"))
from sync_studio_mcp import MCP_BAT, StudioMcp  # noqa: E402

D = Path(__file__).resolve().parent
LABEL = sys.argv[1] if len(sys.argv) > 1 else "live"

CLIENT_PROBE = r"""
local plr = game:GetService('Players').LocalPlayer
local log = game:GetService('LogService')
local h = log:GetLogHistory()
local errs, warns = {}, {}
for _, m in ipairs(h) do
	if m.messageType == Enum.MessageType.MessageError then
		table.insert(errs, m.message)
	elseif m.messageType == Enum.MessageType.MessageWarning then
		table.insert(warns, m.message)
	end
end
local run = game:GetService('RunService')
local frames = {}
local last = os.clock()
for _ = 1, 90 do
	run.Heartbeat:Wait()
	local now = os.clock()
	table.insert(frames, (now - last) * 1000)
	last = now
end
table.sort(frames)
local sum = 0
for _, v in ipairs(frames) do
	sum += v
end
local cam = workspace.CurrentCamera
return {
	player = plr.Name,
	errors = #errs,
	warnings = #warns,
	lastErr = errs[#errs] or '',
	lastWarn = warns[#warns] or '',
	meanMs = sum / #frames,
	p95Ms = frames[math.floor(#frames * 0.95)],
	worstMs = frames[#frames],
	deploy = tostring(plr:GetAttribute('VFDeployReady')),
	mode = tostring(plr:GetAttribute('VFMode')),
	menu = plr:GetAttribute('VFMenuOpen'),
	reduceShake = tostring(plr:GetAttribute('VFReduceShake')),
	reduceFlash = tostring(plr:GetAttribute('VFReduceFlash')),
	legacyReduceFlash = tostring(plr:GetAttribute('VFReducedFlash')),
	viewport = cam and tostring(cam.ViewportSize) or 'none',
}
"""

SERVER_PROBE = r"""
local log = game:GetService('LogService')
local h = log:GetLogHistory()
local errs = {}
for _, m in ipairs(h) do
	if m.messageType == Enum.MessageType.MessageError then
		table.insert(errs, m.message)
	end
end
local rs = game.ReplicatedStorage
local names = {}
for _, p in ipairs(game.Players:GetPlayers()) do
	table.insert(names, p.Name .. ':' .. tostring(p:GetAttribute('VFDeployReady')))
end
return {
	players = #names,
	who = table.concat(names, ','),
	errors = #errs,
	lastErr = errs[#errs] or '',
	phase = tostring(rs:GetAttribute('VFMatchPhase')),
	map = tostring(rs:GetAttribute('VFMap')),
	matchMode = tostring(rs:GetAttribute('VFMatchMode')),
	pvp = rs:GetAttribute('VFPvP'),
}
"""


def main() -> int:
    m = StudioMcp(MCP_BAT)
    entries = json.loads(m.call("list_roblox_studios", {}))["studios"]
    valid = [
        s
        for s in entries
        if s.get("placeId") == 85291622942077 and s.get("universeId") == 10787650062
    ]
    assert len(valid) == 1, entries
    studio = valid[0]
    sid = studio["id"]
    out = {"studio": {k: studio.get(k) for k in ("id", "name", "mode", "placeId", "universeId")}}
    if studio.get("mode") != "Play":
        out["note"] = "Studio is not in Play; client and server probes skipped."
    else:
        for name, code, model in (("client", CLIENT_PROBE, "Client"), ("server", SERVER_PROBE, "Server")):
            raw = m.call("execute_luau", {"studio_id": sid, "datamodel_type": model, "code": code})
            try:
                out[name] = json.loads(raw)
            except ValueError:
                out[name] = raw
    capture = m.request(
        "tools/call",
        {
            "name": "screen_capture",
            "arguments": {"studio_id": sid, "datamodel_type": "Client" if studio.get("mode") == "Play" else "Edit", "capture_id": f"gamefeel33_{LABEL}"},
        },
    )
    image = next((a for a in capture.get("content", []) if a.get("type") == "image"), None)
    if image:
        data = base64.b64decode(image["data"])
        suffix = ".png" if data.startswith(b"\x89PNG") else ".jpg"
        path = D / f"{LABEL}-studio{suffix}"
        path.write_bytes(data)
        out["capture"] = path.name
    else:
        out["capture"] = "unavailable: " + str(capture)[:200]
    (D / f"{LABEL}-runtime.json").write_text(json.dumps(out, indent=2), encoding="utf-8")
    print(json.dumps(out, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
