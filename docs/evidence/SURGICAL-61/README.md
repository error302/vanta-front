# SURGICAL-61 | Camera, action feedback, movement and frame pacing

READY FOR REVIEW on codex/harbor-gameplay, shared working tree over 5259fb5. The runtime inventory includes local changes from several contributors. Preserve those changes and the privately imported Studio art. No experience publication, purchases, new asset IDs, persistent settings changes or remote push.

## Reproduction and result

- Existing universe 10787650062, place 85291622942077. Stop only your own test. In Edit check identity and Rojo, then compare the scoped files below. Check that neither ServerScriptService nor StarterPlayer.StarterPlayerScripts contains VFProbe56. Removed both temporary probes from Edit after verifying their test signatures. Confirmed absent again before Play.
- Before is the current shared source with OPTIC-60, ARMORY-59, all other peer changes, and the previous Pulse and WeaponFeel. After includes the three CROSSHAIR-62 art hunks. Exact pre-pass files are preserved locally in local-work/pending-patches/SURGICAL-61. Compare first and reverse only this pass's hunks. Review later edits first. Keep the other agents' art, sound, navigation, name, import and roster work.
- Start Studio Test. On the Medium preset deploy Solo Relay at Quay on Dead Harbor with the default ARC-7. Run shot-sampler.luau on Client. Press left mouse, then right after 210 ms, release both after 350 ms, and read CurrentCamera attribute VF_Shot61 after 15 quiet frames. Repeat after V toggles perspective. The MCP mouse action timings are requested delays. Actual input spacing depends on Studio. The probe counts visible frames and rising edges independently. No simulation of hits, changed rewards, firing rates or server validation.
- The flash and tracer sampled the cosmetic core before the model and hands moved. The capped streak was centered over the full distance, which moved both ends inward. Moved local art and smoke emission to the end of the same render callback and anchored the near end, including during focus changes. No change to server payloads. During the new runs the flash was exactly at the moving core in every sampled frame. This is a transform check, not verification of every mesh or skin.

| Test | Visible frames | Distinct rising edges | Max flash gap, studs | Max streak gap, studs |
| --- | ---: | ---: | ---: | ---: |
| FPS before | 24 | 12 | 0.209372 | 0.256361 |
| FPS after | 24 | 12 | 0 | 0.00000763 |
| TPS before | 10 | 6 | 0.201190 | 0.206482 |
| TPS after | 24 | 12 | 0 | 0.00000855 |

See before.json, after.json, focusBefore.jpg, focusAfter.jpg, shoulderBefore.jpg, shoulderAfter.jpg and crosshair61.jpg. Local recordings Before.mp4 (21.506 s, 623 frames) and After.mp4 (23.526 s, 686 frames) are visual evidence only. Different amounts of ammo, bot positions, and respawn timing. Videos and lobby images remain local. No stable frame rate inferred from recordings.

- The prop no longer pitches and rolls past its final pose. The camera and shoulder use the same eased focus clock as the prop. High desktop retains optional far blur. Medium, Low, reduced motion and touch skip the extra depth pass in focus. The hands respond to acceleration and braking in world space. No camera rotation or root motion was added. Added suppression for the platform motion preference. Checking foot contact, running and evasion transitions from another player's perspective remains open.
- UI changes are limited to the shared CROSSHAIR-62 artwork. The existing visibility logic and confirm states are retained. Author patch archived in docs/evidence/CROSSHAIR-62/reticle-art.patch. Visuals use existing Vanta assets.
- Reuse the camera floor and wall raycast character exclusion list. Stop running hidden hand and leg resets every lobby frame. The curated lobby now skips building the hidden fallback harbor, feeder, extra lights, legacy weather and dust. Preserve contacts, hero and the approved gallery. The alternate configuration still uses the original exterior generator. Test fallback with the curated assets absent before signing it off.

## Frame pacing

Same rendered Studio viewport 1251 x 484, Medium. Launch in Edit, wait 3.5 seconds after Play starts, run lobby-sampler.luau twice on Client, reading VFBench61 on CurrentCamera after each 10 seconds. Startup asset readiness can vary. These are early and warm frames, not a measure of download time. Excluded a run interrupted by another person using loadout. Screenshots lobbyA.jpg and lobbyClean.jpg are from different times in the lobby, not pixel-matched. Studio totals include other processes inside Studio and caches.

| Menu sample | FPS | p95 ms | Render CPU ms | Render GPU ms | Studio MB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before early | 55.06 | 22.68 | 15.63 | 8.97 | 2539 |
| Before warm | 48.44 | 24.17 | 17.99 | 11.28 | 2541 |
| After early | 57.71 | 19.74 | 14.69 | 8.94 | 2710 |
| After warm | 51.22 | 20.84 | 16.97 | 10.86 | 2675 |

The improved warm sample is encouraging, with higher overall Studio memory. No causal claim on either. Neither 120 nor sustained 60 is verified.

## Multiplayer | PACE-56 BLOCKED

Attempted a local two-player Domination session through StudioTestService.ExecuteMultiplayerTestAsync on the earlier MATCH-55 snapshot. A Studio-only test attempted to join both clients through VF_Menu Queue and MapVote. It planned scripted character positioning for contested then held B. It never returned two verified player states. Windows free virtual memory fell to 622884 KiB. Two Studio logs showed RBXCRASH-HangDetected. No completion, match result or save. Do not relaunch while memory is constrained. The active editor was recovered without creating a new experience. Both temporary scripts were identified by name, type and source, removed and rechecked absent. No script added to the shipping project for this test.

