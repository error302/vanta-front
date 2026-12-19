# A-02 v002 offline verification · 2026-12-19

Status: **offline verification only**. No Roblox Studio session or studio MCP bridge was connected for this pass, so no Studio claim is made. **A-01 remains READY FOR REVIEW** and **A-02 / A-02-B remains PROPOSED**; `docs/evidence/A-02/v002/verified.json`, `a02_blender.json`, `poses.json` and `assets/art/operators/op_zero/manifest_v002.json` were not modified. No asset was regenerated, uploaded, saved or published, and no commit was made.

Environment: Windows, `C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK`, branch `main`, HEAD `aa90ad4`, Blender 5.3.0 (`C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`), Python 3.14.10, Pillow 12.3.0.

Working tree: the v002 evidence/export files are unchanged and tracked by hash below. Unrelated working-tree changes outside this pass appeared under `src/` during the session (`src/client/menu/Components.luau` modified, `src/client/HarborMath.luau` untracked) and were left untouched; they are outside A-02 evidence ownership and not part of this verification.

## 1. Commands run and actual output

Before editing the test (baseline):

```
$ python tests/check_zero_v002.py
A-02 PROPOSED checks passed {'triangles': {'body': 10188, 'fpsArms': 3340, 'arc7GripProxy': 508}, 'uniqueMaterials': 1, 'textureBytes': 192248}
exit 0

$ python tests/check_zero_manifest.py
ZERO manifest verified {'triangles': 14266, 'uniqueMaterials': 1, 'textureBytes': 424275}
exit 0
```

After adding the FBX binary-content assertions to `tests/check_zero_v002.py` (see section 4):

```
$ python tests/check_zero_v002.py
A-02 PROPOSED checks passed {'triangles': {'body': 10188, 'fpsArms': 3340, 'arc7GripProxy': 508}, 'uniqueMaterials': 1, 'textureBytes': 192248}
CHECK_V002_EXIT=0

$ python tests/check_zero_manifest.py
ZERO manifest verified {'triangles': 14266, 'uniqueMaterials': 1, 'textureBytes': 424275}
CHECK_MANIFEST_EXIT=0

$ python scripts/art/validate_asset.py assets/art/operators/op_zero/manifest_v002.json
op_zero [PROPOSED] 6 checks, 0 errors
  ok   source hash ok: assets/art/operators/op_zero/source/vf_op_zero_bound_v002.blend
  ok   spec hash ok: assets\art\operators\op_zero\spec.json
  ok   export hash ok: assets/art/operators/op_zero/exports/vf_op_zero_bound_v002.fbx
  ok   export hash ok: assets/art/operators/op_zero/exports/vf_op_zero_fps_arms_v002.fbx
  ok   export hash ok: assets/art/operators/op_zero/exports/vf_arc7_grip_proxy_v002.fbx
  ok   export hash ok: assets/art/operators/op_zero/source/vf_op_zero_atlas_v002.png
VALIDATE_EXIT=0
```

`scripts/art/verify_zero_v002.py` was **not** executed directly because it overwrites `docs/evidence/A-02/v002/verified.json`. A read-only temp copy (root pointed at the repo, output redirected to `%TEMP%\opencode\verified_rerun.json`) run under headless Blender exited 0, printed `VERIFIED body ...`, `VERIFIED fpsArms ...`, `VERIFIED arc7GripProxy ...`, and produced a file whose SHA-256 (`84f15928ff8e03195664f75d539a4812266a348630ba9b31f3628081b914d707`) is identical to the checked-in `verified.json`.

Headless Blender reimport probe (`blender.exe -b --factory-startup --disable-autoexec --python-exit-code 1 --python %TEMP%\opencode\vf_probe_v002.py -- <repo>`, read-only, temp script) and pure-Python FBX 7400 binary parser (`%TEMP%\opencode\fbx_probe.py`, `fbx_probe3.py`, `fbx_probe5.py`) were run for independent content checks; results are summarized in section 3.

## 2. Hash verification

Independently recomputed with SHA-256 and compared with both `assets/art/operators/op_zero/manifest_v002.json` and `docs/evidence/A-02/v002/a02_blender.json`:

