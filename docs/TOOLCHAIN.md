# Toolchain — VANTA FRONT

Pinned Roblox tooling for the M0-02 reproducible-source workflow. Tool versions are
pinned in [`rokit.toml`](../rokit.toml); do not rely on globally installed copies.

## Pinned tools

| Tool | Pinned version | Source in `rokit.toml` | Purpose |
|---|---|---|---|
| Rokit | 1.2.0 (installed manager; not itself a `[tools]` entry) | — | Toolchain manager that installs the pinned tools below into `%USERPROFILE%\.rokit\bin` |
| Rojo | 7.7.1 | `rojo-rbx/rojo@7.7.1` | Syncs the Git source tree (`default.project.json` + `src/`) to/from Roblox Studio and builds `.rbxl`/`.rbxm` place/model files |
| Selene | 0.33.0 | `Kampfkarren/selene@0.33.0` | Luau linter (static checks). No `selene.toml` config exists yet |
| StyLua | 2.7.0 | `JohnnyMorganz/StyLua@2.7.0` | Luau code formatter. No `stylua.toml` config exists yet |
| Lune | 0.11.2 | `lune-org/lune@0.11.2` | Standalone Luau runtime for tooling/automation scripts run outside Studio |
| Wally | 0.3.2 | `UpliftGames/wally@0.3.2` | Luau package manager for third-party packages. No `wally.toml` exists yet; add no packages without review (KSh 0 / no paid dependencies) |
| luau-lsp | 1.71.0 | `JohnnyMorganz/luau-lsp@1.71.0` | Luau language server for editor completion/diagnostics (no gameplay role) |

## Install

From the repository root:

```powershell
rokit install
```

This installs exactly the versions pinned in `rokit.toml`. If `rokit`/`rojo` is not
on `PATH`, call the Rokit bin directly, e.g. `& "$env:USERPROFILE\.rokit\bin\rokit.exe" install`
and `& "$env:USERPROFILE\.rokit\bin\rojo.exe" --version`.

Verify:

```powershell
rokit --version   # expected: rokit 1.2.0
rojo --version    # expected: Rojo 7.7.1
```

Verified 2026-12-14 in `%USERPROFILE%\.rokit\bin`: rokit 1.2.0, Rojo 7.7.1,
Selene 0.33.0, StyLua 2.7.0, Lune 0.11.2, Wally 0.3.2, luau-lsp 1.71.0
(all `--version` exit 0, matching `rokit.toml`).

## Rojo project mapping (`default.project.json`)

Minimal, conservative mapping only — no `Workspace`, `ServerStorage`, lighting,
or unmapped-service content is synced. Each source folder is kept under a named
child node so service roots stay uncluttered and the folder identity is preserved:

| Source folder | Rojo tree node | Roblox service | Intended contents (later tickets) |
|---|---|---|---|
| `src/shared/` | `ReplicatedStorage/shared` | `ReplicatedStorage` | Shared typed modules and remote definitions usable by client and server |
| `src/server/` | `ServerScriptService/server` | `ServerScriptService` | Server-only, authoritative Luau (server `Script`s / server modules) |
| `src/client/` | `StarterPlayer/StarterPlayerScripts/client` | `StarterPlayerScripts` | Client-only `LocalScript`s and client modules (controllers, input, camera) |
| `src/ui/` | `StarterGui/ui` | `StarterGui` | GUI interface assets cloned to `PlayerGui` (ScreenGuis and their local UI scripts) |

Notes:

- No gameplay Luau modules exist yet; the four folders contain only `.gitkeep`
  placeholders so the mapping resolves in a fresh clone.
- `ServerStorage` (unreleased content / map templates) and `Workspace` are
  deliberately **not** mapped yet — add them only with a ticket that defines the
  asset workflow.
- Script source lives in Git. Studio-only scene, mesh, and animation work is
  not captured by this mapping (see the backup rule below).

## Commands

Build a place file from the project (read-only validation; writes only the
output file you name — point it outside the repo during checks):

```powershell
rojo build default.project.json --output "$env:TEMP\VANTA_FRONT.rbxl"
```

Serve the project for live sync to Studio (requires the Rojo Studio plugin;
default port 34872, binds `127.0.0.1`):

```powershell
rojo serve default.project.json
# then in Studio: Plugins → Rojo → connect (default 127.0.0.1:34872)
```

Generate a sourcemap for editor tooling (e.g. luau-lsp):

```powershell
rojo sourcemap default.project.json --output sourcemap.json
```

## Backup rule — before any sync

Before running `rojo serve`/syncing into a place, or replacing a place with a
Rojo build:

1. Export a backup of the exact current Studio scene/place
   (`.rbxl`/`.rbxlx`, plus `.rbxm` models where relevant) and keep it versioned
   or otherwise recoverable.
2. Inspect the mapping above and confirm which source is authoritative for each
   asset class (scripts: Git/`src/`; Studio-only scene/mesh/animation work:
   the exported backup).
3. Never sync over a place containing unexported Studio-only changes.

Studio-only changes must be exported as versioned `.rbxl`/`.rbxlx`/`.rbxm` (or
other supported source assets, with import instructions) before sync can
overwrite them. No secrets or Roblox auth cookies belong in Git.
