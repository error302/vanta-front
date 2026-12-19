# A-01 · Calibration · READY FOR REVIEW (Studio measurement done)

Status: Blender half PASS. Studio measurement PASS for cube, dummy, axes, origin and joint rest transforms. Studio 3D Importer test: Action import is PASS (KeyframeSequence preserved). Material color is still OPEN: plain Blender colors do not import; a textured FBX variant assigns Approved texture IDs, but rendered color is not visually confirmed yet. A-01 is READY FOR REVIEW, not DONE.

Studio test: place 125122094923832 (`VANTA FRONT - S22 Test`), universe 10789359474, Studio 0.751.0.7511587, Edit mode. Private place, place version 0 at measurement, unsaved, not published. Model asset 86247066234035 was uploaded to the owner account (moderation Approved) and inserted into `Workspace.A01_Calibration_Test`.

## Built files

| File | SHA-256 | Notes |
|---|---|---|
| assets/art/_shared/calibration/vf_calibration_v001.blend | 7cf8abaf3ccfea023a83a2f87e792d34a97734dad6a5cb1de80ca912004f5bab | Editable source, Blender 5.3.0 |
| assets/art/_shared/calibration/vf_calibration_v001.fbx | 1a8de13cd7ff4b8de875160743a577bfd779ef810b4909122ebf8056c159c1c9 | Export copy, 238716 bytes |
| assets/art/_shared/export_presets/vf_fbx_calibration_v001.json | see docs/evidence/A-01/calibration_blender.json | Exact FBX properties and invocation |
| assets/art/_shared/import_calibration.json | — | Contract; `studioMeasured` filled from this test |
| assets/art/_shared/rig_contract.json | — | Proposed contract plus measured CyberDistrict bone inventory |
| assets/art/_shared/palette.json | — | Material keys, sRGB hex, starting roughness/metalness from bible §2.4 |
| assets/art/_shared/animation_catalogue.json | — | Proposed clip names, frames, loops, priorities and events from bible §5.2 |
| docs/evidence/A-01/studio_3d_importer_test.json | — | 3D Importer test result (original FBX and textured variant) |
| docs/evidence/A-01/vf_calibration_v001_textured_test.fbx | 3a93cb01af474c7aa92680d47820bfb36cf2bdaad0e107bed96a858867d252b8 | Test-only textured FBX variant with UVs and embedded solid-color PNGs |
| docs/evidence/A-01/make_textured_fbx.py | — | Blender script that builds the textured test variant |

## Exact command run

    "/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --factory-startup --disable-autoexec --python scripts/art/build_calibration.py

Output: `CALIBRATION OK {"blend": "7cf8abaf3ccf", "fbx": "1a8de13cd7ff", "cube": [1.0, 1.0, 1.0], "roundtrip": {"X": "+X", "Y": "+Y", "Z": "+Z"}, "rtScale": 1.0}`

## What the scene contains

- 1×1×1 Blender unit cube `MESH_Cal_Cube_1u` at center Z=0.5.
- Origin marker `MESH_Cal_Origin` at (0,0,0) and axis boxes +X, +Y, +Z. Amber markers sit only at +X (0.72,0,0.06) and +Y (0,0.72,0.06).
- Dummy `MESH_Cal_Dummy_180`, bottom Z=0, top Z=1.80, with nine landmark tick bars at bible §2.2 heights (0.081 to 1.800).
- Rig `RIG_Cal`: bones CalRoot, CalJoint1, CalJoint2; weighted mesh `MESH_Cal_Weighted`; Action `vf_anim_cal_probe_v001` at 30 fps, frames 0/15/30.

## Measured in Blender (actual)

- Cube bounds: 1.0 × 1.0 × 1.0, center Z=0.5.
- Dummy height: 1.80, bottom 0.0.
- FBX reimport into a clean Blender scene: cube 1.0 × 1.0 × 1.0, dummy 1.80, axis boxes stay +X/+Y/+Z, scale 1.0.

Full JSON: `docs/evidence/A-01/calibration_blender.json`.

## Measured in Roblox Studio (actual)

Full JSON: `docs/evidence/A-01/studio_measurements.json`. Screenshot: `docs/evidence/A-01/studio_import.png`.

