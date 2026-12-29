# MAP-10 — Three-client deployment and combat on the Atlas24 warehouse and four revised arenas

Status: READY FOR REVIEW (2026-12-22). Offline gates recorded below; Studio runtime, device and performance gates are NOT RUN because no connected Studio session was available in this environment.

## Recorded metadata

| Field | Value |
|---|---|
| Build tag | Atlas24 |
| Commit | 5cb7464 (branch `codex/harbor-gameplay`); pre-commit base 06e2f21; working tree dirty (preserved owner edits, see below) |
| Studio version | NOT RUN (no connected Studio session in this environment) |
| OS | Windows (this session) |
| Device | Studio desktop (NOT RUN) |
| Input | keyboard/mouse (NOT RUN: touch and gamepad) |
| Graphics | NOT RUN (Studio session required) |
| Participant count | 3 (planned for the session loop) |

## Baseline and preserved edits

Dirty state at start (preserved, not reverted):

- Modified: `src/client/ControlDesk.luau`, `src/client/HarborHorizon.luau`, `src/client/TrainingView.luau`, `src/client/menu/LobbyStage.luau`, `src/client/menu/MenuApp.luau`, `src/client/menu/Screens.luau`, `src/shared/MenuState.luau`, `tests/menu.spec.luau`
- Untracked before this run: `src/client/CameraPolicy.luau`, `tests/camera.spec.luau`, `tests/cursors.spec.luau`
- Edited in this run: `tests/inputs.spec.luau` (Lobby13 reproduction checks)

This run created commit `5cb7464` for the documentation and test paths only. The pre-existing owner edits remain uncommitted in the working tree. No push, upload, publication or credential use.

## Build (tag Atlas24)

Commands (PowerShell, repository root), first failure stops the pipeline:

~~~powershell
$tag = 'Atlas24'
rojo build default.project.json -o "places/$tag.rbxl"
lune run tests/BuildHarbor.luau $tag
lune run tests/BuildMapReview.luau $tag
foreach ($test in Get-ChildItem tests -Filter '*.spec.luau') { lune run $test.FullName $tag }
selene src
stylua --check src
git diff --check
~~~

Console outputs (logs in this folder):

- `build-rojo.log`: `Building project 'VANTA FRONT'` / `Built project to Atlas24.rbxl`
- `build-harbor.log`: `Baked inert details 1308` / `Studio only places/DeadHarbor-Atlas24.rbxl 66 map objects`
- `build-mapreview.log`: `places/MapReview-Atlas24.rbxl`
- `specs-atlas24.log`: one `=== <file>` section per `tests/*.spec.luau`
- `selene.log`: `0 errors`, `0 warnings`, `0 parse errors`
- `stylua.log`: `stylua --check src`: exit 0, no output (clean)
- `git-diff-check.log`: only pre-existing LF/CRLF warnings on dirty files

Artifacts: `places/Atlas24.rbxl`, `places/DeadHarbor-Atlas24.rbxl` (gameplay, harbor baked), `places/MapReview-Atlas24.rbxl` (gallery, gameplay scripts disabled).

## Offline gate results

- rojo build: exit 0
- BuildHarbor: exit 0 (1308 inert details, 66 map objects)
- BuildMapReview: exit 0
- All `tests/*.spec.luau` exit 0 (see `specs-atlas24.log` for per-suite output). Notable counts: audio 268, bootstrap 22, camera 17, config 32, controls 96, cursors 16, HarborMath 369, HarborQuality 111, inputs 77 (69 pre-existing + 8 Lobby13 reproduction checks added in this run), menu 172, rank 228, weapon 1141, zero 394, match 43, maps 52, fieldKit, momentum, motion 67, movement_reconcile 44, practice 10, RelayTraversal, HarborMap, HarborOpponents, HarborOpponentsAdapter, duel, Modes, practiceArena, ArcBuild.
- `HarborMap`, `HarborOpponents`, `HarborOpponentsAdapter`, `RelayTraversal` rerun against the Atlas24 bake: pass (Quay/Exchange/North Shed routes intact).
- ArenaArt: all five maps report tier part counts (DeadHarbor 50/191/603/629, Gridshift 83/620/1470/1826, SectorZero 58/581/1395/1711, TheGrid 61/579/1489/1649, BlackoutPier 77/577/1337/1855).
- selene: 0 errors, 0 warnings, 0 parse errors
- stylua --check src: clean
- git diff --check: clean (exit 0) apart from pre-existing line-ending warnings on dirty files

