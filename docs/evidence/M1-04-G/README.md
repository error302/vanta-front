# M1-04-G · ARC-7 interruption recovery · READY FOR REVIEW

Baseline and rollback 246500a. Windows Studio solo, local file only. No new assets. This supersedes the desktop projection gap in M1-04-F for the scripted case below.

Run from the repository root with a fresh tag if the output exists.

    lune run tests/controls.spec.luau
    rojo build default.project.json -o places/M1-04-G-246500a.rbxl
    lune run tests/BuildDeviceCandidate.luau M1-04-G-246500a studio

68 baseline checks and 71 after the change. Local place Vanta-Studio-M1-04-G-246500a.rbxl SHA256 132497786A7EE54204ED416E7BEE491E8155F8FDA0C79D09816CF60B4E5C015B.

In an isolated copy only, add probe.client.luau as a LocalScript named VF_TestAim under StarterPlayerScripts. Start Play, then read PlayerScripts.VF_TestAim.Result on the client after five seconds. Stop Play and remove that script. This probe overrides held aim until it finishes and drives the production first-person render directly. Never ship it.

The initial MCP require created a second HUD and invalidated the first measurement. A fresh Play with the LocalScript had one VF_AimLayer. At 873 × 524 the layer origin was (0, −58). Subtract that origin from the dot center before comparing with viewport coordinates.

| Vertical FOV | Visible dot error px | FocusCenter error px | Center ray error px |
| --- | --- | --- | --- |
| 45 | 0 | 0.000275 | 0 |
| 55 | 0 | 0.000122 | 0 |
| 65 | 0 | 0.000122 | 0 |

The production pulse handler received a counting remote substitute. Cumulative sends were 0, 0, 0, 0, 1 for timestamp only, Mantle mode only, Roll, Dive and Idle in one frame. The valid call still fired immediately. This tests local dispatch and cooldown. No live shot or recoil amplitude measurement. Held aim recovery was checked by deterministic transitions only. Local Play stopped and removal of VF_TestAim verified.

Next check real Shift focus loss and mixed input per M1-02-C. In local Play hold Aim during mantle and equip, check one Focus recovery on the server, then release during the interruption and expect none. Repeat projection on notched landscape with normal controls and check unlocked TPS. Physical hardware and multiplayer remain open.
