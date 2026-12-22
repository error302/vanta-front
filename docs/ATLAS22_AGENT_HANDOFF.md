# Atlas22 • Vanta Front multiplayer and map acceptance

Start with this task: **MAP-10, three-client deployment and combat on the Atlas22 warehouse and four revised arenas**. Continue on the local project. Read AGENTS.md and the current state documents before editing. Keep the five IDs and the current, playable solo path. No uploads, purchases, publication or credential use. The earlier arsenal exception is local only.

## Establish the baseline

1. From the repository root run `git status -sb`, `git log -5 --oneline` and `git diff --stat`. The MAP-09 base was e90f028 on codex/harbor-gameplay. The tested implementation revision is recorded in PROJECT_STATE.md. Record any subsequent changes before touching them. Preserve owner edits in Studio and Git.
2. Inspect [the four new views](evidence/MAP-09/README.md), [the warehouse](evidence/MAP-08/README.md) and [the lobby test history](evidence/LOBBY-10/README.md). These are local tests. The lobby video predates the final input guard. Do not mark the matching, device or performance gates passed from these captures.
3. Set MAP-10 IN PROGRESS in BACKLOG.md. Create docs/evidence/MAP-10/. Record build tag, commit, Studio version, OS, device, input, graphics and participant count in README.md. Use the existing places/DeadHarbor-Atlas22.rbxl for gameplay or regenerate with the commands below. The raw Rojo output lacks the baked harbor. **MapReview disables gameplay scripts.** Never use the gallery to test matchmaking, projectile collision or movement.

## Build and regression commands

Use PowerShell in the repository root. Substitute a fresh tag for each rebuild. The bake scripts deliberately reject existing files. Stop at the first failed step and record its console output.

~~~powershell
$tag = 'Atlas23'
foreach ($prefix in '', 'DeadHarbor-', 'MapReview-') {
    if (Test-Path "places/$prefix$tag.rbxl") { throw 'Choose a fresh tag' }
}
rojo build default.project.json -o "places/$tag.rbxl"
if ($LASTEXITCODE) { throw 'Rojo failed' }
lune run tests/BuildHarbor.luau $tag
if ($LASTEXITCODE) { throw 'Bake failed' }
lune run tests/BuildMapReview.luau $tag
if ($LASTEXITCODE) { throw 'Gallery failed' }
foreach ($test in Get-ChildItem tests -Filter '*.spec.luau') {
    lune run $test.FullName $tag
    if ($LASTEXITCODE) { throw $test.Name }
}
selene src
if ($LASTEXITCODE) { throw 'Selene failed' }
stylua --check src
if ($LASTEXITCODE) { throw 'Formatting failed' }
git diff --check
~~~

For artwork changes run `lune run tests/ArenaArt.spec.luau $tag export`. Use `blender -b --factory-startup -t 6 --python-exit-code 1 -P scripts/art/render_arenas.py -- 640 4 SectorZero` for a fast draft. Substitute the map ID. Output below 1000 pixels goes to places/map-art-work. Point the renderer's high-resolution output at your own evidence directory before rendering finals to preserve MAP-08 and MAP-09. Match the first camera in tests/MapReview.client.luau to the Blender view, then capture Studio separately. Keep only one test session running when memory is low.

## P0 • prove the session loop

1. Open the baked game. Start Studio Server & Clients with three players A, B and C. Keep C in Play initially. A selects Kill Confirmed, clicks Wait for Player, cancels, and waits again. Confirm VFQueue changes idle → queued → idle → queued and VFDeployReady stays nil until admission. B joins the wait. Confirm one arena and one countdown. C deploys once Active. Make sure no player has a second spawn or duplicate HUD. Compare all clients against the server.
2. To test a specific rotation entry quickly, use this in the **local test server command bar only** after MenuService starts and with everyone back in the lobby. Change the map ID for each case. This selects the next arena for QA. It does not replace a natural rotation test.

~~~lua
local rs = game:GetService("ReplicatedStorage")
assert(game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsServer())
for _, p in game.Players:GetPlayers() do
    assert(not p:GetAttribute("VFDeployReady") and p:GetAttribute("VFQueue") ~= "queued")
end
local id = "BlackoutPier"
assert(require(rs.shared.MapRotationConfig).Get(id))
rs:SetAttribute("VFRotationMap", id)
~~~

