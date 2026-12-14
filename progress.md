# M0-01 progress

## 2026-12-14
- Read all required project documentation and current evidence.
- Audited the project directory: planning pack only, no implementation source or place file found.
- Confirmed initial `git status` and `git log` failure because no repository existed.
- Initialized Git on `main` and committed the untouched planning pack as `15a7acb`.
- Verified installed Roblox Studio, Blender, Git, OpenCode CLI, Python, Node, and uv versions; Rojo not found.
- Confirmed neither Roblox Studio nor Blender was initially running.
- Retrieved official Roblox Studio MCP and OpenCode MCP configuration documentation.
- Confirmed the official Roblox MCP launcher exists.
- Started owner-requested official Roblox and Blender MCP configuration.
- Backed up both existing global OpenCode configuration files before modification.
- Added the official Roblox Studio MCP entry through OpenCode CLI; the live session exposed the Roblox Studio MCP tool catalog.
- Cloned the official Blender MCP repository for pinned local installation; addon/server setup is in progress.
- Ran the actual Roblox `list_roblox_studios` MCP call: PASS (server reachable), returned zero Studio instances because Studio was not running.
- Inspected official Blender MCP source and manifests; confirmed Blender 5.3 compatibility and the local stdio/server plus addon/socket setup.
- Ran `uv --directory C:\Users\user\.mcp\blender_mcp\mcp run blender-mcp --help`: PASS; isolated environment created and expected CLI options returned.
- Registered `blender` through OpenCode CLI and received the live 26-tool MCP catalog.
- Audited actual Blender preferences in background mode: online access is enabled; community `blender_mcp` was enabled. Identified and recorded unrelated pre-existing extension failures without changing them.
- Backed up Blender preferences and installed the official `blender_mcp_addon`; setup marker confirmed official enabled, community disabled, online access true, localhost:9876, auto-start true.
- Launched Blender and ran live `get_objects_summary`: PASS; default Scene/Camera/Cube/Light returned with no edits.
- Linked the empty `error302/vanta-front` GitHub repository as `origin`; no push performed.
- Inspected default Place1 through Roblox MCP: PASS; default Baseplate hierarchy confirmed, no edits or saves.
- Ran Studio Play start/state/console/stop smoke test: PASS; Client/Server available in Play, clean return to Edit, null console output.
- Final MCP status check: PASS; both Blender and Roblox Studio connected.
- Removed agent-generated `.blender-toolkit/logs` from the project and added `.blender-toolkit/` to `.gitignore`.
- Wrote `docs/evidence/M0-01/README.md` and updated project state, backlog, decisions, changelog, and handoff.
- M0-01 acceptance: DONE for environment/source/MCP baseline; gameplay, multiplayer, and device rows remain NOT RUN because no VANTA implementation exists.

## Test ledger
| Check | Result | Evidence |
|---|---|---|
| Required documentation read | PASS | Conversation audit; findings.md |
| Pristine Git baseline | PASS | Commit `15a7acb`; clean `main` after commit |
| Roblox/Blender installation audit | PASS | Recorded executable paths and actual versions |
| Studio hierarchy inspection | PASS | Default Place1 Baseplate hierarchy inspected through MCP; no VANTA systems present |
| Blender scene inspection | PASS | Live default Scene/Camera/Cube/Light returned through official MCP |
| Studio integration play smoke | PASS | Start → Client/Server Play state → null console → stop to Edit |
| VANTA gameplay / multiplayer / device tests | NOT RUN | No VANTA implementation or saved place exists; outside M0-01 |
