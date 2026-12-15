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

## M0-02 tooling installed (main-agent verified)
- Rokit 1.2.0 was downloaded from the official `rojo-rbx/rokit` release, SHA-256 verified (`f9ba1704014ff67d51e8005f605955c7c26d2429a5312a9419dc477fc310e96d`), and self-installed to `%USERPROFILE%\.rokit\bin`.
- `rokit.toml` now pins: Rojo `7.7.1`, Selene `0.33.0`, StyLua `2.7.0`, Lune `0.11.2`, Wally `0.3.2`, and luau-lsp `1.71.0`.
- Actual `--version` checks passed for rokit, rojo, selene, stylua, lune, wally, and luau-lsp.
- `rokit system-info` reported binaries present and shims linked under `%USERPROFILE%\.rokit\bin`; it also reported Rokit not in the current shell PATH because the long-running OpenCode process predates the PATH update. Use the full `.rokit\bin` paths or a refreshed terminal/OpenCode session.
- Parallel subagents were launched for Blender add-ons, Rojo scaffold/TOOLCHAIN, and Studio plugins/clean-place readiness with separate file ownership.

## M0-02 subagent results integrated so far

### Blender add-ons (subagent completed; evidence `docs/evidence/M0-02/blender-addons.md`)
- No Blender add-on/preference change was needed or made: all 13 bundled core add-ons in Blender 5.3.0 were already enabled, including glTF 2.0, FBX, Cycles, Rigify, Node Wrangler, and UV Layout.
- LoopTools is present/enabled as pre-existing extension `bl_ext.blender_org.looptools` 4.7.7; legacy core `mesh_looptools`, Extra Objects, and Edit Mesh Tools are absent from this build and were not installed.
- Community `blender_mcp` remains disabled with source preserved; official `blender_mcp_addon` remains enabled/loaded. A dated `userpref.blend.bak-20261214-M0-02-blender-addons` backup was created and hash-matched.
- Live read-only verification after audit: default Scene/Camera/Cube/Light unchanged; enabled count 187 unchanged.

### Studio plugins / place identity (subagent completed; evidence `docs/evidence/M0-02/studio-plugins.md`)
- `Rojo.rbxm` (577,591 B) and `Luau.rbxm` (19,101 B) were SHA-256 verified before install and copied to `%LOCALAPPDATA%\Roblox\Plugins`; main agent re-verified installed hashes. `MCPPlugin.rbxmx` was not overwritten.
- In-Studio plugin loading is pending a Studio restart; the subagent correctly did not restart/close the owner's open place unattended.
- IMPORTANT correction to the earlier start-page audit: the open Studio place is now reported by MCP as `vanta front (placeId: 85291622942077)`, with read-only Luau identity `game.Name = Place1`, `game.PlaceId = 85291622942077`, `game.GameId/universeId = 10787650062`, Edit mode, 413 MB server memory. This contradicts the earlier `mine/shared` VANTA query returning zero and the earlier assumption of a purely unsaved local place; treat it as an owner cloud-associated place and do not save/publish/close/restart around it without the owner present.
- Clean private dev place creation remains pending owner-present Studio restart and template Save-As or Rojo-built local place flow.

### Rojo scaffold + clean-scene verification (subagent completed; main-agent re-verified)
- `default.project.json` maps only `src/shared`, `src/server`, `src/client`, `src/ui` to `ReplicatedStorage/shared`, `ServerScriptService/server`, `StarterPlayer/StarterPlayerScripts/client`, and `StarterGui/ui`; no Workspace/ServerStorage sync and no gameplay Luau yet.
- Main agent re-ran Rojo builds: `.rbxl` PASS (720 B) and `.rbxlx` PASS (1300 B, contains mapped `shared` Folder).
- Main agent opened the built validation place in a separate disposable Studio instance: Edit mode PASS and `ReplicatedStorage.shared` present. The disposable place was saved back only to its temp validation file, closed, and that Studio process exited; the owner's main Studio instance remained running.
- Studio updated during the session from audited `0.746.0.7461269` to running `0.750.0.7502041` (`version-1c723b482cbb4ba4`). Even in the fresh disposable instance, MCP plugin action/GUI lists did not surface Rojo/Luau rows, so toolbar/visual plugin load and live `rojo serve` sync remain NOT RUN. M0-02 is therefore READY FOR REVIEW, not DONE.

## M0-03 bootstrap findings
- Pure `Kernel` lifecycle works in Lune (22 checks) and in Studio: Play console printed DEV_ONLY server/client boot lines and returned cleanly to Edit.
- Initial strict-typing issues were real and fixed: brace-style blocks (invalid Luau), closed-table indexing in `callService`, `pcall` multi-return typing (switched to `table.pack`), and test callback annotations.
- Full `luau-lsp analyze` with sourcemap still reports unknown Roblox globals (`game`, `warn`) because CLI definitions files were not provided; pure Kernel/test analyze passes with `--platform=standard`. Runtime Studio Play passes, so this is a lint-configuration gap for M0-04, not a bootstrap failure.
- Disposable-instance Play also emitted repeated default-place `rbxassetid://203785492` content-type warnings; no script errors. Track only if it appears in the real VANTA place.

## M0-04 findings
- Owner confirmed Roblox MCP was already configured; no MCP reconfiguration was performed in M0-04. One check found no Studio running (disposable instance had exited after an open_place timeout while loading MCP skills); a later disposable launch worked normally for verification.
- Selene `[lints]` table validated; with `std = "roblox"` it passes `src tests` at 0 errors/0 warnings after fixing one unused-`self` warning.
- StyLua 2.7.0 rejects `quote_style = "Auto"`; `AutoPreferDouble` matches the codebase.
- Pure shared modules analyze cleanly with `--platform=standard`; full Roblox-global analyze still lacks API definition files for `game`/`warn` in bootstraps (Studio runtime passes).
- RemoteRegistry mirrors feature names rather than requiring FeatureFlags across the Lune/Roblox require boundary; tests guard drift. Default registry is empty — no RemoteInstances exist until a ticket needs one.
- CI workflow file added with pinned setup-rokit, but no remote run exists until the owner authorizes a push.
