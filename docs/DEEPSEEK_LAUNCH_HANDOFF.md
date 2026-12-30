SURGICAL-61 READY FOR REVIEW | 5259fb5 + peer tree. Shot attachment, camera and movement, CROSSHAIR-62 and conditional lobby scenery. Both probes removed. 70 Lune suites, 10 Python tests, Rojo validation model. 11 named scripts same. See docs/evidence/SURGICAL-61/README.md. Verify python scripts/studio/release_inventory.py --verify docs/evidence/SURGICAL-61/release.json then python scripts/studio/sync_studio_mcp.py --identity-only. D1 remains open. Medium 52.47 before, 41.57 after, fresh repeat 46.83 FPS. Low 50.16. No stable 60. Preserve local peer work and rollback only these changes using local-work/pending-patches/SURGICAL-61.

PACE-56 BLOCKED | StudioTestService two-client run hung under memory pressure. Both temporary probes verified removed. No two-client result. Recheck on a machine with adequate headroom before release.

MATCH-55 READY FOR REVIEW | D0 first. Verify the 194-file shared runtime snapshot below. Read docs/evidence/MATCH-55/README.md for the 17-script comparison, profiling, fixture data and rollback. P4 client UI implemented. Prioritize two-client results, final-point death and saved rejoin. Medium reached 57.96 and 53.96 FPS. Isolate TrainingView costs, retest Low and validate S22 before release.

# VANTA FRONT | Release desk for DeepSeek

**Hold public release.** Mohammed owns the release decision. DeepSeek is the proposed integrator. Only the integrator operates Studio, changes shared glue, stages reviewed files and records the candidate. Assign the rows below as separate tasks. The assignments are proposals, not claims that anyone has accepted them.

## Start here

1. In the one VANTA_FRONT_AGENT_PACK folder on codex/harbor-gameplay read AGENTS.md, docs/CANONICAL_WORKSPACE.md, docs/HANDOFF.md and docs/evidence/LAUNCH-54/README.md. Confirm nobody is using Play. Record a writer, paths and base blob hashes per job. Use local-work/pending-patches/<job> for changed-file patches only if someone owns the same files. Never reset the shared tree, stage all files, or make another checkout.
2. Run the commands below. Keep existing Studio edits. Check each changed runtime path with the read-only --only command before accepting a patch. A local inventory match cannot prove Studio or live parity.

```powershell
git status --short --branch
git log -5 --oneline
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python scripts/studio/release_inventory.py --verify docs/evidence/MATCH-55/release.json
python scripts/studio/sync_studio_mcp.py --only src/client/RelayDisplay.luau --only src/client/SoloDebrief.luau --only src/shared/ResultProgress.luau --only src/server/MenuService.luau
adb devices
```

3. Require universe 10787650062, place 85291622942077, Edit. Leave another person's session alone. Changed hashes mean compare diffs and rerun the affected checks. For a newly agreed build use --write with a fresh evidence path. Never replace the tested manifest.

## First dependency | D0 integration

The tested tree includes other contributors' local work. HEAD alone cannot reproduce it. Inspect the git field for every file in release.json. Protect FinalShot, ResultReceipt, ResultProgress, AssaultArt, AssaultPixels, TouchPixels, RewardImages and all RewardPixels modules. Verify their call sites, rights and tests with their owners. Preserve the three ignored menu/EchoLocal modules locally. Resolve distribution or a tested supported fallback before shipping. Do not force-add local art. Review server awards together with ProfileSchema, ProfileStore, MenuService, MatchService, HarborRelay and their tests. The progression brief predates these edits. Do not create a second award path.

Lock one candidate by reviewed file list, mapping and runtime hash. Check Rojo parity and A47 resume drill. Keep an owner-approved last known working place version for rollback. No upload, push, paid generation, permission change or publication is part of these assignments.

## Dispatch now | release blockers

Each row is one assignment. Only work in the named area after the existing writer confirms ownership. Analysis, art review and test preparation can run together. Take turns integrating and testing the same candidate. Save evidence under docs/evidence/<job> with build, device, input, preset, viewport, commands, expected and actual values, defects and rollback patch.

