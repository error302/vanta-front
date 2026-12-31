# OPERATOR-04 — ECHO cream/black variant (local review only)

Status: **READY FOR REVIEW** (review gate; not integrated). One refined local variant of the approved OPERATOR-03 ECHO candidate. The original candidate, its materials, license files, source textures and animation clips are untouched. No Studio Play, no upload, no publish, no spending, no codebase or menu change.

## 1. Preserved baseline (verified unchanged after the build)

| File | SHA-256 | State |
| --- | --- | --- |
| `local-work/art-sources/OPERATOR-03_ECHO_CANDIDATE/candidate/ECHO_candidate.blend` | `d4254546…525ce11` | unchanged |
| `local-work/art-sources/OPERATOR-03_ECHO_CANDIDATE/candidate/ECHO_candidate.glb` | `02613842…a6638945` | unchanged |
| Rocketbox MIT FBX + 7 TGA maps in `local-work/art-sources/ROCKETBOX_MIT_REVIEW/` | match `SHA256SUMS.txt` | unchanged |

Sources: Microsoft Rocketbox `Male_Adult_04` (MIT, (c) 2020 Microsoft), motion from KinemIQ/Quaternius CC0 idle and walk (already baked into `ECHO_Idle` / `ECHO_Walk`; no new clip added).

## 2. Variant outputs

Folder: `local-work/art-sources/OPERATOR-04_ECHO_VARIANT/` (same canonical `art-sources`, no sibling folder).

| Output | Path | Bytes | SHA-256 |
| --- | --- | --- | --- |
| Blend | `OPERATOR-04_ECHO_VARIANT/candidate/ECHO_variant_cream_black.blend` | 612,159 | `7a918087717b3549b684dbc91afd8116a846de32e8a9aaaabda61fc13ae9d6d4` |
| GLB | `OPERATOR-04_ECHO_VARIANT/candidate/ECHO_variant_cream_black.glb` | 30,928,156 | `771682c1ea2aaaba275a0c98dcb9e53f3345fafed11286d2e19ef398d3f864a2` |
| New body atlas | `OPERATOR-04_ECHO_VARIANT/textures/ECHO_body_color.png` | 3,844,653 | `827c2ffb773c940f84974ccf8b13bef6963395c38d44e3eabe36661f1a16bb25` |
| License receipt | `OPERATOR-04_ECHO_VARIANT/LICENSE_RECEIPT.txt` | — | — |

The blend links textures by relative path: the new body atlas at `//../textures/ECHO_body_color.png`; the six non-body maps at `//../../ROCKETBOX_MIT_REVIEW/Textures/`. `ROCKETBOX_MIT_REVIEW` and `OPERATOR-04_ECHO_VARIANT/textures/` must stay in place.

## 3. Palette and materials

`scripts/recolor_textures.py` writes a recoloured copy of the MIT body colour atlas; the original `.tga` is read-only input. Detail is kept from the source luminance/value.

| Source region in body atlas | Output | Pixels |
| --- | --- | --- |
| Blue/cyan accents (hood lining, tee, belt, shoe trim) | cream (237,228,208), shaded | 4.63 % |
| Magenta/pink accents (tee print, laces) | deep black detail | 0.29 % |
| Brown cargo trousers | cool charcoal/black | 25.76 % |
| Greys/whites (sneakers, hood lining, trims) | cream / warm bone (196,186,164) | 12.10 % |
| Dark fabric (jacket, zipper, seams) | deep black (18,19,23) | 47.60 % |
| Warm grey fallback | warm bone | 1.54 % |
| Skin and hands (bottom-corner hand region + skin-tone rule) | original pixels kept | 8.09 % |

Material links (checked on the saved blend):

| Material | Textures | State |
| --- | --- | --- |
| `m006_body` | `ECHO_body_color.png` (sRGB, new) + `m006_body_normal.tga` + `m006_body_specular.tga` (Non-Color, originals) | linked, Principled → Output |
| `m006_head` | `m006_head_color.tga`, `m006_head_normal.tga`, `m006_head_specular.tga` (originals) | linked; face, hair, eyes unchanged |
| `m006_opacity` | `m006_opacity_color.tga` (original) | linked; alpha linked, blend method HASHED |
| `ECHO_Visor_Black`, `ECHO_Visor_Cream` | flat colours, no images | linked |

All 7 image texture nodes resolve to real files and are connected. No texture size was reduced and no new image map was invented.

## 4. Geometric visor

`ECHO_Visor` is a new, purely decorative brow visor: a wrapped chevron band with a black face and a thin cream inlay strip. It is a separate mesh object with two flat materials.

| Item | Measured |
| --- | --- |
| Geometry | 150 vertices, 136 polygons (268 triangles in GLB) |
| Rest bounds | x -0.1420..0.1420, y -0.1985..-0.0698, z 1.7831..1.8390 m |
| Placement | above the eye line (eyes about z 1.75 m); face, eyes and mouth stay visible |
| Binding | 150 / 150 vertices weighted 1.0 to `Bip01 Head`; ARMATURE modifier → `Bip01` |
| Motion | follows the head in idle and walk (walk centroid frame 0 / 16 / 31: (0.0492,-0.3335,1.7449) / (-0.0515,-0.3330,1.7672) / (0.0008,-0.3530,1.7600)) |