## Scenario matrix

Columns: # | Scenario | Build | Map | Mode | Side | Participants | Device | Preset | Expected | Actual | Evidence | Status

| # | Scenario | Build | Map | Mode | Side | Participants | Device | Preset | Expected | Actual | Evidence | Status |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| O1 | rojo build | Atlas24 | all | offline | - | - | - | - | exit 0 | exit 0 | build-rojo.log | PASS |
| O2 | Harbor bake | Atlas24 | DeadHarbor | offline | - | - | - | - | 1308 inert details, 66 map objects | same | build-harbor.log | PASS |
| O3 | Gallery bake | Atlas24 | all | offline | - | - | - | - | MapReview-Atlas24.rbxl | same | build-mapreview.log | PASS |
| O4 | All Lune specs | Atlas24 | all | offline | - | - | - | - | all exit 0 | all exit 0 | specs-atlas24.log | PASS |
| O5 | Selene | Atlas24 | src | offline | - | - | - | - | 0 errors/0 warnings/0 parse errors | same | selene.log | PASS |
| O6 | StyLua | Atlas24 | src | offline | - | - | - | - | clean | clean | stylua.log | PASS |
| O7 | git diff --check | Atlas24 | repo | offline | - | - | - | - | clean | only pre-existing LF/CRLF warnings | git-diff-check.log | PASS |
| S1 | Queue flow (A: Kill Confirmed, Wait for Player, cancel, wait again) | Atlas24 | DeadHarbor | Kill Confirmed | A | 1 | Studio desktop | - | VFQueue idle→queued→idle→queued; VFDeployReady nil until admission | NOT RUN | - | NOT RUN |
| S2 | B joins wait; C deploys once Active; one arena and one countdown; no duplicate spawn/HUD; clients match server | Atlas24 | DeadHarbor | Kill Confirmed | A,B,C | 3 | Studio desktop | - | one arena, one countdown, consistent attributes | NOT RUN | - | NOT RUN |
| S3 | Rotation entry via local test server command bar (e.g. BlackoutPier) | Atlas24 | rotation target | - | all | 3 | Studio desktop | - | next arena for QA | NOT RUN | - | NOT RUN |
| S4 | First deployed player drives startMatch; compare VFRotationMap, VFMatchMode, VFMatchPhase, VFPvP, workspace.VF_Arena.MapId, VFTeam, VFDeployReady, VFQueue; loading title/active field/HUD agree; solo always Dead Harbor | Atlas24 | rotation target | rotation mode | first player | 3 | Studio desktop | - | consistent attributes on server and all clients | NOT RUN | - | NOT RUN |
| S5 | One enemy tag and deny one teammate tag; scoreboard and streak deltas on server and clients | Atlas24 | all arenas | TDM | A/B | 3 | Studio desktop | - | one enemy tag, no teammate tag, deltas match | NOT RUN | - | NOT RUN |
| S6 | F2 → Leave Match → Stay; no roster or round change; A repeats and confirms Return to Lobby | Atlas24 | all arenas | - | A | 3 | Studio desktop | - | no roster or round change | NOT RUN | - | NOT RUN |
| S7 | B and C stay in the same arena, keep score and timer, can still damage each other; departure from smaller and larger teams | Atlas24 | all arenas | TDM | B,C | 3 | Studio desktop | - | two players remain, arena and match unchanged | NOT RUN | - | NOT RUN |
| S8 | Rejoin A without restart; repeat three times | Atlas24 | all arenas | TDM | A | 3 | Studio desktop | - | rejoin keeps one spawn/HUD, no duplicates | NOT RUN | - | NOT RUN |
| S9 | Full TDM round to 75 points or eight minutes; result phase, scoreboard, automatic return after ten seconds, changed VFRotationMap and Play Again | Atlas24 | all arenas | TDM | all | 3 | Studio desktop | - | natural result, next map rotation | NOT RUN | - | NOT RUN |
| S10 | A rejoins from the same lobby; exactly one VF_Menu and no stale VF_Deploy or VF_Pause; menu music instances, camera ownership and input bindings before and after | Atlas24 | all arenas | - | all | 3 | Studio desktop | - | one VF_Menu, clean lifecycle | NOT RUN | - | NOT RUN |
| S11 | Disconnect: one player queued; mid-round disconnect; server rejection during Results; interrupted loading with Studio network emulation; restore previous network settings | Atlas24 | all arenas | - | all | 3 | Studio desktop + emulator | - | safe recovery, no duplicated score | NOT RUN | - | NOT RUN |
| D1 | DeadHarbor route (west from (-68,37) through (-79,37) to (-89,37), reverse, cross Quay at (55,17)); solo opponent routes | Atlas24 | DeadHarbor | - | both sides | 1+ | Studio desktop | - | routes pass, no snags on stacks/cargo, bots do not track through cargo, rain not under header | NOT RUN | - | NOT RUN |
| D2 | Gridshift route (x=22 from z=34 to -23, cut through center, outer bypass at (59,29)); repeat rotated 180 degrees | Atlas24 | Gridshift | - | both sides | 1+ | Studio desktop | - | routes pass, no rack-end collision or glow swallowing silhouettes | NOT RUN | - | NOT RUN |
| D3 | SectorZero (enter (32,15), cross (40,0), exit (48,-15); side exits (26,10) and (54,-10); opposite bunker with negated coordinates) | Atlas24 | SectorZero | - | both sides | 1+ | Studio desktop | - | indoor routes pass, no wall penetration or blind spawn visible from opposing flank | NOT RUN | - | NOT RUN |
| D4 | TheGrid (cross beneath the train at (0,0), pass the piers via (10,0) and (30,0), outside pavement at (50,27)) | Atlas24 | TheGrid | - | both sides | 1+ | Studio desktop | - | routes pass, train art does not block shots below | NOT RUN | - | NOT RUN |
| D5 | BlackoutPier (from either spawn go through x=±30 at z=±36, connect at x=±34,z=0, return via x=±17,z=±17; all ten doors) | Atlas24 | BlackoutPier | - | both sides | 1+ | Studio desktop | - | all ten doors pass, no solid lintel/roof radar block, no hits through partition | NOT RUN | - | NOT RUN |
| P1-1 | Lobby13 reproduction in the offline harness: pulse held, VF_Pause + VFMenuOpen before respawn; no movement or shot holds while paused | Atlas24 | all | offline | - | - | - | no holds while paused | no holds while paused (77 inputs checks pass) | same | specs-atlas24.log | PASS |
| P1-2 | Repeat P1-1 on touch and gamepad | Atlas24 | all | offline | - | - | - | no movement or shot holds | NOT RUN | - | - | NOT RUN |
| P1-3 | Actual phone in landscape and physical controller if available; seven tabs, operator equip, selector scroll, cancellation, reload, fire, pause focus, score legibility, minimap; Low and High from the same angle; frame times and memory after warmup and after three returns | NOT RUN | all | offline | - | - | physical device / emulation | pass criteria per task | NOT RUN | - | NOT RUN |

