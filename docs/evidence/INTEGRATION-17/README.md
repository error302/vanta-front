# INTEGRATION-17 | ECHO materials, existing art inventory and staged integration

**Status: ECHO materials BLOCKED. Menu icon use BLOCKED. RIVET not import-ready. Evidence and local previews delivered.**

Branch `codex/harbor-gameplay`, working tree on `06d3b28` plus the existing dirty files. Only the canonical private Edit target `10787650062 / 85291622942077` was used (Studio session `481e3513-22ca-4e86-a1d5-a922282d371d`, Edit, place version 301 before and after). No save, publish, upload, asset creation, permission/security change, purchase, new place or commit. `src/` ended byte-identical: `src/client/menu/Screens.luau` has the same SHA-256 as before this pass (`3556d6a6eff943b3884327cb3e5991eda6c1f9fce4382df5c73b2f93111e8a61`). No other agent was editing the inspected files during this pass: no source file changed in the 20 minutes before start, and the only test patch made this pass was reverted.

Local preview: [preview.html](preview.html). Raw captures and logs: ignored `local-work/INTEGRATION-17/`.

## 1. ECHO (Operators → Unlocks → ECHO)

**Verified in actual canonical Studio Play (solo, viewport 1251×484):**

- The existing three private meshes (`118420973529708` body, `126258798682052` head, `97251911199976` hair) become `Body`, `Head`, `Hair` with **80 bones each (240 total)**, `EchoStatus=geometry`, Plastic material, empty `TextureID`, no `SurfaceAppearance`.
- Idle and walk render with the existing 80-joint skinned rig. Actual screenshots: idle front, walk front, idle back and walk back (four actual Rotate clicks = 180°). Joint travel from rest CFrame × Transform over 2.4 s idle / 2.6 s walk: left hand 0.108 → 0.992, right hand 0.128 → 1.028, left foot 0.023 → 1.505, right foot 0.023 → 1.855. Shared head joint spread 0.000000.
- ECHO stays a locked Studio inspector preview: `VFOperator=op_zero` before, during and after; returning to STARTERS shows ZERO equipped; PLAY and Choose Mode still open and close with real clicks. Rotation persists when returning to STARTERS (ZERO shows from the back) — pre-existing turntable state, not a roster change.

**The material problem is reproduced, not solved:**

- Studio Edit `AssetService:CreateEditableImageAsync("rbxassetid://128982249020689")` returns a 1024×1024 EditableImage; `ReadPixelsBuffer` returns 4,194,304 bytes; sampled pixels are all `255,255,255,255` (white). This matches ECHO-05.
- Owner inventory search (`search_asset`, `Image`): only `m006_body` (`128982249020689`) exists for ECHO. No `m006_head`, `m006_opacity`, hair, or opacity image exists in the inventory. The live client console still logs `EditableImage is not accessible. Go to the Security Tab in Experience Settings to enable this API.` and the pre-existing `rbxassetid://203785492` type mismatch. No security setting was changed.
- Studio MCP `get_permissions` (experience default) returns **`upload_directories: []`**. The previously approved candidate directory is not listed. No upload was attempted. The temporary swatch preview remains a fallback and is not a finished textured ECHO.
- Remote image delivery in this Studio Play session is also unreliable: the verified map image `116781062412309` reported `AssetFetchStatus.Success` but its `ImageLabel.IsLoaded` stayed `false` for 8 s; `84858732551078` and `128982249020689` stayed at `None`. Re-check delivery in a fresh session before relying on any Roblox image.

**Recovered real GLB textures (local, exact):**

From `local-work/art-sources/OPERATOR-04_ECHO_VARIANT/candidate/ECHO_lobby_roblox_compact.glb` (SHA-256 `05d4850e225b1ed042a7541dc49a50783e76eece43fdaf3aa3fd51975ee90f0c`), extracted unchanged to `local-work/INTEGRATION-17/echo_textures/` with audit in [echo_textures_audit.json](echo_textures_audit.json):

| # | Embedded name | Map | Dimensions | Notes |
|---|---|---|---|---|
| 0 | `m006_body_normal.tga` | body normal | 1024×1024 RGB | |
| 1 | `ECHO_body_color` | body base colour | 1024×1024 RGB | SHA-256 `fa894a85…b773`; matches existing 2048 source resampled (pixel-equal) |
| 2 | `m006_body_specular.tga` | body specular / roughness | 1024×1024 RGB | |
| 3 | `m006_head_normal.tga` | head normal | 1024×1024 RGB | |
| 4 | `m006_head_color.tga` | head base colour | 1024×1024 RGB | real face/skin detail |
| 5 | `m006_head_specular.tga` | head specular / roughness | 1024×1024 RGB | |
| 6 | `m006_opacity_color.tga` | hair base colour + alpha | 1024×1024 RGBA | alpha 0–255; 601,987 transparent, 294,135 partial |