The visor floats just in front of the hairline by design. It does not touch the head mesh, so it cannot deform the face.

## 5. Verification measurements (actual)

Logs and JSON: `verify_log.txt`, `verify_metrics.json`, `build_log.txt`, `build_metrics.json`, `recolor_metrics.json` in this folder (`docs/evidence/OPERATOR-04/`). Same hand-clearance test as OPERATOR-03 (15 cm near-contact cap, 6-direction ray parity, majority ≥ 4/6), run on every idle and walk frame.

| Check | Result |
| --- | --- |
| Rig binding | **Pass** — 80 bones, 80 vertex groups, 0 unmatched, 0 unweighted, max 4 influences; 4,752 verts / 8,684 polys / 1 UV layer unchanged from baseline |
| Material links | **Pass** — see section 3; `material_links_ok = true` |
| Complete hands | **Pass** — 818 hand-dominant vertices, 32 hand/finger groups, both hands with thumbs and fingers |
| Idle deformation (76 frames) | **Pass** — 0 hand vertices inside torso; nearest 84.47 mm; min Z -0.0000; same as baseline |
| Walk deformation (40 frames) | **Pass** — 0 hand vertices inside torso; nearest 81.27 mm; min Z -0.0000; same as baseline |
| Inclusive bounding box | x -0.3879..0.4200, y -0.4952..0.4856, z -0.0000..1.8669 m (width 0.8079, depth 0.9808, height 1.8669 m) |
| Idle loop seam (frame 75 vs 0) | max joint position delta **4.622 mm**, max rotation delta **0.508°**; max per-frame step 4.59 mm / 0.59° |
| Walk loop seam (frame 39 vs 0) | max joint position delta **23.200 mm** (Bip01 R Toe0), max rotation delta **2.487°**; max per-frame step 109.23 mm / 12.42° — small but not zero |
| Idle foot travel | 1.7 mm left, 1.5 mm right; stance speed 0.000 m/s |
| Walk foot travel | 0.6467 m left, 0.6320 m right over the 1.3 s cycle (30 fps) |
| Walk planted-foot speed | mean **+0.984 m/s** toward +Y (range 0.711–1.386 m/s, 16 stance samples: 9 left / 7 right) — this is the backward foot speed in place, so engine forward speed should be about 0.98 m/s to limit foot slide |
| GLB structure | 2 meshes (character + visor), 1 skin with 80 joints, 5 materials, 7 embedded 2048×2048 PNG images, 2 animations `ECHO_Idle` (2.5 s) and `ECHO_Walk` (1.3 s), 241 channels each |
| GLB re-import | 1 armature (80 bones), character mesh 5,668 verts / 8,684 polys / 3 materials, visor 540 verts / 268 polys / 2 materials; lone `Icosphere` is the Blender importer helper again, not in the GLB file |

### Export budget

| Item | OPERATOR-03 original | OPERATOR-04 variant | Delta |
| --- | --- | --- | --- |
| GLB bytes | 32,512,580 | 30,928,156 | -1,584,424 |
| Meshes | 1 | 2 | +1 (visor) |
| Triangles | 8,684 | 8,952 | +268 |
| Skin joints | 80 | 80 | 0 |
| Materials | 3 | 5 | +2 (visor flat materials) |
| Embedded images | 7 × 2048² PNG (30.4 MB) | 7 × 2048² PNG (30.4 MB) | 0 |
| Animations | 2 | 2 | 0 |

Reference limit used here: 20,000 triangles per skinned mesh (Roblox MeshPart). The character mesh stays at 8,684 triangles; the visor is a small second skinned mesh. The GLB is about 1.6 MB smaller because the recoloured body colour PNG compresses better than the original TGA-derived PNG. Textures stay at 2048²; no reduction was applied because the previews show that detail is kept. No Roblox Studio budget test was run.

## 6. Visual evidence (real renders)

Renders: Blender 5.3 EEVEE, 2 threads, low-RAM light pass. The variant render script (`scripts/render_variant.py`) uses the same world, lights, cameras, resolution and idle frame 0 as the OPERATOR-03 `render_echo.py`. The original tiles in the comparison are the existing approved OPERATOR-03 renders.