| File | Bytes | SHA-256 | manifest_v002 | a02_blender.json |
|---|---:|---|---|---|
| `assets/art/operators/op_zero/exports/vf_op_zero_bound_v002.fbx` | 479404 | `8329050c8542e9e2ad80bd1bbc86454c7306545f4c4de11cf2119eeecd72e803` | match | match |
| `assets/art/operators/op_zero/exports/vf_op_zero_fps_arms_v002.fbx` | 320940 | `36bb06fc224baa3ebaf1295bc8d944115a27dfd8cc3996d3a13f41679aad1459` | match | match |
| `assets/art/operators/op_zero/exports/vf_arc7_grip_proxy_v002.fbx` | 224828 | `a34f5f78fea2d4a01e3f39b7a83a096b17649ed2ef3517a1ee2fd25e3c6875cd` | match | match |
| `assets/art/operators/op_zero/source/vf_op_zero_atlas_v002.png` | 192248 | `284c2715154b8d6d8df8f17607f54f51f476c9a5a1d025d2288a0dcb2dff19ba` | match | match |
| `assets/art/operators/op_zero/source/vf_op_zero_bound_v002.blend` | 541735 | `b7510e18f2ec5ed159c49217b0f8b9ba744f384339e33e448da39970beac279e` | source match | match |

All 5 files match both evidence records. `manifest_v002.json` status is `PROPOSED`; `verified.json` status is `PROPOSED`, `studioImported: false`.

## 3. FBX content verified offline (independent of exporter JSON)

### Blender 5.3 headless reimport

All three FBX report FBX version 7400, each embeds the 512×512 atlas PNG exactly once, and each reimports with `actions: 0` (matches `bake_anim=False` and the static-pose evidence).

| Export | Mesh | Verts / tris | Mesh bounds size (Blender X,Y,Z) | Rig / bones | Anchors (empties) |
|---|---|---|---|---|---|
| `vf_op_zero_bound_v002.fbx` | `vf_op_zero_bound` | 5284 / 10188 | 0.957218, 0.345983, 1.8 | `RIG_ZeroA02`, 16 bones `Root, LowerTorso, UpperTorso, Head, LeftUpperArm, LeftLowerArm, LeftHand, RightUpperArm, RightLowerArm, RightHand, LeftUpperLeg, LeftLowerLeg, LeftFoot, RightUpperLeg, RightLowerLeg, RightFoot` | none; 15 vertex groups, `ARMATURE` modifier, material `mat_zero_atlas_a02`, UVMap 18680 loops u 0.025–0.975, v 0.05–0.95 |
| `vf_op_zero_fps_arms_v002.fbx` | `vf_op_zero_fps_arms` | 1752 / 3340 | 0.614853, 0.556026, 0.274223 | `VMF_ZeroA02`, 7 bones `VMF_Root, VMF_RightUpperArm, VMF_RightLowerArm, VMF_RightHand, VMF_LeftUpperArm, VMF_LeftLowerArm, VMF_LeftHand` | 7 empties: `AudioAnchor`, `CosmeticSlotA`, `CosmeticSlotB`, `EffectAnchor`, `GripAnchor`, `SupportGripAnchor`, `ViewAnchor`; 6 vertex groups, `ARMATURE` modifier, same atlas material, UVMap 5944 loops u 0.025–0.975, v 0.05–0.95 |
| `vf_arc7_grip_proxy_v002.fbx` | `vf_arc7_grip_proxy` | 312 / 508 | 0.101, 0.642, 0.338655 | root empty `ARC7_GripProxyRoot`, no armature | 7 empties total: `ARC7_GripProxyRoot`, `ARC7_CosmeticA`, `ARC7_CosmeticB`, `ARC7_GripFront`, `ARC7_GripRear`, `ARC7_MuzzleRef`, `ARC7_SightRef`; 0 vertex groups, same atlas material, UVMap 952 loops u 0.025–0.725, v 0.05–0.95 |

Anchor world coordinates from the reimport match `a02_blender.json`/`verified.json` anchor predictions, e.g. FPS `GripAnchor [-0.045,-0.36,-0.105]`, `SupportGripAnchor [0.045,-0.5,-0.085]`, `ViewAnchor [-0.02,-0.55,0.047]`; proxy `ARC7_GripRear [-0.045,-0.36,-0.105]`, `ARC7_GripFront [0.045,-0.5,-0.085]`.

