# CONTROLLER-FEEL-01 — physical controller feel regression slice

Date: 2026-12-27. Branch `codex/harbor-gameplay`, dirty working tree preserved. No commit, push, publish, Studio sync or new experience.

## Owner report

- A physical gamepad left stick pushed forward did not enter tactical sprint as expected.
- Right stick camera felt unstable during play, especially entering/exiting ADS and while firing.
- Desired result: fast fluid movement, reliable comfortable manual look.

## Trace (before patch)

- `src/client/Inputs.luau` mapped Sprint to `ButtonL3` only. Touch had full-stick auto-run through `ControlMath.wantsRun(sprintHeld, touchStick)`, but gamepad did not.
- `src/client/TrainingView.luau` required `wantsRun` before tactical sprint. Forward gamepad stick could never satisfy it without L3, so forward stick stayed walk.
- Gamepad strength threshold used one fixed value (`0.58` tactical / `0.72` otherwise) with no enter/release hysteresis. Stick edge noise or partial easing could flicker or drop the state.
- `src/client/ControlDesk.luau` applied the mouse sensitivity and ADS sensitivity gain to every input device after the native camera update. The labels are "Mouse sensitivity" and "ADS sensitivity". On gamepad this was a second camera writer on top of Roblox's native right-stick dead zone and response curve. When the gain changed on ADS enter/exit, or the gain product became 1 and the accumulated lead reset, the camera could jump.
- Native roblox gamepad camera input remains the correct owner of right-stick look. `MouseLook.luau` still faces the operator to camera yaw on gamepad/touch and keeps desktop lock off.

## Changes

- `src/shared/MovementConfig.luau` — added stick sprint thresholds: `StickSprintEnter 0.8`, `StickSprintRelease 0.5`, `StickForwardEnter 0.55`, `StickForwardRelease 0.3`.
- `src/client/ControlMath.luau` — added pure `stickSprint(latched, magnitude, forward, limits)` with hysteresis, forward-arc entry, drift rejection, NaN safety; extended `wantsRun` with optional `gamepadStick`.
- `src/client/TrainingView.luau` — latches `padRun` from the gamepad left stick using `ControlMath.stickSprint`; uses it in `wantsRun`, tactical gating, preview pose and strength threshold; resets it when gameplay input stops. L3 hold/toggle setting path and keyboard/touch paths are unchanged.
- `src/client/CameraPolicy.luau` — added `LookGain(keyboardAndMouse, focus, menu, ads, focusMultiplier)`. Non keyboard/mouse input always returns 1.
- `src/client/ControlDesk.luau` — `finish()` returns before any camera write unless `PreferredInput` is KeyboardAndMouse. Gamepad and touch keep native right-stick camera frames through ADS and firing.
- `tests/controls.spec.luau` — added center/edge stick, drift, reverse, invalid input, enter/release hysteresis, re-entry, sprint eligibility, and 30/60/120 Hz ramp consistency checks. Suite: 340 checks.
- `tests/camera.spec.luau` — added look-gain ownership checks for desktop hip/ADS/focus and pad/touch native gain, plus 30/60/120 Hz pad frame simulation across ADS toggles. Suite: 605 checks.
- `docs/evidence/CONTROLLER-FEEL-01/README.md` — this record.

No movement speed, combat balance, server authority, menu navigation, bindings or touch/keyboard behavior changed.

## Synthetic checks (Lune, not physical hardware)

Commands run from repository root:

```text
lune run tests/controls.spec.luau          -> 340 checks passed
lune run tests/camera.spec.luau            -> 605 checks passed; Camera framing passed
lune run tests/cursors.spec.luau           -> 29 checks passed
lune run tests/inputs.spec.luau            -> 91 checks passed
lune run tests/motion.spec.luau            -> motion checks 67
lune run tests/momentum.spec.luau          -> momentum checks passed
lune run tests/movement_reconcile.spec.luau -> 44 checks passed
lune run tests/slide_focus.spec.luau       -> passed at 20, 30, 60 and 120 Hz
lune run tests/config.spec.luau            -> 32 checks passed
selene src/client/ControlMath.luau src/client/CameraPolicy.luau src/client/ControlDesk.luau src/client/TrainingView.luau src/shared/MovementConfig.luau tests/controls.spec.luau tests/camera.spec.luau
  -> 0 errors, 0 warnings, 0 parse errors
stylua --check on all changed Luau files except TrainingView
  -> all clean
rojo build default.project.json --output "$TEMP/VF_CONTROLLER_CHECK.rbxl"
  -> built successfully
```

`stylua --check src/client/TrainingView.luau` still reports pre-existing formatting differences from unrelated dirty edits in that file. The new controller lines in it are format-clean and were not reformatted wholesale to preserve unrelated work.

## Studio check

Not run. Preflight `python scripts/studio/sync_studio_mcp.py --identity-only` failed with `Canonical VANTA FRONT Edit session not uniquely verified; no sync performed.` `Start-VantaRojo.ps1 -Check` reported `VANTA_FRONT Rojo 7.7.1, canonical place 85291622942077, localhost:34872.` Studio was not edited, synced or played. No publish.

## Remaining manual physical-controller checks

1. Push left stick fully forward in gameplay: confirm tactical sprint enters promptly, then ease stick back through mid travel and confirm release without flicker or stuck sprint.
2. Push stick slightly past center and hold still: confirm walk only, no drift-triggered sprint or camera creep.
3. Enter and leave ADS while moving the right stick continuously, then fire while turning: confirm smooth look, no snap, no dropped right-stick input, no stuck ADS or sprint state.
4. Repeat on keyboard/mouse and touch: confirm existing walk/Shift sprint, touch auto-run, menu navigation and bindings still behave as before.
5. Confirm Sprint L3 hold/toggle setting still works and the gamepad Sprint input does not fight forward-stick sprint.

## Rollback

Revert only the controller hunks in the five source files, the new test blocks, and this evidence file. Preserve all pre-existing dirty changes in the working tree.
