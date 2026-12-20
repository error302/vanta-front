# PLAY-02 input recovery and combat response

Base 5791fa3. Local Response08b SHA256 EBEEBD4F5A3C2098C26CECFF50412A5E805C1C9F31652D3DDD1A5C2B5D86CD33. No cloud changes or new assets.

## Reproduce

Use a new tag for rebuilds. The baker protects existing outputs.

    rojo build default.project.json -o places/Response08b.rbxl
    lune run tests/BuildHarbor.luau Response08b
    foreach ($file in Get-ChildItem tests -Filter '*.spec.luau') { lune run $file.FullName Response08b }
    selene src tests/ResponseDuel.studio.luau tests/inputs.spec.luau
    stylua --check src/client/Inputs.luau src/client/Pulse.luau src/client/TrainingView.luau src/server/TrainingSession.luau tests/inputs.spec.luau tests/ResponseDuel.studio.luau

26 Lune specs passed individually with the tag. Inputs went from 20 to 32 checks, including late health, stale callbacks, press and release during spawn, focus and menu guards. Selene clean.

## Studio observations

1. In a local solo server deploy to Dead Harbor. Record CharacterAdded, VF_Training.Enabled, UserInputService edges, InputAction.Pressed and VFCharge. In the isolated test server set the test humanoid's Health to zero and press fire as soon as the new server character has VFCharge. On Response08, character creation at 28.16 s, click at 28.24, enable at 28.39, release at 28.81. No action press, magazine remained 24. On Response08b, creation at 24.12, click at 24.18, enable at 24.38, 21 remaining at release at 24.75. Server had 20 remaining on the next query. Both tested respawns retained RelayDeadline, taking 2.73 s to server readiness. A tap released before readiness must stay cancelled.
2. Select S22 Ultra landscape before Play to initialize actual touch bindings. At 677 × 338, deploy restored native controls. A touch on PULSE triggered its InputAction and reduced 24 to 16, reload restored 24, aiming reached Focus at FOV 59, respawn restored Idle and the next burst reduced 24 to 17. Simulator coordinates required the device inset. Native USB ADB had no device. Physical multitouch and controller remain open.
3. Stop simulation. In a disposable local Response build in Edit run tests/ResponseDuel.studio.luau via Studio. It adds temporary test scripts and starts two clients using StudioTestService. Inspect VF_DUEL_RESULT and confirm both temporary scripts are removed. Scripted clients exercise existing remotes, not physical controls. First single-down run confirmed opposing teams, 100 damage, 19 rounds remaining, one point, hit confirmation, death review and respawn.

4. Extended two-client run finished in 64 s. Three downs, nine rounds left, three victim respawns. Premature activation blocked, Sweep ready on the HUD at 300, server accepted it and HUD displayed USED. Opponent scored after respawn. Score 3–1. Both injected scripts removed. Higher tiers and network impairment not tested.
5. In a fresh solo deploy, monitor SoundService.ChildAdded and VF_Response. Five local ARC-7 sounds at 419, 518, 617, 717 and 817 ms. Replies at 466, 565, 666, 767 and 866 ms. All five reported loaded and playing after 40 ms plus scheduling delay. 19 rounds left, five server shots. This measures event ordering in Studio, not speaker latency. The local trigger predicts audio and flash, so an invalidated shot can still sound locally. Damage and hit confirmation stay authoritative.
6. Existing content warning 203785492 persists. It was also logged in M0-03. No physical phone was detected in repeated host ADB checks. No private upload attempted. Final test build remains local.