## Offline-only evidence for the input guard

`tests/inputs.spec.luau` gained the Lobby13 reproduction checks: pulse held before death, then `paused = true` with `menuChanged:Fire()` (VF_Pause present and VFMenuOpen true), Sprint and Pulse action presses while paused must not register holds, input restored after Stay with no held shot replay, then fire once and sprint. The suite reports 77 checks passed. These checks encode the input-context part of the Lobby13 reproduction: the action edge in `src/client/Inputs.luau` already rejects presses while the input context is disabled, so the checks pass and lock the behavior in. The pause/camera runtime behavior still requires a Studio session.

## Not run and blockers

- Studio runtime scenarios S1–S11, D1–D5, P1-2, P1-3: NOT RUN. No connected Studio session, no physical phone or controller, no profiler access in this environment.
- Exact reproduction actions are in the task's MAP-10 definition and docs/ATLAS22_AGENT_HANDOFF.md; open `places/DeadHarbor-Atlas24.rbxl` in Studio, start Server & Clients with three players A, B and C (keep C in Play initially), and follow the scenario matrix rows.

## Next step

Open `places/DeadHarbor-Atlas24.rbxl` in Studio, start Server & Clients with three players, run scenario rows S1–S11 in order, then D1–D5 and P1 on touch/gamepad. Offline build tag for the next rebuild: substitute a fresh tag (the bake scripts reject existing files).
