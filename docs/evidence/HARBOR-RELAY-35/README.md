# HARBOR-RELAY-35 — solo Harbor Relay run, kit/HUD, FPS and TPS motion

29 December 2026. Status: **READY FOR REVIEW**. Verification and capture slice:
no source, test or config file changed. Canonical Studio, solo Dead Harbor on
place 85291622942077 (studio `c3101e6c-5fb6-496c-8c36-e0d476fe11ca`).

## Setup check

- Before editing: `sync_studio_mcp.py --identity-only` reported `canonical: true`,
  mode Edit. Rojo dry run: `150 mapped scripts, same=150`.
- After the session: Play stopped, studio back in Edit, Rojo dry run
  `same=150`, `--identity-only` canonical Edit.
- Offline: 57 Lune suites pass, 0 fail; `selene src tests` 0 errors (125 existing
  warnings); `stylua --check src tests` reports formatting diffs only in files
  carried by other authors' uncommitted work (FieldPrimaryVisual, CombatHUD,
  HarborDrop, CyberRig, …); no source file of this slice changed.

## Lobby and deploy

- `01-lobby.jpg`: DEAD HARBOR / SOLO RELAY tab, operator **ZERO**, kit
  **ARC-7 / SPARK**, DEPLOY button. Attributes: `VFOperator=op_zero`,
  primary `ar_01`, secondary `side_01`, utility `Smoke`, map `DeadHarbor`,
  mode `SOLO`, perspective `FPS`, `VFMenuOpen=true`.
- `02-deploy.jpg` and the deploy read: `VFDeployReady=DeadHarbor`, health 100,
  `VFWeapon=ar_01`, `VFSlot=Gun`, `VFCharge=30`, `VFCapacity=30`,
  `VFReserve=120`, `VFFrag=1`, `VFSmoke=1`, `VFUtility=Smoke`, root at
  (55, 3.6, 71). Relay pads found in the map: `Relay1` (55, 0, 17) QUAY,
  `Relay2` (0, 0, 0) EXCHANGE, `Relay3` (0, 0, −55) NORTH SHED;
  `RelayIndex=1`, `RelayLinkState=CLEAR`, `RelayDeadline` set at deploy.
- HUD in the frame: compass strip with stage name and relay marker
  ("1/3 AHEAD 54"), mission timer (01:30), minimap, 5-segment health bar,
  ARC-7 30/120, FRAG 1 `[G]`, SMOKE 1 `[B]`, NOVA guard with "ELIMINATE ONE
  GUARD / QUAY 07".

## First session: guard fire, death, timer, return to lobby

- Virtual sprint (W + LeftShift) reached 31.1 studs/s, `VFMode=Tactical`,
  root moved (55, 3.6, 71) → (55, 1.0, 19) beside the QUAY pad.
- The player had stood at the spawn in the open for about a minute while the
  script was written and died to NOVA's burst fire during the reach to the pad
  (`Health=0`); `RelayHold` stayed 0 with a dead player. `03-relay1.jpg` shows
  the QUAY edge at 00:13 with full health just before that.
- `RelayDeadline` ran out; `RelayResult` was not captured in that session, but
  the state 20 s later read `VFDeployReady=nil`, `VFMenuOpen=true`,
  `RelayIndex=1`, `RelayDeadline=0`, and `04-after-result.jpg` shows the lobby
  menu again (DEAD HARBOR / SOLO RELAY, ZERO, ARC-7 / SPARK).
- Note on the shared Studio: one earlier capture attempt recorded a 30 s deploy
  → NOVA hit → death sequence that none of this task's scripts sent (the
  attempt's snippet failed to compile before it could click DEPLOY). That
  recording was discarded; every artifact below comes from the runs at 07:50 to
  07:58.

## Winning solo relay run — `relay-run.mp4`, `relay-run-log.json`

Input: `VirtualInput` keyboard only (W/A/S/D, LeftShift, H, R, Q, V, Space) plus
`MouseButton1` at the viewport centre. **The camera heading never moved**
(north): `SendMousePosition` to centre + 240 px produced yaw 0.00° and pitch
0.00° with the cursor locked, and `VirtualInput` has no `SendMouseMovement`
member. Navigation used strafing on the fixed heading and aiming used strafe
feedback on the guard's `Torso` X against the camera X (W/S kept the guard
10–26 studs ahead). This is scripted virtual-keyboard steering, not mouse look.

| time | event |
| --- | --- |
| 1.06 s | deployed (`VFDeployReady=DeadHarbor`) |
| 2.8 s | on the QUAY pad, health 100, link state CLEAR |
| 7.0 s | QUAY linked, `RelayIndex=2`, 83.3 s left |
| 7.0–8.4 s | NOVA downed from the lane south of the pad: 10 shots, health 100 → 0, `VFRelayGunKill=true`, charge 30 → 20 |
| 11.4 s | corridor between the cargo rows (0.5, 21.9), health 100 |
| 12.0 s | on the EXCHANGE pad (−0.6, 1.9), health 86 |
| 16.2 s | EXCHANGE linked, `RelayIndex=3`, 74.0 s left, health 90 |
| 18.1 s | on the NORTH SHED pad (−0.6, −53.8), health 71, `VFRelayGunKill=true` |
| 22.0 s | **`RelayResult="ALL RELAYS ONLINE"`**, finish time 21.73 s, health 61.1, root (−0.6, 3.6, −54.4) |
| +7.5 s | back in the lobby: `VFDeployReady=nil`, `VFMenuOpen=true`, `RelayIndex=1`, `RelayDeadline=0` |

