# PLAY-04 | ZERO movement and detail

Local Response10 built on PLAY-03 c84ea9d. No uploads, new permissions or external assets. Source v002 and previous FBXs preserved.

## Review

- [Full body](Hero.png), [portrait](Portrait.png), [motion comparison](ZERO.mp4). The comparison loops all three gaits and repeats the short dive with a hold. The four panels use the detailed Blender rig. They are not gameplay captures.
- In Blender 5.3 open assets/art/operators/op_zero/source/vf_op_zero_hero_v004.blend. Select RIG_ZeroA02 and choose ZERO_Walk, ZERO_Tactical, ZERO_Crouch or ZERO_Dive. Set ARC7_GripProxyRoot to the matching action suffixed _Grip. Preview frames 1-22, 1-14, 1-26 or 1-24 respectively at 30 fps. Loop endpoints have an additional duplicate key. The dive ends low. The game blends recovery based on the server action and prone choice.
- v003 adds the clips and twelve joint-parented pieces. v004 is a presentation model for detail review. It keeps the animation and adds helmet, visor, headset, vest, bracers, gaiters, footwear and decorative ARC-7 proxy finishes. The full presentation scene including proxy has 176996 evaluated triangles. Do not treat it as a mobile asset. Some close poses can intersect. A game-resolution bake, device profiling and owner review remain open.
- Runtime uses the existing CyberZero and non-colliding ZERO gear. Blender ankle lift, shoe angle, pelvis drop, chest pitch and dive envelopes feed terrain IK and camera motion. Arms use the existing grip solver. FPS weapon bob now follows the same phase as the camera. Added knee and heel details are local to ZERO. Other operators share the underlying gait. No collision, damage or top speed changes. Forward input still reaches tactical sprint after a 125 ms threshold. Sideways and reverse input alone no longer request it. At 26 studs/s the animation changes from 6.67 to 5.13 footfalls/s.

## Commands

Run from the project root with Blender 5.3, FFmpeg and Python on PATH. Art scripts regenerate their own named outputs. Preserve any manual edits before rerunning.

    $dir = 'assets/art/operators/op_zero/source'
    blender -b "$dir/vf_op_zero_bound_v002.blend" --factory-startup --python-exit-code 1 -t 4 -P scripts/art/animate_zero.py
    stylua src/shared/ZeroCurves.luau
    blender -b "$dir/vf_op_zero_motion_v003.blend" --factory-startup --python-exit-code 1 -t 5 -P scripts/art/detail_zero.py
    blender -b "$dir/vf_op_zero_hero_v004.blend" --factory-startup --python-exit-code 1 -t 2 -P scripts/art/check_zero_actions.py
    blender -b "$dir/vf_op_zero_hero_v004.blend" --factory-startup --python-exit-code 1 -t 6 -P scripts/art/preview_zero_motion.py
    python scripts/art/package_zero_preview.py
    rojo build default.project.json -o places/Response10.rbxl
    lune run tests/BuildHarbor.luau Response10
    foreach ($file in Get-ChildItem tests -Filter '*.spec.luau') { lune run $file.FullName Response10 }
    selene src tests/zero.spec.luau
    stylua --check (git diff --name-only c84ea9d -- '*.luau')

Use a fresh Response tag for rebuilds. Baked Response10 SHA256 42A109B5E6F59250F27F7B786DB2D7E24C1236D4DBE839401D29DE92F8F36782. All 26 specs passed. ZERO checks increased from 20 to 394. Blender checks passed loop matrices, frame ranges and unit determinants. Worst grip offset rounded to 0.00 mm for each action. Largest consecutive bone change measured 9.88, 18.68, 6.82 and 27.87 degrees respectively. Blender reported a thumbnail write failure outside the workspace. The saved file reopened and passed the action checks.

## Studio

The new Response10 editor did not register with Studio MCP. Used a temporary copy of each changed module in the isolated local Response09b Edit instance. Kept its six original modules in a temporary ServerStorage folder, added ZeroCurves and restored the originals after Stop. Verified the backup was emptied, temporary curve module removed, Pulse and TrainingView restored to their original 28833 and 20490 bytes. No Studio-only source saved over the owner's place.

- Deploy to Harbor. Monitor UserInputService and VFMode. Press V, hold A and S separately, hold C and move, then release and press W and X. Side and reverse movement stayed Walk. Crouch registered. W at 10704 ms, Tactical 10904, X 11310, Dive 11420, Tactical 12204, Walk 12409 and Idle 12740. Both KneeShell and HeelCup pairs reported CanCollide and CanQuery false.
- Switch back to FPS, hold D then W, fire. Seven accepted shots, 17 rounds left. Brief Tactical to Idle to Tactical transition between direction changes was still visible in the event trace. In a one-client server set the humanoid health to zero. Server ready with 24 rounds after 1.77 s. W and C after replacement registered movement and crouch. No user-facing script exceptions observed. Existing Studio warning for content 203785492 remained.
- Earlier 50-4 scripted match used Response09. The later Response09b multiplayer attempt timed out waiting for readiness. No final animation multiplayer, physical controller or S22 pass. Next verify Response10 in an independent Studio session, run tests/ResponseDuel.studio.luau, then observe a moving peer changing directions and diving. Confirm local keyboard movement without the Blender render competing for host resources.


The motion comparison uses the first v004 detail pass. Final stills and the saved file refine the helmet rib, collar seam, surface grain and visor after the video render began. Blender renders were reviewed separately from the Roblox build.

## Optional sourcing for the existing ARC-7

[Roblox Weapons Kit](https://create.roblox.com/docs/resources/weapons-kit) lists Auto Rifle and optional Fired and Reload sounds. Check the project license, the actual audio permissions and the mesh cost before adopting a prefab. Keep the existing camera, remotes and server validation. [Lentikula](https://lentikula.itch.io/sci-fi-weapon-shots-sfx-freecc0) offers separate CC0 sound variations. No third-party pack obtained, imported or auditioned.

Local implementation 7699925. The retry of Response10 also did not register with Studio during the check. FFprobe confirmed 180 frames at 30 fps, 968 by 1120, six seconds. Selene and formatting passed.

Studio Creator Store read-only search (free filter) found [Roblox Auto Rifle](https://create.roblox.com/store/asset/4842207161), [Fauxia Sci Fi Rifle](https://create.roblox.com/store/asset/4082840116) and matching creator listings for [shot](https://create.roblox.com/store/asset/131859931053603) and [reload](https://create.roblox.com/store/asset/134316977450799) by shrstt. Search results establish availability only. Actual bundle contents, provenance, audio permission and visual fit remain unverified. No transaction or insertion.