| Job | Files or surface | First action and acceptance |
| --- | --- | --- |
| D1 Performance | HarborQuality, HarborStorm, ArenaPresentation, performance sampler | Repeat the PACE-53 minute with the same spawn, weather, camera, input timings and active rendered frames. Capture MicroProfiler CPU and GPU separately. Isolate the worst recurring cost with one reversible change. Check effects, transparent layers, shadow cost and bot updates independently. No physics, hit, cover or input throttling. |
| D2 Persistence | Server award owner only, paths above | Run real solo timeout at 0, 1 and 2 links and success at 3. Expect 0, 65, 95, 160 XP. Verify exactly one match and one award per ID, no AFK farm, no duplicate on delayed saves, leave, retry or rejoin. Test PvP participation, objective, win/draw/loss, level rollover, disconnect and stale receipt. Compare prior XP, server delta, UI sum and rejoined XP on authorized persistent build. Session-only is insufficient. Never enable Studio production writes for testing. |
| D3 Multiplayer | MatchArena, TrainingSession, MatchService via D2 for shared edits | Two distinct players on opposing sides. Exercise vote, spawns, Domination contested/neutral/capture, team scores, victory, death review, highlights, respawn, scoreboard, results, replay and lobby return. Repeat FFA and team modes. Verify opposing perspectives, no post-death score leak, fair spawn and reconnect mid-round. No fake sessions. |
| D4 Input | Inputs, TrainingTouch, ControlDesk, MobileLayout, MenuApp and Screens via settings owner | Follow docs/CONTROLLER_ACCESSIBILITY_GATE.md with physical pad only from cold launch. Navigate loadout, three reward slots, settings, match, results, back, requeue. Test disconnect, popup focus restoration, hold/toggle, deadzones, remaps and switching devices. On S22 and tablet move, aim and fire while sliding or mantling, release fingers in different orders and reopen menu. Zero stuck actions or hidden targets. |
| D5 HUD art | AssaultArt, AssaultPixels, KitDisplay, DeathReview, HudArt via art owner | LAUNCH-54/solo54.jpg shows a magenta rectangle by ARC-7. Another run showed the existing white fallback. Reproduce over cold starts, swap and respawn. Inspect ImageContent and budget. Keep a legible silhouette until the replacement truly renders. Check loadout, death review, both views, Low and mobile. Treat permission or memory failures explicitly. |
| D6 Independent QA | No source writes | Run A47, all suites and scoped lint below. Inspect Studio output for duplicate connections, content and network errors. Exercise three consecutive matches, respawns, menu reopen, settings retention, cross-map return and memory growth. Verify final candidate hash before and after. Report failures with route and capture. |

### D1 target and measurement

PACE-53 Dead Harbor Studio Medium averaged 58.80 FPS with p95 19.39 ms. Low averaged 59.05 with p95 19.21 ms. These are comparison numbers from a prior working tree. Do not count a minimized or blank viewport, idle menu or short best run. Follow docs/evidence/PACE-53/README.md. Verify the standalone desktop player and physical Galaxy S22, then tablet. Record device, thermal state, refresh target, frame cap, preset and resolution. Run three matched minutes per preset plus a ten-minute warmed match including objectives, camera turns, close combat, respawns and peak effects. Retain raw frame times, mean FPS, p50/p95/p99, worst frame, percent over 16.67 and 33.33 ms, memory and dropped inputs. Proposed strict 60 target on supported hardware is p95 at most 16.67 ms, p99 below 33.33 ms and no sustained drops. Show matched FPS and TPS captures for any graphical tradeoff. Reject changes that obscure opponents or objectives.

## Polish queue | independent proposals while D0 through D6 run

