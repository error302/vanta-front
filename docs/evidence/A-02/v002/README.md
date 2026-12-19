# ZERO · A-02-B · PROPOSED · 18 December 2026

A-02-B implementation 7b560ca. Manifest hash normalized in follow-up. PROPOSED. Shared checkout contains separate uncommitted calibration, production bible, v001, M1 and documentation changes. Do not reset or sync over them.

Codex on Windows, main, baseline f3d69a9 plus the existing A-01 measurement and uncommitted v001 work. No approval, upload, asset ID, gameplay integration or publish. Blender 5.3.0 and Python 3.14.10. The v001 source, atlas and three FBXs still match all five original hashes. Do not rebuild over the originals.

## Review in this order

1. [Front](zero_front.png) · [Back](zero_back.png) · [Left](zero_left.png) · [Right](zero_right.png) · [Three-quarter](zero_three_quarter.png) · [Visor](visor_detail.png)
2. [First-person grip](fps_arms_arc7_grips.png) · [Wrist](wrist_detail.png) · [Open sight](fps_sight.png)
3. [Ready](pose_ready.png) · [Walk](pose_walk.png) · [Crouch](pose_crouch.png) · [Sprint](pose_sprint.png). These are four independent Blender poses. No animated clip is implied. The separate zero_pose_crouch_aim_test.png is an isolated bending stress test without the prop.
4. [Source and export measurements](a02_blender.json), [independent FBX checks](verified.json), [pose matrices](poses.json) and [versioned manifest](../../../../assets/art/operators/op_zero/manifest_v002.json).

## What changed

The v001 atlas wrote 128 pixels into each 256-pixel-high row. UVs sampled empty or incorrect tiles. v002 fills the full 4×2 atlas and projects polygon caps into their assigned tiles. The shared 512² atlas is packed in the .blend and embedded in each FBX. Palette islands intentionally share texels. This is a preview color workflow, unsuitable for unique detail bakes without a new layout.

A continuous pelvis joins the jacket to the trousers. Sleeves transport the ring orientation through bends. Rounded shoulders, separated fingers, laces, cuffs, seams and a continuous angular visor replace the early shapes. The FPS arms have a separate rig. The 508-triangle ARC-7 alignment prop has an open sight and fixed reference points. It is a visual proxy only.

## Measurements and limits

- A-01 measured scale 1.0. Blender (x,y,z) maps to Studio (−x,z,y). Front −Y becomes −Z. No extra scale, mirror or manual rotation. Predicted standing height 1.800 studs, width 0.9572 and depth 0.3460. Existing CyberZero GLB study measured 5.8492 studs high using its different pipeline. Never drop this proposal directly onto the live controller or change collision to fit it.
- Body 10,188 triangles, 5,284 weighted vertices, 16 bones including Root. FPS arms 3,340 triangles, 1,752 weighted vertices, seven bones including VMF_Root. Both have normalized weights with at most two influences. No weighted root. One shared material and 192,248-byte PNG. All three FBXs passed fresh Blender imports with the embedded PNG and UVs.
- Wrist flex of 0.28 radians moved 260 vertices per body hand and 612 per FPS hand. Both sides returned to rest with zero reported positional error. Four pairs of imported anchors agree to six decimal places. The ray through the Blender preview aperture cleared both arm and prop meshes. This does not prove finger contact or camera alignment in Roblox.
- First crouch test sank 0.01024 units. Restoring each foot's complete rest orientation at the ankle solved the twist. Final four poses stay within 0.000001 units of the floor and grip landmarks. Check hands against the prop, sleeve seams, knee deformation, head clearance and wrist weights by eye before locking them. No production high-poly bake, approved rig, near-plane or device proof yet.

## Reproduce from repository root

Use the supplied files first. Building rewrites v002 outputs, so use a separate working copy for regeneration. The last proxy-only refinement refreshed the three viewmodel renders with -- --proxy-only after the full generation. A clean run uses the full command below. Binary timestamps may change on rebuild. Keep the existing manifest intact for comparison.

~~~powershell
$blender = 'C:/Program Files/Blender Foundation/Blender 5.3/blender.exe'
$src = 'assets/art/operators/op_zero/source/vf_op_zero_bound_v002.blend'
python tests/check_zero_v002.py
python scripts/art/validate_asset.py assets/art/operators/op_zero/manifest_v002.json
& $blender -b --factory-startup --disable-autoexec -t 4 --python-exit-code 1 --python scripts/art/build_zero_v002.py
& $blender -b --factory-startup --disable-autoexec -t 4 --python-exit-code 1 --python scripts/art/verify_zero_v002.py
& $blender -b --factory-startup --disable-autoexec -t 4 $src --python-exit-code 1 --python scripts/art/review_zero_poses.py
~~~

The validator uses Pillow. The --init flag on tests/check_zero_v002.py only creates a missing manifest. A Blender thumbnail cache warning did not affect the saved file or fresh reopen. The source opens on the body. Use Alt+H in Object Mode to expose hidden FPS and proxy objects. Use the Outliner to isolate EXPORT_FPS and the grip proxy for inspection.

## Next action for the next agent

Run the two Python checks. In a separate disposable Studio scene use 3D Importer at the A-01 settings with upload disabled, if local preview is available. Preserve all unsaved work in the private S22 editor, including calibration models. Compare dimensions, handedness, skinning, joints, texture colors and anchor survival. Inspect the 1.80-stud proposal next to the actual R15 controller before deciding on a presentation-only adapter. Never change gameplay hit volumes. If local import requires cloud upload, stop at preview and obtain owner approval. Verify attachment semantics before writing a binding adapter. Record the importer version and screenshots and test FPS/TPS, stow, ADS, respawn and arm clearance. A-03 remains gated. Owner review of identity, scale and palette remains open.

2026-12-19 offline pointer: hashes, independent FBX content checks (embedded atlas, UV tiles, bone/anchor node names, no animation) and the exact remaining Studio preview steps are recorded in [the A-02 offline verification](../offline-verification-2026-12-19.md). No Studio import was run; `verified.json` is unchanged and A-02-B remains PROPOSED.