Real-color reference render already existed: `local-work/art-sources/OPERATOR-04_ECHO_VARIANT/renders/lobby-neutral/ECHO_lobby_idle.png` and `ECHO_lobby_walk16.png`. Local composite: [echo_real_textures_local_preview.jpg](echo_real_textures_local_preview.jpg).

**Exact next action (owner):**
1. Add `local-work/art-sources/OPERATOR-04_ECHO_VARIANT/candidate` under Studio Background agents → Permissions → Upload directories, and verify `get_permissions` lists it.
2. Approve the restricted, zero-cost upload of the missing head (image index 4) and hair with alpha (image index 6) — already named as the only approved images in ECHO-05 — once each. Resolve the body separately: fix delivery of `128982249020689` or approve a replacement (no body upload is currently authorized).
3. After IDs exist and actually decode in Play, bind real textures to `EchoPreview` (SurfaceAppearance/TextureID or equivalent) with ZERO/legacy operators untouched, and re-check color, hair alpha, hands and feet in Play. Do not use swatches as the result.

## 2. Existing art inventory and menu integration

**Forge ModeIcons** (`local-work/art-sources/ModeIcons/PNG/`): 10 RGBA icons — 6 modes (`team-deathmatch`, `hardpoint-relay`, `domination`, `kill-confirmed`, `search-and-destroy`, `free-for-all`) and 4 nav (`loadout`, `operators`, `squad`, `settings`). Edge inspection found chroma-green matte residue: 37,269 visible pixels where green dominated red/blue, including opaque interior fills (operators visor ring, settings gear ring, loadout seams) and semi-transparent edges.

- **Cleaned transparent art prepared** at `local-work/INTEGRATION-17/icons_clean/` (10 PNGs, 512×512 RGBA; originals untouched): green-dominant pixels recoloured to the white icon body with alpha preserved, partial-alpha RGB decontaminated from nearest opaque pixel, alpha ≤3 cleared, specks ≤4 px removed. After: 0 green pixels above threshold 40, max green excess 4, transparent border on all 10. Audit: [icons_audit.json](icons_audit.json). Before/after: [icons_before_after_dark.jpg](icons_before_after_dark.jpg).
- **Staged local preview with states** (mode selected = amber border, unavailable = dim, nav mapping with `squad` on the existing FRIENDS/party control, not a new tab): [menu_icon_stage_preview.jpg](menu_icon_stage_preview.jpg) and `preview.html`.
- **Blocked in Roblox:** `upload_directories: []`; owner inventory search (`loadout`, `operators`, `squad`, `settings`, `mode`, `domination`, `hardpoint`, etc.) found no uploaded mode/nav icons. No upload attempted. Exact next action: add upload directory, approve 10 private image uploads at zero cost, then set IDs in a shared asset table and render them on the real pages. Do not invent IDs.
- **Existing verified visuals already wired:** `src/shared/Config/BrandAssets.luau` `MapImages` (DeadHarbor `116781062412309`, Gridshift `84858732551078`, SectorZero `113045935845677`, TheGrid `83607953473635`, BlackoutPier `122632237433175`) feed the vote gallery in `Screens.luau` (`addImageSlot`, text fallback until `IsLoaded`) and `DeployScreen.luau`. In this Play session they did not decode (see image probe), so no new menu visual was claimed. A candidate patch to show the verified Dead Harbor image on the Choose Mode Solo Relay tile was prepared, then reverted because it could not be visually verified; saved at `local-work/INTEGRATION-17/backup/Screens.location_image_candidate.luau` for the next turn with working image delivery.
- **Roster preserved:** the 8 operators, ownership defaults (`op_zero`/`op_nova` only), locked ECHO preview and text-only mode tiles are unchanged.

**RIVET / COSMETIC-ART-01** (`local-work/COSMETIC-CHARACTER-02`, `local-work/COSMETIC-ART-01`): art ready for review only. RIVET is 76,904 triangles, 41,021 vertices, 28 material slots, 22 bones, with source `.blend`, verified GLB/FBX candidates, renders and store portrait/card. It uses original Aurora Relay and Obsidian Violet maps. **Blockers before Roblox use:** decimation and texture atlas/LOD decision (avatar budget and 28 material slots are high), explicit upload approval, and a canonical asset delivery check. Not added to STORE/catalog; STORE has no products and no new entitlements/purchases were created. COSMETIC-ART-01 maps are local only (no uploads). Local preview links in [preview.html](preview.html).

