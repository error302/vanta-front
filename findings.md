# M0-01 findings

## Project and ownership
- Root: `C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK`.
- Initial contents were documentation and original/provisional brand images only; no `src`, Rojo project, Luau files, place files, or test runner.
- No `.rbxl` or `.rbxlx` files were found under Desktop.
- No source synchronization has occurred. Studio remains the owner of any Studio-only scene until an actual place is inspected and backed up.
- Initial Git state: no repository. Initialized `main`; pristine baseline commit `15a7acb`.

## Verified tools
- Git: `2.56.0.windows.4`.
- Roblox Studio: `0.746.0.7461269` at `%LOCALAPPDATA%\Roblox\Versions\version-67c8b1dedbb74fed\RobloxStudioBeta.exe`.
- Blender: `5.3.0` at `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`.
- OpenCode CLI: `2.5.1` at `%APPDATA%\ai.opencode.desktop\cli\2.5.1-x64\opencode-cli.exe`.
- Python: `3.14.10`; Node: `26.12.1`; uv: `0.13.7`.
- Rojo: not found on PATH.
- Roblox Studio and Blender were not running during the initial audit.
- `%LOCALAPPDATA%\Roblox\mcp.bat` exists.

## Integration references
- Official Roblox documentation: `https://create.roblox.com/docs/studio/mcp` — Studio MCP is built in and uses stdio through `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`; enable it in Assistant > Manage MCP Servers.
- Official Blender MCP source: `https://projects.blender.org/lab/blender_mcp.git` — Blender 5.1+ extension/add-on plus an external stdio server.
- OpenCode 2.5.1 documentation: `https://opencode.ai/docs/mcp-servers` — use `opencode mcp add ... --global` and verify with `opencode mcp list`.

## OpenCode baseline
- Existing global configuration contains Cloudflare, Playwright, Browse, and Godot entries; preserve all unrelated settings.
- `opencode mcp list` before this ticket: Browse, Cloudflare, Cloudflare Docs, Godot, and Playwright connected; three Cloudflare entries need authentication. No Roblox or Blender entry existed.
- Configuration contains legacy-compatible formatting, so changes will be made through the installed OpenCode CLI rather than manually converting unrelated entries.

## Runtime status
- Roblox place identity/hierarchy: PASS for the unsaved default Place1; no VANTA place exists yet.
- Blender scene inspection: PASS for the current untitled default scene.
- No VANTA gameplay, performance, multiplayer, import, publishing, or asset-permission test has been performed.

## MCP configuration changes in progress
- Backed up `opencode.json` and `opencode.jsonc` as `.bak-20261214-M0-01` in the global OpenCode configuration directory before modification.
- Added `Roblox_Studio` through OpenCode CLI 2.5.1 using the official command `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`.
- The running session subsequently exposed the `Roblox_Studio` tool namespace (34 tools), confirming that OpenCode loaded the server catalog. Studio instance discovery is still required.
- Cloned the official Blender MCP repository to `C:\Users\user\.mcp\blender_mcp`; current main HEAD is `dbbf836` (2026-09-29). Available version tags include `v1.0.3` and `26.04.10`; exact component versions and addon setup remain under inspection.
- First actual `list_roblox_studios` call returned `{ "studios": [] }`: the MCP server is reachable, but no Studio instance was running.
- Official Blender MCP architecture confirmed from source: OpenCode launches `blender-mcp` over stdio; it relays to the Blender add-on over a local TCP socket.
- Official Blender add-on manifest: ID `mcp`, add-on version `1.0.0`, minimum Blender `5.1.0`, GPL-3.0-or-later, local network socket permission.
- Official server source at pinned HEAD reports package version `1.0.2`; installation command is `uv --directory C:\Users\user\.mcp\blender_mcp\mcp run blender-mcp`.
- The add-on defaults to auto-start but requires Blender online access. Its own source documents `--online-mode` for command-line use.
- Official Blender server installation check passed: uv created an isolated Python 3.13.18 environment, installed 41 packages, and `blender-mcp --help` returned the expected stdio command options.
- Added the `blender` server through OpenCode CLI; the live session exposed 26 Blender MCP tools. `opencode mcp list` reported Roblox connected and Blender pending while its catalog loaded.
- Existing Blender user add-on `blender_mcp.py` is Siddharth Ahuja's community add-on version 1.7 / protocol 7. It is enabled in current preferences and uses the same default port 9876; its files must be preserved and only its preference enablement changed to avoid a conflict.
- Background Blender preference audit confirmed Blender 5.3.0, `online_access=true`, and `use_online_access` as the relevant preference property. It also emitted numerous unrelated existing extension errors/warnings; these are not VANTA FRONT results and are left unchanged.
- The background audit caused the existing Blender Toolkit add-on to create `.blender-toolkit/logs` in the project working directory. This is agent-generated diagnostic output, not owner source; clean it before the final commit.

## Final integration verification
- Official Blender add-on installation succeeded. Preferences backup: `%APPDATA%\Blender Foundation\Blender\5.3\config\userpref.blend.bak-20261214-M0-01`.
- Official `blender_mcp_addon` is enabled on `localhost:9876` with auto-start; community `blender_mcp` is disabled but its source remains untouched. Blender online access is enabled.
- Live Blender MCP `get_objects_summary` returned the current untitled Scene with the default Camera, Cube, and Light. No Blender scene edits were made.
- Final `opencode mcp list`: both `blender` and `Roblox_Studio` are `connected`.
- GitHub `https://github.com/error302/vanta-front` is empty (`git ls-remote` returned no refs; repository page says it is empty). Added as `origin`; no push performed.
- Studio place audit found no VANTA FRONT place in local, recent, owned, or shared results. Unrelated recent places were not opened.
- A default unsaved Place1 subsequently appeared in Studio. Read-only hierarchy inspection found the default Workspace Camera, Baseplate, Terrain, and SpawnLocation plus standard empty game services. No custom VANTA source was found and no place edit/save was made.
- Studio MCP play smoke test: start returned `Game Started`; state reported Play with Client and Server DataModels; console output was null; stop returned Studio to Edit. This verifies integration only, not gameplay.
- Roblox local Plugins directory initially contained only `MCPPlugin.rbxmx`; no Rojo plugin was found. Rojo, Aftman, Wally, Selene, and StyLua are not installed on PATH. GitHub CLI 2.104.0, npm 11.20.0, and agent-browser 0.33.1 are available.
