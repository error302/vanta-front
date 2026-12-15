# M1-04-C | READY FOR REVIEW

Windows solo Studio Play in 85291622942077, simulated 750x381 phone viewport with keyboard injection. Baseline main 8a2b3e9. Returned to Edit without explicit save or publish.

Reviewed [BO6 beta gameplay](https://www.youtube.com/watch?v=rBIeppAFSbA) around 1:38 and 2:52 for lateral motion and grounded camera rotation. Foot timing and poses are original.

- Run lune run tests/bootstrap.spec.luau, lune run tests/config.spec.luau and lune run tests/motion.spec.luau. Passed 22, 32 and 41 checks. Selene and stylua --check clean on changed Luau.
- From (0,3.9,-54) facing -Z hold S 1400 ms. On RenderStepped during Tactical above 17 studs/s sample VF_CyberZero shoe center planar deltas divided by dt. Each shoe had 1 of 13 intervals under 1 stud/s, minimum center Y minus half height about 0.017 above flat ground. Earlier run had zero locked samples and crossed shoes. Increased stance duration and staggered lateral steps. Mixed terrain offsets were inconsistent. A strafe in StrideFinal.jpg, P near stair edge in ProneFinal.jpg. One foot can hang over the step.
- From (0,3.9,-20), W 480 ms, C 160 ms, release C 180 ms, X 110 ms, 220 ms later switch W to D for 580 ms, release, P then A 450 ms. Observed Tactical Slide Tactical Dive Tactical Walk Idle Prone, speed 5. Press V twice. See FirstFinal.jpg and GroundFinal.jpg. Earlier D and Z run showed Tactical Roll Tactical.
- Studio virtual mouse did not confirm button activation. Final PRONE uses Activated. Test on hardware with simultaneous stick and camera input. Gamepad, multiplayer and step contact remain open. Local presentation only. Native collision unchanged. No automatic dive to prone or supine roll.
