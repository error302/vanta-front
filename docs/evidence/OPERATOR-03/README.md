# OPERATOR-03 — ECHO legacy operator art candidate

Status: **READY FOR REVIEW** (review gate; not integrated). One reviewable candidate is built locally: a repaired Rocketbox `Male_Adult_04` with neutral idle and walk, named **ECHO** candidate. No Roblox upload, publish, new experience, sibling folder, paid service or codebase/menu change. Lobby ZERO and all originals are untouched. Dot must inspect and decide before any integration.

## 1. Grok-authored asset check

Searched the repository and `local-work/art-sources/` by filename (`*grok*`, `*nova*`, `*afterglow*`, `*echo*`, `*operator*`) and by provenance text (`grok`, `xai`).

| Check | Result |
| --- | --- |
| File with Grok authorship/provenance | **None found** |
| References found | Only `docs/VANTA_LEGACY_OPERATOR_AUDIT.md` ("Grok's exact newer asset not positively identified") and `docs/VISUAL_QUALITY_WORKFLOW.md` ("queued in Grok") |
| NOVA authored rigged mesh | **None found**; `docs/evidence/FLOW-01/NOVA-AFTERGLOW-Concept-2K.jpg` and `PROTOCOL-09-NACRE-Concept-2K.jpg` are reference sheets only, not meshes |
| Curated DanlyVostok tactical GLB | Exists (`VANTA_FRONT_CURATED_ART_LIBRARY/Sketchfab/operator_danly`, CC BY 4.0), but it is a low-poly tactical model, not NOVA, and was not used |
| Fallback selected | Rocketbox `Male_Adult_04` (MIT), the director's named fallback, because it is already rigged and licensed |

## 2. Candidate

One candidate folder: `local-work/art-sources/OPERATOR-03_ECHO_CANDIDATE/` (inside the existing canonical `art-sources`, no sibling folder).

| Output | Path | SHA-256 |
| --- | --- | --- |
| Blend | `OPERATOR-03_ECHO_CANDIDATE/candidate/ECHO_candidate.blend` | `d4254546365f68af60c9a463c0999c660a316d8d129a0383772f43e55525ce11` |
| GLB | `OPERATOR-03_ECHO_CANDIDATE/candidate/ECHO_candidate.glb` | `02613842c94f8a2899d185eb946b2d5f04822c7f2e63175af708aaf9a6638945` |
| License receipt | `OPERATOR-03_ECHO_CANDIDATE/LICENSE_RECEIPT.txt` | — |

Sources (preserved, hashes match original manifests):
- Microsoft Rocketbox `Male_Adult_04`, MIT (c) 2020 Microsoft. FBX `FE0D026B…EFBA0`; 7 TGA maps unchanged in `local-work/art-sources/ROCKETBOX_MIT_REVIEW/Textures/`.
- Motion only: KinemIQ/Quaternius CC0 `Idle_relaxed.glb` (`B17C79CD…`) and `Walk_forwards.glb` (`24413D09…`).

## 3. Repair of the jacket-hand clipping

**Cause:** the OPERATOR-01 retarget drove an intermediate armature from the clip empties and aligned bone directions. Result: idle hand bone at `x=-0.053 m` (inside the torso). Baseline preserved blend `ROCKETBOX_MIT_REVIEW/local_review/Male_Adult_04_review.blend` measured with the same ray-parity test:

| Baseline action | Hand vertices inside torso (worst) | Worst frame | Nearest hand-torso |
| --- | --- | --- | --- |
| `Idle_relaxed.001` | **687** | 0 | 0.00 mm |
| `Walk_forwards.001` | **303** | 28 | 0.00 mm |

