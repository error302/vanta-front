# M1-02-C | READY FOR REVIEW | 2026-12-17

Baseline and rollback 06f8ebd. Local source only. No asset changes or publish. Rojo build SHA256 7F663112D0EA200F2A4E667C66006C805B8231817834F087AB96A05A45336B0F.

Before fix lune run tests/controls.spec.luau passed 57. New lune run tests/inputs.spec.luau failed on old slide timer releasing a new keyboard crouch. PreferredInput cancellation left a finger and delayed callback behind. Release now clears both through a generation check. After fix 10 checks passed.

Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName } passed 206. selene src/client/Inputs.luau tests/inputs.spec.luau clean after API access. stylua --check src/client/Inputs.luau tests/inputs.spec.luau clean. rojo build default.project.json -o places/M1-02-C-06f8ebd.rbxl passed.

Studio Windows solo Play Client in 125122094923832, iPhone 17 Pro simulation. Ran the spec via execute_luau with ControlMath and Inputs inlined as functions instead of Lune requires/load, Enum and Enum.UserInputType.Touch instead of stand-ins. Returned 10, simulated signals only. Separate Play on existing published code with transient server respawn and 10000 health, observed Inputs.changed and WindowFocusReleased, injected LeftShift keyDown, saw held=true enabled=true. Window switch interrupted by user activity, no focus loss observed. Sent keyUp and stopped Play. No physical device or multiplayer run.

Next run current source in isolated Studio Play. Hold Shift, switch windows, release outside, return. Verify exactly one sprint release and no reactivation. Switch from a sprint slide tap to keyboard C within 0.62 s. Keep C held past the timer, verify crouch persists until key up. Repeat switching before finger lift. M1-02 and M1-06 remain open.
