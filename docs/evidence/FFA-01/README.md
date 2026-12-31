# FREE FOR ALL mode (last standing)

Status: READY FOR REVIEW (2026-12-22). Offline gates recorded below; Studio runtime is NOT RUN because no connected Studio session was available in this environment. Blender MCP enable remains BLOCKED (auto-start is ignored in background mode; add-on files installed under `%APPDATA%\Blender Foundation\Blender\5.3\scripts\addons\blender_mcp_addon`).

## Scope

- Mode id `FREE FOR ALL`; objective "Be the last player standing."; teamSize 1; scoreLimit 1; timeLimit 480; killPoints 0; livesPerRound 1.
- Last standing wins: the engine finish check runs in the Active loop; when total alive occupancy (Lumen + Vanta) drops to 1 the match finishes with reason `LAST STANDING` and winner Lumen, Vanta, or Draw.
- No score awards in FFA (killPoints 0, no tag confirm points); kills still flow through the MatchService elimination -> out path (livesPerRound = 1 so unspawned players are out).
- Client surfaces: Armory playlist entry labeled "FFA"; MatchOverlay icon "✚" and status "LAST STANDING".

## Files changed

- `src/shared/GameModeConfig.luau` (ModeId union, MODES entry, Order)
- `src/server/ModeEngine.luau` (totalAlive helper, winnerOverride in finish, FFA last-standing check, search gate restricted to SEARCH & DESTROY)
- `src/client/menu/Armory.luau` (playlist list and FFA label)
- `src/client/MatchOverlay.luau` (icon map, info branch)
- `tests/Modes.spec.luau` (FFA config, lifecycle and last-standing assertions)

## Offline verification

Commands (PowerShell, repository root):

- `lune run tests/Modes.spec.luau Atlas24` -> "Six mode lifecycles and map footprints passed"
- All 32 `tests/*.spec.luau` run with tag `Atlas24` -> all PASS
- `stylua --check` on the changed files -> clean (MatchOverlay icons table reformatted)
- `selene` on changed files -> 0 errors; warnings are pre-existing test-file style warnings (bare asserts), none new

## Not run

- Studio Play runtime for FFA (mode select, kill flow, last-standing result).
- Two-client FFA gameplay.
- Blender MCP enable (port 9876 listening) - blocked in background mode.
