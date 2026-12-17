# Toolchain — VANTA FRONT

Pinned Roblox tooling for the M0-02 reproducible-source workflow. Tool versions are
pinned in [`rokit.toml`](../rokit.toml); do not rely on globally installed copies.

## Pinned tools

| Tool | Pinned version | Source in `rokit.toml` | Purpose |
|---|---|---|---|
| Rokit | 1.2.0 (installed manager; not itself a `[tools]` entry) | — | Toolchain manager that installs the pinned tools below into `%USERPROFILE%\.rokit\bin` |
| Rojo | 7.7.1 | `rojo-rbx/rojo@7.7.1` | Syncs the Git source tree (`default.project.json` + `src/`) to/from Roblox Studio and builds `.rbxl`/`.rbxm` place/model files |
| Selene | 0.33.0 | `Kampfkarren/selene@0.33.0` | Luau linter (static checks), configured by `selene.toml` (`std = "roblox"`) |
| StyLua | 2.7.0 | `JohnnyMorganz/StyLua@2.7.0` | Luau code formatter, configured by `stylua.toml` (120 columns, tabs) |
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

- M0-03 added the typed `Kernel` lifecycle module (`src/shared/Kernel.luau`), a server bootstrap (`src/server/Main.server.luau`), and a client boot marker (`src/client/Boot.client.luau`). No gameplay modules exist yet; `src/ui` still contains only a `.gitkeep` placeholder.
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

Run the pure-Luau tests, format check, lint, and pure analysis (M0-03/M0-04):

```powershell
& "$env:USERPROFILE\.rokit\bin\lune.exe" run tests/bootstrap.spec.luau
& "$env:USERPROFILE\.rokit\bin\lune.exe" run tests/config.spec.luau
& "$env:USERPROFILE\.rokit\bin\stylua.exe" --check src tests
& "$env:USERPROFILE\.rokit\bin\selene.exe" src tests
& "$env:USERPROFILE\.rokit\bin\luau-lsp.exe" analyze --platform=standard src/shared/Kernel.luau src/shared/Config/FeatureFlags.luau src/shared/Config/Ids.luau src/shared/Net/RemoteRegistry.luau tests/bootstrap.spec.luau tests/config.spec.luau
```

CI (`.github/workflows/ci.yml`) runs the same commands with pinned Rokit `v1.2.0` via `CompeyDev/setup-rokit@v0.2.1`; it has not run remotely because the repository has not been pushed. Full Roblox-global `luau-lsp analyze` still needs API definition files for the CLI.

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
2026-12-16 | Live sync verified on 127.0.0.1 port 34872. See MOVEMENT_IMPLEMENTATION.md for backup and launcher. No automatic login startup.
2026-12-17 | Studio and Rojo stopped after host restart. Check recovery notes in docs/evidence/M1-05-H before connecting. Use tests/Prepare-ZeroMultiplayer.ps1 first. Raw fixture refuses to run.
2026-12-17 M1-05-I | Original Studio place reopened with Rojo off. See docs/evidence/M1-05-I. Use tests/ZeroPoseBench.studio.luau for one-process presentation tests.
