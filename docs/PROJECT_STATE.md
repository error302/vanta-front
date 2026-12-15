# Project state — live source of truth

Updated: 2026-12-15 | Status: M0 IN PROGRESS (M0-01/03/04 DONE; M0-02 READY FOR REVIEW; no gameplay yet)

- Selected title: VANTA FRONT (owner approved; formal clearance pending)
- Studio: error302 Studios
- Repository URL / branch: `https://github.com/error302/vanta-front.git` / `main` (remote was empty at audit; nothing pushed)
- Last implementation commit: `fad0781` (M0-04 shared config/registry/lint/CI; no gameplay code yet); prior commits `15a7acb`, `2b3c406`, `0758be8`, `aeff0b2`, `388d8af`, `cad26ba`
- Last known good build / backup path: M0-03 Rojo build + disposable-Studio Play PASS (`Kernel`/`Main`/`Boot` wired; DEV_ONLY boot lines printed); Git baselines above; OpenCode/Blender preference backups dated `20261214-M0-01`/`M0-02-blender-addons`
- Roblox universe/place IDs: `vanta front` universe `10787650062`, placeId `85291622942077`, internal DataModel name `Place1` (owner cloud-associated place; do not save/publish/close/restart unattended)
- Toolchain versions: Git `2.56.0.windows.4`; Roblox Studio `0.750.0.7502041` (updated from audited `0.746.0.7461269` during M0-02); Blender `5.3.0`; OpenCode CLI `2.5.1`; Rokit `1.2.0` with Rojo `7.7.1`, Selene `0.33.0`, StyLua `2.7.0`, Lune `0.11.2`, Wally `0.3.2`, luau-lsp `1.71.0` pinned in `rokit.toml`
- MCP status: official `Roblox_Studio` and `blender` servers connected and live-verified
- Current milestone: M0 Foundation
- Active ticket: M1-01 (next; graybox training scene/R15 rig/spawn). M0-02 remains READY FOR REVIEW for live plugin sync.
- Completed milestones: none
- Tests run: M0-01 audits/smoke tests; M0-02 pinned-tool/Rojo/plugin/Blender checks; M0-03 Lune (22 PASS), Rojo, disposable Play PASS; M0-04 Lune config (32 PASS) + bootstrap (22 PASS), StyLua PASS, Selene PASS (0 errors/warnings), pure luau-lsp analyze PASS, Rojo build PASS, disposable-Studio Play PASS (all flags false, remotes=0, registryVersion=1); evidence in `docs/evidence/M0-01/` through `M0-04/`
- Known blockers: live `rojo serve` sync/toolbar confirmation NOT RUN (M0-02); remote CI run NOT RUN (not pushed); full Roblox-global luau-lsp analyze needs API definition files; several unrelated pre-existing Blender extensions fail to load; formal title clearance/final logo pending; publishing eligibility/assets not established
- Budget: KSh 0 recurring target; spending requires owner permission
- Next exact action: begin M1-01 — graybox VANTA Training Facility skeleton (spawn, movement/target areas) in the Rojo-mapped place workflow with a disposable-Studio Play verification; separately, owner-present main-Studio restart + live `rojo serve` sync test closes M0-02.

## Feature flags (proposed, not implemented)
`CombatEnabled=false`, `MatchmakingEnabled=false`, `GridshiftEnabled=false`, `StoreEnabled=false`, `RankedEnabled=false`, `ExtractionEnabled=false`. Enable only in tested environments at appropriate gates.

## Milestone table
| ID | Status | Evidence / last tested build |
|---|---|---|
| M0 | IN PROGRESS | M0-01/03/04 DONE; M0-02 READY FOR REVIEW (live sync pending); see `docs/evidence/M0-04/` |
| M1 | NOT STARTED | none |
| M2 | NOT STARTED | none |
| M3 | NOT STARTED | none |
| M4 | NOT STARTED | none |
| M5 | NOT STARTED | none |
| M6 | NOT STARTED | none |
| M7 | NOT STARTED | none |
| M8 | NOT STARTED | none |
| M9 | DEFERRED | post-release |
