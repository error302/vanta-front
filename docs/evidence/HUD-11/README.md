# HUD-11 | Dead Harbor combat readability

READY FOR REVIEW on codex/harbor-gameplay. Tested the combined working tree on 4a598cc. The implementation hash is recorded at the top of HANDOFF.md. This pass addresses passive clutter, touch interaction and the match menu. It changes no progression, map, weapon, movement physics, server score rules or entitlement gates.

## Reproduce

Use only universe 10787650062 and place 85291622942077. Check Edit mode with `python scripts/studio/sync_studio_mcp.py --identity-only`, then run `.\Start-VantaRojo.ps1 -Check` and `python tests/test_canonical_workspace.py -q`. Rojo 7.7.1 on localhost 34872. Seven Python checks passed. Final read-only comparison with `python scripts/studio/sync_studio_mcp.py` and one `--only` for each runtime path below returned seven same. Simulator restored to default and Play stopped.

```powershell
selene src/client/KitDisplay.luau src/client/TrainingTouch.luau src/client/ControlDesk.luau src/client/RangeMap.luau src/client/menu/LeaveMatch.luau src/shared/MobileLayout.luau src/client/TrainingView.luau tests/mobileLayout.spec.luau
Get-ChildItem tests -Filter '*.spec.luau' | ForEach-Object { lune run $_.FullName }
```

Selene reported zero errors, warnings and parse errors. All 40 Lune suites passed, including 1656 landscape checks, 91 input checks and the FieldKit suite. MobileLayout also checks score thresholds, transient visibility and consumption. Local test output is in local-work/HUD-11/suite.txt.

## Private Studio Play

Windows, one local player, Solo Relay, Samsung Galaxy S22 Ultra emulator at 677 x 338 logical pixels, Sensor orientation, UserChoice movement. Simulated touches at button centers through CreateVirtualInput. The gameplay camera was steered via a test script for the elimination. Videos and original screenshots live in ignored local-work/HUD-11. The accompanying observations.csv contains samples sorted by run and sequence. No reference image was used as a HUD texture.

- Compare local-work/MOB-10/Harbor-FPS.jpg to Harbor-FPS.jpg. At rest with the default layout and full magazine there are five VANTA combat controls versus eleven including the old settings shortcut. This count excludes Roblox stick and jump, equipment and weapon interactions. The final Harbor-FPS and Desktop-Final images are after the seeded charges expired. S22-FPS.png is an unseeded deployment frame with the temporary challenge. Desktop-Final.jpg shows the keyboard and mouse layout after switching device mode.
- Dead-Harbor.mp4 (20.16 s). Deploy, wait 4.5 s, hold Focus and LeftFire on a guard, release, drag stick forward and reload. Charge 30 to 26, practice downs 0 to 1. Elimination.png at 10.45 s shows the real hit marker, +100, feed and only the 300 target. Next sample hides progress. Two Tactical samples show sprint, dive and roll. At rest those actions clear. Reload restores 30 and the five controls.
- Combat-Kit.mp4 (22.79 s). Fresh deploy, use both triggers, low ammo at 4, warning clears at the same charge, reload to 30, open Menu, select Third Person, swap shoulder, cycle to Spark at 12, throw both items. Counts go from 1/1 to 0/1 to 0/0, and the strip disappears. See Kit-Spent.jpg. An earlier Touch-Kit attempt crossed a respawn during gear use and is excluded from the acceptance samples.
- Compact-Pause.jpg and Confirm.jpg. On VF_Compact_Test at 479 x 249 the safe panel area was 479 x 191. Tapped Menu, Leave Match and Resume. Confirm prompt appeared and the player returned to TPS with the same weapon and depleted supplies.
- Streak-Fixture.mp4 (19.46 s). Separate disposable server session, one player in Studio, active solo relay. Set only the character VFPracticeDowns to 9 to provide 900 points. Send actual touches to Activate1, Activate2 and Activate3 about 1.1 s apart. All three went READY to ACTIVE individually. Sweep and shield were sampled as USED then cleared. Drone was still active at the final video sample and had cleared before the next recording. The server handled tokens and timers. This does not demonstrate earning 900 points naturally.
- Match-Controls.mp4 (10.59 s) continues that session. With all expired cards hidden, use Menu to change FPS to TPS, swap shoulder, change back to FPS, open Controls and cancel. Overlay visible then closed. All videos contain H.264 and non-silent AAC tracks. Audio quality and timing still need listening on hardware.

## Remaining gates and recovery

No publish, upload or change to the Studio-only test arsenal. Published gear differs. Do not infer live match readiness, physical thumb reach, controller navigation, sustained performance or voice from simulator samples. Next run two human players through Dead Harbor Domination with phone and pad, verify team and objective readability and eligible peer audio. Retain A47 and prior asset gates. Rollback only this ticket's hunks against 4a598cc, preserving local-work/HUD-11/before and baseline.txt. The 75 pre-existing status entries include mixed edits to ControlDesk, TrainingView, RangeMap and documentation. Avoid resetting the shared tree.