**Fix in `scripts/build_echo_candidate.py`:**
1. Source clip GLBs are animated EMPTY skeletons (69 empties), not armatures. Each frame reads source joint world positions directly.
2. Aims the native Rocketbox pose bones along source joint directions directly (pelvis, spine chain, neck, clavicles, arms, hand→middle finger, thighs, calves, feet→toe), preserving target rest roll; no intermediate driver.
3. Adds a constant arm clearance correction: **4.0° upper-arm abduction** away from the jacket and **6.0° elbow flexion** forward; symmetric left/right.
4. Plants the lowest evaluated mesh vertex to `Z=0` each frame; armature X/Y stay at zero (in-place clips).
5. Bakes `ECHO_Idle` (frames 0..75, 30 fps = 2.5 s) and `ECHO_Walk` (frames 0..39, 30 fps = 1.3 s). Unused FBX stub actions removed.

## 4. Measurements (actual, from the built candidate)

Logs: `build_log.txt`, `verify_log.txt`, JSON `build_metrics.json`, `verify_metrics.json` (also copied into this evidence folder).

| Check | Result |
| --- | --- |
| Rig binding | **Pass** — mesh `m006_hipoly_81_bones_opacity`, 4,752 verts, 8,684 polys, 1 UV layer; ARMATURE modifier → `Bip01`; 80 bones, 80 vertex groups, 0 unmatched, 0 unweighted verts, max 4 influences |
| Material links | **Pass** — `m006_body` (color sRGB + normal + specular Non-Color), `m006_head` (same), `m006_opacity` (color sRGB, alpha linked to Principled); all 7 texture paths resolve to the preserved originals; Principled → Output connected in all three |
| Idle deformation (all 76 frames) | **Pass** — 0 hand vertices inside torso; nearest hand-torso **84.47 mm**; min Z **-0.0000**; arms leave A-pose and hang beside hips (hand ≈ x ±0.354..0.385, z 0.958..0.979) |
| Walk deformation (all 40 frames) | **Pass** — 0 hand vertices inside torso; nearest hand-torso **81.27 mm**; min Z **-0.0000**; stride and opposite arm swing visible on contact sheet |
| Ground contact | **Pass** — min evaluated Z is 0.0000 on every baked idle and walk frame |
| Feet / shoes | Grounded; authored sneakers kept |
| Arms / hands | Complete left and right hands, thumbs and fingers present (818 hand-dominant vertices); no detached parts |
| Inclusive bounding box (all idle + walk frames) | x **-0.3879..0.4200**, y **-0.4952..0.4856**, z **-0.0000..1.8669** m |
| Inclusive dimensions | width **0.8079 m**, depth **0.9808 m**, height **1.8669 m** |
| Rest pose | 1.8679 m, planted Z -0.0007 (unchanged original) |
| GLB structure (JSON parse + re-import) | 1 character mesh (3 primitives, 5,668 verts after UV/material split, 8,684 polys), 1 skin with 80 joints, 3 materials, 7 embedded 2048² PNG textures, 2 animations (`ECHO_Idle`, `ECHO_Walk`). No extra geometry in the GLB file; Blender's importer adds a hidden `Icosphere` bone-shape helper on re-import only |
| Blend reopen | Actions only `ECHO_Idle`, `ECHO_Walk`; textures resolve relative to the preserved `ROCKETBOX_MIT_REVIEW/Textures/` |

Measurement note: an earlier plane-normal signed-distance test falsely reported negative values at rest (hands 0.4 m from the torso). It was replaced by a near-contact distance plus 6-direction ray-parity inside test (majority ≥ 4/6), the same test used on baseline and candidate.

## 5. Real renders

Blender 5.3 EEVEE, 2 threads, low-RAM light pass (free RAM was 1.76–2.18 GiB); no Studio or heavy multi-render used. Renders are real views of the candidate blend, not concept art.

