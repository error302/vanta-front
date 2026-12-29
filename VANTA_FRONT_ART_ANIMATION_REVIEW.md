# VANTA Front — Art Animation Review (Concise DIRECTOR UPDATE)

Scope: review of new actual assets in the curated art library, character-art focus (DanlyVostok vs existing human-shape ZERO package).

## DanlyVostok (operator_danly) — REJECTED for direct runtime use

Facts (INTAKE_REVIEW.md, Sketchfab-manifest.json, ATTRIBUTION.md):
- File: `Sketchfab\operator_danly\game_ready_low_poly_character_tactical.glb` (18,297,596 bytes, sha256 `E25E0AC0520EF669C324AF2DE88B9CB614DD01EEEF8D6ED7DB917F5F6F682F20`)
- 22,868 triangles, 9 materials, 24 images, 1 skin, 1 animation, 11 blender_meshes, 1 blender_armatures; license CC BY 4.0.
- Status: "Imported, but animation/rest pose has separated head and gloves; reject for direct runtime use pending rig repair."
- INTAKE_REVIEW.md: reject direct integration until a clean rig/pose is demonstrated; do not replace ZERO.

## ZERO human-shape package (candidate chosen)

Source: `C:\Users\user\Desktop\VANTA_FRONT_OPERATOR_HUMAN_SHAPE_REVIEW\Animated\Source\ZERO_RigCandidate_LODReview.blend`.

Blend inspection (headless Blender 5.3):
- Skinned mesh `VF_ZERO_CombinedSkin` — 11,447 verts, 22,404 polys, 1 UV layer (`UVMap`), 11 material slots, Armature modifier.
- Armature `VF_ZERO_RigCandidate` — 19 bones (Pelvis, Spine, Chest, Neck, Head, Clavicle.L, UpperArm.L, Forearm.L, Hand.L, Clavicle.R, UpperArm.R, Forearm.R, Hand.R, Thigh.L, Shin.L, Foot.L, Thigh.R, Shin.R, Foot.R).
- Skin weights: vertex groups on the mesh mapped to the 19 bones (max 4 influences per vertex, no unweighted vertices per ZERO_RIG_HANDOFF).
- Idle action `VF_ZERO_MenuIdle_Prototype_4s` — 56 animation channels, scene frames 1-121.

Derived GLB evidence (working folder `.../Animated/Flint_Import_Candidate\`):
- `ZERO_RigCandidate_LODReview_Flint.glb` — fresh export via `export_flint.py` (Blender 5.3 glTF exporter, `export_apply=True`, `export_skins=True`, `export_animations=True`; floor plane removed). Import-verified: mesh `Icosphere` (42 verts, 80 polys), mesh `VF_ZERO_CombinedSkin` (13,227 verts, 22,404 polys), armature `VF_ZERO_RigCandidate` (19 bones), 1 skin (19 joints), 1 animation (56 channels), 21 nodes.
- Pose/idle render evidence (Cycles, 8 samples, 512x512, floor plane removed):
  - `Flint_front_rest.png` (frame 1, front)
  - `Flint_threequarter_rest.png` (frame 1, three-quarter)
  - `Flint_idle_sample1.png` (frame 31)
  - `Flint_idle_sample2.png` (frame 91)
- Handoff: `Flint_Import_Candidate\HANDOFF.md`.

## Not run / blockers

- Visual comparison of `Review\Operator_Rest_Pose_Review.png` (DanlyVostok) with ZERO renders: NOT RUN (this model does not support image input).
- DanlyVostok GLB rig/transform binding diagnosis: BLOCKED (GLB binary/JSON inspection unavailable in this environment; bash restricted).
- Image baking into portable image textures: not performed (source GLB already contains simplified flat-color PBR materials; no image textures).
- FBX: not produced.
- Original DanlyVostok GLB/credits and all `Animated/Source` files: preserved untouched.

## Recommendation

Choose ZERO for runtime use; DanlyVostok remains rejected for direct integration pending a clean rig/pose demonstration (head/glove separation unresolved).
