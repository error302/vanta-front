# MENU-09 | AAA polish and Studio verification pass

Date: 2026-12-19. Studio: `vanta front`, place 85291622942077, universe 10787650062,
Windows desktop, 873x484 game viewport. Base: `main` at `2857a5a` (another session's DH-03
and MAIN-01 commits) plus this pass's uncommitted work.

## Verified in Studio

| Area | Observation |
|---|---|
| Camera recoil (M1-04-E / CAM1) | Old build: 5-shot burst took pitch 4.12 -> 77.35 deg and left it at 77.35 after 2.2 s. Fixed build: 5 shots at a fixed aim left pitch at -2.22 before and after (0.00 deg drift). Shot feedback now comes from the weapon kick, flash, tracer and bloom only. |
| Rank display | Header badge renders at 873x484: procedural emblem, `LV 1`, `RECRUIT`, XP bar; profile line `ZERO / 0 CR` sits to its left with an 8 px gap. The `0 / 1000 XP` label shows on hover. |
| Menu layering | ControlDesk `HUD` launcher no longer draws over the menu wordmark. |
| Return to menu | Deployed Dead Harbor, killed the character: lobby menu reopened automatically and `VFDeployReady` cleared. |
| Map selector | PLAY lists Training Facility (`STAGED / PLAYABLE`, restart hint), Dead Harbor (`ACTIVE / SELECTED`), Sector Zero (`PLANNED / LOCKED`). |
| Settings | SETTINGS steppers show both `-` and `+` with aligned values. |
| Store | Empty state shows `CATALOG / COSMETICS`, `STORE CLOSED`, and the `0 APPROVED ITEMS` / `NO RANDOMIZED REWARDS` chips. |
| Intro branding | error302 hex `302` mark with red orbit, `error302` wordmark (red `302`), `STUDIOS` with red dashes, `PRESENTS / PROVISIONAL MARK`. |

## Frame pacing (preliminary, desktop Studio Play, full graphics)

300 frames while moving in Dead Harbor: avg 27.32 ms (~36 FPS), p50 24.74 ms,
p95 40.13 ms, p99 48.53 ms, worst 61.75 ms. Not an S22 or mobile claim; low-graphics
and device profiling remain open.

## Not run

- 750x381 and other device sizes; touch and controller focus.
- Multiplayer (two clients) and S22 thermals.
- Activating a staged map without restarting the Play session (runtime map switch is a
  documented limitation; see ADR-021).
- Full MENU-07 8-step checklist and MENU-08 footage.

## Offline gate

18 Lune specs pass (bootstrap 22, config 32, controls 87, HarborMap, HarborMath 369,
HarborOpponents 3x901, HarborRelay, inputs 16, MainMap 12, maps 52, menu 152, momentum,
motion 67, practice 10, rank 228, RelayTraversal, weapon 586, zero 20).
`selene src tests`: 0 errors, 0 warnings, 0 parse errors. `stylua --check src tests`: exit 0.
