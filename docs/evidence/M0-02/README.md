# M0-02 evidence — reproducible Rojo workflow and tooling

Date: 2026-12-14
Ticket: M0-02 Set reproducible sync/export workflow, README, private dev project; open clean scene
Status: READY FOR REVIEW (live Studio Rojo sync not yet exercised in the owner's main Studio instance)

## Included evidence

- `blender-addons.md` — Blender official/core add-on audit; no changes needed.
- `studio-plugins.md` — Rojo/Luau Studio plugin file install, hashes, place identity correction, and restart constraint.

## Toolchain installed and pinned

Rokit 1.2.0 was downloaded from the official `rojo-rbx/rokit` release, SHA-256 verified, and self-installed. `rokit.toml` pins:

| Tool | Version |
|---|---|
| Rojo | 7.7.1 |
| Selene | 0.33.0 |
| StyLua | 2.7.0 |
| Lune | 0.11.2 |
| Wally | 0.3.2 |
| luau-lsp | 1.71.0 |

Main-agent verification: `rokit list`, `rokit system-info`, and `--version` for every tool returned the pinned versions with exit code 0. Details are in `docs/TOOLCHAIN.md`.

## Rojo scaffold

Created:

- `default.project.json`
- `src/shared/.gitkeep`
- `src/server/.gitkeep`
- `src/client/.gitkeep`
- `src/ui/.gitkeep`
- `docs/TOOLCHAIN.md`

Mapping is deliberately minimal:

- `src/shared/` → `ReplicatedStorage/shared`
- `src/server/` → `ServerScriptService/server`
- `src/client/` → `StarterPlayer/StarterPlayerScripts/client`
- `src/ui/` → `StarterGui/ui`

No `Workspace`, `ServerStorage`, gameplay scripts, `selene.toml`, `stylua.toml`, or `wally.toml` were created in this ticket.

## Validation performed by main agent

Commands/results:

- Parsed `default.project.json` with PowerShell `ConvertFrom-Json`: PASS, `name=VANTA_FRONT`.
- `rojo build default.project.json --output %TEMP%\opencode\vanta-rojo-verify\VANTA_FRONT_validation.rbxl`: PASS, exit 0, 720 bytes.
- `rojo build default.project.json --output %TEMP%\opencode\vanta-rojo-verify\VANTA_FRONT_validation.rbxlx`: PASS, exit 0, 1300 bytes; XML contains the mapped `shared` Folder.
- Opened the built validation `.rbxl` in a separate disposable Studio instance through MCP: PASS. Studio state was Edit mode and `ReplicatedStorage.shared` was present in the hierarchy.
- Closed the disposable place after saving back to the temporary validation file and closed only that disposable Studio process. The owner's main Studio instance remained running.

Studio updated during the session from the initially audited `0.746.0.7461269` to `0.750.0.7502041` (running executable under `version-1c723b482cbb4ba4`). That change was observed, not caused by a place edit.

## Studio plugin verification

- `Rojo.rbxm` and `Luau.rbxm` are installed in `%LOCALAPPDATA%\Roblox\Plugins` with verified SHA-256 hashes; main agent re-checked installed sizes/hashes.
- Detailed evidence and hashes: `studio-plugins.md`.
- In the owner's already-running main Studio instance, MCP plugin action/GUI lists did not show Rojo/Luau; this is expected before restart and/or because button-only plugins may not appear as toggle windows.
- In the disposable fresh Studio instance, MCP plugin action/GUI lists also did not surface Rojo/Luau rows. File-level installation is PASS; toolbar/visual load confirmation remains NOT RUN.
- No live `rojo serve` connection or trivial sync test was performed. That is the remaining M0-02 verification step.

## Place identity correction

The Studio subagent found, by read-only MCP/Luau inspection:

- MCP display name: `vanta front (placeId: 85291622942077)`
- Internal `game.Name`: `Place1`
- `game.PlaceId`: `85291622942077`
- `game.GameId` / universeId: `10787650062`
- Mode: Edit

This supersedes the earlier start-page search result that found no VANTA FRONT owned/shared place and the temporary assumption that the open place was only an unsaved local file. Treat the open place as owner cloud-associated work: do not save, publish, close, or restart around it unattended.

## Blender result

No Blender add-on was enabled, disabled, installed, or removed in M0-02 because all bundled official/core add-ons were already enabled. LoopTools is present as a pre-existing enabled extension. See `blender-addons.md`.

## Acceptance result

| Criterion | Result |
|---|---|
| Reproducible sync/export workflow documented | PASS (`docs/TOOLCHAIN.md`, README) |
| Tool versions pinned | PASS (`rokit.toml`, version checks) |
| Private dev project skeleton created | PASS (`default.project.json`, `src/`) |
| Clean Rojo-built scene built and opened | PASS (disposable Studio instance) |
| README setup/build instructions updated | PASS |
| Live Rojo serve/plugin sync in owner's main Studio | NOT RUN — requires owner-present restart/connect test |
| Blender useful core add-ons available | PASS (already enabled; no change) |

M0-02 is READY FOR REVIEW, not DONE, until the live sync check passes or the owner accepts the documented command sequence as sufficient for M0-03 to begin.

## Exact next action

With the owner present: restart the main Roblox Studio instance, confirm Rojo/Luau toolbar entries visually, run `rojo serve default.project.json` from the repo root, connect Plugins → Rojo at `127.0.0.1:34872`, make one trivial reversible sync test, record output/screenshot, then mark M0-02 DONE and begin M0-03.