| Evidence file (this folder) | Source render | Description |
| --- | --- | --- |
| `ECHO_rest_front.png` | `renders/ECHO_rest_front.png` | Native rest front |
| `ECHO_rest_threequarter.png` | `renders/ECHO_rest_threequarter.png` | Native rest three-quarter |
| `ECHO_idle_front.png` | `renders/ECHO_idle_front.png` | Idle frame 0 front; hands clear of jacket |
| `ECHO_idle_threequarter.png` | `renders/ECHO_idle_threequarter.png` | Idle frame 0 three-quarter |
| `ECHO_idle_frame43.png` | `renders/ECHO_idle_frame43.png` | Idle mid-cycle frame 43 |
| `ECHO_walk_frame16.png` | `renders/ECHO_walk_frame16.png` | Walk mid-stride frame 16 |
| `ECHO_walk_frame31.png` | `renders/ECHO_walk_frame31.png` | Walk near-loop frame 31 |
| `ECHO_deform_contact.png` | `renders/ECHO_deform_contact.png` | Contact sheet: rest, idle f00/f20/f43/f60, walk f00/f08/f16/f24/f31 |

## 6. Failures, limitations and honest gaps

- **Studio not tested:** no Roblox import, R15 rig mapping, collision, MaterialVariant, humanoid scaling, animation playback or performance check was done. The ticket prohibits upload/publish and Studio integration. Do not call this runtime-ready.
- **Fashion alignment is partial:** ECHO's roster brief is "Cream and black futuristic tailoring with a geometric visor." The candidate keeps authored MIT surfaces: charcoal hooded jacket with cream hood lining, brown cargo trousers, cyan/pink accent tee, white sneakers, and no visor. No texture repaint or new visor geometry was added in this repair pass. The silhouette reads as civilian streetwear, not yet ECHO's final cream/black tailoring.
- **No collision simulation:** clearance is measured geometrically against torso polygons, not soft-cloth simulation; jacket sleeves can still touch the hips visually at some walk frames, but no hand vertex enters the torso.
- **Clips:** in-place, retargeted from CC0 reference clips; loop seam and foot-slide in engine were not tested. Only neutral idle and walk; no run, crouch, jump, combat or emote.
- **Rig proportions:** target is copied by direction, not by exact source pose; the walk is slightly narrow-stanced because Rocketbox proportions differ from the source skeleton.
- **Face/identity:** inherited authored Rocketbox head; ECHO has no approved final identity or visor yet.
- **Textures:** the blend references the preserved originals by relative path (`//../../ROCKETBOX_MIT_REVIEW/Textures/`), so the `ROCKETBOX_MIT_REVIEW` folder must stay in place.

## 7. Exact commands to reproduce

Run from the project root with Blender 5.3 installed at the path below:

```
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --factory-startup --threads 2 --python "C:/Users/user/Desktop/VANTA_FRONT_AGENT_PACK/local-work/art-sources/OPERATOR-03_ECHO_CANDIDATE/scripts/build_echo_candidate.py"
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --factory-startup --threads 2 --python "C:/Users/user/Desktop/VANTA_FRONT_AGENT_PACK/local-work/art-sources/OPERATOR-03_ECHO_CANDIDATE/scripts/verify_echo.py"
"C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --factory-startup --threads 2 --python "C:/Users/user/Desktop/VANTA_FRONT_AGENT_PACK/local-work/art-sources/OPERATOR-03_ECHO_CANDIDATE/scripts/render_echo.py"
python "C:/Users/user/Desktop/VANTA_FRONT_AGENT_PACK/local-work/art-sources/OPERATOR-03_ECHO_CANDIDATE/scripts/compose_contact.py"
```

Static inspection scripts: `scripts/inspect_source.py`, `scripts/inspect_clips.py`; logs `inspect_source.txt`, `inspect_clips.txt`.

## 8. Review gate

Status **READY FOR REVIEW**; stop here. Next step belongs to Dot: inspect `ECHO_candidate.blend` / renders and decide accept, revise or reject. Integration, Studio import, upload and publication are separate tickets and require owner approval. No commit or push was made.