### Pure-Python FBX 7400 binary parse

- **Body**: Objects: 1 Geometry, 1 Material (`mat_zero_atlas_a02`), 1 Texture (`base_color_texture`, type `TextureVideoClip`), 1 Video (`vf_op_zero_atlas_v002`), 18 Models (1 `Null` `RIG_ZeroA02`, 1 `Mesh` `vf_op_zero_bound`, 16 `LimbNode` bones), 17 Deformers (1 Skin, 16 Clusters), 17 NodeAttributes. Connections link `Video -> Texture -> Material -> Model`.
- **Material**: `Properties70` `DiffuseColor [0.8, 0.8, 0.8]`; the visible color comes from the linked texture, not from a per-material stored color.
- **Atlas**: the `Video` node `Content` property is byte-identical to `source/vf_op_zero_atlas_v002.png` and the PNG byte sequence occurs exactly once in each FBX.
- **UV**: one `LayerElementUV` named `UVMap`, `MappingInformationType ByPolygonVertex`, `ReferenceInformationType IndexToDirect`; 18,276 UV pairs / 18,680 indices (body), 5,830 / 5,944 (fps), 781 / 952 (arc). Every UV lies inside the 10%–90% inset of one of the 4×2 atlas tiles; tiles used: body `[0,1,2,3,4,5,6]`, fps `[0,1,2,3,4]`, proxy `[0,1,2,4,6]`.
- No `AnimationStack`/`AnimationCurve` objects in any FBX.

## 4. Focused check addition (`tests/check_zero_v002.py`)

Gap before: `tests/check_zero_v002.py` validated evidence JSON, file hashes, atlas palette pixels and PNG renders, but never opened the FBX files — a changed or empty FBX structure (dropped embedded texture, missing UV layer, wrong bone/anchor names, added animation) would only be caught indirectly by the hash matching evidence JSON, not by inspecting export content.

Change (only `tests/check_zero_v002.py`, +132 lines, read-only standard library parser using `struct`/`zlib`): `fbx_nodes()` reads FBX 7.x binary nodes; `fbx_content()` asserts per exported FBX: header/version 7400; no animation stacks/curves; exactly one Geometry/Material/Texture/Video; `Video.Content` occurs exactly once and equals the shipped atlas PNG bytes; `Video -> Texture(base_color_texture) -> Material -> Mesh Model` connections exist; `LayerElementUV` is `ByPolygonVertex`/`IndexToDirect` with index count equal to `PolygonVertexIndex` and every UV inside a tile inset; mesh name, LimbNode bone names and Null anchor names match the names in `a02_blender.json` (`bodyFbx`: rig null only; `fpsFbx`: rig + 7 anchors; `arcFbx`: root + 6 anchors), and at least one tile is used.

Before/after result: baseline both checks exited 0; after the change both still exit 0 without altering `manifest_v002.json` or any evidence JSON. A negative self-check passed the tampered/other inputs into `fbx_content` and all were rejected:

```
baseline v002 body: {'mesh': 'vf_op_zero_bound', 'material': 'mat_zero_atlas_a02', 'texture': 'base_color_texture', 'atlasEmbedded': True, 'uvCoords': 18276, 'tilesUsed': [0, 1, 2, 3, 4, 5, 6], 'nulls': ['RIG_ZeroA02']}
rejected: v002 body with atlas bytes zeroed -> embedded texture differs from v002 atlas PNG
rejected: v001 body FBX vs v002 atlas -> embedded texture differs from v002 atlas PNG
rejected: A-01 calibration textured FBX vs v002 atlas -> unexpected animation
```

## 5. Plain color vs textured UV: conclusion from source evidence

**Conclusion: the v002 exports use the textured-UV material path, not plain Blender material colors. In Studio the expected route for color is the built-in 3D Importer with embedded texture + UVs; plain `DiffuseColor` alone was already shown to be dropped. Rendered color for v002 is nevertheless unconfirmed until a Studio preview screenshot exists.**

Evidence:

1. **Exporter config** — `scripts/art/build_zero_v002.py` lines 812–827: `EXPORT_PROPS` uses `bake_anim=False`, `path_mode="COPY"`, `embed_textures=True`; lines 55–57 define 8 palette material keys, but lines 124–146 assign a single shared material (`ATLAS_MAT`) and create `UVMap` loop UVs mapped into per-tile 0.10–0.90 insets. The reimport probe and binary parse confirm one `mat_zero_atlas_a02` material with an `Image Texture` node pointing to the 512×512 `vf_op_zero_atlas_v002` image embedded in the FBX (hasData true).
2. **A-01 Studio 3D Importer test** — `docs/evidence/A-01/studio_3d_importer_test.json`:
   - `testA_originalFbx.materials` (lines 56–63): `"preserved": false`, `"allMeshPartsColor": [0.639216, 0.635294, 0.647059]`, `"allMeshPartsMaterial": "Enum.Material.Plastic"`, `"textureIds": []` — plain Blender `DiffuseColor` (7 entries in the FBX) was ignored.
   - `testB_texturedFbxVariant.stepB2_withUv` (lines 108–167): adding six solid-color PNGs + UVs + `embed_textures = true` caused the 3D Importer to assign Approved image assets as `TextureID` to every MeshPart (`"textureAssignments": "CONFIRMED..."`, lines 165–167) while MeshPart.Color stayed default grey; `"visualConfirmation": "PENDING: captured Studio viewport frames still showed grey parts..."`.
   - `conclusion.materialColor` (line 192): material color preservation stays OPEN until rendered colors are visually confirmed; `docs/evidence/A-01/README.md` lines 58–60 and 65–69 repeat this and recommend the 3D Importer path with baked color textures + UVs and an isolated Studio screenshot. The Open Cloud Model upload path (asset 86247066234035) also had no color and no Action.
3. **A-02 v001 Studio check** — `docs/evidence/A-02/README.md` lines 7–11: the v001 body and FPS arms were checked in Studio as single textured MeshParts; the v001 body was seen atlas-textured in a live viewport capture, but v002 has a different shared 512×512 atlas and different UV layout and has not been imported. `docs/evidence/A-02/axis_diagnosis.md` line 14: v001 check proved scale and unsigned extents only; signed axes, grab empties becoming Attachments, and deformation/animation remain unverified; FBX was static (`bake_anim=false`).

Implication: v002 no longer depends on plain Blender colors; its intended color delivery is the single embedded atlas PNG sampled through per-tile UVs. Do not classify material color as PASS for v002 until the Studio 3D Importer preview shows an Approved texture assigned and visible non-grey colors for these exact files.

## 6. Gaps

Closed by this offline pass:

- Hash equality of all 5 v002 files against `manifest_v002.json` and `a02_blender.json`.
- FBX structure (7400, embedded atlas byte identity, material/texture/video link, UV layer and tile insets, mesh/bone/anchor node names, absence of animation) now asserted by `tests/check_zero_v002.py`, not only by hash pinning.
- Independent Blender reimport of all three FBX confirms geometry counts, bounds, one atlas material/image, bone counts/names, empty anchors and no Actions; read-only rerun of `verify_zero_v002.py` reproduces `verified.json` byte-for-byte.

Still open (cannot be closed offline):

- **No Studio import of v002** (`studioImported: false`); Studio MCP was not connected in this pass.
- **Rendered color / TextureID assignment in Studio** for v002 is unverified; same pending state as A-01.
- **1.80-stud fit vs stock R15** is predicted from Blender bounds and A-01 scale S=1.0; not measured against the Studio R15 envelope.
- **Signed axes / handedness** of mapped anchors are predicted (`verified.json` lists Studio-predicted coordinates such as FPS `GripAnchor [0.045,-0.105,-0.36]`); only A-01 calibration markers support the axis map, not v002 asymmetric landmarks.
- **Anchors as Studio Attachments**: exported as FBX Null/empty nodes (names verified). v001 Studio check showed grip empties did not appear as Attachments, so how Studio represents them for v002 and whether they are usable for grip alignment is unknown.
- **FBX anchor/bone positions**: the check addition verifies node names/count and mesh/anchor/rig relationships, not translated node coordinates inside the FBX; coordinates were cross-checked separately via the Blender reimport probe against `a02_blender.json`.
- **Skinning/animation in Play**: v002 exports contain no Actions/curves (static, `bake_anim=false`); no KeyframeSequence expected. Wrist flex in the evidence came from Blender scripts; Play-mode deformation, arm clearance, FPS/TPS, stow/ADS, attachment binding and gameplay integration are untested.
- **Art/approval gaps** unchanged: atlas palette islands intentionally share texels (preview-only, not unique detail bakes); ARC-7 is a 508-triangle visual grip proxy only; identity, palette and rig-contract owner review remain open.