- **Scale S = 1.0 stud per Blender unit.** `MESH_Cal_Cube_1u` size = 1.0 × 1.0 × 1.0 studs, same as the Studio 1×1×1 Part `A01_Studio_1x1x1_Part` placed beside it. Dummy size = 0.16 × 1.8 × 0.16 studs, height 1.8. Model scale = 1.0. No hand rescale.
- **Axis mapping:** Blender +X → Studio −X, Blender +Y → Studio +Z, Blender +Z → Studio +Y (up). Blender front −Y → Studio −Z. The mapping is a proper rotation, not a mirror. Checked by the amber +X and +Y markers and the three axis boxes.
- **Origin behavior:** importer adds transparent `RootPart` (2×2×1, PrimaryPart) and `PackageLink`. Model pivot = Blender world origin. MeshParts keep their Blender object origins: origin marker at pivot, cube center 0.5 above pivot, dummy 0 to 1.8 above pivot, tick bars 0.1 toward −Z. The model arrived at world (0, 1.0, −5.139998).
- **Joint rest transforms preserved:** `RootPart > CalRoot > CalJoint1 > CalJoint2`. Local offsets match the axis mapping: CalJoint1 at (0, 1, 0), CalJoint2 at (−0.3, 0.5, 0). `MESH_Cal_Weighted` sits at the CalJoint2 rest position (−0.3, 2.5, −5.139998).

## 3D Importer test (2026-12-18)

Full JSON: `docs/evidence/A-01/studio_3d_importer_test.json`. Path: Studio built-in 3D Importer (`MeshImporter` / Toggle, Import Preview, Studio Default preset, Upload to Roblox checked). Private place 125122094923832, Edit, unsaved, not published. The importer uploaded new mesh and image assets to the owner account (userId 5772843256).

- **Action: PASS.** Import of the original `vf_calibration_v001.fbx` created a `KeyframeSequence` named `Scene` at `ServerStorage.RBX_ANIMSAVES.vf_calibration_v001` (from the model's `AnimSaves` ObjectValue). It has 31 keyframes from 0 to 1.0 s at 30 fps, `Loop = true`, `Priority = Action`. `CalJoint2` turns 0° at 0 s, 90° about local Y at 0.5 s, and 0° at 1.0 s. No Animation asset ID is created; the sequence is local to the place.
- **Scale, axes, bones:** same as the Model-upload test (S = 1.0, +X→−X, +Y→+Z, +Z→+Y up, front −Y→−Z, bones keep rest offsets).
- **Plain color: NOT PRESERVED.** The original FBX has 7 `DiffuseColor` entries, but the 3D Importer also imported every MeshPart as default grey `0.639, 0.635, 0.647`, Plastic, with no texture or SurfaceAppearance. Both tested paths drop plain Blender colors.
- **Textured FBX variant test:** `vf_calibration_v001_textured_test.fbx` adds six 8×8 solid PNGs from the Base Colors, embeds them (`embed_textures = true`), and adds a trivial UV layer (boxes had no UVs). Import assigned six Approved image assets as `TextureID` on all MeshParts (for example cube `rbxassetid://119516416271780`, dummy `rbxassetid://127309512073908`, marker/ticks `rbxassetid://98108593916642`) and kept the Action (`KeyframeSequence` with 31 keyframes, 90° at 0.5 s). **Rendered color is PENDING:** captured viewport frames still showed grey parts, so color preservation is NOT yet visually confirmed.
- **Model upload path limits remain:** the Open Cloud Model upload path (asset 86247066234035) still has no Action and no color; use the 3D Importer path for animation.
- Imported BaseParts arrived unanchored (19 of 19). Three test models stay at workspace root in the unsaved private place: `Workspace.vf_calibration_v001`, `Workspace.vf_calibration_v001_textured_nouv` (superseded) and `Workspace.vf_calibration_v001_textured_uv`. No save or publish was done.

## Next step

2026-12-18 recheck: `Workspace.vf_calibration_v001_textured_uv` was still present with `TextureID` values on the cube and dummy. A Studio viewport capture showed some colored calibration markers, but nearby test copies made attribution uncertain. The Studio bridge disconnected before an isolated screenshot could be saved. Rendered color remains **OPEN**.

1. Open the private test place after a texture reload/reopen and check whether the `TextureID` colors render on `Workspace.vf_calibration_v001_textured_uv`; capture a screenshot that shows the colors. Until then, mark material color as OPEN.
2. Owner reviews these measurements and the color limit. Then A-02 can start at scale S = 1.0 with the recorded axis mapping.
3. For future animated assets, use the 3D Importer path (Action preserved) and add baked color textures plus UVs for material color; confirm color rendering in Studio before signoff.

2026-12-19 offline pointer: [A-02 offline verification](../A-02/offline-verification-2026-12-19.md) checked the later A-02 v002 exports (hashes + FBX content, no Studio). A-01 material color remains OPEN pending rendered-color confirmation in Studio.
