# A-00-B offline artifact audit · 18 December 2026

The live Studio transport was unavailable, so the saved-place comparison was run offline with `lune run tests/AuditPreview.luau M1-04-F`. This reads `places/Vanta-Studio-M1-04-F.rbxl`, `docs/evidence/A-00-B/blender.json`, the two GLBs and `src/client/CyberRig.luau` without opening an editor.

## Result

PASS. Standard output:

```
ARC7 4776
CyberZero 14266
```

Fresh `comparison.json` was written. The audit asserts:

- `CyberRig` source in the saved place matches the checkout exactly (after CRLF/trailing-space normalization).
- 15 rig links and 15 Blender bones, identical names and parent chains, none unused.
- Each GLB node maps to a uniquely named Studio `MeshPart` with a matching triangle count and no skin/animation in the static preview.
- GLB bounds (converted at the legacy 1/0.28 scale) and saved Studio `MeshPart.Size` agree within 0.001 studs for all 17 meshes. Largest observed delta is `2.38e-7` studs; most are exactly zero.
- Every mesh has both a `MeshId` and a `TextureID`.

## Known limitation recorded, not a regression

Rig pivot `distance` values between the Blender rest pose and the saved `CyberRig` links are non-zero: 0.018–0.167 studs (largest `LowerTorso` 0.167, `LeftFoot`/`RightFoot` 0.129). These are the legacy 5.85-stud CyberZero study, fitted by eye under its own 1/0.28 pipeline. The audit checks structure and bounds, not pivot distance, so this passes. Do not inherit these pivots into the measured A-01/A-02 pipeline, which uses S = 1.0 and Blender (x,y,z) → Studio (−x,z,y).

## Still open

No live Studio 3D Importer comparison, texture appearance check, Play deformation test or owner identity approval was performed in this pass. A-00 and A-02 identity/rig gates remain open. No place save, publish or upload.
