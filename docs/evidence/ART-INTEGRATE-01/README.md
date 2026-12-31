# ART-INTEGRATE-01 | Approved lobby art in the local review place

- **Status:** READY FOR REVIEW. The approved human ZERO and curated harbor are in a private PlaceId 0 review place and visible in the lobby. Idle animation is not in the imported ZERO model, so the preview holds a static pose. Live place `85291622942077` was not opened, saved or published.
- **Date:** 2026-12-24
- **Branch:** `codex/harbor-gameplay`. MENU-INTEGRATE-01 source and the pre-existing dirty tree were preserved. No commit.
- **Rollback:** reverse only this pass's lobby art files. Do not reset the mixed working tree. `places/MENU-INTEGRATE-01-after-review.rbxl` is unchanged.

## Retrieval

Local review places did not already contain the approved models. Studio inventory search, while logged in as user `5772843256`, found both private models as free owned inventory:

| Asset | ID | Inventory name | Local GLB source |
|---|---|---|---|
| Curated harbor | `112379228547797` | VF Curated Harbor Lobby Candidate | `Desktop/VANTA_FRONT_CURATED_LOBBY_CANDIDATE/Roblox_Import_Only/curated_lobby_candidate.glb` SHA-256 `37E446BE813C4B424CD58B934B5C23C6FFC8F21C7E70D8D05206A4AC878A3B28` |
| Human ZERO | `117912996699104` | Scene | `Desktop/VANTA_FRONT_OPERATOR_HUMAN_SHAPE_REVIEW/Animated/Dot_Import_Repair/ZERO_Dot_Atlas.glb` SHA-256 `8641FFF48E0DA249BC8005C9F4946F1505ACD6AE122E62B335DE19E2DA585BEB` |

`insert_asset` copied those existing models into `places/ART-INTEGRATE-01-review.rbxl`. No upload, permission change, payment or live-place sync.

Parked instances:

- `ReplicatedStorage.VF_CuratedHarborAssets_DEV_ONLY.CuratedHarborLobby` — 8 MeshParts, size about 90 x 12 x 93 at import scale
- `ReplicatedStorage.VF_HumanZeroAssets_DEV_ONLY.HumanZero` — 11 MeshParts, 19 Bones, AnimationController, **0 Animation / 0 KeyframeSequence**

Harbor credits remain: VertexForge, Lex713, JakeBradley, BB ARTS (CC BY 4.0); textures Poly Haven (CC0). ZERO source remains the owner-approved Dot atlas GLB.

## Source wiring

- `Config/LobbyEnvironment` still gates the harbor. `OffsetZ` moved from `-70` to `-24` so the scaled asphalt sits under the lobby camera and the operator stands in the container lane.
- `Config/LobbyOperator` gates the human ZERO lobby preview. Gameplay rigs stay on `VF_Cyber`.
- `HumanZeroPreview` clones the parked model for `op_zero` only, scales it to 5.3 studs, and falls back to the existing `ZeroPreview` / `VF_Cyber` path when the asset folder is absent.
- When the curated harbor mounts, procedural lobby scenery is hidden, not deleted. `Enabled = false` still restores the fallback stage.
- Logo: `BrandAssets.LogoVanta` remains `0`. Local Play still draws the procedural shield because EditableImage is unavailable on this unpublished place. No security setting was changed.

## Checks actually run

| Check | Result |
|---|---|
| `lune run tests/menu.spec.luau` | 257 checks passed |
| `lune run tests/LobbyPerformance.spec.luau` | PASS |
| `selene src` | 0 errors, 0 warnings, 0 parse errors |
| Weapon-specific tests | NOT RUN, by request |
| Studio PlaceId | `0` on every capture |

Local files, gitignored under `places/`:

- Before fallback: `places/MENU-INTEGRATE-01-after-review.rbxl` SHA-256 `5893BA1CF7B71BDD65A8549C5F7BEEE88FE065D82403DEB10A5165C4C79C9488`
- Art parked: `places/ART-INTEGRATE-01-review.rbxl` SHA-256 `436CDEFA8229BB9104CED250A19E3D473B6030F7571B0A4970196576459B680C`
- **Final review:** `places/ART-INTEGRATE-01-lobby-review.rbxl` SHA-256 `1F198097C7F9A2FC80E13A613A22E22A36CCB0EB72F8991D410766227A1E4F71`

## Studio visual result

Same viewport for before and after: **873x484**. Capture files are 1746x968 because of display scaling.

| Capture | What was truly visible |
|---|---|
| `before_play.png` | Fallback lobby: `VF_Cyber` ZERO, procedural harbor, shield logo, CHALLENGES tab, footer and DEPLOY |
| `after_play.png` | First art pass: human ZERO and distant crane/containers, but the asphalt ended behind the operator and left an empty foreground |
| `after2_play.png` | Final PLAY: olive human ZERO full body in a static pose, curated containers/crane/warehouse/asphalt, shield logo, footer and DEPLOY unclipped |
| `after2_operators.png` | OPERATORS opened; human ZERO visible from behind; BACK present |
| `after2_loadout.png`, `after2_challenges.png`, `after2_store.png`, `after2_settings.png`, `after2_career.png` | Tabs opened |
| `after2_return_play.png` | PLAY restored with the same human ZERO and curated harbor |

Runtime probe on the first art Play: `ZeroPreview=human-static`, `LobbyAssetId=117912996699104`, `IdlePlayback=static-pose`, curated `CuratedAssetId=112379228547797`, fallback rig hidden.

## Honest limits

- ZERO idle did not play. The imported Scene has an AnimationController and bones, but no Animation clip. The lobby shows the authored rest pose.
- Some dependent ContentIds failed on PlaceId 0 (`98672606901885`, `139761370707618`, `129040534455936`, and earlier `132386093849809` / `97198140941291`). The models still rendered. Materials are the imported SurfaceAppearance maps that did load, under the existing dusk lobby lighting.
- Logo is the procedural shield fallback, not the pixel-deck lockup.
- 1344x756, 750x381, touch, gamepad and two-client checks were NOT RUN.
- Console also kept the pre-existing unpublished DataStore warning and `rbxassetid://203785492` type mismatch.

## Next

Open `places/ART-INTEGRATE-01-lobby-review.rbxl` only. Confirm PlaceId 0. Recapture 1344x756 and 750x381. Do not sync this into live place `85291622942077` unless the owner asks. An idle clip still needs a supported Animation export if the owner wants motion rather than the static pose.
