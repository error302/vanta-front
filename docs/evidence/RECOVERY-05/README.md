# RECOVERY-05 | READY FOR REVIEW

Base 73e10c3 on codex/harbor-gameplay, including existing unstaged controls, motion configuration, harbor, HUD and tests. This is a combined working-tree test. Keep those files in place. Only the previously clean paths and new evidence are in the scoped implementation commit. Pulse, TrainingView and MovementFX overlap other edits. The camera and first-person animation integration in these files must travel with the reviewed tree.

## Reproduction

Windows, one canonical Studio solo Play client, Deep Harbor, desktop keyboard and mouse bindings, Medium, 1251 by 484 Studio viewport, raw captures 2224 by 864. No production data access. Run the two checks first in Edit.

```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
$ErrorActionPreference='Stop'; foreach($name in @("camera","cursors","zero","HarborMath","slide_focus","weapon","inputs","motion","momentum","movement_reconcile","controls","ArcBuild","TrialArsenal","HarborMap","HarborEncounter","HarborOpponents","HarborOpponentsAdapter","HarborQuality","menu","MapBallot","recoveryPicker","ProfileSchema")){lune run "tests/$name.spec.luau"; if($LASTEXITCODE -ne 0){throw $name}}
selene src/shared/WeaponFeel.luau src/client/Pulse.luau src/client/CyberView.luau src/client/MovementFX.luau src/client/Footwork.luau src/shared/ZeroMotion.luau src/server/Motion.luau src/client/Inputs.luau src/client/TrainingView.luau src/client/MouseLook.luau tests/inputs.spec.luau tests/weapon.spec.luau tests/slide_focus.spec.luau tests/cursors.spec.luau
python scripts/studio/sync_studio_mcp.py --only src/shared/WeaponFeel.luau --only src/client/Pulse.luau --only src/client/CyberView.luau --only src/client/MovementFX.luau --only src/client/Footwork.luau --only src/shared/ZeroMotion.luau --only src/server/Motion.luau --only src/client/Inputs.luau --only src/client/TrainingView.luau --only src/client/MouseLook.luau
```

17 baseline suites passed. The added ADS regression failed 67 ms into the slide before the fix. A second regression reproduced early slide loss. Final 22 suites passed. Selene returned zero errors, warnings and parse errors. Rojo 7.7.1 on localhost port 34872 matched ten mapped scripts in universe 10787650062, place 85291622942077. The Studio profile load still reports API access disabled (502, code 7). No settings changed.

1. Deploy in FPS. Walk with W for 550 ms, hold Shift for another 650 ms, tap C for about 56 ms and immediately hold aim. After 105 ms hold fire for 420 ms. Keep aiming for another 180 ms. Release aim with Shift held. Strafe right, release sprint, crouch for 360 ms, stand, walk back and toggle V four times. F2 and confirm Leave twice. Real input through Studio VirtualInput and the normal replicated session. Repeat from idle with Shift and W together and C at 220 ms. Repeat laterally with Ctrl.
2. Previously ADS cleared the accepted server slide and the keyboard release cancelled short taps. Even after fixing those, the 220 ms start sometimes reached the server before replicated velocity. It entered crouch at 11 studs/s despite the local body reaching 31. Authoritative contact now has one existing buffer interval to confirm velocity. No client speed or hit is accepted. Double-tap, hold and release, jump and focus loss remain cancellation paths.
3. In AfterMovement the replicated mode reached Slide with 30 rounds, decreased to 26 before Focus and recovered to Tactical. The final short-start retest after the respawn fix showed 29, 28, 27, 26 in Slide and 25 in Focus. One lateral run recorded only a single decrement. Repeat with real mouse look, wall contact and network latency. Ammo changes establish accepted game actions only. No hit-rate or balance claim.
4. Four stationary V presses with no look input gave a 4.48 stud peak camera step and 0.21 s total muted mouse sensitivity before camera work. The last repeat gave 2.64 studs and 0.05 s, with 0 degrees of unintended turn in that sample. Review near-wall shoulder clearance and rotation under actual fast mouse input. Shift and aim now change camera and model presentation together. Run timing remains sensitive to frame rate.
5. Real R reload sampled glove to magazine distance around 0.15–0.16 studs through exchange versus 0.66 before. The early M5Base and held-phase ReloadLowBefore captures live in local-work/RECOVERY-03. Held phases are for pose review only.

## Private evidence

All paths below are relative to ignored local-work/RECOVERY-05. Do not stage the recordings or private source copies.

- CameraComparison.mp4 stacks the last 6.45 seconds of BeforeCam and AfterMovement. Top is after the first slide fix, before camera work. Bottom is after camera work, before the final partial-velocity and respawn guards. Same route, real-time, muted. The two runs have different bot states. The original owner clip predates those passes.
- During capture, the camera baseline median and p95 frame times were 32.9 and 39.8 ms. AfterMovement recorded 31.4 and 36.1 ms. The first cold recording was much slower at 68.8 and 85.8 ms. Other unrecorded samples ranged from 23.3 to 34.1 ms median. These are short samples with varying system load. No stable FPS claim.
- QuickStart.mp4 shows the short-start sequence and the old brief view beneath the spawn geometry. Respawn.mp4 at the end shows the final guard holding the prior view until placement. The live trace recorded a single 52.1 stud return to spawn around the same eye height. Lobby return tested and Play stopped.
- movement-traces.json stores seconds, view (L for first and C for third where present), replicated mode, ammo, horizontal speed, field of view and camera offset. verified-lune.txt stores the test output. The before directory and owned.patch isolate this pass against the dirty baseline. Check with `git apply --reverse --check local-work/RECOVERY-05/owned.patch` before any rollback. Do not reset the working tree.

## Open gates

Repeat the route on a physical controller and phone, then in authorized private multiplayer. Verify disconnect, respawn, rapid turns, early tap at different latencies, stamina-free repeated transitions, and a longer frame pacing run. Owner feel review is still required. No server tuning of shots, damage, equipment or progression.

H cycled ARC-7, Spark, Knife and back in Play. VFFrag was nil. TrainingView, KitDisplay and FieldEquipment gate utility and strike handling on Studio place zero, while TrialInventory permits the canonical Studio ID. This disables those actions here independently of ownership. Review the mismatch before enabling them. ECHO still has an empty MCP upload directory list. ZERO lobby hand contact, recording art and HUD issues, non-ARC shells and attachments remain separate work. No new assets or register entries, no uploads or spend.