Clip frames (2224×864, 60 fps, 30 s cap, 28.7 MB):

- 5 s — FPS sprint down the QUAY lane, ARC-7 30/120, 01:27, "QUAY 1/3 AHEAD 54".
- 8 s — NOVA hit at the pad with muzzle flash and "+50 STREAK"; the QUAY link bar runs.
- 14 s — EXCHANGE approach, ARC-7 20/120.
- 20–23 s — NORTH SHED link bar, EXPOSED 21% → 15%.
- 26–29 s — "ALL ONLINE 21.7 s / NEXT RUN / 6s" result strip.

`10-result.jpg`: result overlay "ALL ONLINE 21.7 s / NEXT RUN / 6s", NEW BEST,
3 OF 3, "+50 RELAY CAPTURE", ARC-7 20/120, 3-segment health bar.
`11-lobby-return.jpg`: lobby after the result hold.

## Kit cycle and HUD in FPS — `12-hud-spark.jpg`, `13-hud-knife.jpg`, `14-hud-arc7.jpg`

Stow key `H` (action `Cycle`) through the server inventory:

- ARC-7 `ar_01/Gun 30/30` → `H` → **SPARK** `side_01/Gun 12/12`; 2 clicks → 10/12.
  `12-hud-spark.jpg`: pistol in hand, "12 / 48 SPARK", pistol icon, FRAG 1 / SMOKE 1.
- `H` → **EDGE** `Knife/Knife`, `VFStowed=true`, charge 0. `13-hud-knife.jpg`:
  blade in hand, "EDGE" label and knife icon.
- `H` → ARC-7 `30/30`; 2 clicks → 28/30. `14-hud-arc7.jpg`: ARC-7 28/120.
- `VFFrag=1`, `VFSmoke=1` stayed through the cycle.

## First person and third person motion — `fps-tps-motion.mp4`, `motion-check.json`

`15-tps-after-motion.jpg` (third person ZERO over the shoulder, ARC-7 28/117,
"1/3 BEHIND 61") and `16-fps-again.jpg` (first person again, same spot).

| | FPS (V off) | TPS (V) |
| --- | --- | --- |
| camera distance to root | 1.58 studs | 5.15 studs |
| walk (W, 0.7 s) | max 18.0, avg 17.1, modes Idle/Walk | max 18.0, avg 17.1, modes Idle/Walk |
| sprint (W + LeftShift, 1.0 s) | max 31.0, avg 29.3, Tactical | max 31.0, avg 24.8, Sprint/Tactical |
| jump while moving (Space) | rise 7.3 studs, air 0.50 s | rise 10.2 studs, air 0.28 s |
| fire 3 / 2 clicks | 30 → 27 | 30 → 28 |
| reload (R) | 1.51 s → 30 | not repeated |
| Q (Shoulder) | — | perspective stays TPS, camera distance 5.15 (side offset not measured) |
| V back | perspective FPS, camera distance 1.58 | — |

The motion test ended on top of the container stack at (55.1, 14.6, −42.7)
after two sprint-jumps (the game's mantle carries the player over the ledge),
health 73. The 25 s clip `fps-tps-motion.mp4` (21.4 MB) covers deploy, FPS
walk/sprint/jump, reload, the V switch, TPS walk/sprint/jump, fire, and the
return to FPS.

## Console

22 lines, 0 game script errors. Expected only: `DataStoreService:
StudioAccessToApisNotAllowed` / `[ProfileStore] load failed … VF_Profiles_v2`
and the pre-existing `rbxassetid://203785492` asset-type warning.

## Not verified in this slice

- Mouse-look and any real physical mouse/keyboard input (VirtualInput cannot
  rotate the locked camera here); human play feel and timing.
- Shoulder (Q) lateral offset in TPS.
- Touch, gamepad, two players, PvP relay, frame time / FPS.
- The "TIME EXPIRED" result banner itself (only the automatic return to the
  lobby after the timer ran out was observed).
- Priority 1 items listed as not observed in GAMEFEEL-34 (SpawnReady,
  HudPickup/Pickup triggers, live PvP start/result pop, live side/behind hit
  markers).

## Files

- `relay-run.mp4`, `relay-run.json`, `relay-run-log.json` — winning solo relay
  run and its state log.
- `fps-tps-motion.mp4`, `fps-tps-motion.json`, `motion-check.json` — FPS/TPS
  motion and kit measurements.
- `01-lobby.jpg`, `02-deploy.jpg`, `03-relay1.jpg`, `04-after-result.jpg`,
  `10-result.jpg`, `11-lobby-return.jpg`, `12-hud-spark.jpg`,
  `13-hud-knife.jpg`, `14-hud-arc7.jpg`, `15-tps-after-motion.jpg`,
  `16-fps-again.jpg` — still frames.
- Local scripts (not committed): `local-work/HARBOR-RELAY-35/run_relay.py`,
  `motion_test.py`.