3. The first deployed player's VFPlaylist drives src/server/MatchService.luau startMatch. Compare VFRotationMap, VFMatchMode, VFMatchPhase, VFPvP, workspace.VF_Arena.MapId (attribute), and each player's VFTeam, VFDeployReady and VFQueue. The loading title, active field and HUD must agree. One player alone always uses Dead Harbor. If A and B disagree, trace src/server/MenuService.luau admit → MatchService.sync → startMatch → src/client/menu/MenuApp.luau deploy and reconcileMenu. Check attribute replication order before changing timing. Never introduce an artificial loading delay.
4. Confirm one enemy tag and deny one teammate tag. Record scoreboard and streak deltas on server and clients. Then A opens F2 → Leave Match → Stay. Confirm no roster or round change. A repeats and confirms Return to Lobby. Verify B and C stay in the same arena, keep score and timer, and can still damage each other. Test departure from the smaller and larger teams. Inspect MatchService.sync if rebalance restarts a live round. Preserve existing solo fallback when one remains. Rejoin A without restarting. Repeat three times.
5. On a fresh run play a full TDM round to 75 points or eight minutes. Do not set scores or skip countdown. Record result phase, scoreboard, automatic return after ten seconds, changed VFRotationMap and Play Again. A should be able to rejoin from the same lobby. Check exactly one VF_Menu and no stale VF_Deploy or VF_Pause. Count menu music instances, camera ownership and input bindings before and after. Test disconnect with one player queued, a mid-round disconnect, server rejection during Results, and interrupted loading with Studio network emulation. Restore the previous network settings. Record exact state and retry behavior.

## P0 • doors, cover and pacing

Coordinates below are local X/Z in studs. Add VF_Arena's ArenaOrigin vector for world coordinates. Do not hardcode the satellite offset. On each map test both sides, FPS and TPS. Walk and sprint each route, crouch at the first corner, fire at a partner through openings and into solid walls. Compare impacts, line of sight, camera clipping, radar outline and spawn protection. Record time to first enemy sight and first shot from each side, first-death position, deaths before control returns, objective accessibility and whether a player can win without fighting. Report observations before changing speed or spawns.

| Arena | Run this test | Failure to look for |
|---|---|---|
| DeadHarbor | Run west from (-68,37) through (-79,37) to (-89,37), reverse, then cross Quay at (55,17). Run the solo opponent routes. | Snags on the two short stacks, overhead cargo blocking radar, bots tracking through cargo, rain beneath the header. |
| Gridshift | Run x=22 from z=34 to -23, cut through the center and check the outer bypass at (59,29). Repeat rotated 180 degrees. | Spawn-to-spawn fire, overhead fixtures masking targets, rack-end collision or glow swallowing enemy silhouettes. |
| SectorZero | Enter (32,15), cross (40,0), exit (48,-15). Test side exits (26,10) and (54,-10) and the opposite bunker using negated coordinates. | Indoor rain, a roof covering the minimap, wall penetration or a blind spawn visible from the opposing flank. |
| TheGrid | Cross beneath the train at (0,0), pass the piers via (10,0) and (30,0), then use the outside pavement at (50,27). | Kiosk/column edges disagreeing with collision, uninterrupted spawn sightlines or stationary train art affecting shots below. |
| BlackoutPier | From either spawn go through x=±30 at z=±36, connect at x=±34,z=0 and return to the hall via x=±17,z=±17. Test all ten doors. | Lintel or roof shown as a solid radar block, doorway camera snag, unreadable Low signage or hits through a partition. |

For collision changes edit src/shared/ArenaLayout.luau and verify src/server/MatchArena.luau consumers. Dead Harbor is separate in src/shared/DeadHarbor.luau and src/server/HarborLayout.luau. Preserve the Quay, Exchange and North Shed routes and rerun HarborMap, HarborOpponents and RelayTraversal against the baked tag. Keep decorative parts anchored with CanCollide, CanQuery and CanTouch false. Edit ArenaLandmarks or ArenaScenery for visuals, ArenaPresentation for lighting, HarborStorm for rain and RangeMap for radar. Extend tests/ArenaArt.spec.luau when a route changes. Do not raise the current part or light caps to pass a test.

## P1 • respawn, mobile and performance

Reproduce the Lobby13 failure on the new baked game. Die while holding fire. Open F2 before respawn. While VF_Pause is present and VFMenuOpen is true, verify VF_Training.Enabled stays false, no shots are accepted and the character cannot move or turn the gameplay camera. Press Stay, confirm no held shot replays, then fire once and sprint. Repeat on touch and gamepad. Inspect src/client/Inputs.luau refresh, pendingTrigger, ControlDesk.close, menu/LeaveMatch and TrainingView. Check native PlayerModule movement separately from the custom context. Add a failing case to tests/inputs.spec.luau before fixing any leak.

Use an actual phone in landscape and a physical controller if available. Label emulation separately. Check all seven tabs, operator equip, selector scroll, cancellation, reload, fire, pause focus, score legibility and minimap. Capture Low and High from the same angle. Log frame times and memory after warmup and after three returns on each device with Studio or device profiler evidence. Record graphics setting and thermal state. If access is missing, leave that gate open and name the missing hardware.

## Deliver

Save one row per scenario with build, map, mode, side, participant count, device, preset, expected, actual, evidence path and status. Include an uninterrupted leave and rejoin recording, the natural result and next map, paired before/after images for fixes, profiler traces and full test output. Redact account details. Update BACKLOG, HANDOFF, PROJECT_STATE, ACCEPTANCE, CHANGELOG and the asset register if needed. Commit only your paths and record the tested hash. Stop short of publication. If a gate cannot run, report the last successful step, exact blocker and next reproduction action.