**Concept sheets / Flow** (`docs/evidence/FLOW-01`): existing `TIDEBREAKER-Concept-2K.jpg`, `PROTOCOL-09-NACRE-Concept-2K.jpg`, `NOVA-AFTERGLOW-Concept-2K.jpg` (2720×1530 JPG) are art references only, not rigged models and not added to the roster. Nothing was downloaded or newly generated; no new concepts. `DeadHarbor-Flow-Preview-Silent.mp4`/GIF remains promotional concept, not playable terrain and not used as a map image. NACRE stays rejected for direct operator use (legacy audit says cosmetic only for PROTOCOL-09).

## 3. Studio evidence (canonical Play, real input clicks)

Raw run log: [play_probe.log](play_probe.log) (also `run.log`), client output: [client_console.txt](client_console.txt), image delivery probe: [image_probe.log](image_probe.log).

| File | Shows |
|---|---|
| `studio_01_play_before.jpg` | Entry lobby, ZERO equipped, `VFOperator=op_zero`. |
| `studio_02_mode_chooser.jpg` | Choose Mode from the pre-pass source: six mode tiles text-only; Dead Harbor / Practice location tiles. (The final Play pass also tried a candidate Dead Harbor thumbnail on this tile; its image never decoded, the screenshot was visually identical, and the patch was reverted.) |
| `studio_03_operators_starters.jpg` | STARTERS page; ZERO equipped. |
| `studio_04_operators_unlocks.jpg` | UNLOCKS page: PHANTOM, ECHO, RONIN, KIFARU, PROTOCOL-09, WRAITH locked previews. |
| `studio_05_echo_idle_front.jpg`, `studio_07_echo_walk_front.jpg` | ECHO idle vs walk front, with VIEW WALK/VIEW IDLE labels. |
| `studio_09_echo_idle_back.jpg`, `studio_10_echo_walk_back.jpg` | ECHO idle vs walk back after four Rotate clicks. |
| `studio_11_operators_starters_return.jpg` | Return to STARTERS: ZERO still equipped. |
| `studio_12_play_return.jpg` | Return to PLAY: ZERO still shown, no forced equip. |

The previous ECHO-05 state (wrong operator on tile, then swatch preview) is in `local-work/RECOVERY-03/EchoBefore.jpg` and `EchoAfter.jpg`; this pass confirms the existing skinned preview now opens as ECHO but with placeholder colours and no head/hair/body textures.

## 4. Checks

Full output: [checks.log](checks.log).

- Identity: `sync_studio_mcp.py --identity-only` → canonical `10787650062 / 85291622942077`, Edit. Full dry run: `144 mapped scripts, same=144`.
- Rojo 7.7.1 check: canonical place `85291622942077`, localhost:34872. `rojo build` succeeds.
- Canonical workspace guards: 7 tests OK.
- Lune: `menu.spec.luau` 303 checks, `loadout.spec.luau` 104 checks, `ProfileSchema.spec.luau` 58 checks, `MapBallot.spec.luau` passed.
- Selene on `Screens`, `EchoPreview`, `Armory`, `LobbyStage`, `MenuApp`, `BrandAssets`: 0 errors, 0 parse errors, 7 pre-existing warnings.
- Studio Play checks in this pass: ECHO idle/walk motion and back rotation, operator remained `op_zero`, tab/back/chooser navigation worked; no new client errors except the pre-existing `203785492` warning, DataStore API rejection and EditableImage denial logged in [client_console.txt](client_console.txt).

## 5. Files changed / rollback

- **Tracked source:** none. `src/client/menu/Screens.luau` restored to hash `3556d6a6…e1a61` (dry run same=1); no tests changed.
- **Added evidence:** `docs/evidence/INTEGRATION-17/` (this README, `preview.html`, captures, audits, logs).
- **Ignored workspace artifacts:** `local-work/INTEGRATION-17/` (cleaned icons, extracted ECHO textures, preview board, audit JSON, Studio captures/logs, `backup/Screens.before.luau`, `backup/Screens.location_image_candidate.luau`, generator scripts).
- **Rollback:** delete the two new `INTEGRATION-17` folders; Studio and all existing art/source files are unchanged at place version 301. If the candidate location-image patch is used later, restore from `local-work/INTEGRATION-17/backup/Screens.before.luau`.

## 6. Not touched this turn

Reference-matched equipment/score-reward pages, crouch/prone/dive locomotion, gameplay balance, STORE catalog, entitlement progression, public release, security settings, asset uploads, other agents' dirty files.
