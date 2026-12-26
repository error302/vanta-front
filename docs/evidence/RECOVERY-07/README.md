# RECOVERY-07 | READY FOR REVIEW

Tested the working tree based on 1b17e83 with inherited edits in Windows Studio solo Play on Deep Harbor, universe 10787650062, place 85291622942077. Rojo 7.7.1 on localhost port 34872 matched the 18 checked scripts before the final run. Studio was returned to Edit.

## Changes

A quick slide release used to carry the player into the slow crouch exit. Inputs now distinguishes a tap from a hold. Motion retains momentum only on eligible slides and TrainingSession keeps the authority over entry, duration and speed. Fractional scheduling credit keeps a 30 Hz movement target from falling to 20 updates per second on a 40 Hz heartbeat. This concerns movement calculations, separate from rendering.

The combined local build also adjusts the leg silhouette, knee bend, shoulder camera height, corner lean, landing and airborne exit. Camera and prediction edits in MovementFX and TrainingView depend on inherited changes and stay in the working tree. Only the independent SlideTap forwarding change in TrainingView is included in the implementation commit.

## Private evidence

All captures, traces and rollback files are under ignored `local-work/RECOVERY-07/`. Compare `Before.mp4` and `After.mp4` at 2224 by 864. `HarborLap.mp4` shows the return lap with game audio. The three clips retain original timestamps after trimming, checked in `video-check.txt`. See `movement-traces.json` and `trials.json`.

| Solo sample | Travel | Frame ms median / p95 / max | Minimum speeds after the three taps in studs/s |
| --- | --- | --- | --- |
| Before7Trace recorded | 181.4 studs in 6.83 s | 24.9 / 29.5 / 31.0 | 12.4 / 11.5 / 11.3 |
| FinalCourse7Trace recorded | 182.2 studs in 6.61 s | 32.8 / 36.6 / 38.2 | 26.0 / 25.5 / 26.0 |
| FreeCourse7 without capture | Same course | 22.2 / 24.1 / 28.3 | 26 / 24 / 26 |
| FinalLap7Trace recorded | 363.0 studs in 13.39 s | 29.3 / 34.2 / 42.5 | Five slides |
| LapLive7 without capture | 361.9 studs in 13.27 s | 21.3 / 23.4 / 34.2 | Five slides |

Sampled minimum speed 0.30 to 0.81 seconds after each slide input with sprint held. Recorded frame times were worse on the matched run. An intermediate run showed a 379 ms startup hitch. Neither final lap had frames above 50 ms. These runs do not establish sustained 60 FPS.

Used Studio virtual keyboard and mouse button input, including arrow key turns. Hold W and Shift, tap C or left Ctrl, aim through the slide, then release aim and steer. Cross Quay, Exchange and North Shed and return. The lap included five slides, two aims and four camera swaps. Separate checks covered hold to crouch, second tap, jump cancel, return to lobby and redeploy. Studio reported a profile load HTTP 502 with API access disabled. No permissions changed.

## Checks and continuation

- `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check` passed. Verify these again before syncing.
- `python -m unittest discover -s tests -p "test_canonical_workspace.py"` passed seven tests.
- Lune 0.11.2 passed 23 suites via `lune run tests/<name>.spec.luau` for audio, camera, cursors, zero, HarborMath, slide_focus, weapon, inputs, motion, momentum, movement_reconcile, controls, ArcBuild, TrialArsenal, HarborMap, HarborEncounter, HarborOpponents, HarborOpponentsAdapter, HarborQuality, menu, MapBallot, recoveryPicker and ProfileSchema. Output in `verified-lune.txt`.
- `selene src/client/Inputs.luau src/client/TrainingView.luau src/server/Motion.luau src/server/TrainingSession.luau src/client/Footwork.luau src/client/MovementFX.luau src/client/CyberView.luau src/shared/ZeroMotion.luau tests/inputs.spec.luau tests/slide_focus.spec.luau tests/zero.spec.luau` returned zero errors and warnings.
- Next repeat the lap with a physical mouse and keyboard and check rapid turns, tap timing and initial frame spikes. Controller, mobile and a private pair remain unverified. No weapon function changes, uploads, publishing or spending.
- Rollback reference is 1b17e83 plus the original local edits in `before/`. The complete local delta for the 11 scripts is `owned.patch`, SHA256 `7A075F9DC82AD74EAAB7BDFC312266CF58F64C0F4C97306268E08F41D9165DE1`. Check with `git apply --reverse --check local-work/RECOVERY-07/owned.patch` before considering a targeted rollback. Preserve inherited edits.
