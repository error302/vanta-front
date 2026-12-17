# A-01 · Blender calibration source · BLOCKED ON STUDIO IMPORT

Status: Blender half PASS, Studio half NOT RUN. A-01 stays OPEN until the FBX is imported into a private Studio test place and `studsPerBlenderUnit` is measured.

## Built files

| File | SHA-256 | Notes |
|---|---|---|
| assets/art/_shared/calibration/vf_calibration_v001.blend | 7cf8abaf3ccfea023a83a2f87e792d34a97734dad6a5cb1de80ca912004f5bab | Editable source, Blender 5.3.0 |
| assets/art/_shared/calibration/vf_calibration_v001.fbx | 1a8de13cd7ff4b8de875160743a577bfd779ef810b4909122ebf8056c159c1c9 | Export copy, 238716 bytes |
| assets/art/_shared/export_presets/vf_fbx_calibration_v001.json | see docs/evidence/A-01/calibration_blender.json | Exact FBX properties and invocation |
| assets/art/_shared/import_calibration.json | — | Contract; Studio fields still null |
| assets/art/_shared/rig_contract.json | — | Proposed contract plus measured CyberDistrict bone inventory |
| assets/art/_shared/palette.json | — | Material keys, sRGB hex, starting roughness/metalness from bible §2.4 |
| assets/art/_shared/animation_catalogue.json | — | Proposed clip names, frames, loops, priorities and events from bible §5.2 |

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

## Not verified

- Roblox Studio import, actual axis mapping in Studio, object origin behavior, joint rest transforms, and the conversion factor S (studs per Blender unit).
- `bake_space_transform` and `apply_scale_options` are starting exporter values; they are accepted only after Studio confirms them.

## Next step (Studio needed)

1. In a private Roblox test place (not the published game), import `assets/art/_shared/calibration/vf_calibration_v001.fbx` with default Avatar/General import. No hand rescaling.
2. Put one 1×1×1 Studio Part next to `MESH_Cal_Cube_1u`. Record cube edge in studs = S, the axis that points up, and where the +X/+Y amber markers land.
3. Check `MESH_Cal_Dummy_180` height, tick order, and that the Action moves only `MESH_Cal_Weighted`. Capture one screenshot/log here.
4. Fill `studioMeasured` in `assets/art/_shared/import_calibration.json` with real values and the Studio build. Only then set A-01 to READY FOR REVIEW.
