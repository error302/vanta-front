# CURATED-ART-01 | Curated harbor lobby candidate

- **Status:** READY FOR REVIEW. Imported privately (owner-approved) and
  integrated behind a reversible config; performance cost recorded. The
  candidate Blender scene is also kept as the source render.
- **Date:** 2026-12-23
- **Source of truth:** place `85291622942077` (unmodified by this pass).

## What was produced

A reversible, local Blender candidate scene outside the repo:

```
C:/Users/user/Desktop/VANTA_FRONT_CURATED_LOBBY_CANDIDATE/
    curated_lobby_candidate.blend   47.9 MB (packed textures)
    curated_lobby_candidate.glb     15.8 MB (combined environment export)
    curated_lobby_candidate.png     1.28 MB (1344x756 render)
    budget.txt
```

Reproducer: `scripts/art/curated_lobby_candidate.py` (run with the local
Blender 5.3 executable). Nothing in the curated library was modified, and no
third-party source file was copied into the repository. Only the render and
the budget are committed here.

## Assets actually used (a few derived assets, not the packs)

| Asset | Creator | License | Use |
|---|---|---|---|
| Industrial Warehouse | VertexForge (@prankscare99) | CC BY 4.0 | One warehouse facade at the end of the lane |
| 40ft ISO Container pack | Lex713 (@LunarEclips3) | CC BY 4.0 | Two colour variants, instanced; logos removed |
| Ship To Shore Crane | JakeBradley | CC BY 4.0 | One distant silhouette |
| Modular Buildings (Industrial Area) | BB ARTS (@BBARTS) | CC BY 4.0 | Four props only |
| `aerial_asphalt_01` | Poly Haven | CC0 | Wet asphalt floor |
| `container_side` | Poly Haven | CC0 | Container paint (two tints) |

Changes made: meshes were recentered and joined, containers were
re-materialed with the CC0 container texture, the crane was reduced to one
dark steel material, and the whole environment was scaled and composed for the
lobby camera. Credits must ship with any build that uses these assets.

**Not used:** the Danly operator (rejected until Flint proves a clean rig), the
full 76k-triangle container pack, the 4K warehouse source, and any paid asset.

## Budget

Total candidate: **43,471 triangles**, 8 materials.

| Object | Triangles | Materials |
|---|---:|---:|
| Containers_Derived (6 instances) | 30,096 | 2 |
| Crane_Derived | 9,771 | 1 |
| Warehouse_Derived | 1,924 | 1 |
| Props_Derived | 1,678 | 3 |
| HarborFloor_Asphalt | 2 | 1 |

## Same-size before / after

- **Before** (`before_lobby_16x9.png`, Studio, 1344x756, extracted from a real
  client recording and scaled to the same size): the existing procedural lobby
  with the real Vanta emblem header, compact briefing, centred operator,
  kit + Deploy bottom-right. Raw clip: `before_lobby.mp4`.
- **After** (`candidate_16x9.png`, Blender, 1344x756): the curated harbor
  corridor with containers, warehouse facade, crane silhouette, wet asphalt
  and dusk fog. No operator is included; Flint owns the character rig.

## Frame time vs the 45-49 FPS baseline

Measured with RenderStepped over 5 s in Studio on this laptop:

| Where | Frames | Avg | p50 | p95 | Worst | FPS |
|---|---:|---:|---:|---:|---:|---:|
| Roblox lobby, native 873x484 | 300 | **16.67 ms** | 16.64 | **18.19** | 26.65 | **60 (cap)** |
| Roblox lobby, emulated 1344x756 | 193 | 26.00 ms | 25.53 | 30.45 | 35.90 | 38.6 |

The native lobby now runs at the 60 FPS cap, above the 45-49 FPS baseline. The
16:9 emulated number is lower because Device Simulator rendering is more
expensive than the native window; it is listed for honesty, not as a
regression claim. There is **no post-import Roblox frame time** for the
candidate because it has not been uploaded or imported.

## True proof vs automated backend

- **True UI proof:** 1344x756 lobby capture and 750x381 compact capture (from
  the branding follow-up), plus the 16:9 lobby frame-time sample.
- **Automated backend calls:** the three lobby -> practice -> lobby loops were
  driven through the `VF_Menu` remote, not physical button presses. They prove
  server flow and respawn, not input parity.
- **NOT proven:** multiplayer joins, touch/gamepad, or physical-device
  behaviour. Those still need real input and two clients.

