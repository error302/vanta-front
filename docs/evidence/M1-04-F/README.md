# M1-04-F · local build only · READY FOR REVIEW

Based on cd121e7 plus E. Keep the touch HUD in DeviceSafeInsets. Move the training reticle to a noninteractive full-screen layer with a centered geometric dot, retain free mouse coordinates and hide the stale Focus status when focus is interrupted. No change to server state or ray selection. The E capture showed an offset. F has no Studio pass yet.

Build commands from repository root (use a fresh tag for repeats)

    rojo build default.project.json -o places/M1-04-F.rbxl
    lune run tests/BuildDeviceCandidate.luau M1-04-F studio
    Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName }
    stylua --check src/client/ControlMath.luau src/client/TrainingView.luau src/client/Pulse.luau tests/BuildDeviceCandidate.luau tests/controls.spec.luau
    selene src/client/ControlMath.luau src/client/TrainingView.luau src/client/Pulse.luau tests/BuildDeviceCandidate.luau tests/controls.spec.luau

Local Vanta-Studio-M1-04-F.rbxl SHA256 F401BBA04B4953BF234DCFDE1F87559E84D41E74E3F055AE7B962AC8FED71F1C. 217 checks. Selene reported two missing assertion messages, corrected in tests only. Rerun pending after approval service connection failure.

Inspect existing private editor and compare E's tested.patch against cd121e7 before restoring just the three matched temporary scripts. No automated restore completed. Never apply the patch over F. Keep the original, phone build, user changes and recovery files intact. Then open the local F file in Studio, solo Play. Follow E repro, capture the centered dot at three FOV settings in landscape and desktop and project FocusCenter.WorldPosition with WorldToViewportPoint. Compare on a common pixel scale with the center ray and actual dot, within 2 pixels after settling. Check unlocked cursor TPS, hit feedback, respawn, overlay cleanup and live mantle. Zero duplicate VF_AimLayer instances. Record any differences before closing. Never publish this local fixture.
