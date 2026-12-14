# M0-01 evidence — environment and MCP baseline

Date: 2026-12-14
Ticket: M0-01 Audit repo, Studio place, tool versions, owner files; record branch and backup
Repository: `C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK`
Branch: `main`
Remote: `https://github.com/error302/vanta-front.git` (empty when audited; linked as `origin`, nothing pushed)
Pristine planning-pack baseline: `15a7acb` (`chore: M0-01 preserve planning pack baseline`)

## Scope and safety

- Read the masterplan, `AGENTS.md`, `FIRST_BUILD_PROMPT.md`, `PROJECT_STATE.md`, `BACKLOG.md`, `HANDOFF.md`, `DECISIONS.md`, `CHANGELOG.md`, `ASSET_REGISTER.csv`, and `tests/ACCEPTANCE.md`.
- Preserved every owner file. The initial Git commit contains the untouched planning pack.
- Backed up the two existing global OpenCode configuration files before MCP changes:
  - `%USERPROFILE%\.config\opencode\opencode.json.bak-20261214-M0-01`
  - `%USERPROFILE%\.config\opencode\opencode.jsonc.bak-20261214-M0-01`
- Backed up Blender preferences before add-on changes:
  - `%APPDATA%\Blender Foundation\Blender\5.3\config\userpref.blend.bak-20261214-M0-01`
- No Roblox place was saved, synchronized, published, or modified.
- No Blender scene was saved or modified.
- No credentials were printed or committed. The OpenCode service credential file was not used as evidence.

## Verified environment

| Tool | Actual version / location | Result |
|---|---|---|
| Git | `2.56.0.windows.4` | PASS |
| Roblox Studio | `0.746.0.7461269`, `%LOCALAPPDATA%\Roblox\Versions\version-67c8b1dedbb74fed\RobloxStudioBeta.exe` | PASS |
| Blender | `5.3.0`, `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe` | PASS |
| OpenCode CLI | `2.5.1` | PASS |
| Python | `3.14.10` | PASS |
| Node | `26.12.1` | PASS |
| uv | `0.13.7` | PASS |
| GitHub CLI | `2.104.0` | PASS |
| npm | `11.20.0` | PASS |
| agent-browser | `0.33.1` | PASS |
| Rojo / Aftman / Wally / Selene / StyLua | Not found on PATH during M0-01 audit | NOT INSTALLED YET |

## Project and place audit

- Initial directory contained documentation and provisional brand images only.
- No source tree, Luau files, Rojo mapping, or `.rbxl`/`.rbxlx` file was found in the project or under Desktop.
- GitHub `error302/vanta-front` was empty when audited; `git ls-remote` returned no refs.
- Studio local/recent/owned/shared place searches found no VANTA FRONT place.
- An unsaved default `Place1` was subsequently open in Studio. Read-only MCP hierarchy inspection found the default Camera, Baseplate, Terrain, SpawnLocation, and standard empty services.
- No custom VANTA hierarchy existed in that place.

## Roblox Studio MCP verification

Configuration added through OpenCode CLI:

```text
opencode mcp add Roblox_Studio --global -- cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"
opencode mcp list
```

Actual results:

- `list_roblox_studios` before launching Studio returned an empty studio list, proving the MCP server responded.
- After Studio launched, discovery returned the `Place1` instance.
- `get_studio_state` in Edit mode reported Edit/DataModel Edit.
- `search_game_tree` returned the default Place1 hierarchy.
- Play smoke test:
  - `start_stop_play(true)` returned `Game Started`.
  - State reported Play mode with Client and Server DataModels.
  - Console output was `null`.
  - `start_stop_play(false)` returned Studio to Edit mode.
- Final `opencode mcp list`: `Roblox_Studio connected`.

This was an integration smoke test only. It was not a VANTA gameplay, multiplayer, device, performance, or security test.

## Blender MCP verification

Official source cloned to:

```text
C:\Users\user\.mcp\blender_mcp
```

Pinned install inspection:

- Repository HEAD: `dbbf836` (2026-09-29).
- Official add-on ID/version: `mcp` / `1.0.0`.
- Minimum Blender version: `5.1.0`.
- Server package version: `1.0.2`.
- Server command: `uv --directory C:\Users\user\.mcp\blender_mcp\mcp run blender-mcp`.
- `blender-mcp --help` succeeded after uv created its isolated environment and installed 41 packages.
- OpenCode server name: `blender`.

Blender add-on result from the setup script:

```text
VANTA_MCP_SETUP={"official_enabled": true, "community_enabled": false, "online_access": true, "host": "localhost", "port": 9876, "auto_start": true}
```

Live read-only verification:

- `tools.blender.get_objects_summary()` returned status `ok`.
- Current untitled Scene contained the default Camera, Cube, and Light.
- Final `opencode mcp list`: `blender connected`.
- No scene object was created, deleted, renamed, saved, rendered, or exported.

The pre-existing community add-on source `%APPDATA%\Blender Foundation\Blender\5.3\scripts\addons\blender_mcp.py` was preserved. Only its enabled state was changed to prevent two MCP bridges competing for port 9876.

## Known environment issues not changed

- A background Blender audit emitted errors from unrelated pre-existing extensions, including missing `sdl2`, `polychase_core`, `mmgpy`, `fileseq`, and others.
- Those failures predate this ticket and are not VANTA FRONT implementation results. They were left unchanged to avoid disturbing owner configuration.
- The audit also caused Blender Toolkit to create `.blender-toolkit/logs`; those agent-generated diagnostics were removed and `.blender-toolkit/` was added to `.gitignore`.

## Acceptance result

| Criterion | Result |
|---|---|
| Actual versions and owner files recorded | PASS |
| Untouched planning pack committed as rollback baseline | PASS (`15a7acb`) |
| Existing OpenCode settings backed up before changes | PASS |
| Official Roblox MCP checked with live calls | PASS |
| Official Blender MCP checked with live read-only call | PASS |
| No Studio scene overwritten or published | PASS |
| Gameplay, device, multiplayer, performance tests | NOT RUN — no VANTA implementation or saved project place exists |

M0-01 is DONE as an environment/source audit and integration baseline. M0 remains IN PROGRESS because M0-02 through M0-04 are unfinished.

## Rollback

- Repository rollback point: `15a7acb` restores the untouched planning pack.
- OpenCode rollback: restore the two `.bak-20261214-M0-01` files in `%USERPROFILE%\.config\opencode`.
- Blender rollback: restore `userpref.blend.bak-20261214-M0-01`; the community add-on source was not removed.
- Studio rollback: no place changes were made.

## Exact next action

Begin M0-02: choose and pin the reproducible source workflow, create the private development project/scene without overwriting Studio-only work, update the README setup instructions, and run a clean-scene verification.