## 7. Remaining Studio preview steps (exact)

Target: private place `125122094923832` (`VANTA FRONT - S22 Test`), universe `10789359474`, Studio `0.751.0.7511587`, Edit mode (last recorded as private, unsaved, not published, placeVersion 0). Preserve existing unsaved owner work (A-01 calibration models, v001 models and any other work). Do not save, publish, or replace the live controller or collision. The 3D Importer `Upload to Roblox` option uploads mesh/image assets to the owner account (userId 5772843256 per A-01 evidence); only proceed with upload if the owner has approved this, otherwise stop at local preview and record the blocker.

1. Reconnect Studio MCP (or drive Studio UI) in the private place and record the current Studio version, place state, and a fresh screenshot before importing.
2. Open the built-in 3D Importer (`MeshImporter` / Toggle) and import `assets/art/operators/op_zero/exports/vf_op_zero_bound_v002.fbx` with A-01 settings: Studio Default preset, Rig Type Custom, Rest Pose Animation "Default with rotations", Set Pivot to Scene Origin checked, no hand scale/rotation. Record importer settings and any uploaded asset IDs.
3. Check the imported body in Edit mode:
   - MeshPart `vf_op_zero_bound`, size approx **0.957 × 1.800 × 0.346 studs** (Studio X/Y/Z; Blender X,Y,Z → Studio −X, +Z, +Y), pivot=Blender origin.
   - `TextureID` assigned to an Approved image asset; capture an isolated viewport screenshot showing non-grey palette colors (graphite/vanta/crimson/silver/charcoal/rubber/clearcoat/amber) and no obvious UV tile swap or pulled-tile colors. Record `SurfaceAppearance`/Material state.
   - Bone hierarchy `RIG_ZeroA02` with **16 bones** (`Root` … `RightFoot`) and rest offsets.
   - Compare the 1.80-stud height against the Studio 1×1×1 part and the real R15 controller envelope; record signed-axis/handedness evidence using an asymmetric landmark (e.g. left/right hand or asymmetric anchor offset) rather than bounds alone.
4. Repeat the same 3D Importer step with `vf_op_zero_fps_arms_v002.fbx` and `vf_arc7_grip_proxy_v002.fbx`:
   - FPS arms: size approx **0.615 × 0.274 × 0.557 studs** (Studio X/Y/Z), `VMF_ZeroA02` **7 bones**, same embedded atlas/TextureID; record whether the 7 anchor nodes (`AudioAnchor`, `CosmeticSlotA`, `CosmeticSlotB`, `EffectAnchor`, `GripAnchor`, `SupportGripAnchor`, `ViewAnchor`) import as Attachments or otherwise, and their Studio positions against `verified.json` predictions (e.g. `GripAnchor [0.045, -0.105, -0.36]`).
   - ARC-7 proxy: size approx **0.101 × 0.339 × 0.642 studs**, 0 bones, 7 anchor/root nodes (`ARC7_GripProxyRoot` …); check node types and positions; treat as alignment proxy only.
5. Confirm no `KeyframeSequence`/animation clip appears (static FBX). Do not expect Play-mode animation from these files; if needed, export a separate Action clip and test through the 3D Importer path as A-01 did.
6. Record results in `docs/evidence/A-02/` (new Studio check JSON + isolated screenshots; identify exact imported file SHA-256s, Studio version and device). Do not rewrite `verified.json` claims without owner review.

**What would promote v002:** all three FBX imported cleanly in the private place with measured sizes matching the predictions at S=1.0, confirmed signed axis/handedness, `TextureID` assigned and rendered colors visually confirmed in isolated screenshots, bone counts/hierarchy and anchor node survival/semantics recorded (or explicitly reviewed as a known limitation), no added animation assumed, and owner approval of identity, scale, palette and rig contract. Until then A-02-B stays **PROPOSED** (or BLOCKED on owner approval if upload/preview access is unavailable) and A-01 material color stays **OPEN**.
