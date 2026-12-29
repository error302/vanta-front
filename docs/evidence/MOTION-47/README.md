# MOTION-47 | READY FOR REVIEW

Canonical 10787650062 / 85291622942077, codex/harbor-gameplay, working tree over 45718c8. Manifest pins sources. The other workers' changes were present during testing. Recordings and contact sheets are local to this directory, excluded from the scoped source commit. No publication or new experience.

## Changes

11 verified CC0 Blender actions sampled into 33-point channels. Root displacement excluded. In-place gait and free ankle lift blend with ZERO's authored curves, world-space stance solver and existing action phase. Crawl couples opposite elbow and knee, with a small pelvic rise. Jump adds paired leg rotations around the operator's hip and knee pivots. The torso, lead knee and elbows follow the climb envelope on the existing mantle clock. Slide entry and exit share endpoints. Dive retains the existing reach and flight curves, with less crawl drive in flight. Landing filters short floor losses, weights by fall speed and uses one bounded curve instead of two camera impulses. Reduced motion omits the extra camera dip. TPS frames more of the operator using the resting lens while preserving native collision shortening and the existing ADS distance.

This is a selective channel retarget on ZERO and the R15 pose layer, not full-body animation uploads or a retarget to every operator. Blender warned that the upstream linked rig library was missing. The in-file armature override and animated action were present. Source hashes and nonconstant channel checks passed. See CREDITS.md. No OSU or CMU data was used. Instagram and Threads could not be played.

PLAY uses the current rotation image, destination, mode, session type, perspective and existing playlist action. Deploy stacks below where space allows. The vote state hides undecided destinations. Foundry has no registered photo and gets a training label. No new asset uploads. Screens change limited to PLAY. Settings, profiles, progression, results and server movement logic untouched in this slice.

## Studio checks

Desktop Studio solo, Medium, reported viewport 1251×484. Studio recording dimensions differ from GUI coordinates. Actual keyboard and mouse events. Same Dead Harbor spawn, input list and perspectives for before and verified. Lighting, bots, and background load varied. Not a controlled graphics A/B. Each JSON lists keys and RenderStepped measurements from a roughly 10 second window inside the longer recording. Numbers are frame intervals in ms. No profiler or device certification implied.

| Local clip | FPS | p50 | p95 | p99 |
| --- | ---: | ---: | ---: | ---: |
| before.mp4 | 31.76 | 31.38 | 37.34 | 39.82 |
| after.mp4, intermediate framing | 32.41 | 29.99 | 38.55 | 49.06 |
| traversal.mp4, intermediate framing | 35.23 | 27.90 | 33.37 | 46.11 |
| final.mp4, wider camera before duplicate cleanup | 31.60 | 31.52 | 40.86 | 46.19 |
| verified.mp4, final sources | 30.92 | 32.31 | 38.84 | 44.40 |

Before and verified show FPS walk, jump, prone and crawl, TPS tactical, slide, jump and prone, ending Idle. Compare before.jpg and verified.jpg. Traversal shows an actual TPS mantle from x≈48 at 3.32 s on the sample clock, Idle atop the crate at 3.80, backward dive at 5.02, crouch at 6.56, prone at 7.91 and recovery at 8.80. Extra unrecorded attempts in session.json include different actions, respawn or other input. The near-floor heuristic had unequal reference heights and unscripted inputs. It cannot establish zero foot slip. No claim of universal collision clearance, input reliability or 60 FPS.

Destination click opened playlist and Back returned to PLAY. Deploy entered Solo Relay. Final destination.jpg shows the photo, labels and launch button. IsLoaded, TextFits, focus and gamepad count in session.json. The first framing revision exposed duplicate same-name modules after Rojo restarted. Parallel cleanup cleared the duplicates before the final run. Rechecked zero duplicate module/folder paths under client, shared and server, 13 identical sources including the reverted TrialView and WeaponPreview, and unique runtime modules. The previous trial meshes were present in the baseline and absent in verified. No raw model reimport. Rojo and owner edits were preserved.

## Reproduce

```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python tests/test_canonical_workspace.py -q
python scripts/studio/sync_studio_mcp.py --json --only src/client/Footwork.luau --only src/client/TrainingPose.luau --only src/shared/OperatorMotion.luau --only src/client/TrainingView.luau --only src/shared/ZeroMotion.luau --only src/client/MovementFX.luau --only src/client/menu/Screens.luau --only src/client/menu/DestinationCard.luau --only src/shared/DestinationLayout.luau --only src/shared/MotionSamples.luau --only src/client/CameraPolicy.luau --only src/client/TrialView.luau --only src/client/menu/WeaponPreview.luau
selene src/client/Footwork.luau src/client/TrainingPose.luau src/shared/OperatorMotion.luau src/client/TrainingView.luau src/shared/ZeroMotion.luau src/client/MovementFX.luau src/client/menu/Screens.luau src/client/menu/DestinationCard.luau src/shared/DestinationLayout.luau src/shared/MotionSamples.luau src/client/CameraPolicy.luau tests/operatorMotion.spec.luau
Get-ChildItem tests -Filter *.spec.luau -File | Sort-Object Name | ForEach-Object { lune run $_.FullName }
```

8 canonical checks, 66/66 Lune suites including 11,377 movement and layout assertions, scoped Selene zero errors, warnings or parse errors. Test warnings for intentionally missing staged maps are in lune.txt. Rebuild with Blender 5.3 in background using --factory-startup --disable-autoexec --python-exit-code 1 -P scripts/art/bake_motion47.py.

## Open gate

Extra movement input occurred during the final foot probe. Automated input stopped. Do not interrupt an occupied Play session. When Edit is free, recheck identity, Rojo, source uniqueness and the comparison above. In a fresh Solo Relay replay verified.json keys from the starting lane, then use traversal.json from a fresh TPS spawn. Record foot contacts with a side-on second client, measure sustained unrecorded frame intervals and profile the long frames. Repeat with reduced motion, ADS, mantle cancellation, respawn, all operators, full controller-only lobby to results, S22 and tablet. ADB listed no device and Studio reported zero gamepads. Multiplayer, physical input, progression persistence and return-player tests remain open.
