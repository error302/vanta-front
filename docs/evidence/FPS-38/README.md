# FPS-38 · Dead Harbor controls and rendering

2026-12-29 · READY FOR REVIEW · codex/harbor-gameplay · base 7d7943a with inherited working files. Canonical universe 10787650062, place 85291622942077 only. Windows, AMD Radeon(TM) Graphics, Studio solo Play, LandscapeSensor, automatic engine graphics. No place save, upload, publishing or access change. The original private release is outside this test.

## What to try

| Action | Mouse and keyboard | Xbox-style controls | Touch |
| --- | --- | --- | --- |
| Look / move | Mouse / WASD | Right / left stick | Free drag / native left stick |
| Fire / aim | Left / right click | RT / LT | Hold right fire or aim and drag to steer. Left fire stays independent |
| Primary / sidearm | 1 or wheel up / 2 or wheel down | Hold LT and press Y to swap guns | Tap the ammo strip to cycle |
| Melee slot / cycle kit | 3 / H | Y cycles all three | Tap ammo strip |
| Reload / jump | R / Space | X / A | Reload when available / stock jump |
| Sprint / slide | Shift / C or Ctrl | Left stick forward or L3 / B | Outer stick or RUN / low |
| Dive / roll / prone | X / Z / P | RB / LB / D-pad down | Context buttons / existing low gesture |
| Perspective / shoulder | V / Q | D-pad up / left | View / shoulder in TPS |
| Controls | F4 then Tab | D-pad right then Y | Menu and layout editor |

## Studio evidence

[Phone](phoneFinal.jpg) · [Tablet](tabletFinal.jpg) · [Desktop](desktopFinal.jpg) · [Controls](keysFinal.jpg). These are actual play captures during the iteration. The tablet screenshot shows High after the automatic budget reduced surface detail. The keyboard panel was recaptured after hiding touch buttons outside layout editing. Image dimensions differ from logical viewport sizes.

[Touch results](touch.json) and [desktop and material trials](studio.json) contain the measured data. Final repeat at the same stationary Harbor spawn on Medium, one player, no artificial latency, 2.5 s minimum per sample. FPS is frame count divided by summed PreRender intervals. Percentiles are milliseconds.

| Studio viewport | Frames | FPS | p50 | p95 | Mean render GPU ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Phone 830 × 439 | 142 | 56.4 | 16.94 | 22.85 | 7.32 |
| Tablet 1375 × 1032 | 75 | 29.6 | 33.53 | 36.21 | 25.37 |
| Desktop 1251 × 484 | 147 | 58.4 | 16.97 | 18.89 | 8.12 |

- Select iphone_16_pro_max or ipad_pro_M5_13in, start Play, wait for PLAY and tap DEPLOY. Defer the tap outside the Studio command so the tool cannot restore Scriptable after deployment. Verify Custom, VFDeployReady DeadHarbor and VFMenuOpen false. Run the client snippets in probes.md in separate calls. Stop Play and restore device default. The original Scriptable-camera result of zero turn was invalid and discarded. No claim of a measured before/after aim gain.
- On the phone, movement stayed at 1 through the firing drag and its release. Yaw changed 24.50° with fire (30 → 24 rounds) and 16.37° with focus. Tablet results were 14.26° (30 → 22) and 10.34°. Both stopped motion after stick release, with less than 0.001° yaw drift in the next 0.3 seconds. The different shot counts reflect wall time across yielded frames.
- Desktop VirtualInput produced ADS 66.09° → 46.51°, 30 → 27 rounds, R started reload and 30 returned. Wheel down/up and 2, 3, H, V selected SPARK, ARC-7, SPARK, Knife, ARC-7 and TPS. VirtualInput rejected One as reserved. Studio user_keyboard_input Two then One verified side_01 then ar_01. F4 then Tab showed the binding guide with TextFits true, no touch overlay and unchanged ARC-7 after scroll. SendMouseDelta rejected relative movement even with MouseBehavior LockCenter. Real mouse and pad feel remain open.
- The same-view trial labels 0, 1, 2 correspond to stock, color and full maps. Two brief windows per variant showed variability including 24.8 and 26.8 ms p95 on full. No proven FPS uplift. Guarded image delivery uses preauthored variants. First tablet pass revealed that a static initial scan missed streamed scenery. Retest verified low cost fallback (Low hides 96 films and the deck behind the existing cosmetic pavement), Medium loaded color, High loaded three maps, pressure returned High to color only. Physical properties stayed equal. Normal Medium touch omits 48 fine highlights, desktop retains them. The final equivalent touch check reads TouchEnabled at budget updates to avoid depending on an inherited local variable.
- No game script exception in the final solo runs. Studio DataStore access was disabled and asset 203785492 still reported a type mismatch. No persistence claim. ADB listed no attached Android device. No hardware gamepad found. Free RAM fell to about 0.84 GiB during Studio work. Multiplayer, full-size sustained desktop, physical S22 and tablet, human comfort and release remain unverified. No independent 9/10 score.

## Reproduction and rollback

Rojo 7.7.1, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0. Startup dry run 150/150. Baseline inputs 103 checks, controls 382, HarborQuality 157. [Regression log](regression.txt) covers all 60 suites. Eight routing tests passed.

```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python scripts/studio/sync_studio_mcp.py
Get-ChildItem tests -Filter '*.spec.luau' | ForEach-Object { lune run $_.FullName }
python -m unittest discover -s tests -p test_canonical_workspace.py
selene src/client/TrainingView.luau src/client/ControlDesk.luau src/client/Inputs.luau src/client/CameraPolicy.luau src/server/TrainingSession.luau src/server/TrialInventory.luau src/client/QuayFinish.luau src/client/HarborQuality.luau src/client/HarborStorm.luau
stylua --check src/client/Inputs.luau src/client/ControlDesk.luau src/client/CameraPolicy.luau src/client/HarborQuality.luau src/client/QuayFinish.luau tests/camera.spec.luau tests/inputs.spec.luau tests/HarborQuality.spec.luau tests/QuayFinish.spec.luau tests/QuickSwap.spec.luau
```

Inherited uncommitted sources include ArenaPresentation, FieldGloves, HarborOpponents, HarborReflections, HarborStorm, Pulse, TrainingView, TrainingSession, TrialArsenal and WeaponFeel. Baseline also had local AGENTS, asset register, canonical workspace, menu, map/release evidence, art script and extensive untracked art and evidence. Keep them. Only the FPS-38 delta belongs to this ticket. Use the changed-file patch under local-work/pending-patches/FPS-38/owned.patch with git apply --reverse --check before any reversal. Never reset the tree.

Next test the physical simultaneous stick, drag, reload and respawn loop in an owner-approved private build. Run paired 60-second route samples under comparable load. Test default and customized controller axes through ADS, LT + Y, LT + R3 and D-pad chords with two clients. Require sustained frame pacing, clear team identification and human scoring before treating the benchmark as met.
