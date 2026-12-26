# RECOVERY-06 | READY FOR REVIEW

Private Studio solo Play on Windows, Medium, Deep Harbor on universe 10787650062 and place 85291622942077. This is an input and presentation iteration. Sustained pacing, hardware and owner acceptance remain IN PROGRESS. No assets, services, data, permissions, shooting rules, speed caps, map layout or publication changed.

## Tested build and safe recovery

Base 90f1968 on codex/harbor-gameplay with the inherited dirty tree and exactly the changes in ignored local-work/RECOVERY-06/owned.patch (SHA-256 AB7CA503896A6A12693D35893D7E36D529041E38A39F1EDE4BB568BCEE6EC7BE). The patch relative to the local start has 391 additions and 59 deletions across 15 files. The before/ directory preserves the starting sources, including the pre-existing edits. The studioA/ and studioC/ directories hold individual Studio backups. Verify with `git apply --reverse --check local-work/RECOVERY-06/owned.patch` before considering rollback. Never reset this shared tree.

Only reviewed changes that separate cleanly from existing work are staged. Local changes to TrainingView, MovementFX and Pulse depend on prior uncommitted work in the same lines. The combined tree is the tested build. Keep those working files and the ignored private patch. Do not assume the commit alone reproduces the capture. Preserve unrelated dirty work including the controls, HUD, map, server, tests and docs. See local-work/RECOVERY-06/status-before-commit.txt for the inventory.

## Changes

- Remove duplicate grounded keyboard interpolation. A hard reversal on the ground can only reduce velocity against the new input. It cannot launch the character, increase speed or change vertical velocity. Exclude slides, air, special actions, mantle and external overspeed. Ordinary native movement, server movement bounds and the controller and touch steering paths remain.
- Use a distance-based stride for the local body, camera, first-person arm movement and surface footsteps. Retain independent observer timing. Spring stance height and lateral weight, attenuate them through aim, and keep reduced motion available.
- Use one curve for shoulder distance and lateral position. Keep the close presentation until the helmet clears. Use native collision as the maximum camera distance. Bound a long frame's contribution to the transition. Rapid reversals preserve progress.
- Group opponent poses into one move per rendered batch. Preserve fractional timing for distant solves. Defer distant covered rigs, recheck cover every frame and retain close updates. Cull back-facing and out-of-range static surface text. At spawn an early check showed 221 enabled surfaces before and 105 after. Median scene draw calls did not materially drop on the short route. Rendering and presentation still account for substantial frame time.

## Real captures and measurements

Private files live in local-work/RECOVERY-06/. Original Studio captures are BeforeSix.mp4, Run06E.mp4 and CornerE.mp4. The corresponding real-time trims are Baseline06.mp4, Movement06.mp4 and Harbor06.mp4. All are 2224 by 864 with sound. The reported UI viewport was 1251 by 484. The exported clips keep every source timestamp within the trims after a constant offset, verified by ffprobe on 182, 244 and 343 frames. See video-check.txt. No smoothing, synthetic frames or replay speed changes. The *-slide.jpg and *-third.jpg pairs and checks.jpg compare matched frames. The slide still looks compact from the rear. No startup overlay obscured the route.

Studio VirtualInput sent gameplay controls. No camera writes, teleports, health changes or server overrides were used by the routes. See trials.json for scripts and movement-traces.json for the individual results. The original short route starts facing Quay. Walk W, hold Shift, tap C, hold aim and fire briefly, release, strafe A/D/A/D, backpedal, V, walk and sprint, tap Ctrl, come to rest, hold and release C, then V. The longer route uses native left and right arrow turns via Quay and Exchange to North Shed. Slide and aim overlapped. VFCharge fell from 30 to 27 before Slide ended in the final short recording. Footstep instance counts were 16 in first person and 5 in third person in that run. They verify emission only.

| Run | Frames | Median ms | p95 ms | Worst ms | >50 ms | Reversals ms |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| BeforeLive2, successful baseline without recorder | 321 | 22.9 | 26.5 | 32.6 | 0 | 71, 66, 64 |
| RouteE, without recorder | 333 | 21.7 | 25.7 | 32.8 | 0 | 38, 43, 40 |
| ConfirmE, without recorder | 329 | 22.1 | 24.5 | 28.0 | 0 | 49, 40, 40 |
| BeforeSix, recording | 176 | 43.5 | 51.6 | 59.2 | 19 | 89, 81, 74 |
| Run06E, recording | 241 | 30.9 | 36.7 | 44.5 | 0 | 58, 59, 56 |
| CornerE, recording | 350 | 30.7 | 36.2 | 46.8 | 0 | — |
| FreeE, corners without recorder | 515 | 20.8 | 22.9 | 26.5 | 0 | — |

RenderStepped deltas are distinct from the video frame rate. Reversal time is the interval from issuing a direction reversal to lateral velocity exceeding one stud per second the new way. This excludes physical device latency. The captured baseline ran under heavier competing load and later in the round. Enemy positions and system load vary. Do not ascribe the entire recorded difference to code. BeforeLive had a delayed Crouch instead of Slide. Intermediate corner tests had frames over 50 ms. Ten rapid V presses with two interrupted returns finished in FPS with no measured look rotation and a maximum 0.78 stud zoom step on RapidE. Pre-change TogglePre showed a 3.3 to 0.5 stud jump. The profiles are short samples, with no proof of a stable 16.7 ms frame budget.

## Checks and handoff

- `python scripts/studio/sync_studio_mcp.py --identity-only`, `.\Start-VantaRojo.ps1 -Check` and `python tests/test_canonical_workspace.py -q` passed. Rojo 7.7.1 on localhost 34872. Scoped dry checks matched all 15 scripts before final Play. Only compared paths were applied with backups when live source differed. Returned to lobby and stopped Play in Edit.
- `selene src/client/HarborQuality.luau src/client/ArenaPresentation.luau src/client/HarborOpponents.client.luau src/client/TrainingView.luau src/client/MovementFX.luau src/client/Footwork.luau src/client/CyberView.luau src/shared/ZeroMotion.luau tests/HarborQuality.spec.luau tests/zero.spec.luau src/client/Pulse.luau src/client/CameraPolicy.luau tests/camera.spec.luau src/client/ControlMath.luau tests/controls.spec.luau` covered all edited Luau with no errors or warnings in the final preflight.
- `lune run tests/<name>.spec.luau` passed for audio, camera, cursors, zero, HarborMath, slide_focus, weapon, inputs, motion, momentum, movement_reconcile, controls, ArcBuild, TrialArsenal, HarborMap, HarborEncounter, HarborOpponents, HarborOpponentsAdapter, HarborQuality, menu, MapBallot, recoveryPicker, ProfileSchema. See final-lune.txt.
- Studio profile load still reports HTTP 502, code 7, API access disabled. Leave it disabled. During one intermediate run VirtualInput rejected mouse deltas as cursor unlocked. The context recovered on pause/resume. Subsequent deploy checks confirmed LockCenter and an enabled training context. Synthetic mouse deltas remained unreliable even when lock was reported. Turns in the clips use keyboard input. Physical mouse turns and alt-tab recovery remain open.
- Next run the same inputs for a sustained session with a physical mouse and keyboard, then test a gamepad, phone, near-wall turns, natural respawns, a private pair and reconnect. Inspect long frames in MicroProfiler with recording off. Review the low pose and movement with the owner before touching the arsenal. No multiplayer or device pass is claimed.
