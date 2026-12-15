# M1-03-B | HUD layout, camera sensitivity and landing | BLOCKED ON STUDIO PLAY

Date: 2026-12-15. Source baseline: `9414c66` on `main` (prior M1-03-B edits were uncommitted; this run completed and hardened them). Source implementation: `b049528` (pure checks only; Studio Play pending). No new assets, places, uploads or publishes. Only allowed Studio place remains `85291622942077`.

## Implemented in source (not yet inspected in Play)
- `src/client/ControlDesk.luau`: session control panel reached from the top-left `HUD` button or F4 / D-pad Right. Camera rows: Horizontal 25-200%, Vertical 25-200%, Focus multiplier 25-200%, Reduce motion ON/OFF. Apply commits, Cancel discards, Reset restores defaults. The panel sets the `Menu` input context and restores `Training` on close. While open, code requests a frozen camera and zero movement/jump.
- HUD editor (touch only): edit mode captures the 11 `VF_TrainingControls` buttons. Drag with touch or mouse, or use I/J/K/L to nudge, N to pick a control, Left/Right or +/- for size 80-145% or opacity 18-100%, Delete to reset. Apply saves the session layout; Cancel restores it. Overlap rejection checks the other controls, JumpButton, FieldStatus, the bottom-left movement zone, the HUD launcher and the edit panel. Positions are normalized and clamped to the safe area; a resize that creates an overlap resets the session layout with a message.
- `src/client/ControlMath.luau`: pure look-gain with wrap and teleport guard, edge-centered clamping, rectangle intersection and landing-impact curve.
- `src/client/Footwork.luau`: smoothed crouch sink and landing dip from downward speed after leaving Airborne. `src/client/TrainingView.luau` applies the dip to camera/pose sink unless reduced motion is on. Dive/roll camera amplitude and landing/FOV motion also respect the reduced-motion attribute.
- `src/client/TrainingTouch.luau`: per-button size, opacity and position overrides with rest transparency tracking.
- `tests/controls.spec.luau`: 20 pure checks for ControlMath.

## Checks run this session
- `lune run tests/bootstrap.spec.luau` -> 22 checks passed.
- `lune run tests/config.spec.luau` -> 32 checks passed.
- `lune run tests/controls.spec.luau` -> 20 checks passed.
- `lune run tests/motion.spec.luau` -> 41 checks passed. Total 115.
- `selene src tests` -> 0 errors, 0 warnings, 0 parse errors.
- `stylua --check src tests` -> PASS.
- `rojo build default.project.json --output "$TEMP/VANTA_FRONT_M1_03_B.rbxl"` -> PASS.
- Studio bridge check: `get_connected_instances` returned `{"instances":[],"multiplayerGroups":[]}`; `get_place_info` returned `No Studio Peer is connected.` A `RobloxStudioBeta` PID 7688 process titled `vanta front - Roblox Studio` exists. The connection could not be restored without interacting with the owner's window.

## NOT RUN (blocked)
- Studio Edit identity/source comparison and Play test. Place ID and version were not verified this session. No scripts were synced and no new window or local place was opened.
- Visual checks: HUD button and panel layout at desktop and simulated phone sizes; camera sensitivity at 25/100/200% and focus multiplier; Apply/Cancel/Reset; HUD drag, nudge, size/opacity, overlap rejection, panel side flip and resize reset; menu movement/camera freeze; landing dip on jump/fall; reduced-motion behavior.
- Physical touch multi-touch, controller navigation, second client, device FPS and subjective motion review.

## Exact next action
1. Ask the owner to reconnect the Studio MCP bridge in the existing `vanta front` window (place `85291622942077`). Do not open another place or window.
2. Run `get_connected_instances` and `get_place_info`. Confirm place `85291622942077`, Edit mode and `git status -sb`. Compare Studio script source with Git before syncing. Preserve `ReplicatedStorage.VF_Cyber` and the Workspace training/foundry models.
3. After backup and sync, run solo Play in that window: press HUD / F4, change sensitivity and Apply, move and look, hold a control and open the menu, test Cancel and Reset, edit HUD by touch/mouse drag and keys, attempt overlap, resize simulation, jump from a height, then enable Reduce motion and repeat. Capture screenshots and check client/server logs. Return to Edit without explicit save or publish.
4. Record actual observed results. Clear the BLOCKED status only after the Play inspection passes.

Rollback point before M1-03-B: `9414c66`.