| Job | Scope | Proof required |
| --- | --- | --- |
| P1 Locomotion | ZeroMotion, Footwork, MovementFX, CyberView via motion owner | Compare the same route in FPS, TPS and a second client's view. Walk, strafe, reverse, sprint, tactical sprint, jump, hard and soft land, mantle at oblique angles, slide to crouch, prone crawl, dive, stand under low cover, interrupt with aim/fire, death and menu. Record 60 fps footage when supported. Check contacts against floor, hip clearance, shoulder alignment, acceleration, no foot skating or camera snaps. Retain reduced motion. Reuse compatible licensed clips only after verifying rig, axes, looping and root motion in Studio. |
| P2 Combat | HudEvents, Pulse, WeaponFeel, GameAudio via writer | Recheck incoming markers after a 90-degree turn, simultaneous hits, respawn and reduced flash. Compare dry fire, confirmed hit, headshot, assist and elimination on both clients. Clear sound hierarchy, no stacked duplicate sting, no early damage claim. Verify recoil recovery, reload cancellation, ADS sight alignment and gamepad rumble settings. Keep server outcomes unchanged. |
| P3 Maps | ArenaLayout, ArenaScenery, ArenaLandmarks via map owner | Map spawn-to-contact time, long sightlines and travel to each objective. Fix a specific trap or dead route first. Approve Dead Harbor before Sunward District. Differentiate routes with existing materials, readable signage, alternate elevations and silhouettes. Verify spawn safety, collision, mantle exits, boundaries, bot paths, objective sightlines, both teams and D1 performance. No blind scale increase. |
| P4 Results | MatchOverlay, MatchDebrief, DebriefStyle, ResultReceipt via UI owner | MATCH-55 client implemented with ResultProgress. Verify real round scores, objective XP, death on final point, draw, expiry, overtime, FFA winner, late join, level up, failed save and reconnect on phone, TV and desktop. Compare with server totals. Keep DeathReview and FinalShot work separate. |
| P5 Rewards | RewardGallery, RewardSelection and live catalog owner | Audit all 22 IDs in a matrix of name, licensed image, available state, cost, valid modes, server effect, counterplay, lifetime and death/reset behavior. Three slots must persist across rejoin. Test earn, select, cancel, use and denial on each input. Mark missing functionality unavailable. Leave real equipment, copied franchise assets and unapproved art out. |
| P6 Audio and art | BrandAssets, lobby audio owner, operator asset owner | Breakwater is the current menu selection. The mood was rejected. Audition the local Undertow candidate in MENU-AUDIO-51 with Mohammed before any upload. Compare loop seam, master and music mute, lobby exit, re-entry and no gameplay bleed. Audit local-work/ASSET-INTAKE-41/README.md, POLYHAVEN_RECEIPTS.json and owner-moved-models/MODEL_INDEX.csv. Check attribution, model budget, hands and clothing intersections for each cleared operator. |
| P7 Retention | Career and challenges after D2 | Show real persistent progress after a full session, with a reachable next goal and a clear reason to replay. Validate challenge completion once, reconnect, XP boundary and player save migration. Follow docs/PROGRESSION_AND_AAA_RELEASE_GATE.md. No economy expansion in a release fix. |

## Integrate and decide

```powershell
python tests/test_canonical_workspace.py -q
python tests/test_release_inventory.py -q
Get-ChildItem tests -Filter *.spec.luau | Sort-Object Name | ForEach-Object {
    lune run $_.FullName
    if ($LASTEXITCODE -ne 0) { throw $_.Name }
}
selene src/client/RelayDisplay.luau src/client/SoloDebrief.luau src/client/HudEvents.luau src/shared/HurtDirection.luau tests/hurtDirection.spec.luau
git diff --check
git diff --cached --check
```

Add every changed Luau path to lint. Run the layout check in a disposable Play session in the canonical place, then repeat real rounds. If a change fails, undo only the owner's reviewed hunks, compare hashes, restore Studio parity in Edit and retest. D6 signs off only after reproducing independently. Each handback includes commit or exact patch, dependency hashes, evidence path, pass/fail by device, risk and next action.

**Proposed review rubric** | Score each area out of ten after hands-on sessions. Weight frame pacing 20%, input and movement 20%, combat feel 15%, map flow and match fairness 15%, persistence and replay value 10%, HUD and accessibility 10%, art and audio 10%. Ask fresh players what made them quit or queue again. Record platform scores separately. Hold any 9/10 claim until every release blocker passes, the weighted playtest score reaches 9 and no area falls below 8. This rubric is a proposed review method. It has no observed player scores yet.

If publishing today, send Mohammed the exact tested version and unresolved failures first. A release decision stays with Mohammed. A failed save, non-reproducible source tree, broken input path or incomplete multiplayer run remains a reason to hold.
