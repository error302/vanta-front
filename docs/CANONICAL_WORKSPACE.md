# Canonical development environment and surgical cleanup

## Single active experience (2026-12-24)

- Canonical: VANTA FRONT / vanta front, universe 10787650062, start place 85291622942077. Creator Dashboard verified the original is private and its only place is the start place.
- VANTA FRONT - S22 Test (universe 10789359474, place 125122094923832) was archived in Creator Dashboard, not deleted. Confirmed "Archived successfully", absent from active experiences, present under Archived. It was an old private test with 0 visits. Existing A-01/A-02 asset calibration evidence is preserved. Do not unarchive or use it for development.
- Current Studio MCP lists one cloud-backed Edit session at the canonical exact place and universe. No public publish, no new experience, no new place or local RBXL copy.
- Canonical disk source remains this folder, branch codex/harbor-gameplay. Existing working changes are not reset or staged by default. Historic place files (242 RBXL, 93,074,415 bytes) are rollback/evidence, not development environments. Retain them and their references; do not open/create new copies or remove evidence while work is uncommitted.
- Rojo is running from the existing scheduled task, localhost:34872, version 7.7.1. The actual MessagePack handshake specifies exactly [85291622942077]. The normal launcher now rejects mismatched config or handshake and works in Windows PowerShell 5. The sync script refuses any other universe/place, Play mode, ambiguous Edit target, or manually supplied noncanonical session ID.

Run these before each Studio write:
```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python tests/test_canonical_workspace.py -v
```

Use Rojo mapping default.project.json only. Do not run two-way mirror sync in parallel, create a new experience, or "Save As" an alternate place. If the canonical session cannot be verified, stop. Read-only review of historic evidence is fine. Any dated older instruction to reopen a review file is superseded by this rule. Keep the owner source intact; compare actual live source to repo and scope the sync to the changed file. No public publish or monetization.

## First cleanup slice: shared menu layout helpers

Baseline: 117 Luau files, 1,128,464 bytes; 56 client files (602 KiB), 15 menu scripts (281,018 bytes). MenuApp and Screens are ~46 KB each. These are baseline counts, not claims that all code is waste. Do not refactor by deleting large systems blindly.

- Replaced the private UIListLayout/UIPadding construction in Screens.scroll with existing Components.List/Padding. Ten lines removed; identical alignment, order, sizing and padding contract. No artwork or game mechanics changed. Studio unparented old/new component fixtures matched all 18 layout properties at both compact and desktop spacing; destroyed fixtures.
- Before and after: menu.spec.luau 269 checks passed; Selene 0 errors/warnings/parse errors; StyLua check passed.
- Before edit: 15 mapped menu scripts matched the canonical Studio session. Only Screens synced; prior Studio source backed up by the existing sync tool; post-sync same=1.
- Canonical private Studio Play, 873x484, actual mouse clicks: STORE and SETTINGS, rank badge -> CAREER, BACK -> SETTINGS (correct history, not necessarily PLAY), PLAY -> lobby; relevant scroll views retained 6px gap/8px bottom, 12px right padding. Final run passed; stopped back to Edit. This is functional smoke/equivalence, not a visual quality score. Earlier diagnostics proved navigation is via actual input, not requiring the registry from an isolated MCP VM. No save/publish. Desktop viewport, touch/controller and two-client testing remain unverified.

## Next surgical sequence

One owner and one small diff at a time, with before/after actual Studio screenshots at matching viewport, regression checks and an explicit rollback point. Never accept test counts as evidence of visual quality. Do not make new parallel variants.

1. UI navigation/layout: map the one menu control lifecycle and remove duplicated styling/creation code. Validate consistent page title/back flow, keyboard focus, narrow overflow, and clean Play return.
2. Lobby presentation: one art direction, neutral stylized character idle, coherent lighting and hierarchy. Compare actual captures to the user-provided premium Roblox footage; no cloned franchise assets.
3. General player locomotion and camera usability: measure responsiveness, stop/start continuity and comfort on the same canonical map; preserve existing controls, use real neutral movement clips.
4. Performance: measure actual Studio frame time and object/memory counts before changing render or UI complexity. Remove redundant active instances/connections only after ownership verified.
5. Private playtest readiness: clean client/server output, two-client join/rejoin, device/controller and accessible menus, no misleading acceptance claims. One playable route before expanding scope.

Do not queue new features or request paid tools. Benchmark is polished, legible, responsive presentation and general game feel; not a licensed franchise clone. Owner evaluates actual gameplay and UI, not arbitrary scores.

## Recents and branding confirmation
Owner clarified that Studio Home showed local review shortcuts, not only separate cloud experiences. Removed two via Studio's Remove from list action, then backed up and cleared the remaining 62 entries from the local RecentFiles history (each path was inside canonical places/). All 242 RBXL files remained intact; cloud experience history was not changed. Restarted Studio; Home verified the original vanta front card and no review copies. Other unrelated cloud cards remain.

Applied the original root vanta front logo.png as the icon of universe 10787650062 / start place 85291622942077 in Creator Dashboard. Saved and verified after page reload and on the reopened Studio Home card. Experience remains private; icon only, no publishing, audience or permissions changes.
