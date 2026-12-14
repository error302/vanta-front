# M0-01 task plan

## Goal
Audit the VANTA FRONT foundation, configure the owner-requested official Roblox Studio and Blender MCP connections, and leave a recoverable, evidence-backed baseline.

## Scope
- Required documentation, repository, tool, place, and source-ownership audit.
- Git initialization in the designated project root and a pristine baseline commit.
- Official Roblox Studio MCP and Blender MCP configuration in the existing global OpenCode configuration, with backups.
- Read-only integration verification and M0-01 evidence/handoff updates.

Out of scope: game code, arena construction, Rojo synchronization, place replacement, publishing, and M0-02 implementation.

## Baseline
- Planning pack only; no Luau source, Rojo mapping, Git repository, or running Roblox/Blender process found initially.
- Required documents read: masterplan, AGENTS.md, FIRST_BUILD_PROMPT.md, project state, backlog, handoff, decisions, acceptance, changelog, and asset register.
- Pristine baseline committed on `main`: `15a7acb` (`chore: M0-01 preserve planning pack baseline`).

## Acceptance criteria
1. Actual tool versions and existing owner files are recorded.
2. The baseline commit restores the untouched planning pack.
3. Existing OpenCode settings are preserved and backed up before MCP changes.
4. Official MCP configuration is checked with actual connection/read-only tool calls, or the exact blocker is recorded.
5. No Studio-only scene is overwritten; no public publishing, credentials, paid dependency, or fabricated test result.
6. Evidence, state, backlog, handoff, changelog, and next exact action are updated.

## Phases
### Phase 1 — Audit and pristine baseline
Status: complete

### Phase 2 — Configure official MCP integrations
Status: complete

### Phase 3 — Verify applications and read-only MCP operations
Status: complete

### Phase 4 — Record M0-01 evidence and handoff
Status: complete

## Next Step
Begin M0-02: pin the reproducible source/export workflow and prepare the private clean VANTA development scene without overwriting Studio-only work.

## Errors Encountered
| Error | Attempt | Resolution |
|---|---:|---|
| `git status` / `git log` reported no repository | 1 | Initialized `main` in the designated root and committed the untouched baseline. |
| Initial PowerShell inventory called `ToString()` on missing command versions | 1 | Re-ran version checks separately with safe presence checks. |
| Blender documentation pages returned 403 through web fetch | 1 | Use the official Blender Git repository and recorded search documentation instead of unofficial sources. |
| Background Blender audit emitted unrelated existing extension dependency/compatibility errors (`sdl2`, `polychase_core`, `mmgpy`, `fileseq`, and others) | 1 | Recorded as pre-existing environment issues; do not modify unrelated extensions. Actual audit completed and returned preferences. |
| Existing community `blender_mcp` add-on could conflict with official add-on on port 9876 | 1 | Preserve its source file, back up preferences, disable only this add-on, and enable the official package. |
| `get_studio_state` initially returned `Place is not open` | 1 | Expected at the Studio start page; used `list_place` for the read-only audit. A default Place1 was later opened externally and inspected without edits. |
