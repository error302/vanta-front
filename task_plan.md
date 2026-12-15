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

---

# M0-02 task plan (appended)

## Goal
Set the reproducible sync/export workflow, README setup, private dev project, and open a clean scene.

## In progress
- [x] M0-01 baseline committed (`2b3c406`).
- [x] Rokit 1.2.0 installed from digest-verified official release.
- [x] Pinned Rojo/Selene/StyLua/Lune/Wally/luau-lsp in `rokit.toml`; version checks passed.
- [x] Subagent: Blender add-on audit/configuration (no changes needed; evidence written).
- [x] Subagent: minimal Rojo scaffold + `docs/TOOLCHAIN.md` (main-agent build/open re-verified).
- [x] Subagent: Studio Rojo/Luau plugin files installed/hash-verified; clean Rojo-built scene opened in disposable instance. Live plugin sync pending owner-present restart.
- [x] Main agent: integrate subagent evidence, update README/living docs, verify, commit.

## Next Step
Owner-present main-Studio restart + `rojo serve` connect/trivial sync test to move M0-02 from READY FOR REVIEW to DONE; then begin M0-03.

---

# M0-03 task plan (appended, complete)

- [x] Typed pure `Kernel` lifecycle in `src/shared/Kernel.luau`.
- [x] Server bootstrap + DEV_ONLY diagnostics + BindToClose Stop.
- [x] Client boot marker.
- [x] Lune harness: 22 checks PASS.
- [x] StyLua PASS; pure luau-lsp analyze PASS; Rojo build/XML PASS.
- [x] Disposable Studio hierarchy + Play console PASS; clean Edit return.

## Next Step
M0-04: shared config, stable ID/remote registry, feature flags, lint/CI configs. M0-02 live sync test remains an owner-present verification task.

---

# M0-04 task plan (appended, complete pending commit)

- [x] Pure typed FeatureFlags (all default false) + Ids.
- [x] Versioned RemoteRegistry contracts (empty default; no RemoteInstances).
- [x] Bootstrap wiring (server features line; client diagnostic).
- [x] Lune config tests 32 PASS; bootstrap tests still 22 PASS.
- [x] StyLua/Selene configs PASS; pure luau-lsp analyze PASS; Rojo build PASS.
- [x] CI workflow file added (remote run NOT RUN — not pushed).
- [x] Disposable Studio hierarchy + Play/log probe PASS.

## Next Step
Commit M0-04, record hash, then M1-01 graybox training scene. M0-02 live sync test remains owner-present.

## Errors Encountered
| Error | Attempt | Resolution |
|---|---:|---|
| `git status` / `git log` reported no repository | 1 | Initialized `main` in the designated root and committed the untouched baseline. |
| Initial PowerShell inventory called `ToString()` on missing command versions | 1 | Re-ran version checks separately with safe presence checks. |
| Blender documentation pages returned 403 through web fetch | 1 | Use the official Blender Git repository and recorded search documentation instead of unofficial sources. |
| Background Blender audit emitted unrelated existing extension dependency/compatibility errors (`sdl2`, `polychase_core`, `mmgpy`, `fileseq`, and others) | 1 | Recorded as pre-existing environment issues; do not modify unrelated extensions. Actual audit completed and returned preferences. |
| Existing community `blender_mcp` add-on could conflict with official add-on on port 9876 | 1 | Preserve its source file, back up preferences, disable only this add-on, and enable the official package. |
| `get_studio_state` initially returned `Place is not open` | 1 | Expected at the Studio start page; used `list_place` for the read-only audit. A default Place1 was later opened externally and inspected without edits. |