Next use the canonical place on a machine with sufficient headroom. Use [Studio Server and Clients](https://create.roblox.com/docs/studio/testing-modes) with two players. Vote for the same map, verify opposing teams, spawns, neutral, contested and owned B on both clients, scores, death, respawn, match completion, XP and return. Repeat for other modes. Rejoin on an authorized persistent build. The session reported Studio API access disabled for profiles. Do not enable production saves for testing.

## Gameplay timing and regression

Repeat docs/evidence/MATCH-55/sampler.luau on Client with the minute inputs in docs/evidence/MATCH-55/inputs.json, eight passes in pairs. Read CurrentCamera.VFRoute52. Each run samples 60 seconds of living, deployed time including stops. No video during timing. The before and first after run used redeploy after recording, with other computer activity. Discarded an earlier attempt that timed out at the menu. Repeat and Low runs were fresh Studio Plays after 12.5 s of lobby time and 2.6 s after deployment, with no other commands during timing. Low used a temporary client preset and timing.luau. Client sessions discarded on Stop. Start at X55 Z71. Routes diverge after respawn and key playback. Do not infer a causal speedup.

| Run | FPS | p95 ms | p99 ms | Render CPU ms | Render GPU ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Medium before | 52.47 | 24.12 | 31.35 | 15.62 | 8.87 |
| Medium after | 41.57 | 42.88 | 59.38 | 20.67 | 13.39 |
| Medium fresh repeat | 46.83 | 24.93 | 33.70 | 17.47 | 10.50 |
| Low fresh | 50.16 | 23.59 | 28.48 | 16.12 | 9.75 |

**Performance regression unresolved. Hold release.** Ryzen 7 5800U with Radeon Graphics, 60 Hz, Studio, 16 GB host. After the slow run 800904 KiB physical free. In Edit later 998 MB available and 69 pages/s. S22 absent. On Low the priority 198-202 view bracket, including native camera and Pulse, was 1.335 ms median and 1.830 p95 over 2752 frames. Steering 0.128/0.194, observer 0.015/0.023. These are elapsed times around callbacks and cannot be added to overlapping CPU/GPU counters. Next compare a fresh medium pre-pass run under similar memory pressure with a fresh candidate, then isolate render preparation and GPU present waits using MicroProfiler. Keep aim and movement responsive. Consult [Roblox performance guidance](https://create.roblox.com/docs/performance-optimization/improve) and [materials](https://create.roblox.com/docs/parts/materials) before changing the artwork.

## Verification

- 194 mapped runtime scripts in release.json, SHA-256 0ec0b2faecf0e23db365155b350850252ca2a1d6c855a1ae3e96d7df6f3fd1bb. Run python scripts/studio/release_inventory.py --verify docs/evidence/SURGICAL-61/release.json before further edits. Identity and Rojo checks passed. Dry run same=11 with python scripts/studio/sync_studio_mcp.py --only src/client/Pulse.luau --only src/shared/WeaponFeel.luau --only src/client/TrainingView.luau --only src/client/MovementFX.luau --only src/client/ArcSockets.luau --only src/client/TrialView.luau --only src/client/menu/LobbyStage.luau --only src/client/menu/MenuApp.luau --only src/client/menu/Armory.luau --only src/client/Footwork.luau --only src/shared/ZeroMotion.luau.
- Lune 0.11.2 serial lune run on all tests/*.spec.luau. Initial 69/70 due to missing player and art lookup in the older ArcSockets test fixture. Fixed the fixture, preserving production fallback and all assertions. Rerun 70/70. 2008 weapon checks, 6385 stride checks. python tests/test_canonical_workspace.py -q and python tests/test_release_inventory.py -q passed 8 and 2 tests. selene src/client/Pulse.luau src/client/MovementFX.luau src/client/TrainingView.luau src/shared/WeaponFeel.luau src/client/menu/LobbyStage.luau tests/weapon.spec.luau tests/Breakwater.spec.luau passed. StyLua --check reported differences in all five runtime files. No wholesale format during concurrent work. git diff --check on changed paths passed. rojo build default.project.json --output local-work/pending-patches/SURGICAL-61/validation.rbxm passed. The build is a local validation model only.
- optics.luau in an owned solo Play temporarily changed client display attributes and restored them. Both views returned the expected one clean replacement, one decorative art selection and zero interactive socket parts for each of six options. Factory before and after restored the original and zero overlays. This is a hierarchy check. Mesh clipping, menu-to-field selection and controller/device coverage need separate checks. Studio console check found the profile API denial, no new runtime exception in the inspected output.
- No new external art. Preserve OPTIC-60 attribution and original sources. VF_PropArt_SciFi and VF_PropArt_Compact are still intake-only in ServerStorage. No new deployment or license claim. Two failed, five heavy and four restricted candidates remain out of this pass. See local-work/ASSET-INTAKE-41/owner-moved-models/MODEL_INDEX.csv and docs/evidence/OPTIC-60. Untested rejoin and entitlement paths, calendar challenges, operator unlocks, alternate classes and art integration remain open. Track PROPORTIONS-63 as a separate UI checkpoint.
