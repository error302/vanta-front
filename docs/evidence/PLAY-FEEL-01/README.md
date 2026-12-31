# PLAY-FEEL-01 — first fight-feel slice

Status: READY FOR REVIEW (2026-12-24). One local spawn-to-death loop was played, the first movement/camera blocker was fixed, and Nova's first-contact burst was brought back to the encounter defaults. Two-client Dead Harbor, touch, and gamepad remain NOT RUN. No commit, publish, or live-place open.

## Build

- Branch: `codex/harbor-gameplay`
- HEAD: `f6e344a` plus the preserved dirty tree
- Place: local `places/ART-INTEGRATE-01-lobby-review.rbxl`
- Place SHA-256: `1F198097C7F9A2FC80E13A613A22E22A36CCB0EB72F8991D410766227A1E4F71`
- PlaceId 0. Live place `85291622942077` was not opened.
- The review file on disk was not saved after the source sync. Retests applied `ControlMath`, `TrainingView`, and `MovementConfig` into the open Edit session only.

## Baseline playtest

Commands:

```
python docs/evidence/PLAY-FEEL-01/studio_playtest.py
```

Observed at Studio default ~873x484:

| Step | Result |
|---|---|
| Lobby | Menu visible, DEPLOY clickable |
| Deploy | FPS ARC-7, health 100, FOV 80, ammo 30/120 |
| Hold W 0.8 s | Mode `Tactical`, speed 26, FOV 88, health 20 |
| Release W 150 ms / 700 ms | Planar speed ~0; stop residual from QUALITY-01 did not reproduce |
| ADS | Mode `Focus`, FOV 59, iron sights, Nova visible |
| Fire click during first life | Player died; ammo stayed 30 |
| Death / respawn | Health returned to 100 at spawn |
| Stand 8 s after respawn | Health stayed 100 |

Captures: `01_lobby.png` through `07_after_v.png`, `09_late_fight.png`. Console: `console.txt`.

First fight-feel blocker: holding W alone started tactical sprint after 0.125 s. The lobby tip still says hold Shift to sprint. Walk never appeared, the camera FOV pumped, and the rifle went to the sprint pose while Nova's 4-shot / 20-damage burst cut health from 100 to 20.

## Fix

Keyboard and gamepad now walk until Sprint is held. A full touch stick may still auto-run.

- `src/client/ControlMath.luau` — `wantsRun(sprintHeld, touchStick)`
- `src/client/TrainingView.luau` — tactical timer requires `wantsRun`
- `src/shared/MovementConfig.luau` — comment only
- `tests/controls.spec.luau` — four new checks; suite now 100

## Retest

```
python docs/evidence/PLAY-FEEL-01/studio_retest.py
python docs/evidence/PLAY-FEEL-01/studio_recapture.py
```

| Step | Result |
|---|---|
| Hold W 0.8 s | Mode `Walk`, speed 14, FOV 80, HUD `WALK` |
| Release W | Planar speed ~0 |
| Hold Shift+W 0.8 s | Mode `Tactical`, speed 26, FOV 88 |
| Fire after the fight | Ammo 30 → 29, health 24, player still alive |
| Unsynced disk place recapture | W still tactical 26, confirming the rbxl was not saved |
| Synced recapture | W walk 14, FOV 80, hip-fire rifle pose |

Valid visual proof: `15_synced_deploy.png`, `16_synced_walk.png`.  
`10_retest_walk.png`, `11_retest_sprint.png`, and `12_retest_fire.png` captured a black 3D view; the Luau state from that run is still valid. Use the synced recapture for the walk pose.

Logs: `studio-playtest.log`, `studio-retest.log`, `console-retest.txt`.

## Offline gates

- All `tests/*.spec.luau` suites passed, including `controls.spec.luau` 100
- `selene src`: 0 errors, 0 warnings, 0 parse errors
- StyLua clean on the four changed Luau files

## Nova first-contact lethality

Baseline Nova used a lane override of `burstShots = 4` and `damage = 20`. One burst removed 80 health. The shared encounter defaults are already `burstShots = 2` and `damage = 7`.

`src/shared/HarborPatrol.luau` now leaves Quay/NOVA on those defaults.

Headless adapter after the change:

- Quay AFK at spawn: 6 hits by 36 s, health 58 (was health 0)
- Quay pad hold: 10 hits by 16 s, health 30 (was health 0)
- Rush still draws fire during capture

Studio retest `python docs/evidence/PLAY-FEEL-01/studio_lethality.py`:

- Hold W 0.8 s: Walk 14, health 100
- 1.2 s after release: health 87, still alive

## Remaining fight-loop breaks

- PlaceId 0 Studio uses TrialArsenal ARC-7 capacity 30; `WeaponFeel.Capacity` remains 24.
- Console still prints `combat=false` even though Harbor opponents fire.
- ARC-7 hit marker / kill confirm was not isolated in this pass (`00 HITS` stayed on the HUD).
- Two-client Dead Harbor, physical keyboard confirmation beyond MCP injection, touch, and gamepad: NOT RUN.

## Next

Keep the walk gate and Nova encounter damage. Next: ARC-7 hit feedback, then a two-client Dead Harbor match. Do not save or publish the live place unless the owner asks.

## Rollback

Reverse only this pass's `ControlMath.wantsRun`, `TrainingView` sprint gate, `MovementConfig` comment, `controls.spec` checks, and the Nova `HarborPatrol` damage/burst override removal. Leave MENU-INTEGRATE-01 and ART-INTEGRATE-01 work in place.
