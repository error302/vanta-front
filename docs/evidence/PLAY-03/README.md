# PLAY-03 | Dead Harbor response and match checks

Base 1d0e3b5 on main. Windows local Studio only. No new assets or publication. Rojo 7.7.1, Lune 0.11.2, StyLua 2.7.0.

## Reproduce

Use a fresh Response tag for each build. The baker rejects overwrites.

    rojo build default.project.json -o places/Response09b.rbxl
    lune run tests/BuildHarbor.luau Response09b
    Get-FileHash places/DeadHarbor-Response09b.rbxl
    foreach ($file in Get-ChildItem tests -Filter '*.spec.luau') { lune run $file.FullName Response09b }
    selene src tests/inputs.spec.luau tests/ResponseDuel.studio.luau tests/match.spec.luau tests/weapon.spec.luau tests/BuildHarbor.luau
    stylua --check (git diff --name-only 1d0e3b5 -- '*.luau')
    adb devices -l

Open the local baked place in Edit. Run tests/ResponseDuel.studio.luau via Studio execute_luau. Inspect VF_DUEL_RESULT and confirm VF_ResponseCheck has been removed from both ServerScriptService and StarterPlayerScripts. The two clients deploy via the normal menu remote and fire scripted requests at opposing stationary spawns. The test waits out protection and reverses shooter every eleventh down. Server owns cadence, spread, damage, score, time and respawns. The script does not move through the map, test human tracking or reproduce a populated 6v6 lobby.

## What changed

- Remove 500 ms of fixed deployment waits and replace the stepped fade plus hold with a 120 ms fade. Reduced motion skips the fade. Server acknowledgement, timeout, retry and return remain.
- Tactical entry threshold 240 to 125 ms, equip presentation 320 to 230 ms, death review 1850 to 1450 ms and Harbor respawn setting 2200 to 1650 ms. Actual character availability includes engine work. Results plus countdown 8+5 to 4+3 seconds. TDM remains first to 50 or 480 seconds.
- Response09b uses a shared next-shot deadline with at most 20 ms of drift carried forward. A stall beyond one 30 Hz frame resets scheduling to the current shot. No extra shots per frame. At 45 simulated frames per second the old base trigger produced 18 shots in two seconds. Now 20 at 30, 45, 59, 60, 90, 120 and 144 simulated FPS. No on-device frame rate measurement. The Harbor baker skips avatar appearance downloads hidden under ZERO. Studio gear uses L2 + D-pad right for streaks, leaving sprint and evade independent.
- All 26 Lune suites pass on Response09b. 66 input checks including 11 simulated gamepad bindings and 1141 weapon checks. Physical input remains open. Host ADB was empty and no controller was detected.

## Studio

Response09 SHA256 6E36068CFC5BFD1A4C3E725CE9B6C3E0B28AC25B0FDA779A434183796BFDBAB9. First two-client attempt stopped at 1-0. At the 11.395 second sample after death the harness had not confirmed replacement. Its timeout was measured from firing. Extended the harness wait and separated the death timer. Existing content type warning 203785492 remains.

Response09b SHA256 DEB3AA2F32C67D4D18089BDD08050AC30C42AE9A6C9F05B8F891473FD83B3564.

The longer Response09 test finished in 415 seconds of server runtime including setup and restart. Final score 50-4, 53 confirmed respawns before the winning down. Slowest recorded replacement 8464 ms. Hit confirmation, death review, opposing teams, blocked premature streak, READY and USED status, Sweep, Blackout, Resupply, correct winner and zeroed next round all observed. The harness measured 7010 ms from its Results sample to the next Active sample. Temporary scripts absent on inspection. Four Studio processes left about 707 MB free physical memory during one host snapshot.

### Response09b solo

Use Play with one client. Track UserInputService.InputBegan, player VFDeployReady / VFMenuOpen, Humanoid VFCharge / VFMode, CharacterAdded, SoundService.ChildAdded and VF_Response using os.clock. Click VF_Menu.Root.Content.ScreenScroll.Briefing.Btn_DEPLOY. On this run the click occurred at 6509 ms, DeadHarbor and full ammo at 6721 ms, menu closed at 6872 ms. R15 and VFZero present. Live W, C and strafe events included Tactical, Slide and return to Tactical. The movement sequence was observed independently of scripted keyboard commands.

Hold primary mouse. SoundService child at +2 ms, first server reply +85 ms. 14 replies, 24 to 10, VFShots 14. R restored 24. In this isolated solo server set the Humanoid health to 0 and wait for a new character with VFCharge. Server ready at 1724 ms. Client death at 72491 ms, replacement at 74183, mouse down at 74287, charge 23 at 74588 and 22 at 74698, VFShots 16. This is a single observed recovery with a short hold and does not establish worst-case input or audio latency. Some Studio asset requests reported SslConnectFail. Visual and audio asset loading under other network conditions is unverified.

Response09b two-client follow-up, using the expanded result-label check, timed out in waiting at 780 s. Both clients did not signal ready. Temporary scripts removed. No final-build multiplayer or HUD result-label pass claimed.
