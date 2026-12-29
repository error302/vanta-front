# Agent instructions — VANTA FRONT (error302 Studios)

Read this first at every session, regardless of agent or model. This repository is intended to be resumable without chat history.

## Startup protocol
1. Read `VANTA_FRONT_MASTERPLAN.md`, `docs/PROJECT_STATE.md`, `docs/HANDOFF.md`, `docs/BACKLOG.md`, `docs/DECISIONS.md`, `tests/ACCEPTANCE.md` and the current evidence for the active milestone.
2. Check actual repository branch, `git status`, `git log -5 --oneline`, tool versions, source mapping, existing Studio place and local modifications. Never erase uncommitted owner work, force push or overwrite Studio-only changes. If records differ from repo, investigate and record the discrepancy.
3. Identify first dependency-ready ticket. Set IN PROGRESS and record objective, scope, relevant paths and baseline test. If previous ticket partially complete, finish or document blocker before choosing independent work.
4. Implement a small vertical slice; preserve interfaces and working functionality. Prefer data-driven configs, typed Luau, modular systems. Use feature flags and placeholders explicitly marked DEV_ONLY. Do not substitute a menu stub for functional gameplay.
5. Run tests and actual Studio multiplayer/device checks when accessible. Record exact commands/manual steps, outputs, commit or working-tree identifier, device, build and limitations. Never fabricate a run or call untested work complete.
6. Update backlog, state, handoff, decisions if changed, asset register, acceptance evidence and changelog. Commit only relevant changes; document commit hash and dirty files if any. Do not push or publish unless authorized.
7. Continue to next ready ticket while tools/access allow; when stopping, leave exact next command/action and blockers, not a vague summary.

## Non-negotiable design constraints
- Roblox Studio/Luau, cross-platform keyboard/mouse, touch and controller; both FPS/TPS on same canonical state.
- Original fictional game content, no copied franchise/real weapon blueprints or real-world attack scenarios, non-graphic game effects, rights-cleared models and audio.
- Server authority for game outcomes, currency, progression and purchases; input validation, abuse prevention, no secrets in Git.
- No pay-to-win; no randomized paid rewards. KSh 0 recurring target, no paid services, fees or assets without owner approval.
- Preserve device performance and accessibility. Never falsely claim FPS measurements, asset ownership, moderation, publishing or trademark clearance.
- Owner approval required for public release, public audience changes, payments, monetization activation, final logo approval and major scope changes. Do not sign legal agreements or use account credentials unattended.

## Status vocabulary
NOT STARTED / IN PROGRESS / BLOCKED / READY FOR REVIEW / DONE / DEFERRED. DONE requires actual evidence and all applicable acceptance criteria. Missing external tests → READY FOR REVIEW or BLOCKED, with exact reason. A milestone is complete only after its gate passes.

## Handoff order
Update docs before committing, then record resulting implementation commit in state/handoff (a follow-up docs commit is acceptable). Use `docs/evidence/<ticket-id>/` for logs, screenshots and repro notes; don't store private user data. Handoff must identify the last tested build, the first unfinished ticket, exact next step and rollback point. No dependence on previous chat sessions.

## VANTA FRONT quality gates
- Use the masterplan §5.2 and §9.5; no zoom-only ADS, placeholder-only Gunsmith, military-only roster, cosmetic hitbox changes or real equipment simulation.
- Do not expand arsenal until Arc-7/Spark and M4 gates pass; implement eight operator tickets before M5 closes.
- Logo remains provisional; proceed with replaceable placeholder, do not block engineering.
- New agent must verify A47 resume drill before release.

## Single-workspace rule
- The owner requires one desktop Vanta Front folder. See docs/LOCAL_WORK_INDEX.md; art sources, pending patches and historical reviews live under ignored local-work/. Do not create additional sibling Desktop folders. Preserve local review files, source attribution and all uncommitted changes; use a branch/targeted patches within the canonical project.

## Canonical workspace preflight (supersedes old review-copy instructions)
- Read docs/CANONICAL_WORKSPACE.md. Use one active experience only: 10787650062 / place 85291622942077. The S22 copy is archived and recoverable; do not revive it.
- Verify `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check` before Studio editing. No new experience, place, local review RBXL or sibling directory. Do not publish without explicit owner authorization.
- Any historical evidence instruction to open a local review file is obsolete. Actual Studio captures and targeted tests on the single canonical environment are the acceptance evidence. Work serially, one narrow slice.

- The one-folder rule also forbids sibling Git worktrees, clones and full-source review copies. Use the existing project with scoped ownership; save only changed-file patches under local-work/pending-patches. If a tool insists on creating another checkout, stop and select the existing canonical folder instead.
