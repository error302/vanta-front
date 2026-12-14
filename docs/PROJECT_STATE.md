# Project state — live source of truth

Updated: 2026-12-14 | Status: M0 IN PROGRESS (M0-01 DONE; M0-02 READY FOR REVIEW; no game implementation yet)

- Selected title: VANTA FRONT (owner approved; formal clearance pending)
- Studio: error302 Studios
- Repository URL / branch: `https://github.com/error302/vanta-front.git` / `main` (remote was empty at audit; nothing pushed)
- Last implementation commit: NONE (no gameplay code yet); planning/tooling commits `15a7acb`, `2b3c406`, and M0-02 toolchain commit `0758be8`
- Last known good build / backup path: Rojo validation build passed (`default.project.json` → temp `.rbxl`/`.rbxlx`); Git baselines above; OpenCode/Blender preference backups dated `20261214-M0-01`/`M0-02-blender-addons`
- Roblox universe/place IDs: `vanta front` universe `10787650062`, placeId `85291622942077`, internal DataModel name `Place1` (owner cloud-associated place; do not save/publish/close/restart unattended)
- Toolchain versions: Git `2.56.0.windows.4`; Roblox Studio `0.750.0.7502041` (updated from audited `0.746.0.7461269` during M0-02); Blender `5.3.0`; OpenCode CLI `2.5.1`; Rokit `1.2.0` with Rojo `7.7.1`, Selene `0.33.0`, StyLua `2.7.0`, Lune `0.11.2`, Wally `0.3.2`, luau-lsp `1.71.0` pinned in `rokit.toml`
- MCP status: official `Roblox_Studio` and `blender` servers connected and live-verified
- Current milestone: M0 Foundation
- Active ticket: M0-02 (READY FOR REVIEW; live Rojo plugin sync pending owner-present main-Studio restart/connect test)
- Completed milestones: none
- Tests run: M0-01 audits/smoke tests; M0-02 pinned-tool version checks, Rojo build validation, disposable-Studio clean-place open (`ReplicatedStorage.shared` PASS), hash-verified Rojo/Luau plugin file install, Blender add-on audit; evidence in `docs/evidence/M0-01/` and `docs/evidence/M0-02/`
- Known blockers: live `rojo serve` sync/toolbar confirmation NOT RUN; no `selene.toml`/`stylua.toml`/`wally.toml` yet (M0-04); several unrelated pre-existing Blender extensions fail to load; formal title clearance and final logo selection pending; actual publishing eligibility and production assets not established
- Budget: KSh 0 recurring target; spending requires owner permission
- Next exact action: with owner present, restart main Studio, confirm Rojo/Luau toolbar entries, run `rojo serve default.project.json`, connect at `127.0.0.1:34872`, perform one trivial reversible sync test, record evidence, then mark M0-02 DONE and begin M0-03.

## Feature flags (proposed, not implemented)
`CombatEnabled=false`, `MatchmakingEnabled=false`, `GridshiftEnabled=false`, `StoreEnabled=false`, `RankedEnabled=false`, `ExtractionEnabled=false`. Enable only in tested environments at appropriate gates.

## Milestone table
| ID | Status | Evidence / last tested build |
|---|---|---|
| M0 | IN PROGRESS | M0-01 DONE; M0-02 READY FOR REVIEW; see `docs/evidence/M0-01/` and `docs/evidence/M0-02/` |
| M1 | NOT STARTED | none |
| M2 | NOT STARTED | none |
| M3 | NOT STARTED | none |
| M4 | NOT STARTED | none |
| M5 | NOT STARTED | none |
| M6 | NOT STARTED | none |
| M7 | NOT STARTED | none |
| M8 | NOT STARTED | none |
| M9 | DEFERRED | post-release |
