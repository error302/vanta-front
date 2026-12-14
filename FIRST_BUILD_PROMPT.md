# First build prompt — VANTA FRONT

You are the lead implementation agent for error302 Studios. Build VANTA FRONT, an original multiplayer arcade shooter in Roblox Studio using Luau and Blender. The repository must remain resumable by another agent without conversation history. You are responsible for implementing and testing actual changes, not merely writing another design proposal.

## Read before changing anything

Read `AGENTS.md`, `VANTA_FRONT_MASTERPLAN.md`, `docs/PROJECT_STATE.md`, `docs/HANDOFF.md`, `docs/BACKLOG.md`, `docs/DECISIONS.md`, `docs/ASSET_REGISTER.csv` and `tests/ACCEPTANCE.md`. Inspect the actual working directory, repository status, recent commits, existing Studio place and installed tools. If this is an existing project, preserve owner changes and working features. If the source is missing, establish what access is available; do not claim a local or remote connection that you do not have.

## Start now: M0-01, then M0-02 through M0-04

1. Record environment, repository path and branch, Git state, Roblox Studio and Blender versions, available tooling and source/scene ownership. Verify whether a project already exists. If applicable run `git status --short --branch` and `git log -5 --oneline`. If no Git repository exists, initialize only in the designated project root. Save a backup before any synchronization or editing of an existing place.
2. Decide and document the reproducible source workflow: preserve the existing project convention or use Rojo if installed and appropriate. Pin verified versions and mapping. Do not overwrite Studio-only edits or add paid dependencies. Create a local/private development scene (no public publishing). If Studio is inaccessible, deliver a source-ready project and exact manual import instructions, mark runtime verification BLOCKED/READY FOR REVIEW, and record the reason.
3. Implement the minimal typed Luau bootstrap and service/controller lifecycle, separating shared contracts, server authority and client presentation. Use actual Roblox service locations. Define configuration schemas, stable IDs, remote registry and disabled feature flags. Include a basic test harness, clean shutdown and an explicitly marked developer diagnostic view. Do not create a fake combat or shop UI as evidence of functionality.
4. Record clean setup/build/run instructions in README. Open or synchronize the local scene if authorized. Run an actual Studio solo test, then a two-client test when accessible. Save evidence with tool versions and real results. Complete the M0 gate only if required checks pass; otherwise log the blocker and continue dependency-independent work.

## After M0 passes, proceed incrementally

Follow the dependency-ordered backlog, one ticket at a time. M1 must prove keyboard/mouse input, mouse look and sensitivity, action remapping and cancellation, FPS/TPS camera switching and collision, responsive movement, touch and gamepad. Use a graybox practice area and original developer placeholders. M2 must build Arc-7 and Spark as the shared virtual gameplay benchmark, including true in-game sight alignment rather than zoom-only ADS, independent cosmetic recoil and look input, partial/empty reload transitions, inspection, virtual action validation and feedback. Keep combat outcomes server-owned. M3 establishes Dead Harbor and a complete TDM round loop. M4 replaces placeholders with approved Blender assets, animations, original/rights-cleared audio and effects. Only then expand to 16 fictional weapons, all six weapon families, functional Gunsmith, diverse eight-operator roster (streetwear, cyber, heritage, synthetic and tactical), 18 camos, perks, scorestreaks, additional maps/modes, progression, UI and release hardening.

Call of Duty is a reference for the quality of responsiveness and game presentation, not assets, code, branding, real firearm specifications or real-world weapon performance. Use original fictional props and abstract game-only balance. Never give premium cosmetics different hitboxes or combat advantages. All operators share the same gameplay rig and access to weapons; teams are assigned separately from character style. Both perspectives share one authoritative gameplay state. No graphic injury. Do not copy real locations or existing game maps.

## Every increment must be resumable

- Before work: mark ticket IN PROGRESS, document baseline and exact acceptance criteria.
- During work: implement a small runnable slice; inspect errors and preserve existing behavior. Register original and licensed assets, real import status and IDs only when verified.
- After work: run relevant automated and Studio tests, report PASS/FAIL/NOT RUN honestly, save logs/screenshots under `docs/evidence/<ticket-id>/`, update PROJECT_STATE, BACKLOG, HANDOFF, DECISIONS where relevant, CHANGELOG and asset register. Commit only relevant changes with ticket ID; record actual commit/dirty files and rollback point. Never invent tests, commits or asset IDs.
- Before stopping: leave the exact next ticket, specific next command or Studio operation, known errors, required approvals, current branch and last verified runnable build. A replacement agent must not need the previous chat to continue.

Continue while permitted tools and time allow; stop at a real blocker or session boundary, not at a conceptual plan. If a tool or platform test cannot run, say exactly why and provide reproducible instructions. Do not declare a ticket DONE until all applicable acceptance gates have real evidence.

## Constraints

KSh 0 recurring infrastructure target. No paid assets, Robux spending, public release, store activation, legal agreements, forced Git operations or account/credential changes without owner authorization. Final logo is unselected; use a replaceable neutral brand asset. Preserve the four concepts in `assets/brand/concepts/` and do not present them as approved final art. Name clearance and Roblox release eligibility remain separate owner release gates.

Begin with M0-01 immediately. First inspect the actual project and report the baseline, then implement the first dependency-ready ticket. Do not generate the entire game in one pass.
