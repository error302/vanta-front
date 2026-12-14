# M0-02 — Blender add-on audit/configuration (evidence)

Date: 2026-12-14 · Track: Blender add-on audit/configuration only · Repo context at final check: `main` @ `2b3c406` (`docs: M0-01 record environment and MCP baseline`); pre-existing dirty files from other tracks were present and were not touched by this track.

## Result (summary)

**No add-on was enabled, disabled, installed, or removed in this track, and no Blender preference was changed.** Every bundled official/core add-on in this Blender build was already enabled, so there was nothing missing-and-safe to enable. A dated backup of `userpref.blend` was created before the (ultimately unnecessary) change step, as a safety measure. All pre-existing owner extensions — including broken/disabled ones — were left unchanged; nothing was mass-disabled or deleted.

Method: read-only Blender MCP calls to the running Blender (official Lab MCP on localhost:9876):
`tools.blender.get_objects_summary` plus `tools.blender.execute_blender_code` audits using `addon_utils.modules()` / `addon_utils.check()` / `bpy.context.preferences.addons`, and a directory listing of the bundled `addons_core` folder inside Blender.

## Environment observed

- Blender `5.3.0` (`bpy.app.version_string` = `"5.3.0"`), Python `3.13.13 (main, Sep 28 2026, 06:58:05) [MSC v.1944 64 bit (AMD64)]`
- `userpref.blend`: `C:\Users\user\AppData\Roaming\Blender Foundation\Blender\5.3\config\userpref.blend`
- Add-on paths:
  - `C:\Program Files\Blender Foundation\Blender 5.3\5.3\scripts\addons_core` (bundled)
  - `C:\Users\user\AppData\Roaming\Blender Foundation\Blender\5.3\scripts\addons` (user): `blender_mcp.py`, `blender_mcp_addon\`, `blendertoolkit\`
- Extension repos: `extensions.blender.org` (user, 175 extension folders + `.blender_ext`), `User Default` (empty), `System` (`C:\Program Files\Blender Foundation\Blender 5.3\5.3\extensions\system`, contains only `readme.txt`)
- Totals at audit: **187 enabled** (`bpy.context.preferences.addons`), **190 available** modules via `addon_utils.modules()`. Scene was untouched (default `Scene`: Cube/Camera/Light).

## Bundled official/core add-ons — all already enabled

Bundled `addons_core` contains exactly these 13 modules in Blender 5.3.0; every one returned `addon_utils.check() == [true, true]` (enabled, loaded):

| Module | Name | Version (`bl_info`) | Category / support | Enabled |
|---|---|---|---|---|
| `io_scene_gltf2` | glTF 2.0 format | `(5, 3, 43)` | Import-Export / OFFICIAL | ✅ `[true,true]` |
| `io_scene_fbx` | FBX format | `(5, 15, 0)` | Import-Export / OFFICIAL | ✅ `[true,true]` |
| `cycles` | Cycles Render Engine | `()` (empty in `bl_info`) | Render / OFFICIAL | ✅ `[true,true]` |
| `rigify` | Rigify | `(0, 6, 10)` | Rigging / OFFICIAL | ✅ `[true,true]` |
| `node_wrangler` | Node Wrangler | `(4, 1, 0)` | Node / OFFICIAL | ✅ `[true,true]` |
| `io_mesh_uv_layout` | UV Layout | `(1, 2, 0)` | Import-Export / OFFICIAL | ✅ `[true,true]` |
| `io_anim_bvh` | BioVision Motion Capture (BVH) format | `(1, 0, 1)` | Import-Export / OFFICIAL | ✅ `[true,true]` |
| `io_curve_svg` | Scalable Vector Graphics (SVG) 1.1 format | `()` (empty) | Import-Export / OFFICIAL | ✅ `[true,true]` |
| `pose_library` | Pose Library | `(2, 0)` | Animation / OFFICIAL | ✅ `[true,true]` |
| `hydra_storm` | Hydra Storm render engine | `(1, 0, 0)` | Render / OFFICIAL | ✅ `[true,true]` |
| `viewport_vr_preview` | VR Scene Inspection | `(0, 11, 2)` | 3D View / OFFICIAL | ✅ `[true,true]` |
| `ui_translate` | Manage UI translations | `(2, 1, 0)` | System / OFFICIAL | ✅ `[true,true]` |
| `bl_pkg` | Blender Extensions | `(0, 0, 1)` | System / OFFICIAL | ✅ `[true,true]` |

Conclusion for task step 3: **no missing safe built-in/official add-on exists to enable** — glTF2, FBX, Cycles, Rigify, Node Wrangler, and UV Layout (all expected candidates) were already enabled. No `addon_enable` / preference write was performed.

## Checked candidates that are absent from this build (not installed)

Names checked via `addon_utils.check()` / module listings; none is present in `addons_core` (13 folders above) or in the 190 available modules:

- `mesh_looptools` (legacy LoopTools name) — `[false,false]`, absent as a core module.
- `add_mesh_extra_objects` (Extra Objects) — `[false,false]`, absent.
- `mesh_edit_tools` / `edit_mesh_tools` (Edit Mesh Tools guesses), `mesh_tissue`, `add_curve_extra_objects`, `io_scene_3ds`, `io_scene_x3d`, `space_view3d_pie_menus`, `object_carver` — all absent / not enabled.
- The `System` extension repo contains only `readme.txt`, so there is no bundled system-extension copy of these either.

Per task rules (no random GitHub/paid add-ons or asset libraries in this track), none was installed.

### LoopTools note

LoopTools **is** present and enabled, but only as a pre-existing owner-installed blender.org extension, not as a bundled core module:

- `bl_ext.blender_org.looptools` — "LoopTools", version `(4, 7, 7)`, Category Development / support COMMUNITY, `addon_utils.check() == [true,true]`.

It was already enabled before this track and was left unchanged (not installed or re-configured here).

## Disabled / broken pre-existing items — left unchanged

Available-but-not-enabled modules (4), all left exactly as found:

| Module | Name | Version | State |
|---|---|---|---|
| `bl_ext.blender_org.MAD` | MAD (Microphone Audio Driver) | `(0, 1, 6)` | disabled, unchanged |
| `bl_ext.blender_org.e_topology_smooth` | E Topology Smooth | `(2, 8, 0)` | disabled, unchanged |
| `bl_ext.blender_org.iocgpoly_lip_sync` | Lip Sync | `(2, 3, 2)` | disabled, unchanged |
| `blender_mcp` | MCP for Blender | `(1, 7)` | disabled `[false,false]`, unchanged (pre-existing community add-on; source preserved in user `scripts\addons\blender_mcp.py`, not re-enabled) |

Other pre-existing anomalies observed and **left unchanged**:

- `blender_mcp_addon` (official Lab MCP add-on) is enabled/loaded (`[true,true]`) and appears in `preferences.addons` but **not** in `addon_utils.modules()` (`enabled_not_available = ["blender_mcp_addon"]`). Blender stdout warns: `Warning: add-on missing 'bl_info', this can cause poor performance!: '...\scripts\addons\blender_mcp_addon\__init__.py'`. Not modified.
- The very large set of pre-existing `bl_ext.blender_org.*` extensions (187 enabled total includes them) was not mass-enabled, mass-disabled, or deleted, per task rules. Blender also emitted repetitive "reloading addon meta-data … (time-stamp change detected)" stdout lines for many of these extensions during the audit; only the `blender_mcp_addon` missing-`bl_info` warning above is summarised as relevant. A prior background audit had reported many of these extensions have missing dependencies; that was **not** re-audited per-extension in this track and no dependency was installed.

## userpref backup (created before any potential change; no change followed)

- Source: `C:\Users\user\AppData\Roaming\Blender Foundation\Blender\5.3\config\userpref.blend` (1,238,289 bytes)
- Backup (unique name, not overwriting anything; the pre-existing `userpref.blend.bak-20261214-M0-01` from M0-01 was left untouched):
  `C:\Users\user\AppData\Roaming\Blender Foundation\Blender\5.3\config\userpref.blend.bak-20261214-M0-02-blender-addons` (1,238,289 bytes)
- SHA-256 (both identical, `MATCH=True`):
  `F0AD08242C0D6FFB945BCDB138E333C63848C38A4D18B91547ACEFB605B7FD5A`
- No preference-change API was called after the backup, so the live `userpref.blend` was not modified by this track.

## Verification after the audit (read-only)

Final `tools.blender.get_objects_summary` + `addon_utils.check()` re-run returned `status: ok`:

- Scene summary: `scene_name: "Scene"`, active object `Cube`, objects Camera/Cube/Light — unchanged default scene.
- `version_string: "5.3.0"`, `enabled_count: 187` (unchanged from audit start).
- All 13 core modules above plus `bl_ext.blender_org.looptools` and `blender_mcp_addon`: `[true,true]`.
- `blender_mcp`: `[false,false]`; `mesh_looptools`, `add_mesh_extra_objects`, `mesh_edit_tools`: `[false,false]` (absent).
- `disabled_available` still exactly the 4 modules listed above; `enabled_not_available` still `["blender_mcp_addon"]`.

## Files changed by this track

- Repo: only this file, `docs/evidence/M0-02/blender-addons.md` (new).
- Outside repo: the dated `userpref.blend` backup copy above (new file; source untouched).
- No other files edited; no shared living docs, Rojo/Studio files, or Blender preferences were modified.

## Blockers / errors

- None blocking. The only warnings were the pre-existing `blender_mcp_addon` missing-`bl_info` warning and repetitive extension meta-data reload stdout (noisy logs summarised above). Extra Objects / Edit Mesh Tools / core LoopTools are simply not part of this Blender 5.3.0 build/install and were not installed, per track rules.
