# VANTA FRONT — error302 Studios

VANTA FRONT is an original cross-platform competitive multiplayer arcade shooter in Roblox Studio (Luau), with Blender assets produced through a source-first pipeline. This repository is the resumable development source and continuity record; another agent must be able to continue from `AGENTS.md`, `VANTA_FRONT_MASTERPLAN.md`, `docs/PROJECT_STATE.md`, `docs/HANDOFF.md`, and `docs/BACKLOG.md` without chat history.

**M1 in progress.** Rojo live sync verified in vanta front 85291622942077. See [movement guide](MOVEMENT_SYSTEM.md) and [server restart and test notes](MOVEMENT_IMPLEMENTATION.md).

## Required reading before editing

1. `AGENTS.md`
2. `VANTA_FRONT_MASTERPLAN.md`
3. `FIRST_BUILD_PROMPT.md`
4. `docs/PROJECT_STATE.md`
5. `docs/BACKLOG.md`
6. `docs/HANDOFF.md`
7. `docs/DECISIONS.md`
8. `tests/ACCEPTANCE.md`
9. `docs/TOOLCHAIN.md` for the pinned local toolchain

## Prerequisites (verified 2026-12-14)

- Roblox Studio `0.750.0.7502041` (updated during the M0-02 session; initially audited at `0.746.0.7461269`)
- Blender `5.3.0`
- Git `2.56.0.windows.4`, GitHub CLI `2.104.0`
- OpenCode CLI `2.5.1` with official `Roblox_Studio` and `blender` MCP servers connected
- Rokit `1.2.0`, installed at `%USERPROFILE%\.rokit\bin\rokit.exe`

Roblox tools are pinned in `rokit.toml`: Rojo 7.7.1, Selene 0.33.0, StyLua 2.7.0, Lune 0.11.2, Wally 0.3.2, luau-lsp 1.71.0. See `docs/TOOLCHAIN.md`.

## Setup

From the repository root:

```powershell
& "$env:USERPROFILE\.rokit\bin\rokit.exe" install
& "$env:USERPROFILE\.rokit\bin\rokit.exe" list
```

If a refreshed terminal has Rokit on `PATH`, `rokit install` is equivalent. Do not rely on globally unpinned Roblox tool copies.

## Rojo workflow

Validate the project and build a disposable place file:

```powershell
& "$env:USERPROFILE\.rokit\bin\rojo.exe" build default.project.json --output "$env:TEMP\VANTA_FRONT.rbxl"
```

Live sync (requires the Rojo Studio plugin and an owner-approved place/backup first — see `docs/TOOLCHAIN.md`):

```powershell
& "$env:USERPROFILE\.rokit\bin\rojo.exe" serve default.project.json
# Studio: Plugins → Rojo → connect (127.0.0.1:34872)
```

Before any sync into a real place, export a backup of the exact Studio scene and confirm which source is authoritative for each asset class. Never sync over unexported Studio-only work.

## MCP setup already configured on this PC

- Roblox Studio MCP: official built-in server via `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`; verified connected in OpenCode.
- Blender MCP: official Blender Lab server/add-on on `localhost:9876`; verified connected and read-only scene inspection works.
- Studio Rojo/Luau plugin files are installed in `%LOCALAPPDATA%\Roblox\Plugins` and hash-verified; live sync verified in M1-05-B.

## Repository layout (M0-02 skeleton)

```text
src/shared/   -> ReplicatedStorage/shared
src/server/   -> ServerScriptService/server
src/client/   -> StarterPlayer/StarterPlayerScripts/client
src/ui/       -> StarterGui/ui
assets/       -> original/provisional brand references and future sources
docs/         -> state, backlog, decisions, toolchain, evidence, handoff
tests/        -> acceptance matrix and future test runners
```

M0-03 added a typed shared `Kernel` lifecycle module, a server bootstrap with a DEV_ONLY diagnostics service, and a minimal client boot marker. M0-04 added pure typed feature flags (all default false), stable IDs, and a versioned remote-contract registry (no RemoteInstances yet), plus Selene/StyLua configs and a CI workflow. `src/ui` is still a placeholder. Run `lune run tests/bootstrap.spec.luau` and `lune run tests/config.spec.luau` for the pure tests.

## Continuity rule

Update `docs/PROJECT_STATE.md`, `docs/BACKLOG.md`, `docs/HANDOFF.md`, `docs/DECISIONS.md` when decisions change, `docs/CHANGELOG.md`, and `docs/evidence/<ticket>/` after every increment. A replacement agent should start by reading `AGENTS.md`, then verify actual Git/Studio state before resuming the first unfinished ticket.

## Training build
Use only the existing vanta front Studio window, place 85291622942077. The tagged course is visible in Edit and reused in Play. Check docs/HANDOFF.md before edits.

## Main Studio workflow

Use VANTA FRONT 85291622942077 for development. See [the main place workflow](docs/evidence/DH-02/README.md) for switching maps, source checks and test limits. Older numbered place files are offline test artifacts.