| File (this folder) | Source | Shows |
| --- | --- | --- |
| `renders/ECHO_original_vs_variant.png` | `evidence/ECHO_original_vs_variant.png` | Original and variant side by side: idle front frame 0 and idle three-quarter frame 0, same camera and light |
| `renders/VARIANT_idle_front.png` | `renders/VARIANT_idle_front.png` | Variant idle front frame 0 |
| `renders/VARIANT_idle_threequarter.png` | `renders/VARIANT_idle_threequarter.png` | Variant idle three-quarter frame 0 |
| `renders/VARIANT_rest_front.png`, `VARIANT_rest_threequarter.png` | same names in `renders/` | Variant rest pose front and three-quarter |
| `renders/VARIANT_idle_frame43.png` | same name | Idle mid-cycle |
| `renders/VARIANT_walk_frame16.png`, `VARIANT_walk_frame31.png` | same names | Walk mid-stride and near-loop |
| `renders/VARIANT_bust_front.png`, `VARIANT_bust_threequarter.png` | same names | Face and brow visor close-up |
| `renders/ECHO_variant_motion_sheet.png` | `evidence/ECHO_variant_motion_sheet.png` | Rest, idle f00 / f43, walk f16 / f31 |
| `renders/ECHO_variant_visor_closeup.png` | `evidence/ECHO_variant_visor_closeup.png` | Visor close-up pair; eyes and face visible |
| `textures/ECHO_body_color.png` | `textures/ECHO_body_color.png` | Recoloured body atlas copy (original MIT maps unchanged) |

What I saw when I opened the comparison and close-up images: the variant reads as a cream/black outfit — black hooded jacket and trousers, cream hood lining, cream tee with a black geometric print, cream/white sneakers with black laces, skin hands unchanged. Jacket folds, zipper and seam detail stay visible. The brow visor is a clear black band with a thin cream line above the eyebrows; the eyes, nose, mouth and beard are unobstructed.

## 7. Failures, limitations and honest gaps

- **Studio not tested:** no Roblox import, R15 mapping, MaterialVariant, humanoid scaling, runtime idle/walk playback or performance check. This is not runtime-ready.
- **Loop seam not zero:** idle 4.622 mm / 0.508°, walk 23.200 mm / 2.487° at the last frame vs frame 0. Play with a short crossfade or treat frame 39 as the blend frame; not verified in engine.
- **Foot slide not engine-tested:** measured planted-foot speed is about 0.98 m/s; the engine must play the walk at that ground speed to limit slide. Idle feet are planted (0.000 m/s).
- **No cloth simulation:** clearance is measured geometrically against torso polygons on every frame.
- **Visor is separate and stylised:** a second skinned mesh (2 mesh parts on import) that floats just in front of the hairline. It moves with `Bip01 Head` only; extreme head poses or facial bones were not tested.
- **Jacket is still the Rocketbox hoodie:** recoloured, not new tailoring geometry. ECHO fashion alignment is better but not a new costume.
- **Face/identity:** original MIT head, face, hair and eyes unchanged. No new face or visor identity.
- **Texture size:** 7 × 2048² PNG kept; no downscale. Studio may downsample them at import — not tested.
- **No new animation clips** and no run, crouch, jump, combat or emote.
- **Renders are EEVEE previews**, not concept art and not Studio screenshots.

## 8. Exact commands to reproduce

Run from the project root with Blender 5.3 at the path below:

```
python "C:/Users/user/Desktop/VANTA_FRONT_AGENT_PACK/local-work/art-sources/OPERATOR-04_ECHO_VARIANT/scripts/recolor_textures.py"
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --factory-startup --threads 2 --python "C:/Users/user/Desktop/VANTA_FRONT_AGENT_PACK/local-work/art-sources/OPERATOR-04_ECHO_VARIANT/scripts/build_variant.py"
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --factory-startup --threads 2 --python "C:/Users/user/Desktop/VANTA_FRONT_AGENT_PACK/local-work/art-sources/OPERATOR-04_ECHO_VARIANT/scripts/render_variant.py"
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --factory-startup --threads 2 --python "C:/Users/user/Desktop/VANTA_FRONT_AGENT_PACK/local-work/art-sources/OPERATOR-04_ECHO_VARIANT/scripts/verify_variant.py"
python "C:/Users/user/Desktop/VANTA_FRONT_AGENT_PACK/local-work/art-sources/OPERATOR-04_ECHO_VARIANT/scripts/compose_compare.py"
```

Static inspection scripts: `scripts/inspect_head.py`, `scripts/inspect_eye.py`. Script copies and logs are in `docs/evidence/OPERATOR-04/scripts/` and `docs/evidence/OPERATOR-04/`.

## 9. Review gate

Status **READY FOR REVIEW**; stop here. Dot inspects `ECHO_variant_cream_black.blend`, the comparison sheet and renders and decides accept, revise or reject. Only after visual acceptance may a private Studio import ticket start. No commit, push, upload or publish was done.

## Dec25 Dot neutral lobby candidate
Created ECHO_lobby_neutral.blend/.glb in candidate/ without altering ECHO_variant_cream_black.blend or its source assets; omitted the floating accessory only. Exported GLB 30,900,396 bytes, one mesh, 80 skin joints, seven embedded textures, both ECHO_Idle and ECHO_Walk. Real Blender front idle and walk16 review images in renders/lobby-neutral. Source blend SHA-256 unchanged; metrics in evidence/lobby_neutral_metrics.json. Still local only, no private Roblox upload or playable integration. Prior MIT/CC0 license receipt applies.
