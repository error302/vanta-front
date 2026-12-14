# Project state — live source of truth

Updated: 2026-12-14 | Status: M0 IN PROGRESS (M0-01 DONE; no game implementation yet)

- Selected title: VANTA FRONT (owner approved; formal clearance pending)
- Studio: error302 Studios
- Repository URL / branch: `https://github.com/error302/vanta-front.git` / `main` (remote was empty at audit; nothing pushed)
- Last implementation commit: NONE; pristine planning-pack baseline `15a7acb`
- Last known good build / backup path: no VANTA build yet; Git baseline `15a7acb`; OpenCode and Blender preference backups dated `20261214-M0-01`
- Roblox universe/place IDs: UNVERIFIED; no VANTA FRONT place found
- Toolchain versions: Git `2.56.0.windows.4`; Roblox Studio `0.746.0.7461269`; Blender `5.3.0`; OpenCode CLI `2.5.1`; Python `3.14.10`; Node `26.12.1`; uv `0.13.7`
- MCP status: official `Roblox_Studio` and `blender` servers connected and live-verified
- Current milestone: M0 Foundation
- Active ticket: M0-02 (next; reproducible source workflow)
- Completed milestones: none
- Tests run: M0-01 environment audit, current Studio hierarchy read, Studio Play start/state/console/stop smoke test, Blender live scene-summary read; evidence in `docs/evidence/M0-01/`
- Known blockers: no VANTA source tree or saved project place yet; Rojo/sync workflow not pinned; several unrelated pre-existing Blender extensions fail to load; formal title clearance and final logo selection pending; actual publishing eligibility and production assets not established
- Budget: KSh 0 recurring target; spending requires owner permission
- Next exact action: begin M0-02 — pin the reproducible source/export workflow, prepare a private clean VANTA development scene without overwriting Studio-only work, update README, and verify the clean scene.

## Feature flags (proposed, not implemented)
`CombatEnabled=false`, `MatchmakingEnabled=false`, `GridshiftEnabled=false`, `StoreEnabled=false`, `RankedEnabled=false`, `ExtractionEnabled=false`. Enable only in tested environments at appropriate gates.

## Milestone table
| ID | Status | Evidence / last tested build |
|---|---|---|
| M0 | IN PROGRESS | M0-01 DONE; see `docs/evidence/M0-01/` |
| M1 | NOT STARTED | none |
| M2 | NOT STARTED | none |
| M3 | NOT STARTED | none |
| M4 | NOT STARTED | none |
| M5 | NOT STARTED | none |
| M6 | NOT STARTED | none |
| M7 | NOT STARTED | none |
| M8 | NOT STARTED | none |
| M9 | DEFERRED | post-release |