## Exact approval needed for Roblox import

Roblox cannot use this art without a cloud upload. `get_permissions` for the
place reports `asset:write` allowed but **`upload_directories` empty** and
script network disabled. To proceed, the owner must explicitly approve:

1. Adding `C:/Users/user/Desktop/VANTA_FRONT_CURATED_LOBBY_CANDIDATE` to
   Assistant Settings -> MCP Permissions -> Open Cloud upload directories.
2. Uploading `curated_lobby_candidate.glb` (15.8 MB, embedded 1K textures) to
   the owning Roblox account as a Model asset.
3. Inserting that approved asset ID into the lobby (not the playable map).

Until then this stays a prepared handoff. No upload, permission change,
publish or place overwrite was performed.

## Private import and lobby integration (2026-12-23)

The owner/Dot completed the standard Studio 3D import. The agent did **not**
upload again or request any allowlist.

- **Asset:** ID `112379228547797`, displayName "VF Curated Harbor Lobby
  Candidate", type Model, creator userId `5772843256`, moderation Approved,
  state Active, revision 1 (verified with `GET /assets/v1/assets/112379228547797`).
- **File verified before import:** 15,827,780 bytes, SHA-256
  `37E446BE813C4B424CD58B934B5C23C6FFC8F21C7E70D8D05206A4AC878A3B28`.
- **Isolated group:** `ReplicatedStorage.VF_CuratedHarborAssets_DEV_ONLY`
  (moved there after Workspace streaming omitted it from the client in one
  run), with attributes `CuratedAssetId`, `DEV_ONLY` and `Attribution`. The
  model is never parented into the playable map.
- **Runtime group:** `Workspace.VF_LobbyStage.CuratedHarbor`, cloned by
  `LobbyStage` only when `Config/LobbyEnvironment.Enabled` is true. Current
  config: Scale 1.4, offset (5, 8.46, -70). Setting `Enabled = false` restores
  the procedural lobby with no other change.
- **Preserved:** the playable map, the Vanta logo, the operator and the
  original lobby fallback.

### Captures (all 1344x756 or 750x381)

- `before_lobby_16x9.png` - lobby before the curated environment.
- `after_lobby_16x9.png` - curated harbor integrated.
- `after_lobby_compact_750x381.png` - phone landscape; no overlap, Deploy visible.

### Frame time, same measurements

| Viewport | Before | After curated |
|---|---|---|
| Native 873x484 (after run: 873x304) | 16.67 ms avg / 18.19 p95 / 60 FPS cap | **17.06 ms avg / 19.73 p95 / 58.8 FPS** |
| Emulated 16:9 1344x756 | 26.00 ms avg / 30.45 p95 / 38.6 FPS | **29.92 ms avg / 40.25 p95 / 33.6 FPS** |

Native is essentially at the cap (+0.4 ms avg). The 16:9 emulated path costs
about 15% more average and 32% more p95; Studio device emulation is more
expensive than the native window, so this is a measured cost, not a claim
about the real phone. No post-change mobile frame time was measured.

### Three lobby -> practice -> lobby loops on the integrated build

| Loop | Deploy | After 2 s | Move in 0.5 s | Return |
|---|---|---|---|---|
| 1 | TrainingFacility, menu closed | deployed, health 100 | 9.91 studs, Running | lobby reopened |
| 2 | TrainingFacility, menu closed | deployed, health 100 | 9.15 studs, Running | lobby reopened |
| 3 | TrainingFacility, menu closed | deployed, health 100 | 9.71 studs, Running | lobby reopened |

Movement used real keyboard input. Deploy/return were driven through the same
`VF_Menu` remote the UI buttons use, so this is **not** proof of physical
button input, touch, or two-client play.

### Runtime blocker found (logo)

The Play console reports `EditableImage is not accessible. Go to the Security
Tab in Experience Settings to enable this API.` In Play, `VantaLogo` therefore
falls back to the procedural shield; the real pixel-deck logo renders only
where EditableImage is permitted. Enabling it is an experience security
setting, so it was **not** changed. If the owner approves, enable EditableImage
under Experience Settings -> Security (or approve an uploaded logo image
asset) to get the actual lockup at runtime.

## Next blocker

- Owner decision on the EditableImage security setting for the real logo in
  Play.
- Real touch/gamepad, two-client join/leave and physical-device performance on
  the private playtest build.
- No publication; place saved as version 154.
