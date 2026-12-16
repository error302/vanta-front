# M1-02a | IN PROGRESS | cee518e
First training input slice in src/client. Native WASD passed in M1-01. Check single dispatch, remap, context cancellation and reset with a native perspective toggle as consumer. Full camera gate remains M1-04.

Studio 0.750.0.7502041, one simulated player on Windows. In owner place V changed Classic (9 studs) to LockFirstPerson (0.5), head transparency 0 to 1, health stayed 100. A02/A06 partial. Command bar require created duplicate context, invalidating remap test. Isolated probe raced replication, now uses WaitForChild. Remap, cancellation, Q, reset with new camera and multiplayer remain unverified. Do not open separate test places.
Version 7 matched prior source. Applied verified source deltas and built Workspace.VF_Training from Training.build(true) with VFPreview=1. Play server asserted one model and tests/Training.studio.luau passed. Stop returned to Edit with 126 children. No explicit cloud save/publish. Studio universe_places returned exactly one place. Concurrent reopen caused RCC-276 on redundant session.

8c070bc follow-up in place 85291622942077 v7. M1-02 IN PROGRESS. Run tests/studio/Probe.client.luau temporarily as StarterPlayerScripts.VF_TestOnly. PASS reserved W and occupied Q rejected, V ignored after B rebind, B and Q each one pair, C released on Menu, B blocked in Menu. LeftShift one pair. LoadCharacterAsync in FPS kept distance 0.5 and local head hidden, B returned to 9 and left shoulder after reset. Four view press/release pairs total, health 100. Probe removed after Stop. RMB missing in phone simulation, check desktop. Next test default V and Q, add training touch and controller equivalents in src/client without replacing native movement.

Desktop Play after StopSimulationAsync, viewport 873x484, MouseEnabled true and TouchEnabled false. Right mouse at (420,240) registered one AimDown and AimUp in TPS and another pair in FPS. Input events only. Removed temporary probe, verified absent in Edit. Restored iphone_17_pro simulator. M1-02 remains IN PROGRESS for actual window focus loss, text entry and complete action coverage.

4043c93 same place Play. C down followed by TextBox:CaptureFocus produced CrouchDown=1 CrouchUp=1, context disabled. B and Q suppressed. ReleaseFocus restored context. First window check inconclusive because Studio already in background. Repeat from foreground Studio with C held gave Down=3 Up=2, switch away gave Down=3 Up=3 and context disabled. Return and key release retained 3/3 and enabled. PASS for five mapped training actions. Removed temporary probe. Full catalog and user settings still pending.

## 2026-12-16 | Session remap screen READY FOR REVIEW

Implementation `1c22819` (source baseline `afdb378`). `src/client/Inputs.luau` adds `current`, `snapshot`, `restore` and `reset` for primary bindings; `ControlDesk.luau` adds the KEYS tab (`F4`, then `Tab`). Both synced to the existing Studio Edit place `85291622942077`; Studio source byte sizes matched local (Inputs 7002, ControlDesk 18053). No new place, save, publish or push. Studio Play used the persisted phone-size viewport (750x381) with keyboard input through Studio MCP, one client.

- KEYS tab shows 11 actions and current keys, panel 380x444. W gave `Reserved  /  WASD moves`; Z gave `Conflict  /  Z is Roll`; LeftControl gave `Conflict  /  LeftCtrl is Crouch`. Evade accepted B with note `Evade  /  B` and the live InputBinding changed to B; Return applied, closed the panel, re-enabled Training and kept LeftControl as Crouch alternate.
- Escape initially closed the panel but opened the Roblox menu and disabled Training context. Removed Escape from the panel keys. Retested on fresh Play: remap Evade to B, then Backspace cancelled and restored the opened snapshot X; panel closed, `MenuIsOpen=false`, Training enabled.
- Delete reset all 11 primary bindings to defaults with note `Keyboard bindings reset`; Return applied. Query showed every default key restored.
- End-to-end remap: View V to Y applied with Return. Pressing Y changed camera from LockFirstPerson to Classic; pressing old V did not toggle (camera stayed Classic). Delete then Return restored all defaults (View V, Evade X).
- Evade = B also fired the live Evade InputAction once (temporary read-only Pressed listener count 1), but Dive did not start in that attempt; this is not counted as a Dive pass. The listener was disconnected and the test attribute cleared.
- Final state: all primary bindings default, panel closed, `MenuIsOpen=false`, Training enabled. Temporary listener removed. Play stopped back to Edit.

Open: touch row-tap capture path, physical controller navigation/apply, full 11-action single-fire matrix and saved settings. Profile persistence is out of scope; remaps are session-local.
