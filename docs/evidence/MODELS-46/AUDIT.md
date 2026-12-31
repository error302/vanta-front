# MODELS-46 audit — REJECTED (2026-12-29)

Verdict: do not apply. The patch was already applied in the shared working tree at 00:06 and was reverted by this audit. No other file was changed. The patch and all its files stay intact in `local-work/pending-patches/MODELS-46`.

## What the patch changes

15 files, 30 insertions on tracked files, plus 12 new files:

- `src/client/FieldModels.luau` (new): decodes one embedded weapon mesh at a time (base64 + Zstd via `EncodingService`), builds an `EditableMesh` with per-vertex baked colours, makes one non-colliding, non-query `MeshPart`, hides the old weapon parts, mounts the new mesh at the weapon pivot. Keeps up to 3 meshes cached; falls back to the old art on decode failure. Visual only, no stats or hitbox change.
- `src/client/FieldMeshes/<weaponId>.luau` (11 new modules, 16–55 KB each): compressed mesh data for `ar_01, smg_01, smg_02, lmg_01, lmg_02, sg_01, sg_02, sr_01, sr_02, side_01, side_02`. The 5 other weapon IDs (`ar_02, ar_03, smg_03, sr_03, side_03`) are not covered.
- `src/client/TrialView.luau`: requires FieldModels, swaps the held first-person visual on equip, restores the old one on dispose.
- `src/client/menu/WeaponPreview.luau`: swaps the lobby and bench preview to the new mesh, and the default rig preview now calls `WeaponPreview.primary`.
- `tests/fieldPrimaryVisual.spec.luau`: adds a FieldModels stub to the mock.

## Why the source models are not allowed

Every one of the 11 meshes is a decimated copy of a real-world firearm model from Sketchfab (source hashes match `MODEL_INDEX.csv`). The files are marked `HOLD - raw owner download; not cleared for use` in that index.

| ID | Source model | Licence |
|---|---|---|
| ar_01 | SCAR-17 | CC-BY-4.0 |
| sr_01 | Beretta BRX1 | Sketchfab Standard |
| sr_02 | Sniper | CC-BY-4.0 |
| smg_01 | Beretta PMX PMXS | Sketchfab Standard |
| smg_02 | Type-64 SMG | CC-BY-4.0 |
| side_01 | Beretta 80x Cheetah | Sketchfab Standard |
| side_02 | Beretta PX4 Storm Compact | Sketchfab Standard |
| lmg_01 | Weapons Pack Lowpoly Pro (M249) | CC-BY-4.0 |
| lmg_02 | FN SCAR-17 | CC-BY-4.0 |
| sg_01 | Weapons Pack Lowpoly Pro (M1014) | CC-BY-4.0 |
| sg_02 | Weapons Pack Lowpoly Pro (M1873) | CC-BY-4.0 |

- Project rule (AGENTS.md): "no copied franchise/real weapon blueprints". Masterplan §5: "No copied real firearm trademarks, manufacturer logos, accurate internal mechanisms". These are direct copies of named real guns, including FN and Beretta models. That fails the rule even where the licence is CC-BY.
- Four models (sr_01, smg_01, side_01, side_02) are Sketchfab Standard, not CC-BY. That licence does not allow redistribution or derivative use here. `CREDITS.md` itself says they "require grant verification before distribution". Using them is not allowed.
- The mesh data is baked into Luau modules sent to every client. It is a derivative of the source models, so attribution and modification notices must ship. Today the only notice is a code comment pointing to `docs/evidence/MODELS-46/CREDITS.md`, which is untracked evidence, not a shipped credit.
- The mesh quality is also below the target: decimated to 5,600 triangles or fewer, rotated by hand for some IDs, and colours reduced to blurred per-vertex samples. The offline sheet shows sparse, noisy silhouettes, not hero weapon art.

## Safe to apply?

No. Reasons:

1. Licence and project-rule violation above.
2. The patch was already applied in the shared working tree. `git apply --check` failed because base files had already changed and the new files already existed. `git apply --reverse --ignore-whitespace` passed, which proves the worktree change was exactly this patch. It was reversed; the 3 tracked files now match `HEAD`, and the 12 new files were removed after confirming they were identical to the copies in `local-work/pending-patches/MODELS-46/src/client/`.
3. `docs/evidence/MODELS-46/studio.json` records 12 mesh builds in the canonical Studio Edit session. The next agent must confirm `StarterPlayerScripts.client` does not still contain `FieldModels` or `FieldMeshes`, and re-sync if it does.
4. Not tested: real device, touch, multiplayer and the first-equip decode cost. The included Lune test mocks FieldModels and proves nothing about meshes.

## What was kept

`local-work/pending-patches/MODELS-46/` (patch, scripts, `.bin` mesh data, `credits.json`, sheet) and `docs/evidence/MODELS-46/` are untouched. `tests/fieldPrimaryVisual.spec.luau` passes again after the revert (8 alternate primaries).

## Next action

Do not use these meshes. For original weapon art, build from cleared CC0/CC-BY concept sources (for example `sci-fi_rifle_concept.glb`, CC-BY-4.0, author 3DWorkbench) or author new silhouettes in Blender, then import through Studio with credits and approval recorded in the asset register.
