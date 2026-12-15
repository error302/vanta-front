# M1-04-B | Camera-relative movement | READY FOR REVIEW

Windows solo Studio Play in 85291622942077 with iPhone 17 Pro landscape simulation and keyboard injection. Baseline 0fd7e20. Design reference was the official August 2024 Call of Duty NEXT global systems movement breakdown text. No video timing analysis or copied assets.

1. Place test character near (0,3.9,-49), camera toward -Z. Hold S 650 ms, press C for 205 ms, release C, wait 148 ms and press X. Observed Tactical Slide Tactical Dive Walk Idle. Reverse.jpg.
2. From stationary hold A 630 ms then Z. Observed Tactical Roll Walk Idle. OmniRoll.jpg.
3. Hold D alone, no W. Tactical. In a sampled frame camera forward dot MoveDirection was 0. Camera forward dot visible UpperTorso positive Z was 0.907 (mesh is reversed on import). Strafe.jpg.
4. lune run tests/motion.spec.luau passed 32 checks. Selene and StyLua clean on six modules. Returned to Edit without saving or publishing.
5. Native legs reattached at rotated hips. No authored strafe cycles, prone transition or physical-device, simultaneous touch or multiplayer verification. Check foot sliding, roll clearance, wall camera and mid-dive yaw on hardware.
