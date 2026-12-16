# M1-03-B | HUD layout, camera sensitivity and landing | READY FOR REVIEW

Date: 2026-12-16. Source baseline: `9414c66` on `main`; implementation `b049528` plus compact-layout fix committed in `afdb378` (`src/client/TrainingTouch.luau`). Studio: existing `vanta front` place `85291622942077`, universe `10787650062`, Windows solo Play. No new assets, places, uploads, saves, publishes or pushes. Rollback point: `9414c66`.

## Implemented in source
- `src/client/ControlDesk.luau`: session `HUD` button / F4 / D-pad Right panel. Camera rows Horizontal 25-200%, Vertical 25-200%, Focus multiplier 25-200%, Reduce motion ON/OFF. Apply commits and sets `VFReducedMotion`; Cancel discards; Reset restores defaults. Menu context and frozen camera while open. Touch HUD editor captures the 11 `VF_TrainingControls` buttons: drag or I/J/K/L nudge, N selects, Left/Right or +/- changes size 80-145% or opacity 18-100%, Delete resets; overlap checks controls, JumpButton, FieldStatus, movement zone, HUD launcher and edit panel; resize overlaps reset the session layout.
- `src/client/ControlMath.luau`: look gain with wrap/teleport guard, edge-centred clamping, rectangle intersection, landing-impact curve.
- `src/client/Footwork.luau`: smoothed crouch sink and landing dip from downward speed after Airborne. `src/client/TrainingView.luau` applies the dip to camera/pose sink unless reduced motion is on; dive/roll amplitude and landing/FOV motion also respect reduced motion.
- `src/client/TrainingTouch.luau`: per-control size, opacity and normalized position overrides. Compact fix: `FISTS` uses x `-200` when `size.X < 680`; `RUN` uses x `114` when `size.Y < 340`.

## Automated checks
- `lune run tests/bootstrap.spec.luau` -> 22 passed.
- `lune run tests/config.spec.luau` -> 32 passed.
- `lune run tests/controls.spec.luau` -> 20 passed.
- `lune run tests/motion.spec.luau` -> 41 passed. Total 115.
- `selene src tests` -> 0 errors, 0 warnings.
- `stylua --check src tests` -> PASS.
- `rojo build default.project.json --output "$TEMP/VANTA_FRONT_M1_03_B.rbxl"` -> PASS.

## Studio Play evidence
Reconnected the official Studio bridge to the existing window (place `85291622942077`, universe `10787650062`). No second window or place was opened. Studio reopened once during the session; the same place returned in Edit with the synced `TrainingTouch` source (8100 bytes, both compact checks present) and Play was restarted there.

- Camera panel (desktop): `HUD` click and F4 open the panel; rows render. Keyboard draft 130/70/150/ON did not change the camera until Apply; F4 Cancel discarded. Mouse +/- on each row, Apply, Reset and Cancel worked. Apply persisted 120/90/150/ON and set `VFReducedMotion=true`; Reset+Apply restored defaults and `false`; context returned to Training.
- Menu freeze: W held plus right-drag kept character root and camera fixed; context disabled while open.
- HUD editor (iPhone 17 Pro simulation 749x380): CAMERA/EDIT HUD tabs; panel side flip; selecting and dragging RUN gave +40,+20 exactly; keyboard nudge L/L/K; Size 110%; Opacity 73%; overlap attempts against HUD launcher, LOW and edit panel were rejected with `Overlap / Choose a clear space`; Apply persisted; Cancel restored; Reset then Cancel restored; Reset then Apply restored defaults. Screenshot: `LayoutEditor.jpg`.
- Compact 480x270 test (viewport 479x250): reproduced `FISTS+Reload` and `RUN+HUD` overlaps (`CompactBefore.jpg`). Fixed `TrainingTouch.luau`; synced Edit source; restarted Play; compact overlap audit returned `issues=[]`, FISTS clear of Reload and RUN clear of HUD launcher; panel fits (`CompactAfterHUD.jpg`, `CompactAfterPanel.jpg`). Before recording `wob-13088000014`; after recording `wob-13088000015`.
- Touch camera baseline (iPhone): drag (390,180) to (490,180) mapped to input coordinates rotated yaw to -1.678 rad without moving the root.
- Sensitivity (iPhone, Horizontal): 25% gave yaw -2.2557 to -2.6828 (delta -0.4271, about 0.25x); 200% gave -2.6828 to 0.2164 (wrapped delta about 2x); root unchanged.
- Focus multiplier: live Aim binding temporarily changed to F at Focus=200. Holding F set mode `Focus`, narrowed FOV from 75 to 63 and kept the root fixed. The combined Focus drag ratio was NOT measured: simulated touch switches preferred input and cancels held keyboard Aim by design; desktop right-drag under pointer lock produced zero yaw with this tool; synthetic gamepad ButtonL2 did not trigger Aim in the phone viewport. Pure look-gain scaling is covered by `tests/controls.spec.luau`.
- Landing dip (iPhone viewport, after Play restart): jump raised the character 13.04 studs (mode Idle -> Airborne at 0.41 s -> Idle at 1.04 s). With reduced motion off, `CameraOffset.Y` dipped from 0.45 rest to 0.312 then returned to 0.45. With reduced motion on, the same jump kept `CameraOffset.Y` at 0.45. `VFReducedMotion` was set directly for this camera-branch comparison; panel Apply ON/OFF was verified earlier.
- Screenshots: `CameraPanel.jpg`, `LayoutEditor.jpg`, `Sensitivity25.jpg`, `Sensitivity200.jpg`, `CompactBefore.jpg`, `CompactAfterHUD.jpg`, `CompactAfterPanel.jpg`.

## Limitations / NOT RUN
- Focus multiplier drag ratio not measured end-to-end (see above).
- Physical phone multi-touch and simultaneous move/look/action, physical controller navigation and binding feedback, second client, device FPS and subjective motion review remain NOT RUN.
- `VF_Compact_Test` is a custom simulator preset; phone safe-area insets are simulated, not a physical phone.
- HUD session layout is intentionally not persisted across sessions.

## Next action
Use `ControlDesk` as the base for M1-02 session remap UI with conflict feedback and reset in the same Studio window. Player-facing records are in `docs/PROJECT_STATE.md`, `docs/HANDOFF.md` and `docs/BACKLOG.md`.
