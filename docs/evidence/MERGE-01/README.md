# MERGE-01 | One VANTA FRONT place

- **Status:** READY FOR REVIEW (merged and Play-smoke-tested; device/multiplayer/DataStore checks open)
- **Date:** 2026-12-22
- **Target:** place `85291622942077`, universe `10787650062` (Team Create)
- **Result:** saved place **version 141**. Not published; players do not see it yet.
- **Repo base:** `codex/harbor-gameplay` at HEAD `f6e344a` plus preserved owner edits.

## What was merged

The whole repo was synced with the Rojo 7.7.1 Studio plugin into the single
canonical place: **110 source files** = 24 server scripts, 52 client scripts,
33 shared modules and 1 ReplicatedFirst script. Owner Workspace content
(`VF_Training`, `DH_Static`, terrain, road and tree meshes) was not replaced.
Key new modules confirmed in the place: `ProfileSchema`, `ProfileStore`,
`CameraPolicy`, the six-socket `ArcBuild`, the ZENITH preview and the new
lobby pages.

An earlier local auto-recovery place (`DeadHarbor-Response23`) was saved to
`places/DeadHarbor-Response23.rbxl` before the place switch, so no owner work
was discarded.

## Verified in Studio Play (place 85291622942077, 873x484 viewport)

- Server boot: `[VANTA_FRONT] server running (services: DevDiagnostics, MenuService, MatchService, Training, TrainingSession)`.
- Client boot: `[DEV_ONLY] VANTA_FRONT client bootstrap loaded`.
- PLAY lobby renders the reference layout: header/nav/rank badge, playlist
  card with grid line and operator line, map preview with mode strip,
  HARBOR/PRACTICE, DEPLOY with `READY // DEAD HARBOR`, local queue, rotation,
  four game-mode tiles, and the equipped-kit card.
- CAREER renders the level card, next-rank line and the six-band rank ladder
  with CURRENT/LOCKED states.
- STORE renders the credits wallet, the closed-store explanation and both
  policy chips.

### Defect found and fixed

The first Play run raised
`Components:144: invalid argument #3 (Instance expected, got function)` from
`Screens.playScreen`: one `text(card, ...)` call still passed the outer `card`
helper function instead of the `briefing` frame. Fixed to `briefing`, Rojo
re-synced, Play restarted, and the client then loaded with no stack error.

## NOT RUN / blocked

- **DataStore round-trip.** Studio reports
  `StudioAccessToApisNotAllowed` for `VF_Profiles_v2`. The fallback behaved
  correctly: `[ProfileStore] load failed ...` and the session ran without
  writing anything. Enable **File > Game Settings > Security > Allow Studio
  Access to API Services** to test save/rejoin.
- Physical keyboard/touch/gamepad, two-client, device and performance checks.
- Gunsmith runtime interaction. Trial weapons are gated to Studio local places
  (`PlaceId == 0`), and DPI-scaled click automation in this window was
  unreliable. The six sockets are covered offline by `ArcBuild.spec` (729
  builds, 13,122 swaps).
- `zenith.glb` import into Roblox (needs an approved upload directory).
- Pre-existing warning: `rbxassetid://203785492` asset-type mismatch.

## Blender

The live Blender MCP bridge is connected. It was used non-destructively to
validate `assets/art/weapons/zenith/zenith.blend`: 70 objects in the file, while
the open scene (`Cube`, `Light`, `Camera`) was left untouched. The background
CLI blender tool still needs `BLENDER_PATH` in its MCP server environment.

## Exact next steps

1. Enable Studio API access, Play, change a setting/remap/attachment/operator,
   stop, Play again, confirm the values return.
2. Run input and two-client checks on the merged place.
3. Import `zenith.glb` in an isolated place once an upload directory is approved.

## Rollback

Use the place version history to return to the version before 141, or reverse
the MERGE-01/M7-01-A/VF-UI-07 files against `06e2f21` while preserving the
owner's working-tree edits.
