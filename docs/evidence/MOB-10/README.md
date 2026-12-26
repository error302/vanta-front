# MOB-10 · Dead Harbor on touch

READY FOR REVIEW · codex/harbor-gameplay · 48bd04a with inherited edits. Windows Studio, canonical universe 10787650062 and place 85291622942077. See build.csv for the actual integrated files, including ControlDesk and TrainingView whose inherited changes remain unstaged. No upload, publication, audience change or new asset purchase.

## Gameplay review

All media below are in the ignored local-work/MOB-10 folder. These are local private Studio captures. The Studio device simulator uses the device safe area within the rendered output. No physical phone, latency or frame-rate certification. Desktop and phone images are real viewport captures. The title and controls use live data and Roblox objects. The mobile reference informed the handedness and spacing. REA was unnecessary for a project with source and Studio access.

- Phone-Lobby.jpg, Compact-Lobby.jpg and Desktop-Lobby.jpg show the revised Play screen including the selected operator, active map and mode. Tap the title or amber mode line to call OpenPlaylist. Check Back, Friends and Deploy. The camera change applies to solo landscape Play only. Verify the full party and accessible text scale on hardware.
- Quay-Run.mp4 is the raw S22 Ultra simulator pass. Quay-Action.mp4 trims the first 5.2 seconds and fades audio in over 80 ms. Elimination.png and Tactical.png are frames at 10.55 and 12.52 seconds. In a fresh Solo Relay run virtual fingers held focus and left fire while a Studio test steered the camera toward the opponent. Normal server hits advanced VFPracticeDowns from 0 to 1 and awarded +100. The stick went forward from (72,192) by 60 px over 10 increments. The server reported Tactical twice and Idle after release. Magazine 30 to 16 to 30, reserve 120 to 106. No counter writes, teleports or damage overrides in this run. This short engagement did not complete the match.
- Vanta-Touch.mp4 and Vanta-Touch.json record the Samsung Galaxy S22 Ultra profile (677 by 338 safe pixels). With VirtualInput.CoreUISafeInsets, tap OpenPlaylist, ClosePlaylist, Btn_DEPLOY. Hold FOCUS and LeftFire on distinct fingers. 30 rounds to 17 and stable on release. Hold PULSE to 4. LowAmmo true then false 0.96 s later. Tap Reload, observe VFRefill and 30/94. Tap View, Shoulder, Cycle, UseFrag and UseSmoke. Spark reported 12/48. Both server charges fell from 1 to 0. See Harbor-FPS.jpg and Shoulder-Smoke.jpg. AAC present, FFmpeg volumedetect mean -24.3 dB and peak -5.8 dB. Existing cue mix, no new ElevenLabs asset or voice test.
- Vanta-Movement.mp4 and JSON use the iPhone 7 profile (666 by 374). Hold both triggers, lift left first, then right. 30 to 25 to 18, stable at 18 on two samples, reloaded 30/108. Stick reported Tactical, LOW produced Crouch. This was near round timeout and ran into cover. Use the fresh Quay clip for movement in the open lane.
- MiniCombat.jpg shows the 479 by 249 custom compact profile before the final menu lift. Live rectangular gaps from native JumpButton for fire and low were 4.88 and 3.48 px. Final S22 equivalents 4.65 and 3.66. A stale duplicate MobileLayout in Studio caused an older layout to run intermittently. Compared source with the previous local backup and removed only that exact duplicate, then checked for duplicate script paths again.
- Streak-Fixture.mp4 and Streak-Fixture.jpg are a separate disposable Studio test. A solo server set VFPracticeDowns to 9 for 900 points. Tapped Activate1, Activate2 and Activate3 at least one second apart. Statuses progressed from three READY cards through one, two and three ACTIVE cards. First timed out to USED while the others remained active, then third expired. No production scoring changes. Gray costs in the normal Quay clip mark the locked state.
- No-Gear-Fixture.jpg is a partial UI simulation only. A disposable session removed VFFrag, VFSmoke, three VFPerk attributes and VFReserve. The strip centered the magazine and hid equipment and streaks. Six shots and a magazine tap triggered reload without stowing. The test inventory still refilled to 30. The published code uses a 24-round ARC-7, no trial inventory, no active gear, perks or streaks. Do not use this as a live kit acceptance test.

## Verification

Run in the canonical project with private Studio in Edit.

```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python tests/test_canonical_workspace.py -v
python scripts/studio/sync_studio_mcp.py
rojo sourcemap default.project.json --output local-work/MOB-10/map.json
foreach ($spec in Get-ChildItem tests -Filter '*.spec.luau') { lune run $spec.FullName }
selene src/client/TrainingTouch.luau src/client/Inputs.luau src/client/ControlDesk.luau src/client/TrainingView.luau src/client/KitDisplay.luau src/shared/MobileLayout.luau tests/mobileLayout.spec.luau src/client/MouseLook.luau tests/inputs.spec.luau tests/cursors.spec.luau src/client/menu/Screens.luau src/client/menu/MenuApp.luau src/client/menu/LobbyStage.luau src/client/menu/ZeroPreview.luau
```

Seven canonical guards passed. Used sync_studio_mcp.py with --apply --only per changed runtime path and --backup-dir under local-work/MOB-10. Final dry run 134 identical scripts, no duplicate mapped LuaSourceContainer paths. Rojo 7.7.1. 40 of 40 Lune suites passed, including 91 input, 29 cursor and 1,656 mobile rectangle checks plus five top-bar cases. Selene zero errors, warnings and parse errors. Initial touch shots did not spend ammo. Session tracing showed the operator facing across or away from the camera. Touch and controller now track camera yaw using the existing facing path during gameplay without desktop cursor capture. Server cones unchanged. Studio reported an unavailable EditableImage API on an early run. The existing StudioMark code has a procedural fallback. No security settings changed.

## Release gate

Retain the Studio-only trial locks until the owner confirms production kit scope. Device and two-human Domination with voice remain open. Verify real hardware touch, controller, network turns, late joins and respawns, live operator textures, full-party framing, right-to-left shoulder fire and the no-gear path in an authorized private release test. A47 and owner public approval still required. Previous HUD-09 fixture evidence is separate. No local review place was created. To roll back only MOB-10, compare current files to build.csv and restore matching pre-run files from local-work/MOB-10/before, preserving later edits. MobileLayout and its spec were new. Keep the rest of the shared tree intact.
