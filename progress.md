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
- M0-01 committed as `2b3c406` (`docs: M0-01 record environment and MCP baseline`).

## 2026-12-14 — M0-02 tooling in progress
- Marked M0-02 IN PROGRESS in backlog/project state.
- Queried official GitHub releases; selected Rokit 1.2.0 over Aftman 0.3.0 because Rokit is maintained by the Rojo project, digest-verified, and compatible with Aftman/Foreman manifests.
- Downloaded Rokit with SHA-256 verification and ran `rokit self-install`.
- Pinned and installed Rojo, Selene, StyLua, Lune, Wally, and luau-lsp in `rokit.toml`; all `--version` checks passed.
- Spawned parallel subagents for Blender add-ons, Rojo scaffold/TOOLCHAIN, and Studio plugins/clean-place readiness.
- Blender subagent completed: no add-on changes needed/made; all bundled core add-ons already enabled; evidence in `docs/evidence/M0-02/blender-addons.md`.
- Studio subagent completed: Rojo/Luau `.rbxm` plugins installed and hash-verified (main agent re-checked hashes); in-Studio load pending owner-present Studio restart. Place identity corrected to cloud-associated `vanta front` / internal `Place1` (`placeId 85291622942077`, `universe 10787650062`); no Studio save/edit/restart performed.
- Rojo subagent completed: minimal `default.project.json`, `src/**/.gitkeep`, and `docs/TOOLCHAIN.md`; main agent re-ran `.rbxl`/`.rbxlx` builds PASS and opened the built clean scene in a disposable Studio instance (`ReplicatedStorage.shared` PASS), then closed only that disposable instance/process.
- Observed Studio auto-update `0.746 → 0.750` during M0-02. Live Rojo toolbar/`rojo serve` sync remains NOT RUN, so M0-02 is READY FOR REVIEW pending owner-present restart/connect test.
- Integrated M0-02 evidence/README/living docs and committed as `0758be8` (`chore: M0-02 pin toolchain and Rojo workflow`); follow-up `aeff0b2` records that hash.

## 2026-12-14 — M0-03 typed bootstrap DONE
- Implemented `--!strict` shared `Kernel` (ordered Init/Start, reverse Stop, Start rollback, continue-on-Stop-error), server `Main` bootstrap with DEV_ONLY diagnostics + BindToClose Stop, client `Boot` marker, and Lune spec.
- Fixed initial failures found by tools: invalid brace blocks, Lune require path, closed-table indexing, and pcall typing. Final checks: Lune 22 PASS, StyLua PASS, pure luau-lsp analyze PASS, Rojo build/XML PASS.
- Disposable Studio Play PASS: hierarchy Kernel/Main/Boot correct; console showed server started/running + client loaded; clean return to Edit; disposable instance closed and its process exited. Main cloud place untouched.
- M0-03 marked DONE and committed as `388d8af` (`feat: M0-03 add typed bootstrap and test harness`); follow-up `cad26ba` records it. M0-02 remains READY FOR REVIEW for live plugin sync.

## 2026-12-15 — M0-04 config/registry/lint DONE (`fad0781`)
- Owner confirmed Roblox MCP already configured; no MCP reconfiguration. Attempted MCP skill load hit a disposable-instance timeout/no-place state; proceeded with already-loaded roblox-luau workflow and disposable verification later.
- Implemented pure FeatureFlags (6 flags default false), Ids, RemoteRegistry (empty default, validated/cloned/sorted), config Lune spec (32 PASS), bootstrap wiring (DEV_ONLY features line; client combat=false diagnostic).
- Added selene.toml (validate + run PASS 0/0), stylua.toml (check PASS after AutoPreferDouble fix), expanded pure luau-lsp analyze PASS, Rojo build PASS, disposable-Studio hierarchy + Play/log-probe PASS (all flags false, remotes=0, registryVersion=1).
- Added `.github/workflows/ci.yml` with pinned setup-rokit v1.2.0; remote CI NOT RUN (not pushed). M0-04 marked DONE and committed as `fad0781`; next M1-01.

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
