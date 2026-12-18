# M1-02-C runtime source sync — 18 December 2026

Place 85291622942077 (`vanta front`). Owner-approved action: bring only `Inputs` from the stale `06f8ebd` copy to the committed HEAD version (`808064a`, hash `1915d9dd`). The uncommitted `Pulse`, `ControlMath` and `TrainingView` working-copy changes were deliberately NOT synced.

## What was done

1. Stopped Play, applied seven exact-string edits to `StarterPlayer.StarterPlayerScripts.client.Inputs` in the Edit datamodel: added `crouchFinger`/`slideSequence` and the Crouch branch of `release()`, replaced the old `active`/`sequence` gesture tracking, and removed the legacy `context:GetPropertyChangedSignal("Enabled")` reset.
2. Verified Edit source hash `1915d9dd`, identical to `git show HEAD:src/client/Inputs.luau` (7,709 bytes).
3. Restarted Play. Verified the running client copy at `Players.LocalPlayer.PlayerScripts.client.Inputs` also hashes to `1915d9dd`, contains `crouchFinger`, and no longer contains the legacy `Enabled` signal reset. The runtime build therefore contains the M1-02-C fix.
4. Stopped Play and returned Studio to Edit. Re-verified the Edit source hash is still `1915d9dd`.

## Input injection attempt — NOT a pass

A read-only event probe was attached to `Inputs.changed` and keyboard input was sent through the Studio MCP `user_keyboard_input` tool. `UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)` became `true`, but no `changed` events were recorded and `Inputs.isHeld("Sprint")` stayed `false`; a `C` keyPress produced the same result. The MCP input injection sets the engine key state but does not synthesize the `InputAction` Pressed/Released events this module listens to.

Consequently the M1-02-C runtime checks — hold Shift then switch windows and release outside, tap-to-slide then keyboard C within 0.62 s, repeated switches before finger lift — remain **NOT RUN**. No focus-loss, single-release or mixed-input result is claimed. These need an owner-driven window switch and physical/touch input in the local Studio client.

## State and next action

The Edit datamodel now differs from the saved cloud place only by the `Inputs` source change. No `save_place`, publish, upload or Rojo sync was performed, and no other script was touched. Owner should review the unsaved Edit change; after saving, run the M1-02-C checklist manually in this window. The A-02 check still requires private place 125122094923832.
