# M1-04-D | READY FOR REVIEW

Windows solo Studio Play, place 85291622942077, baseline main 3468e26. Original HUD and local presentation. No new external assets. Six source comparisons in Edit after syncing final formatting. No explicit save or publish.

- Temporary LocalScript VF_TestOnly required PlayerScripts.client.Inputs in the shared VM. Rejected Prone remaps W and Z. Accepted B. Press P then B twice. Two down/up pairs, Prone then Idle. Removed after Play, verified absent. P entered Prone again on final run.
- Run W 550 ms, C 225 ms, release C 190 ms, X 130 ms then release for 720 ms. Switch W to D for 500 ms then Z 120 ms, release after 560 ms. Sample absolute frame-to-frame change in local ZERO LowerTorso Y minus root Y at VFMode boundaries on RenderStepped. One sequence gave Slide .01, Tactical .02, Dive .15, Tactical .04, Roll .12, Tactical .04 studs. No baseline timing comparison or smoothness signoff.
- FieldFinal.jpg at 750x381. DTrial.jpg from first pass with timer. CompactFixed.jpg after SetResolutionAsync(568,320). Absolute bounds at compact size had 8 px gap crouch to jump and 7 px status to prone. Compass hidden on narrow screens. Restored iphone_17_pro. Returned to Edit.
- lune run tests/bootstrap.spec.luau, tests/config.spec.luau and tests/motion.spec.luau passed 22, 32 and 41 checks. Selene and stylua --check clean on six changed Luau files.
- Pending real phone simultaneous input, controller, multiplayer presentation, stair contact and subjective review. No automatic dive-to-prone handoff.
