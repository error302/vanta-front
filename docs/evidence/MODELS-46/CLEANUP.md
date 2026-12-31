# MODELS-46 canonical Studio cleanup check (2026-12-29)

Scope: check the canonical Studio Edit session (place 85291622942077, universe 10787650062) for leftover `FieldModels` and `FieldMeshes` scripts from the MODELS-46 sync, remove them if present, and run the preflight and Rojo checks. No publish. No source change in this check.

## Preflight
- `python scripts/studio/sync_studio_mcp.py --identity-only`: first run refused because Studio was in Play mode ("Canonical VANTA FRONT Edit session not uniquely verified; no sync performed"). After the Play session stopped it verified: `studioId f3fe7fed-8789-4279-81d6-d539f75c2675, placeId 85291622942077, universeId 10787650062, mode Edit`.
- `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ./Start-VantaRojo.ps1 -Check`: "VANTA_FRONT Rojo 7.7.1, canonical place 85291622942077, localhost:34872." exit 0.
- `python tests/test_canonical_workspace.py -q`: 8 tests, OK.

## Check A — leftovers present in Edit
Read-only Luau in the Edit DataModel, mode Edit, place version 371:
- `StarterPlayer.StarterPlayerScripts.client.FieldModels` (ModuleScript): present.
- `StarterPlayer.StarterPlayerScripts.client.FieldMeshes` (Folder): present with 11 ModuleScripts: ar_01, lmg_01, lmg_02, sg_01, sg_02, side_01, side_02, smg_01, smg_02, sr_01, sr_02.
- `client` children: 78.
- Source scan of `StarterPlayerScripts`: `client.TrialView` and `client.menu.WeaponPreview` still contained "FieldModels".
- Running Play client (`Players.ronin_716.PlayerScripts.client`): `FieldModels` and `FieldMeshes` also present in the running game.

This confirms the MODELS-46 scripts had been synced into the canonical place.

## Check B — leftovers gone
No delete was run by this check. Between the two reads the reverted repo state reached Studio (the reverted files and their removed requires were synced; the unmapped modules were removed).
- Edit DataModel, place version 371: `FieldModels` absent, `FieldMeshes` absent, `client` children 65.
- Source scan across ReplicatedStorage, ServerScriptService, StarterPlayer, StarterGui, ServerStorage, ReplicatedFirst: 0 references to FieldModels, FieldMeshes or fieldModels.
- Current Play client: no `FieldModels` or `FieldMeshes` under Players.
- Repo: no references in `src` or `tests`; `tests/fieldPrimaryVisual.spec.luau` passes (8 primaries). Archived source stays in `local-work/pending-patches/MODELS-46`.

## Open item — cloud save pending
- `save_place` returned "Busy: A playtest is running. Stop it before saving." Studio was in Play mode; that session was left running.
- Place version is still 371, so the removal exists only in the open Edit session. If Studio closes or the place reloads from cloud before a save, the scripts can return.
- Next: when Play stops, run `python scripts/studio/sync_studio_mcp.py --identity-only`, then save the place (Studio save or `save_place`), confirm the new version, and re-run the Check B read. Do not publish.
