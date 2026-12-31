SETTINGS-67 / HUD-68 BLOCKED | QA c501e5d on 513b998 + a4d3839aea4e, 197 runtime scripts. Rojo target confirmed, Studio occupied in Play. Disk 69/70, offline candidate replay 70/70. No runtime sync, device test, frame baseline, independent score or publication. See docs/evidence/SETTINGS-67.

SURGICAL-61 READY FOR REVIEW | 5259fb5 + peer tree. Shot attachment, camera and movement, CROSSHAIR-62 and conditional lobby scenery. Both probes removed. 70 Lune suites, 10 Python tests, Rojo validation model. 11 named scripts same. See docs/evidence/SURGICAL-61/README.md. Verify python scripts/studio/release_inventory.py --verify docs/evidence/SURGICAL-61/release.json then python scripts/studio/sync_studio_mcp.py --identity-only. D1 remains open. Medium 52.47 before, 41.57 after, fresh repeat 46.83 FPS. Low 50.16. No stable 60. Preserve local peer work and rollback only these changes using local-work/pending-patches/SURGICAL-61.

PACE-56 BLOCKED | StudioTestService two-client run hung under memory pressure. Both temporary probes verified removed. No two-client result. Recheck on a machine with adequate headroom before release.

MATCH-55 READY FOR REVIEW | Local 4c3616c over 6b4c2ef plus shared working tree, 194 runtime files 1a7adbcf63d5. Studio Edit 17/17 scoped parity. PvP debrief, landing response, headshot tally and graphics fallback. 70 Lune suites, 10 Python tests, scoped lint clean. See docs/evidence/MATCH-55/README.md and docs/DEEPSEEK_LAUNCH_HANDOFF.md. D0 first. Run python scripts/studio/release_inventory.py --verify docs/evidence/MATCH-55/release.json and python scripts/studio/sync_studio_mcp.py --identity-only. Recheck peer dependencies, real two-client awards/rejoin, S22, controller, landings and sustained 60 FPS. Roll back scoped hunks only with local-work/pending-patches/MATCH-55, preserving peer work. No push or publication.

LAUNCH-54 READY FOR REVIEW | Local implementation 38d1b1b over 7cbbbfe with peer edits. HUD label and four backlog lines remain with peer. Studio Edit 16/16 named scripts same. Solo Debrief and hit direction tested, 69 suites passed. Local runtime f21714063a5c includes peer and ignored files. See docs/evidence/LAUNCH-54 and docs/DEEPSEEK_LAUNCH_HANDOFF.md. D0 first. Run python scripts/studio/release_inventory.py --verify docs/evidence/LAUNCH-54/release.json and python scripts/studio/sync_studio_mcp.py --identity-only. Verify reviewed dependencies, physical S22, controller, real PvP, saved rejoin and sustained 60 before release. Preserve peer changes. Rollback only LAUNCH-54 hunks plus original-relay.patch. No push or publication.

PACE-53 READY FOR REVIEW | 8a9215a tested in shared tree over 9784e05. Studio in Edit, 22/22 same. Peer Pulse, BACKLOG, ArenaScenery, TrainingSession and other edits preserved. Dead Harbor Studio solo alive minute Medium 58.80 FPS p95 19.39 ms and Low 59.05 FPS p95 19.21 ms. Edge camera occlusion fixed. Directional jump, landing, route signs and impacts verified in part. See docs/evidence/PACE-53. Next run python scripts/studio/sync_studio_mcp.py --identity-only and adb devices, check physical S22 and standalone rendered p95 then controller and two-player gates. Stable 60 remains open. Revert only PACE-53 hunks. Peer edits remain unstaged. No push or publication.

FEEL-52 READY FOR REVIEW | 93edeed tested in the shared tree over 776085e. Final Edit parity 21/21. Alive minute averaged 54.26 FPS with one 61.69 ms hitch. Existing peer edits remain unstaged including Pulse, ArenaScenery, ArenaLayout, TrainingSession and BACKLOG. Dead Harbor desktop Medium matched route 51.72 to 55.68 FPS direct and 38.58 to 45.06 recorded. Directional foot roll and gaze, resized map art, one elimination cue per credit. See docs/evidence/FEEL-52. Next verify physical S22, controller-only flow, played map edges, delayed PvP hits and sustained 60. Run python scripts/studio/sync_studio_mcp.py --identity-only before Studio. Roll back only FEEL-52 hunks. Keep peer work. No push or publish.

MENU-AUDIO-51 READY FOR REVIEW | ad25a5c original Undertow 72 s audition in docs/evidence/MENU-AUDIO-51. Await owner listening feedback and separate upload approval. No runtime change. Breakwater still plays in the lobby, mute and deploy/return verified on baa0454. Studio in Edit. No push or publish. Physical S22, controller, two-player and sustained frame pacing gates remain open. Preserve unrelated working changes. No runtime rollback needed for this audition.

HARBOR-50 READY FOR REVIEW | baa0454 added wind-driven steam on the existing wharf and verified FPS/TPS, Low and reduced motion on desktop. See docs/evidence/HARBOR-50/README.md and docs/ENVIRONMENT_REFERENCES.md. Studio Edit 2/2, test slot released. Next repeat on physical S22 after canonical preflight. Revert only HARBOR-50 for rollback. MENU-AUDIO-51 follows the owner rejection of the Breakwater mood.

MOTION-49 READY FOR REVIEW | ZERO's planted steps, braking, jump continuity, prone recovery and buffered evades. Desktop Studio solo at Medium averaged 51.28 FPS over 60 s. Captured route dropped from 31.30 to 27.14 FPS. See docs/evidence/MOTION-49/README.md for samples, route and limits. Implementation 50af845 on dc2af8e, tested with concurrent local edits. Studio back in Edit, six files matched, test slot released. First open gate is repeated frame pacing under matched load. Run python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check before repeating the timing route. Check S22, tablet, controller and two-player replication separately. Roll back only the MOTION-49 changes, preserving other agents' edits.

MENU-AUDIO-48 READY FOR REVIEW | d86b50f on 4e82931, canonical Studio 0.751.0.7511608 desktop solo. Restricted Breakwater 106387592230229 loaded, two loop events, volume controls, deploy and reentry verified. Studio returned to Edit with 3/3 sources matching. 68 suites passed. No push or place publish. See docs/evidence/MENU-AUDIO-48/README.md. Next audition the mix on speakers and headphones, then check S22, tablet and controller. If Studio reopens, run python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check before comparing the three files. Rollback only the d86b50f audio changes. Preserve other agents' work.

MOTION-47 READY FOR REVIEW | Local implementation d417e33, parent 45718c8. No push or publish. Other changes in the tested tree include FEEL-45, STREAK-43, profiles, result receipts and nameplates. Avoid whole-tree rollback. | ZERO locomotion, landing, TPS framing and PLAY destination preview. 66 suites passed. Desktop Studio recording 30.92 FPS, p95 38.84 ms. See docs/evidence/MOTION-47/README.md. Next verify canonical Edit identity and Rojo, profile frame pacing, check contacts with a second client and run controller, S22 and tablet acceptance. Preserve occupied Play and unrelated work.

STREAK-42 READY FOR REVIEW | 22 selectable VANTA rewards with server effects, original miniatures, and three persistent slot IDs. Tested 241e823. Rollback 0de9508. See docs/evidence/STREAK-42/README.md. Next run python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check before a two-client Domination test. Live persistence and physical-device checks remain open.

STREAK-40 slots READY FOR REVIEW | Base 35451b1. Move the three working rewards between activation slots in Loadout. Profile v2 keeps the same key and cost order. All 63 suites passed, Studio 154/154. See docs/evidence/STREAK-40/SLOTS.md. Next run python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check before a permitted rejoin and two-player Domination test. Live storage and additional roles remain open.

Tested e3dc15f on codex/harbor-gameplay. No new assets or reward effects. See docs/evidence/STREAK-40/slots.json for gallery and active spawn parity.

2026-12-29 UI-39 READY FOR REVIEW | FPS-38 implemented in 374a1a9. Play, kit shortcut, loadout, operators, mode objectives and live combat readouts checked in canonical solo Studio. 60 suites, 8 workspace tests and 151/151 mapped scripts passed. See docs/evidence/UI-39/README.md. Next run python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check, then test sustained tablet combat, physical inputs and multiplayer. Rollback 374a1a9. No publication.

Tested implementation 1230a77, based on 374a1a9 with inherited work listed in docs/evidence/FPS-38/README.md. Phone, desktop and tablet 10-second Medium Studio samples averaged 59.8, 56.9 and 30.0 FPS. The first unfinished UI-39 gate is sustained tablet combat and human input testing. For a rollback check use git apply --reverse --check -C1 local-work/pending-patches/UI-39/owned.patch after undoing the documentation marker in isolation.

2026-12-29 FPS-38 READY FOR REVIEW | 7d7943a + inherited edits. Two-thumb fire/aim steering, mouse wheel and direct slots, LT + Y gun swap, controller prompts and adaptive Harbor materials. 60 Lune suites and 8 routing tests passed. See docs/evidence/FPS-38/README.md. Next finish UI-39, then validate physical inputs, sustained tablet performance and multiplayer. No publishing.

2026-12-29 RELEASE-DAY-36 (candidate f335e2d) | READY FOR REVIEW in Studio. Public release BLOCKED. Local rollback ef1229e. See docs/evidence/RELEASE-DAY-36/README.md for source identity, test logs, captures and release gates. Next verify the rendered social and player label changes, then obtain a separate owner decision before any private publication. First live gate is a fresh matching server with two eligible clients, rejoin and lobby return. Do not open access.

2026-12-29 GAMEFEEL-33 REVIEW READY FOR REVIEW (commit df6dab9) | Fresh review of the EffectLevels wiring in Pulse, MovementFX, FieldHUD, HudEvents, MenuApp and Screens. Fixed: SETTINGS hints named the wrong channels (flash listed hit markers, shake listed head bob); the legacy VFReducedFlash toggle overrode a valid VFReduceFlash level so an old profile stayed at Full while the row showed LOW (now the level wins, the toggle only fills in when the level is missing, and v0 migration turns the toggle into VFReduceFlash = Full); removed dead code (Shake legacy parameter, menu stepper VFReducedFlash branch, FieldHUD quiet flag). DECISIONS FEEL-PASS-33/34 and the evidence note now match the code. effectLevels.spec 61 checks; 57 suites pass; selene 0 errors; stylua clean on the six changed files; Rojo dry run same=150 after syncing 5 scripts. Studio solo Play: both SETTINGS rows step LOW-FULL-LOW-OFF-LOW with virtual clicks and the attribute follows; 0 console script errors; hints are not drawn at 1251x484 (compact layout), so the hint text is source-checked only. Rollback: docs/evidence/GAMEFEEL-33/effect-levels-review.diff.

2026-12-29 GAMEFEEL-33 FIX READY FOR REVIEW (commit 608b78b) | Reduce flash Full now removes the HUD damage flash completely. New pure EffectLevels.HitFlash (Off 1.0, Low 0.675, Full 0, legacy toggle 0) replaces the 0.35 + 0.65*flashScale floor in FieldHUD (red top line and four edge frames); only the low-health veil below 32% health remains. tests/effectLevels 60 checks pass (6 new), selene 0 errors on the three files, stylua clean, Rojo dry run same=150 after syncing EffectLevels and FieldHUD into Edit. Studio solo Play: at Full a real guard hit left all ImpactEdge frames at transparency 1.000; the Off sample was also 1.000 because a direction marker was showing (the uniform edge is skipped while a marker shows, so the Off edge value was not observed). FieldHUD is not loaded by any client script, so its frames cannot be shown in Studio; the live HUD (HudEvents via CombatHUD) already reached 0 at Full. Evidence note corrected in docs/evidence/GAMEFEEL-33/README.md (+ full-flash-check.json).

2026-12-29 HARBOR-RELAY-35 READY FOR REVIEW (commit 11b0eda) | Solo Harbor Relay test slice, no source change. Canonical solo Studio Play (Dead Harbor): lobby ZERO + ARC-7/SPARK, deploy, HUD, kit cycle H ARC-7 -> SPARK (12, 2 shots -> 10) -> EDGE knife -> ARC-7, sound objects and 0 game script errors. Solo relay won with virtual keyboard only (W/A/S/D, LeftShift, H/R, mouse clicks; fixed north heading, strafe aim): NOVA downed in 10 shots, QUAY 7.0 s, EXCHANGE 16.2 s, NORTH SHED -> "ALL RELAYS ONLINE" at 21.73 s, health 61, result overlay, automatic return to lobby at +6 s; a dead/timeout session also returned to lobby. FPS motion: walk max 18.0, sprint max 31.0 (Tactical), jump rise 7.3, reload 1.51 s, camera 1.58. TPS (V): camera 5.15, walk max 18.0, sprint max 31.0, jump rise 10.2, fire, Q, back to FPS 1.58. Clips relay-run.mp4 (30 s) and fps-tps-motion.mp4 (25 s) plus 12 stills. 57 Lune suites pass, selene 0 errors, Rojo dry run same=150; stylua flags only other authors' dirty files. Not verified: mouse-look (VirtualInput cannot rotate the locked camera), real human input, TPS shoulder offset, touch/gamepad, frame time, TIME EXPIRED banner. Next: priority 2 from docs/BACKLOG.md. See docs/evidence/HARBOR-RELAY-35/README.md.

2026-12-29 GAMEFEEL-34 READY FOR REVIEW (commit 427ecba) | Priority 1: remaining feedback. Added a damage direction indicator (server VFHitFrom/VFHitAt from bot, practice bot and PvP damage; pooled red arc with dark halo in HudEvents, bearing from HurtDirection; opacity follows Reduce flash but never hides). Tuned reload (seat camera tap on the 0.66 beat), jump/land/sprint cues (MovementFX), spawn/death/pickup cues (HudEvents signals; regeneration is not a pickup; KitDisplay resupply cue), and match start/results pop (MatchOverlay, follows Reduce camera shake). 57 Lune suites pass (baseline 56; new hurtDirection 232 checks, matchAudio 26), selene 0/0/0, stylua clean. Studio solo Play on canonical place: settings/effects session earlier, then reload tap -0.258/-0.129/0.000 deg at Off/Low/Full, real hit marker rotation matched bearing (0.0 and -14.2 vs -14.5), DeathDown at death, HarborDrop on respawn, 0 game script errors. Not observed in Studio: SpawnReady, HudPickup/Pickup triggers, live PvP pop, touch/pad, frame time. Rollback: git apply --reverse --check --ignore-space-change docs/evidence/GAMEFEEL-34/changes.diff. See docs/evidence/GAMEFEEL-34/README.md.
2026-12-29 GAMEFEEL-33 READY FOR REVIEW | Priority 0 audit and priority 1 slice. Live canonical Studio Play was audited read-only: 0 client script errors and 0 server script errors apart from the expected DataStore API-off rejection; the pre-existing asset 203785492 warning remains. Studio stayed in an active Play session (lobby menu open, 1251x484), so the new source is offline-verified only and NOT synced or run in Studio. New Reduce camera shake and Reduce flash settings (Off/Low/Full, default Low), a short self-restoring fire camera punch, and level-scaled muzzle flash, impact sparks, recoil kick, hit-marker pop, damage edge and top line, score pop, banner travel, landing dip and deploy fade. 56 Lune suites pass (baseline 55), selene 0/0/0, stylua clean, rojo build exit 0. Rollback: git apply --reverse --check --ignore-space-change docs/evidence/GAMEFEEL-33/changes.diff. See docs/evidence/GAMEFEEL-33/README.md.

2026-12-28 MOVEMENT-STANCE-27 READY FOR REVIEW | Local checkpoint 9bab373 contains evidence and the verified incremental patch. Keep the dirty src, tests and shared docs as well as the untracked local captures. Mixed build 39f8173791f0a3e0 on 73390b4. Solo Studio, two phone orientations, 49 suites and 144 matched scripts. Low/High movement averaged 47.4/44.4 FPS at 1251x484 and 14.7/17.3 at 1919x1079 before the last floor-support fix. Release blocked. See docs/evidence/MOVEMENT-STANCE-27/README.md.

2026-12-28 MOBILE-HUD-26 READY FOR REVIEW | Mixed build 5b24fccd7aac5239 on 73390b4. Solo Studio returned to canonical Edit, 144 scripts matched. Idle thumb clearance above health measured 59 px landscape, 94 portrait and 50 compact. Physical touch pending. See local-work/MOBILE-HUD-26/studio-evidence/compare.html.

RECOVERY-16 / VISUAL-UX-04 / LOBBY-RENDER-20 READY FOR REVIEW | 2026-12-28. Combined local revision 9d4f54a382cd62b0, canonical place 85291622942077, private Solo Relay and phone emulation. 46 suites passed. Harbor Low/High measured 28.9/20.6 FPS here. Two-client, physical input, persistence and asset checks remain open. Review docs/evidence/RECOVERY-16/README.md and local-work/RECOVERY-16/review.html. No release.
Local checkpoint c9e7a44 contains the isolated gallery, presentation, props and server corrections. The exact Play build includes additional shared source and tests. Keep the current workspace. The combined source delta is local-work/RECOVERY-16/combined-c9e7a44-9d4f54a382cd62b0.diff. It includes other authors. Its reverse check passed without changing files. Do not apply it to this working tree.

ART-15 READY FOR REVIEW | 2026-12-27. Source and offline model review passed 45 combined and 44 isolated Lune suites. Artwork is awaiting Studio material approval, fit and performance verification. Release gates remain open.

FRONTEND-14 / TRAVERSAL-13 / POLISH-12 READY FOR REVIEW | Implementation ea43ea2. Private Studio on a546aec with the existing local edits. The new title checks the client menu marker and server queue state, then opens the operator lobby. Dead Harbor Solo Relay completed, 3/3 links, one firearm elimination, 19.96 s with scripted controls. The phone simulator previewed eight characters and equipped NOVA. Both Space and the native touch jump climbed the Dead Harbor crate. See docs/evidence/POLISH-12. Studio denied API access. Persistence, physical inputs, peer voice, A47 and release sign-off remain open.

HUD-11 READY FOR REVIEW | Implementation 5516b19. Verified the seven updated HUD scripts in canonical Studio with inherited local edits. Five default touch controls at rest, contextual movement, one next streak target and shared camera and controls menu. Evidence in docs/evidence/HUD-11. Trial gear remains Studio-only. Private build, no release.

MOB-10 READY FOR REVIEW | Implementation 9863602. Combined private Studio build on 48bd04a. Landscape lobby, touch fire, operator facing and compact HUD verified in Solo Relay. Read docs/evidence/MOB-10/README.md before any release. Trial inventory and equipment remain Studio-only. Human multiplayer and voice, physical devices, A47 and owner release approval are open.

HUD-09 READY FOR REVIEW | Implementation 1bd1439 and the integrated local changes. Base b30733a with inherited edits. 133 mapped scripts, 39 offline suites, private Solo Relay, timed streak drill, phone simulator. See docs/evidence/HUD-09/README.md for multiplayer scope and limitations.

DH-PLAY-08 READY FOR REVIEW | Implementation c36a43e and the integrated local changes. Combined tree on 86baae4. Canonical Studio 130 scripts, 39 suites, Solo Relay 23.65 s and two-client TDM respawn. Keep five interleaved client files. See docs/evidence/DH-PLAY-08/README.md.

RECOVERY-07 READY FOR REVIEW | Implementation 86baae4. Base 1b17e83 plus the inherited local changes. Combined-tree solo Play results in docs/evidence/RECOVERY-07/README.md. Keep the interleaved camera changes intact.

RECOVERY-06 READY FOR REVIEW | Implementation 1b17e83. Base 90f1968 plus the inherited local edits. Combined-tree Studio evidence and outstanding checks in docs/evidence/RECOVERY-06/README.md. Preserve the overlapping TrainingView, Pulse and MovementFX files.

RECOVERY-05 READY FOR REVIEW | Local commit 90f1968 plus unstaged Pulse, TrainingView and MovementFX integration. Base 73e10c3 with uncommitted controls and harbor work. Tested the combined tree in solo Play. Read docs/evidence/RECOVERY-05/README.md for evidence and open gates.

RECOVERY-04 READY FOR REVIEW | Local commit 73e10c3. Tested with existing unstaged gameplay changes. Canonical working tree based on b51e496. Studio solo Play tested existing trials, responsive Gunsmith, ZERO and sights. See docs/evidence/RECOVERY-04/README.md. ECHO-05 still blocked.

ECHO-05 BLOCKED | Local commit b51e496. Canonical Edit rechecked with default device and 22 matching menu scripts. Concurrent gameplay and existing documentation changes remain uncommitted here. Studio-only motion inspector and ZERO mesh fallback tested on canonical solo Play. See docs/evidence/ECHO-05/README.md for commands, rollback ac76891 and local captures. Next check Studio upload directories and existing body delivery. Head and hair only approved as restricted images at zero cost. No authorizations for a new body, model or publication.

ONE EXPERIENCE | Source of truth is the single VANTA FRONT experience `vanta front`, PlaceId `85291622942077`, universe `10787650062`. Local PlaceId 0 review/work `.rbxl` files are leftover copies and are not the destination. Studio is in Edit on that experience. Mapped scripts match the repo (`same=117`). `save_place` reported Team Create version 157, not published; `game.PlaceVersion` still read 156 after Play. Solo Play at 873x484 on PlaceId `85291622942077` showed the LOBBY-07 PLAY, STORE, and CAREER menu, with the current olive human ZERO. **1344x756, narrow, touch, gamepad, two-client NOT RUN.** Not AAA. Not DONE. No commit, no publish.

LOBBY-07 historical local review | The earlier local merge remains in `places/LOBBY-07-review.rbxl` SHA-256 `4F36C3AC…226C`. Do not treat that file as the working place. Evidence docs/evidence/LOBBY-07.

LOBBY-06 READY FOR REVIEW | Menu type scale, margins and spacing opened on PLAY/OPERATORS/SETTINGS and the other existing pages. Local `places/LOBBY-06-review.rbxl` SHA-256 `DDD93B51…DE2F`. Reopened Play 873x484 / 573x372: nav still works, narrow PLAY SQUAD/OBJECTIVE no longer overlap, narrow OPERATORS roster and EQUIPPED stay usable. Not a finished AAA menu. ZERO still olive/flat. LOADOUT still dense. LOBBY-05 / RESCUE-01 / LOBBY-04 / LOBBY-03 / ZERO-ARM-01-work hashes preserved. 1344x756, touch, gamepad, two-client NOT RUN. Evidence docs/evidence/LOBBY-06. No commit.

LOBBY-05 READY FOR REVIEW | Mouse BACK no longer paints a gold PLAY box. Local `places/LOBBY-05-review.rbxl` SHA-256 `694B09DD…F3333`. Reopened Play 873x484 / 573x372: SETTINGS/OPERATORS BACK leave `SelectedObject` nil, PLAY underline only, darker gallery floor. ZERO still olive/flat. RESCUE-01 / LOBBY-04 / LOBBY-03 / ZERO-ARM-01-work hashes preserved. 1344x756, touch, gamepad, two-client NOT RUN. Evidence docs/evidence/LOBBY-05. No commit.

RESCUE-01 READY FOR REVIEW | Lobby recovery on local `places/RESCUE-01-review.rbxl` SHA-256 `C498A945…F906D`. Reopened Play 873x484 / 573x372: helmet clears nav, full limbs, narrow DEPLOY no longer covers ZERO, SETTINGS/OPERATORS BACK work, TPS walk and return restore the cursor. Planted `menu-idle-clip` kept. LOBBY-04 / LOBBY-03 / ZERO-ARM-01-work hashes preserved. 1344x756, touch, gamepad, two-client NOT RUN. Evidence docs/evidence/RESCUE-01. No commit.

LOBBY-04 READY FOR REVIEW | Art reset: Dead Harbor terminal gallery (`LobbyGallery`, `InteriorGallery`) with portrait camera and quiet PLAY UI. Local `places/LOBBY-04-review.rbxl` SHA-256 `2D1AC8EE…64A1D`. Before/after evidence `docs/evidence/LOBBY-04/00_before_lobby03.png` vs `01_art_only.png` and `03_lobby.png`. LOBBY-03 place/hash preserved. Crane silhouette is primitive + reused licensed mesh; ZERO placeholder unchanged. 1344×756, touch, gamepad, two-client NOT RUN. No commit.

LOBBY-03 READY FOR REVIEW | Premium lobby presentation on local `places/LOBBY-03-review.rbxl` SHA-256 `553EB0C1…4FF9`. Desktop 873x484 / capture 1746x968: helmet clears the nav, ZERO is three-quarter on the harbor, local VANTA FRONT and error302 marks render, SETTINGS/OPERATORS BACK work, and return-to-lobby releases the cursor. Narrow 693x432 and 573x372 captured. RECOVERY-02 place unchanged. 1344x756, 750x381, touch, gamepad and two-client NOT RUN. Evidence docs/evidence/LOBBY-03. No commit.

OPERATOR-02 REJECTED | Director rejected NACRE (primitive cylinder limbs, floating boot gaps, crude face, unskinned). Sketchfab ape download from the signed-in Chrome session was blocked by Chrome; do not bypass or keep hunting. Sources preserved. Lobby ZERO unchanged. Evidence docs/evidence/OPERATOR-02. No commit.

OPERATOR-01 IN PROGRESS | KINETIC visual gate failed on actual Blender renders (balloon limbs, toy eyes, crude gaiter, tiptoe/clipping). Prototypes preserved. Licensed Rocketbox Male_Adult_04 native rest validated in local Blender 5.3: authored civilian with hair, eyes, layered jacket, trousers and shoes; TGA maps relinked; idle/walk deform on the native Bip01 rig. Remaining issue: retargeted hands clip the jacket. Evidence docs/evidence/OPERATOR-01. Lobby ZERO and RECOVERY-02 place unchanged. Integration BLOCKED. No commit.

RECOVERY-02 READY FOR REVIEW | Lobby ZERO grounding on local places/RECOVERY-02-review.rbxl SHA-256 B7623C7D…9207. Play at 873x484 / capture 1746x968 shows visible soles on the harbor deck at Y=419.103, boots meeting the contact shadow, helmet below the nav, arms at the sides, and the local menu idle clip. LOADOUT, OPERATORS and SETTINGS still open. 1344x756 / 750x381, real logo, touch, gamepad and two-client NOT RUN. Live place untouched. Evidence docs/evidence/RECOVERY-02. No commit.

RECOVERY-01 REJECTED | Director review found ZERO floating in 15_verify_lobby.png: visible boots projected near y=580 while the contact oval sat near y=826. Occupancy 0.688 used GetBoundingBox, which included the transparent RootPart. Evidence docs/evidence/RECOVERY-01.

PLAY-FEEL-01 READY FOR REVIEW | Solo local Dead Harbor loop played on PlaceId 0. W no longer auto-tactical-sprints; walk is 14 until Shift. Nova uses encounter defaults 2×7 instead of 4×20. Retest: Walk / FOV 80 on W, Tactical / FOV 88 on Shift+W, clean stop, one confirmed shot, walk health 87 after first contact. Remaining: ARC-7 hit feedback, two-client. Live place untouched. Evidence docs/evidence/PLAY-FEEL-01. No commit.

ART-INTEGRATE-01 READY FOR REVIEW | Approved human ZERO 117912996699104 and curated harbor 112379228547797 inserted from owner inventory into local PlaceId 0 review place places/ART-INTEGRATE-01-lobby-review.rbxl. PLAY at 873x484 shows the olive human ZERO full body in a static pose and the curated container lane. Fallback VF_Cyber / procedural harbor remain when the parked folders are absent. Logo still uses the shield fallback. Idle clip absent. Live place untouched. Evidence docs/evidence/ART-INTEGRATE-01. No commit.

MENU-INTEGRATE-01 READY FOR REVIEW | Menu polish and lobby visual correction merged into the canonical checkout. Local PlaceId 0 review at Studio default ~873-896x484: all menu tabs, unclipped PLAY operator/footer, LOADOUT/OPERATORS after a 100% canvas fix, DEPLOY and RETURN TO LOBBY. menu.spec 252, selene 0/0/0, stylua clean, rojo exit 0. Live place untouched. Logo shield fallback, VF_Cyber shell and procedural harbor remain on the local review place. 1344x756, 750x381, touch, gamepad and two-client NOT RUN. Evidence docs/evidence/MENU-INTEGRATE-01. No commit.

CURATED-ART-01-A READY FOR REVIEW | Private import integrated into lobby 85291622942077 behind Config/LobbyEnvironment (asset 112379228547797, isolated group ReplicatedStorage.VF_CuratedHarborAssets_DEV_ONLY, runtime Workspace.VF_LobbyStage.CuratedHarbor). Map/logo/operator/fallback preserved. Desktop 1344x756 and compact 750x381 captured. Native 17.06 ms avg / 19.73 p95 vs 16.67/18.19 before; 16:9 emulated 29.92/40.25 vs 26.00/30.45. Three lobby-practice-lobby loops pass with real keyboard movement (deploy/return via VF_Menu remote, not physical buttons or two clients). Place v154, NOT PUBLISHED. Runtime blocker: EditableImage is disabled in the experience, so the logo shows the procedural shield fallback in Play; no security setting changed. Real touch/gamepad, two clients and phone performance NOT RUN. Evidence docs/evidence/CURATED-ART-01.

CURATED-ART-01 READY FOR REVIEW | Curated harbor lobby candidate rendered in Blender at 1344x756 (43,471 tris) from a few CC BY/CC0 assets; Danly operator and full container pack excluded. Roblox import BLOCKED on owner approval for an upload directory + GLB upload. Native lobby measured 16.67 ms avg / 18.19 p95 (60 FPS cap); 16:9 emulated 26.00 / 30.45. No place or source overwritten, no upload or publish. Evidence docs/evidence/CURATED-ART-01.

FREE FOR ALL mode | Added mode id `FREE FOR ALL` (last standing wins): GameModeConfig entry (teamSize=1, scoreLimit=1, timeLimit=480, killPoints=0, livesPerRound=1), ModeEngine totalAlive/last-standing finish (reason `LAST STANDING`, winner Lumen/Vanta/Draw), Armory playlist entry (FFA), MatchOverlay icon `✚` and status `LAST STANDING`. All 33 Lune suites pass, stylua clean on changed files, selene no new errors; Studio runtime NOT RUN. See docs/evidence/FFA-01. Rollback base 06e2f21.
QUALITY-01-BRAND READY FOR REVIEW | Restored the real VANTA FRONT logo in the lobby/header and loading screen by removing the experience-specific bypass that forced the procedural shield. VantaLogo now uses the owner's local pixel deck (emblem crop in small slots, full lockup where there is room), with the procedural shield only as a last-resort fallback; the studio intro keeps StudioMark. BrandAssets IDs remain 0, with no invented ID, upload or permission change. Studio captures at 1344x756 and 750x381 show the real emblem in the header; the compact layout keeps Deploy visible with no overlap. Transient intro/loading frames NOT captured; two-client, touch and device checks remain open. Place saved v150, not published. Evidence docs/evidence/QUALITY-01/README.md. Rollback: place version history.

QUALITY-01 READY FOR REVIEW | Quality recovery sprint. Baseline in Studio Play at 873x484: lobby left card ~430x730 (1.5x wide, 2.8x tall vs reference), deploy misplaced, bright flat harbor; frame times avg 21.99 ms / p95 28.51 ms / worst 34.12 ms; W start 0.061 s with residual speed 4.41 at 0.7 s after release. Source corrections: minimal briefing (map/mode/squad/objective), dedicated playlist overlay, kit plus single DEPLOY bottom-right, six reference tabs with CAREER on the rank badge, underline-only active tab, TextSize accessibility, stacked narrow layout, operator camera ~70% plus the tested LobbyPerformance idle, darker dusk/fog/wet puddles/calmer rain, and the six-mode row overflow fix. 35 suites pass, selene src 0/0/0, stylua clean, rojo build exit 0. Studio 16:9 composition, the 3x lobby-practice-lobby loop and frame times were verified; place saved v148 (not published). Multi-client, touch and device checks remain open; a clean Rojo reconnect is recommended. Evidence docs/evidence/QUALITY-01. Rollback: place version history.

MERGE-01 READY FOR REVIEW | All repo changes merged into the single VANTA FRONT place 85291622942077 (Team Create, universe 10787650062) with Rojo 7.7.1: 110 source files (24 server, 52 client, 33 shared, 1 ReplicatedFirst), owner Workspace content preserved. Saved place version 141; NOT PUBLISHED. Studio Play at 873x484: server/client boot clean, lobby/CAREER/STORE render; fixed a real playScreen parent bug (text(card,...) -> briefing). DataStore round-trip BLOCKED by Studio API access being off (fallback stayed session-only, no save); input/multiplayer/device/performance and GLB import remain open. Evidence docs/evidence/MERGE-01. Rollback: place version history.

M7-01-A READY FOR REVIEW | Profile persistence foundation. New pure ProfileSchema (versioned profile, setting/remap validation, v0 migration, idempotent match awards; 58 checks) and server ProfileStore (DataStore load/save, dirty autosave, BindToClose, failed load never overwrites). MenuService publishes and saves settings, remaps, operator, Gunsmith build and shot/hit totals; Inputs gained silent apply plus a remapped signal; MenuApp persists settings and applies saved binds; Armory starts from the saved build. All 34 Lune suites pass, selene src 0/0/0, stylua clean, rojo build exit 0. Studio DataStore round-trip, rejoin, API-off fallback and two-server checks NOT RUN (no connected Studio). Known limitation: last-write-wins across servers. Evidence docs/evidence/M7-01-A. Rollback 06e2f21 plus preserved owner edits.

VF-UI-07 READY FOR REVIEW | Lobby/Armory/marksman pass. PLAY follows the reference layout (playlist header, grid line, map preview with mode strip, Harbor/Practice, Deploy with matchmaking subtext, game-mode cards); CAREER has the rank ladder and next-rank readout; STORE has the credits wallet and planned-catalog tiles; Gunsmith has six working sockets (729 builds, old codes valid) with named options and stat deltas; ZENITH/PARALLAX preview as an original procedural marksman rifle, and ZENITH was built, exported and rendered in local Blender 5.3 (assets/art/weapons/zenith). Repaired the HEAD ModeEngine if-expression syntax error and the undefined attrs reference in RelayTraversal.spec: all 33 Lune suites pass, selene src 0/0/0, stylua clean, rojo build exit 0. Studio runtime/visual/device checks NOT RUN (no connected Studio); Blender MCP NOT CONNECTED. Evidence docs/evidence/VF-UI-07. Rollback 06e2f21 plus preserved owner edits.

MAP-10 READY FOR REVIEW | Offline rebuild tag Atlas24 (rojo build, Harbor bake, gallery bake, all Lune specs, selene 0/0/0, stylua clean) with preserved owner edits in ControlDesk, HarborHorizon, TrainingView, LobbyStage, MenuApp, Screens, MenuState, tests/menu.spec plus new CameraPolicy, camera.spec and cursors.spec; tests/inputs.spec gained Lobby13 reproduction checks (77 checks). Studio runtime, device and performance gates NOT RUN (no connected Studio session). Evidence docs/evidence/MAP-10. Scenario matrix and logs in docs/evidence/MAP-10/README.md. Rollback 06e2f21.
MAP-09 READY FOR REVIEW | Implementation b163dda, Atlas22 on codex/harbor-gameplay. Four revised arenas and a five-map comparison at docs/evidence/MAP-09/index.html. All 31 suites, Selene and StyLua passed. Open docs/ATLAS22_AGENT_HANDOFF.md and begin MAP-10 with Studio Server and three clients in places/DeadHarbor-Atlas22.rbxl. First test same-server pairing, then leave with two still playing. Use places/MapReview-Atlas22.rbxl only for visual inspection. Multiplayer, physical controls and performance remain open. Rollback e90f028.

MAP-08 + LOBBY-10 READY FOR REVIEW | Implementation ce7d896, Dock20, codex/harbor-gameplay. Local only. See docs/evidence/MAP-08/README.md for warehouse rooms and docs/evidence/LOBBY-10/README.md for stage checks and the Studio video. Play places/MapReview-Dock20.rbxl and press 5 to inspect the dock. Use places/DeadHarbor-Dock20.rbxl for the game. First unfinished gate is multiplayer and device verification. Run Server & Clients with two players, cancel and rejoin the local queue, add a third and confirm a departure leaves two playing. Test death during pause, results, Play Again and rotation. Rollback 301ea9f.

MAP-07 READY FOR REVIEW | Implementation cb8367d, Map08 on codex/harbor-gameplay. Open docs/evidence/MAP-07/index.html for five Studio captures and five Blender studies. Play places/MapReview-Map08.rbxl for the gallery, or places/DeadHarbor-Map08.rbxl for gameplay. All 31 suites, Selene and StyLua passed. Next check a two-client exit and new deployment, then 6v6 readability and low-device performance. See docs/evidence/MAP-07/README.md. Rollback 9c322f8.

PLAY-06 READY FOR REVIEW | Implementation 092559a, Response23 on codex/harbor-gameplay. Five local modes, server rotation and firearm-gated solo Harbor. 30 suites pass. Studio solo win 24.10 s on Response20. Response23 playlist replication verified, visual retest blocked at 1x1. First unfinished check is live multiplayer. Open places/DeadHarbor-Response23.rbxl alone on a graphics-capable machine and start two clients for Kill Confirmed as detailed in docs/evidence/PLAY-06/README.md. Rollback 000f7d8 predates inherited Gemini changes.

PLAY-05 READY FOR REVIEW | Response19 implementation 4c93490 on codex/harbor-gameplay. Three solo encounters, warning indicators, sight-dependent capture speed and session best. 29 suites and solo keyboard win in 33.26 s. See docs/evidence/PLAY-05/README.md. Next run the aimed and smoke routes in places/DeadHarbor-Response19.rbxl alone. Multiplayer blocked by Studio graphics memory crash, physical controls and new tester assessment open. Rollback 47721c1.

PLAY-05 IN PROGRESS | Deliverable A (Quay/NOVA alone) on local branch `codex/harbor-gameplay` from checkpoint `4798ecf`; build `Response16` SHA-256 `31F2A7AB1BA0AF109BB30CFD7E5F9EB9BA5CF3A2857C42D0E888C99CC57BBAF1`. Authored Quay route, deterministic encounter brain, server-owned LOS/burst/pause/search/fallback/PvP quiesce; KIFARU/ECHO still legacy until Deliverable B. 29 suites pass tagged and untagged, selene 0/0/0, stylua clean. Evidence `docs/evidence/PLAY-05/DELIVERABLE-A.md` and `BASELINE.md`. Studio Play, 60-90 s clip and two-client checks: `BLOCKED — awaiting owner Studio session`. Next: Deliverable B (Exchange lane-commit relocation, North Shed flank/recovery + completion cue/result, all-lane brain flip, 1->2->1 deployed verification). Rollback `4798ecf`.

PLAY-04 READY FOR REVIEW | Response10 implementation 7699925 on PLAY-03 c84ea9d. ZERO Blender clips and detailed v004 scene, shared gameplay motion curves and forward sprint control. 26 suites and local solo module run passed. See docs/evidence/PLAY-04/README.md. Open places/DeadHarbor-Response10.rbxl in Studio Edit and run tests/ResponseDuel.studio.luau. Peer animation, S22 and controller checks remain. No uploads. Rollback c84ea9d.

PLAY-03 READY FOR REVIEW | Response09 completed scripted TDM 50-4, 53 respawns. Response09b passed solo but multiplayer retry timed out waiting for both clients at 780s. Run tests/ResponseDuel.studio.luau in isolated local Response09b Edit with Studio connectivity restored. Physical phone and controller still unavailable. See docs/evidence/PLAY-03/README.md. Rollback 1d0e3b5.

PLAY-02 READY FOR REVIEW | Local Response08b implementation c2a16db from 5791fa3. Input recovery, local shot feedback, two-client 3�1 and simulated touch verified. Evidence docs/evidence/PLAY-02/README.md. Rollback 5791fa3. First open check is physical input. Run adb devices -l and verify S22 identity before an owner-authorized private device test. No public deployment. Controller, physical multitouch and higher streak tiers still open.

VF-UI-06 / PLAY-01 | READY FOR REVIEW | Local Tempo07d implementation 3d0cb07 from 18c298c. Shared lobby header, session classes, cosmetic roster, FPS default, faster handling and uninterrupted solo Harbor respawn. See docs/evidence/VF-UI-06/README.md. Rollback 18c298c. First unfinished check is input recovery on focus and respawn. Open places/DeadHarbor-Tempo07d.rbxl, Play, deploy Harbor, switch away and back during death, verify VF_Training.Enabled, movement and shots on the first live frame. Then run two-client TDM and physical touch/controller checks. VF-UI-05 acceptance and release gates remain open.

# VF-UI-05 | IN PROGRESS | 2026-12-20

VF-UI-05 IN PROGRESS | Owner-approved local Studio equipment exception. Status strip, radar, perspective, peer names and test gear. Local test builds now enable Frag/Smoke and the scorestreak triggers (300/550/850 tiers drive sweep, blackout and squad resupply); slot taps cycle Gun->Knife->Fists; kit display shows real weapon names (ARC-7/Knife/Fists); "EDIT HUD" became "EDIT KEYS"; Fists added to the perspective options; mobile map sizing unified. Offline gates pass (all Lune specs, selene 0/0/0, stylua clean). Studio verification in the built local test place NOT RUN. Rollback VisualUI04c.

VF-UI-04 READY FOR REVIEW | [Shared stance and visual comparison](evidence/VF-UI-04/README.md). Open places/DeadHarbor-VisualUI04c.rbxl and test LOW swipe, dive queue and chat overlap with two clients and touch. Rollback VisualUI03.

VF-UI-03 READY FOR REVIEW | [Combat overlays](evidence/VF-UI-03/README.md). Open places/DeadHarbor-VisualUI03.rbxl for two-client and phone contrast checks. Rollback VisualUI02b.

# VF-UI-02 | READY FOR REVIEW | 2026-12-20

Local VisualUI02b on 6dd33b9 plus concurrent uncommitted work. [Studio evidence](evidence/VF-UI-02/README.md). Review before further visual changes. No binding changes or publication.

# WP-01 audio sources (CC0) | IN PROGRESS | 2026-12-20

Eight CC0 1.0 tracks from the OpenGameArt "Dark Sci-Fi Audio Pack" stored under assets/audio/cc0 with manifest.json (SHA-256, durations) and docs/ASSET_REGISTER.csv rows. Pure source mapping src/shared/Cc0Audio.luau (menuMusic, ambience, hover, victory, gameplayBed) with audio.spec checks (265 total). Runtime stays honestly silent for these files until the owner uploads them and registers Roblox IDs; see docs/evidence/WP-01/README.md. No upload, registration or publish. Loop analysis: no seamless loops, crossfade needed for looping.

# VF-UI-01 | READY FOR REVIEW | 2026-12-20

Visual presentation pass on the existing local working tree at `6dd33b9`. PLAY mode catalog, six LOADOUT families, TDM score and scorestreak progress, final-shot review, preferred-input HUD, touch layout and controller binding reference. See [Studio and offline evidence](evidence/VF-UI-01/README.md). The private local test artifact is `places/DeadHarbor-VisualUI01d.rbxl`. Two-client, physical device and controller acceptance remain open. No publish or project save.

# In-game cursor, crosshair, and run-fire polish | VERIFIED IN STUDIO | 2026-12-20

Uncommitted working tree on `main`; Studio main place `85291622942077`; no commit, push, save or publish.

- `src/client/MouseLook.luau` hides the mouse arrow (`MouseIconEnabled = false`) while third-person or first-person gameplay holds the cursor lock. F4, text entry, alt-tab, menu, death, touch and gamepad release it and show the arrow. Delta guard and lock restore remain.
- `src/client/Pulse.luau`: center aim dot, dark-outlined ticks, bloom/movement spread, reload progress bar, scaled red hit marker, and light first-person movement bob. Crosshair stays at the viewport center and hides during reload; ADS shows the sight dot.
- `src/client/FieldHUD.luau`: red edge vignette on damage and below 32% health.
- Studio Play at 873x484 on Dead Harbor with real OS input: TPS idle and run had icon=false, LockCenter and centered crosshair. Shift+W+left click stayed Tactical, moved 55,57.75 -> 55,39.25 and spent ammo 24 -> 19. Reload bar showed 0.30 fill and returned ammo 24. V FPS hip/ADS switched crosshair to sight dot. F4 open icon=true/Default, closed icon=false/LockCenter. Text focus icon=true then release icon=false/LockCenter. Alt-tab blur icon=true then return icon=false/LockCenter. Low-health veil 0.91 -> restored 1.00. Hit marker visible with scale 1.16. No new client errors in Studio output.
- Aiming with right-click still uses `Focus` speed by design; hip-fire while sprinting works. Offline gate: selene 0/0/0, stylua clean, all 24 specs pass, Studio sync 85 same. NOT RUN: touch/mobile, gamepad, two-client, physical device, publish.

# Desktop mouse-look | VERIFIED IN STUDIO | 2026-12-19

Uncommitted working tree on `main`. Main place `85291622942077` in Edit after solo Play. No commit, push, save or publish.

- `src/client/MouseLook.luau` + `TrainingView.luau`: desktop third-person gameplay locks the cursor center, native mouse look turns the camera, and the operator root yaw follows the camera without right-click. F2 menu, F4 settings, death/lobby, text entry and window focus loss release the cursor and restore rotation mode; first person keeps native lock.
- `ControlMath.heading` pure helper (controls spec 92 checks). `TrainingSession` Facing reports apply directly on the 0.09 s rate limit for fast remote turns.
- Offline gate: selene 0/0/0, stylua clean, 24 specs pass, rojo build exit 0.
- Studio solo Dead Harbor with real mouse input: 160 px right turned camera and root 0 -> -40° together; 90 px down changed pitch -2.2 -> -17.6°; F4 settings and F2 lobby freed the cursor, blocked camera turn, accepted real cursor clicks and re-locked on return to gameplay.
- NOT RUN: two-client remote facing, FPS V-toggle re-entry, gamepad/touch, physical device, publish.

# AAA polish pass 3 | IN PROGRESS | 2026-12-19

Latest implementation commit `9000362` on `main` (not pushed). Studio `vanta front` 85291622942077 synced (82 mapped scripts same). No publish/save.

- ARC-7 (P0 #2 partial): procedural equip/aim/reload/inspect viewmodel state machine in `Pulse.luau`/`WeaponFeel.luau`; rebuilt FPS hands; server ammo/cadence authority unchanged. Weapon spec 692. Studio visual NOT RUN.
- Audio (P0 #3 partial): `AudioMixer.luau` + `GameAudio.luau` buses, 24 original synthesized WAVs under `assets/audio/weapons/` (manifest + SHA-256). All IDs are 0 so runtime is honestly silent until owner upload/registers IDs. Audio spec 114. Studio smoke: no VF_* Sound instances created.
- Performance (P1): Harbor one-loop solvers with distance-tiered cadence, minimap lens cull, glint 24 Hz throttle, storm lights/rain gated on menu/Low, server tracer/RaycastParams reuse. HarborQuality 111 checks. Post-pass Studio frame measurement NOT RUN (baseline 27.32 ms avg / p95 40.13 ms).
- Movement (P0 #5 partial): facing yaw + horizontal teleport-scale position correction in `TrainingSession.luau` via `MovementReconcile.luau` (latency tolerance, fail-closed). 44 checks. No client position-report channel.
- Match loop (P0 #4 partial): `MatchRules.luau`/`MatchService.luau` minimal server-authoritative TDM (Lumen/Vanta, countdown/active/results, score limit/time). 42 checks. Studio smoke: phase Active, clock ticking, scores 0/0.
- Still OPEN: score/kill wiring + match HUD, position reconciliation beyond horizontal cap, ARC-7/audio Studio verification, M1-02-C physical input.

# DH-03 | READY FOR REVIEW | 2026-12-19

Tested implementation `e03a922`. Working tree clean after the local implementation commit.

Main VANTA FRONT only. [Two solo runs](evidence/DH-03/README.md) completed in Studio. The changed sources match Edit. Last confirmed save 83 predates DH-03. No publish. Rollback base 7d5b2a8. Keep Studio-only work.

Next check compact HUD clearance with Roblox controls visible in main place 85291622942077. Run Studio Play with PreviewMap DeadHarbor, deploy and compare Quay to the reset capture. Repeat with two clients. M1-02-C physical input remains open. Offline reproduction uses a fresh tag in place of MainCheckDH03b.

# MAIN-01 and DH-02 | READY FOR REVIEW | 2026-12-19

Implementation `ff94f95` on main. Review [Studio evidence](evidence/DH-02/README.md).

Use the original VANTA FRONT place 85291622942077, universe 10787650062, for ongoing development. Roblox Studio confirmed Team Create save version 83. No publish or audience change. All 73 game sources matched Edit. Keep the PROPOSED art separate from final approval.

Dead Harbor and Foundry share one project. The Edit view retains the original Foundry. Press Play and Deploy for Dead Harbor. To change maps, stop Play and set the PreviewMap attribute of ServerStorage.VF_Maps to TrainingFacility or DeadHarbor. Restart Play. The server stages the selected map in the simulation only. No separate experience or local place is required.

Both maps deployed in the main Studio session. KIFARU and ECHO passed return fire, damage, down credit and respawn checks. See docs/evidence/DH-02. Next check the occasional compact minimap overlap and full relay traversal in this same place. M1-02-C still needs physical input evidence. No multiplayer or device acceptance yet. Git rollback base 55eeb85. Preserve Studio-only changes when rolling back. The following entries are historical.

# AAA polish pass 2 | 2026-12-19

Follow-up to the `895adf9` checkpoint. Offline gate: 18 Lune specs pass, selene 0/0/0, stylua clean.

- Aim validation (P0): the client sends its camera look direction with each shot; the server rejects requests outside an 18 deg shot cone (spread/parallax tolerant) or an 80 deg view cone around the head facing before consuming cadence or ammo. Pure `WeaponFeel.AimWithinCone` has 11 checks (weapon spec 597). Studio verified in Dead Harbor: normal shots decremented `VFCharge` 24 -> 22 -> 20, an off-cone `FireServer` left it at 22. No client damage authority added.
- Accessibility (P1): `VFTextScale` (100/115/130%) and `VFColorblind` session settings in SETTINGS, `MenuTheme.TextSize`/`StatusColor` helpers, 15 pure checks (menu spec 169). Studio visual verification of the new rows is still manual; synthetic clicks and direct attribute writes do not drive the menu rebuild.

# AAA polish pass | 2026-12-19

Working tree on `main` at `2857a5a` (another session's DH-03/MAIN-01 commits) plus this pass's uncommitted work. Offline gate: 18 Lune specs pass, `selene src tests` 0/0/0, `stylua --check src tests` exit 0. Studio `vanta front` 85291622942077 verified for the items below; device, multiplayer, S22 and 750x381 checks remain NOT RUN. No Roblox publish or upload in this pass.

- Camera (M1-04-E/CAM1): recoil no longer rotates the camera. Measured old 5-shot burst 4.12 -> 77.35 deg stuck, fixed build 0.00 deg drift at a fixed aim. Weapon kick, flash, tracer and bloom still carry feedback. Evidence `docs/evidence/M1-04-E/camera-recoil-fix-2026-12-19.md`.
- Menu: CoD-style rank badge (procedural emblem, level, rank name, XP bar, responsive detail) in the header; HUD launcher hidden while the menu is open; SETTINGS steppers fixed; STORE empty state composed; touch `MENU` button and gamepad `Start` reopen the lobby; return-to-menu on death verified. LOADOUT redesigned with real weapon data, spec tiles, slot cards and locked Gunsmith modules.
- Map selection (MENU/MAP): PLAY now lists the server map pool with honest states (ACTIVE / STAGED / PLANNED). Single active map per server is a documented limitation (ADR-021); reaching Training Facility still needs a Play restart with `PreviewMap = TrainingFacility`.
- Dead Harbor polishing: low-graphics and reduced-motion gates, weather transitions, four-edge quay rails, relay signage, bay lamps, spawn framing, opponent double-attach fix. Evidence `docs/evidence/DH-POLISH/README.md`.
- Movement: BO6-inspired feel tuning (turn/brake/air/slide response, buffer, slide-cancel), buffered evade on landing, landing dip. `MOVEMENT_SYSTEM.md` updated.
- AAA gap plan: `docs/AAA_GAP_TRACKER.md` (P0/P1/P2) from a full spec audit. Measured Dead Harbor desktop Studio Play pacing: avg 27.32 ms, p95 40.13 ms, worst 61.75 ms (P1 performance gap).
- Branding: error302 intro rebuilt from the local concept art; VANTA logo fallback rebuilt toward concept 02 with an icon-only crop for small slots.

# Offline hardening pass | 2026-12-19

Implementation commit `1fbf468` on `main` (rollback point `9c50811`; earlier same-day checkpoints `81823dd`/`aa90ad4` preserved in-progress Codex edits, `3ca5063` verified A-02 offline). No Roblox Studio session was connected in this pass, so every runtime, visual, device and multiplayer check is NOT RUN and no status below is DONE without prior Studio evidence. No Roblox save, publish, upload, push or release action.

- DH-02 IN PROGRESS (offline). Roster kits `HarborKit`, storm/apron/horizon framing and lantern reflections `HarborReflections` remain unplayed. Pure `src/client/HarborMath.luau` now holds `swing`, two-bone `leg` and wet-deck `mirror`; `HarborOpponents.client.luau` and `HarborReflections.luau` call it. Three latent NaN/robustness paths fixed (pole parallel to leg axis, zero-length reach, unnormalized swing, negative height sum). `tests/HarborMath.spec.luau` adds 369 checks. Artifacts: `places/DeadHarbor-DH02c.rbxl` (SHA-256 `D53B5A72…D692B1`) and `places/Roster-DH02c.rbxl` (`B7E545AE…AA03`); DH02b artifacts preserved. `places/DH02c.rbxl` is byte-identical to `places/DH02b.rbxl` (`8E893198…E8D85`). See docs/evidence/DH-02.
- MENU-07 and MENU-08 IN PROGRESS (static audit only). Fixed 8 defects in the menu stack: repeatable startup Retry with dismiss guard, shared `MenuTheme.Timeout` (`Startup = 14`, `Deploy = 8`) used by Startup/DeployScreen/MenuApp, failure-state render freeze, hidden Retry/Return `Selectable` state, keyboard Return on operator cards via `Components.Bind`, weak-key handler cache, deploy fade cancellation guard, and `script.Destroying` teardown that closes the menu and restores camera/character/Inputs. Menu spec 89 -> 108 checks. Selene dead-code cleanup in menu/replicatedFirst files. See docs/evidence/MENU-08/audit-2026-12-19.md and docs/evidence/MENU-07/README.md.
- A-01 stays READY FOR REVIEW; A-02 / A-02-B stay PROPOSED. `tests/check_zero_v002.py` now parses each FBX binary (embedded 512x512 atlas byte identity and single occurrence, UV tile insets, bone and anchor node names, no animation). All five v002 files match `manifest_v002.json` and `a02_blender.json`; `validate_asset.py` reports 6 checks, 0 errors. Plain Blender `DiffuseColor` is dropped by the Studio 3D Importer (A-01 evidence); v002's color route is the textured-UV atlas, unconfirmed until a Studio preview screenshot. See docs/evidence/A-02/offline-verification-2026-12-19.md.
- Harbor test/support `assert` calls gained explicit messages: `selene src tests` now exits 0 with 0 errors, 0 warnings, 0 parse errors.
- Offline gate: all 14 Lune specs exit 0 (bootstrap 22, config 32, controls 71, HarborMap output pass, HarborMath 369, HarborOpponents 3x901 patrol samples, HarborRelay pass, inputs 10, menu 108, momentum 9, motion 61, practice 10, weapon 586, zero 20); `stylua --check src tests` exit 0; `rojo build default.project.json` exit 0; `python tests/check_zero_v002.py`, `check_zero_manifest.py`, `scripts/art/validate_asset.py assets/art/operators/op_zero/manifest_v002.json` all exit 0; `luau-lsp analyze` on changed shared modules exit 0 (5 pre-existing type errors in `tests/menu.spec.luau` unchanged).
- First unfinished core ticket remains M1-02-C (physical Shift focus-loss and touch slide-to-C checks). Controller, S22 thermals, multiplayer, frame pacing and every MENU/DH Studio visual check stay open. M2 remains gated on M1-06.
- Exact next step: reconnect Studio, open `places/DeadHarbor-DH02c.rbxl`, press Play and Deploy; watch NOVA/KIFARU/ECHO patrol and the wet deck (hide on Low graphics and F2 lobby). Then open `places/Roster-DH02c.rbxl`, press Play, Deploy manually, leave controls untouched, and capture `[DEV_ONLY] ROSTER` KIFARU/ECHO `result=PASS` into docs/evidence/DH-02. Then run the 8-step MENU-07 checklist in docs/evidence/MENU-07/README.md, then the A-02 v002 3D Importer preview in private place 125122094923832 (preserve unsaved work, no publish).

# Dead Harbor local playtest

Implementation checkpoint `f499b4f` plus the six mixed menu and startup edits listed in HANDOFF. DH01g passed local Play for lobby framing, deployment, firing and receiving damage. The chat hint briefly covers the map and the quay lights appeared late.

DH-01 READY FOR REVIEW | 2026-12-19. Local Studio only. DH01g follows the DH01f combat test. PROPOSED ZERO kit, provisional concept 02 logo, three roster patrols and a 90 second relay. NOVA returned fire, took five hits, awarded one down and respawned. KIFARU and ECHO live combat, multiplayer, S22 and full traversal are pending. See docs/evidence/DH-01.

Open places/DeadHarbor-DH01g.rbxl in Studio. Press Play and Deploy. Test EXCHANGE and NORTH SHED against KIFARU and ECHO. Confirm that F2 removes the player from combat. First physical input gate remains M1-02-C. Rollback base d967e14. No shared save, upload or publish.

# MENU experience and movement/fire pass | 2026-12-19

MENU-01..06 READY FOR REVIEW, MENU-07 IN PROGRESS, MENU-08 IN PROGRESS. M1-05-J and WP-00-F READY FOR REVIEW. This pass preserved the uncommitted DH-01 / M1-04-H owner work and added the lobby experience on top of it. No Studio session was reachable, so every runtime/visual/device check is NOT RUN and nothing here is DONE. Implementation commit `5cd6be7` on `main`; pushed to `origin/main` by owner request. Rollback point `ef03417`. No Roblox save, publish, upload or release.

Offline gate: 12 Lune specs, 905 checks (menu 84, weapon 586, motion 61, controls 71, inputs 10, zero 20, bootstrap 22, config 32, practice 10, momentum 9, plus HarborRelay pass and HarborMap output). StyLua check, Selene (0 errors), luau-lsp on new shared modules and `rojo build default.project.json` all pass. See docs/MENU_EXPERIENCE.md and docs/evidence/MENU-01, docs/evidence/MENU-07.

Open gates unchanged: M1-02-C physical input, A-02 owner review, S22 thermals, multiplayer and controller tests. M2 remains gated on M1-06. Lobby uses procedural placeholders; BrandAssets IDs are 0; audio WAVs are source-only. NEXT: open the build in Studio Play, follow the 8-step checklist in docs/evidence/MENU-07/README.md, capture before/after evidence, then set MENU-07/MENU-08 status.

# Harbor training study and ARC-7 alignment

Local implementation 98da00e. No unrelated working tree changes.

M1-04-H READY FOR REVIEW | 2026-12-18. Local Foundry harbor study with PROPOSED ZERO gear. Desktop and iPhone 17 Pro simulation passed scripted equip recovery and optical alignment at 45/55/65 degrees. Two confirmed feedback hits and a five-hit bot down with respawn passed in solo Play. 220 offline checks passed. See docs/evidence/M1-04-H.

Local build places/Vanta-Studio-M1-04-H-r4.rbxl. Rollback 72a5d0e. No push or publish. M1-02-C is first unfinished. Open the local build in Studio Play. Hold Shift, switch windows, release outside and return. Then switch from touch slide to held C within 0.62 s. Check both finger release orders. See docs/evidence/M1-02-C. Controller, S22, multiplayer and mantle recovery remain open. A-02 needs the private Studio session and owner reference selection. A-01 rendered colors remain OPEN.

## Previous checkpoint

### ARC-7 recovery and ZERO measurement correction

Local implementation 08c0c18. No push or publish.

M1-04-G READY FOR REVIEW | ARC-7 now suppresses local shots during mantle and requests held Aim once after mantle or equip. 71 controls checks passed. Local Studio solo at 873 × 524 showed one aim layer and less than 0.001 px sight error at 45/55/65 degrees using scripted first-person rendering. See docs/evidence/M1-04-G. Rollback 246500a. M1-02-C remains first unfinished. Next run the Shift focus-loss and touch-to-C checks, then verify held Aim recovery against the server and repeat projection in notched landscape.

A-02 correction | Both v001 meshes match calibrated extents. The earlier comparison used pivot coordinates. Verify signed axes, grips and skinning before approval. See docs/evidence/A-02/axis_diagnosis.md. ZERO remains PROPOSED.

# GitHub sync checkpoint | 9cac6af | 2026-12-18

Owner authorized pushing to `error302/vanta-front`. Implementation commit `9cac6af` captured all pending source, art, scripts and evidence; working tree clean. `.gitignore` excludes `__pycache__/` and `*.pyc`. No Roblox save/publish/release. Gates unchanged: M1-02-C focus-loss/mixed-input checks NOT RUN (MCP cannot synthesize InputAction events); A-02 needs private place 125122094923832; A-00-B offline audit PASS; A-02-B Blender checks PASS with Studio preview open.

# Studio checkpoint | f362294 | 2026-12-18

Connected place 85291622942077 returned to Edit. `Inputs` was stale at `06f8ebd`; owner approved syncing only that script to HEAD (`1915d9dd`, 7,709 bytes) via `28fc82e` and `f362294`. Running client copy verified at the same hash after Play restart; uncommitted Pulse/ControlMath/TrainingView work untouched. MCP keyboard injection cannot synthesize InputAction events, so M1-02-C focus-loss/mixed-input checks remain NOT RUN. No save/publish/push. Next: owner-run manual window-switch and slide-to-C checks in this window; A-02 still needs private place 125122094923832.

# A-47 resume drill | 17e0af5 | 2026-12-18

Offline recovery PASS: `main` at `6543bd7`, 217 pure checks, selene/stylua clean, Rojo build hash `7F25049B…`, A-02-B Python checks green. Commit `17e0af5` holds only the StyLua fix and `docs/evidence/A-47/resume-drill.md`. A-02-B READY FOR REVIEW (offline checks pass, Studio import BLOCKED). Commit `dec8594` records A-00-B offline AuditPreview PASS (17 mesh bounds ≤2.4e-7 studs, 15 joints) and the A-02 v001 axis diagnosis (source identity transforms, identical FBX props → Studio-side issue). A-02 IN PROGRESS and M1-02-C remain BLOCKED on a connected Studio (no instances detected). All pre-existing uncommitted work preserved. Next: reconnect private place 125122094923832, read both v001 model CFrames, then run the A-02-B 3D Importer preview. No save/publish/push.

# ZERO A-02 review

A-02 IN PROGRESS · PROPOSED · 2026-12-18 Studio check. Existing v001 ZERO body and FPS arms were found in private place 125122094923832 and measured through the Studio MCP bridge. Body is upright at 1.798 studs with 16 Bones and atlas TextureID. Arms have seven Bones and atlas TextureID, and their mesh dimensions match the A-01 axis map. Blender empty grip anchors were not Studio Attachments. No animation clip or Play deformation test. Bridge disconnected before an isolated screenshot could be saved. No save or publish call in this pass. v002 remains Blender-only. See docs/evidence/A-02/README.md.

A-02-B implementation 7b560ca. Manifest hash normalized in follow-up. PROPOSED. Shared checkout contains separate uncommitted calibration, production bible, v001, M1 and documentation changes. Do not reset or sync over them.

2026-12-18 · A-02-B READY FOR REVIEW · PROPOSED. Bound ZERO v002 and dedicated FPS arms use the measured A-01 mapping and S=1.0. Blender only. Run python tests/check_zero_v002.py and read docs/evidence/A-02/v002/README.md before Studio work. Inspect local 3D Importer preview in an isolated place, preserving the unsaved private editor. Verify 1.80-stud fit, texture colors, bones and anchors. No approval, upload, gameplay replacement or publishing. Owner identity review and M1-02 hardware checks remain open. Rollback f3d69a9 plus preserved v001 and A-01 measurements.

# Reticle verification pending

A-01 READY FOR REVIEW | 2026-12-18. Studio measurement done in private test place 125122094923832 (Studio 0.751.0.7511587, Edit, unsaved, not published). Model asset 86247066234035 inserted in Workspace.A01_Calibration_Test. S = 1.0 stud per Blender unit; cube 1×1×1 matches a 1×1×1 Studio Part; dummy 1.8 studs; axis map Blender +X→Studio −X, +Y→+Z, +Z→+Y up, front −Y→−Z, not mirrored; pivot at Blender world origin with transparent RootPart; bones CalRoot→CalJoint1→CalJoint2 keep rest offsets. Model upload drops Action and plain colors. Studio built-in 3D Importer test (2026-12-18, same unsaved place): Action PASS as local KeyframeSequence `Scene` in ServerStorage.RBX_ANIMSAVES (31 keyframes, Loop true, Priority Action, CalJoint2 90° at 0.5 s); scale/axes/bones match. Plain colors still grey; textured test FBX variant with UVs assigns 6 Approved image TextureIDs, but rendered color is PENDING visual check. Material color stays OPEN. studioMeasured filled in assets/art/_shared/import_calibration.json. See docs/evidence/A-01/studio_3d_importer_test.json. Blender half unchanged: 5.3.0 headless, cube 1.0, dummy 1.80, +X/+Y/+Z on reimport. M1-04-F remains READY FOR REVIEW. Next: owner review of A-01 limits, then A-02.

M1-04-F READY FOR REVIEW | cd121e7 plus uncommitted changes. E screenshots and exact tested.patch in docs/evidence/M1-04-E. Studio Edit 125122094923832 may retain temporary E source. Automatic approval review disconnected before restore, lint recheck and commit. First compare the three scripts against E and restore only matching temporary changes to cd121e7. Then open places/Vanta-Studio-M1-04-F.rbxl locally. See docs/evidence/M1-04-F. F has 217 local checks, Studio alignment pending.

# Quality benchmark checkpoint

M1-04-E READY FOR REVIEW | rollback cd121e7. Read VANTA_FRONT_OPERATOR_MAP_AND_ANIMATION_BIBLE.md and docs/ART_LOCKS.md. A-00 and WP-00 incomplete. First core gap M1-02 focus loss. M1-04-F next. Studio stopped in Edit after testing temporary scripts. Check docs/evidence/M1-04-E before sync. Do not publish. Keep S22 idle.

# Controls checkpoint | 808064a

M1-02-C READY FOR REVIEW | Fixed stale touch slide cancellation across devices. 206 local checks, 10 simulated in Studio. First unfinished M1-02. Rollback 06f8ebd. Next verify Shift focus loss and mixed input in isolated Play per docs/evidence/M1-02-C. Private build unchanged. S22 thermal hold remains.

# S22 private test checkpoint

M1-05-I | 2026-12-17 | Private upload verified, S22 run BLOCKED. Build e041d9a at 8afb3ec. Studio File > Publish > Me, Team Create off, Next. Open Cloud GET /cloud/v2/universes/10789359474 returned 200 PRIVATE, mobileEnabled true, root place 125122094923832 (VANTA FRONT - S22 Test). Original 85291622942077 untouched. adb get-state, shell getprop ro.product.model, shell pm list packages com.roblox.client, shell dumpsys thermalservice and shell dumpsys battery confirmed SM-S901U, Roblox installed, thermal status 4 and battery 49.4 C. No phone launch. After cooling run adb shell dumpsys thermalservice and adb shell dumpsys battery before testing. Wait for normal thermals. Verify owner join, meshes, timing and A02-A08 in the new place only. M1-02 first unfinished. Local rollback 84a4fe1 does not undo upload.

# Project state — 2026-12-16
main | M0 DONE | M1 IN PROGRESS | M1-01 DONE | M1-03-B READY FOR REVIEW | M1-02 session remap READY FOR REVIEW | Practice bot READY FOR REVIEW

2026-12-16 DEV_ONLY practice bot READY FOR REVIEW in place 85291622942077. Server PracticeBot moves along the training lane, has a 100 health billboard, takes 20 damage per Pulse hit, goes down after 5 hits, respawns after 3 s, and fires 8-damage neon shots every 1.35 s at the nearest living player. Studio Play verified movement, tracer/flash output, player health loss, 5-hit destruction, respawn and lane bounds. 125 pure checks pass; Selene, StyLua and Rojo build pass. See docs/evidence/practice-bot. Implementation commit `02cc2fc`. No save, publish or push.

2026-12-16 M1-02 session remap screen READY FOR REVIEW. ControlDesk KEYS tab remaps 11 primary bindings with conflict/reserved feedback, Apply, Cancel snapshot restore and Reset; Inputs adds current/snapshot/restore/reset. Studio Play verified View V->Y controls camera and old V is inert; Escape bug removed; defaults restored. Implementation 1c22819 (baseline afdb378). 115 pure checks pass. Open: touch row tap, physical controller, full action single-fire matrix. See docs/evidence/M1-02.

2026-12-16 M1-03-B READY FOR REVIEW in place 85291622942077. Studio Play verified camera panel Apply/Cancel/Reset, menu freeze, HUD editor, touch sensitivity 25%/200%, compact 480x270 layout after FISTS/RUN fix, landing dip with reduced motion ON/OFF. 115 pure checks pass. Focus drag ratio unmeasured under simulated input. See docs/evidence/M1-03-B. No save, publish or push.

# Project state — 2026-12-15
main | M0 DONE | M1 IN PROGRESS | M1-01 DONE | Next M1-02
Vanta front 85291622942077 / universe 10787650062. Source base b1973a5. Studio Play and live sync verified. See docs/evidence/M1-01/README.md and HANDOFF.md. No publication. Remote CI, physical and multiplayer checks pending. Six implemented feature flags default false. Title clearance and final logo pending. KSh 0 recurring budget.

| ID | Status | Evidence / last tested build |
|---|---|---|
| M0 | DONE | M0-01 through M0-04 and M1-01 sync evidence |
| M1 | IN PROGRESS | docs/evidence/M1-01 |
| M2 | NOT STARTED | none |
| M3 | NOT STARTED | none |
| M4 | NOT STARTED | none |
| M5 | NOT STARTED | none |
| M6 | NOT STARTED | none |
| M7 | NOT STARTED | none |
| M8 | NOT STARTED | none |
| M9 | DEFERRED | post-release |
M1-02 IN PROGRESS. M1-01 commit cee518e. Only use the existing vanta front Studio place 85291622942077, no additional windows or local places. Current Studio version 7 at test. Next run Play there and check V twice then Q, held input cancellation and remap in same client VM. See docs/evidence/M1-02. Rollback cee518e requires removing only generated VFPreview model after backup.
M1-02 and M1-03 partial, 2026-12-15. Only vanta front 85291622942077, Edit after solo Play. See docs/evidence/M1-02 and M1-03. Rollback 8c070bc. Next run Play in that window with tests/studio/Probe.client.luau temporarily under StarterPlayerScripts as VF_TestOnly. Hold C then change window focus and enter text, verify one release and no repeats, then remove probe. Physical controller, touch layout editing, multi-touch and multiplayer remain open. No explicit cloud save or publish.
Latest tested commit 4043c93. Text and window focus cancellation PASS on foreground retest, probe removed. Supersedes earlier focus step. Next M1-02 extend action mapping beyond five training actions and test remapping on the same Studio client. M1-03 physical controls and HUD editor pending.
M1-04/05 partial. See docs/evidence/M1-05. Original owner Studio only. Rollback 57a72ee and isolate only generated VF_Foundry after backup. First unfinished M1-02. Next Play in place 85291622942077, verify focus and Ctrl remap with updated Pulse action, then test mobile simultaneous run and slide input. No rated performance or release readiness.
323225f main tested range baseline. Operator experiment in progress. Read docs/HANDOFF.md first.
Latest implementation 3cea14f on main. ZERO study READY FOR REVIEW. Solo test passed, Studio Edit, no publish. Rollback 323225f. Next see docs/HANDOFF.md.
M4-01-A local art READY FOR REVIEW, import BLOCKED. Single-place Studio Edit preview installed under ServerStorage.VF_CyberInspection, cleared from Workspace. Last playable code remains 3cea14f. Read docs/evidence/M4-01 before further art work.
Local M4-01-A art and Edit verification checkpoint b096e5a.
2026-12-15 | Studio Play verified Cyber District imported art and traversal prototype. M1-06 early study READY FOR REVIEW. Full gates pending. See docs/evidence/M1-06.
Studio tested implementation f3bf832.
M1-03-A READY FOR REVIEW. Updated touch zones, slide release and sideways evade. See docs/evidence/M1-03-A. Physical input gates remain open.
M1-03-A tested implementation 241ad59.
M1-04-B READY FOR REVIEW. Sprint in any direction, independent camera-facing presentation. X / R1 dives, Z / L1 rolls. Split mobile buttons. See docs/evidence/M1-04-B.
M1-04-B tested implementation 4243802.
M1-04-C READY FOR REVIEW in 85291622942077. See docs/evidence/M1-04-C. Local ZERO presentation only. Physical touch, multiplayer and stair edges remain open.
M1-04-C tested implementation 6c568a8.
M1-04-D READY FOR REVIEW. Local pose blending, live bearings, compact HUD. See docs/evidence/M1-04-D. M1 remains open.
M1-04-D tested implementation f373e42.
M1-03-B BLOCKED ON STUDIO PLAY. Session camera sensitivity, HUD layout editor and landing transitions in ControlDesk, ControlMath, TrainingTouch, TrainingView and Footwork. 115 pure checks, Selene, StyLua and Rojo build pass. Studio MCP has no connected peer; place 85291622942077 not verified and Play NOT RUN. Rollback 9414c66. Next: reconnect Studio MCP in that existing window, verify/sync scripts, then run docs/evidence/M1-03-B. No save, publish or push.
M1-03-B source implementation b049528. Studio Play pending.
M1-05-B READY FOR REVIEW. Rojo verified with 31 matching sources in the original Studio place. 134 checks passed. Motion lab and camera settings in MOVEMENT_SYSTEM.md.
M1-05-B tested implementation f208280.
M1-05-C READY FOR REVIEW | ZERO sprint, slide, dive and prone blending. 149 checks and Studio solo. See docs/evidence/M1-05-C.
M1-05-C tested implementation 94fceb5.
M1-05-D READY FOR REVIEW | Two-client ZERO creation verified. Moving peer signoff pending. Touch and server stand-in tested. See docs/evidence/M1-05-D.
M1-05-D implementation 0ff8646. Partial multiplayer verification.
M1-05-E READY FOR REVIEW | Two-client Studio observer verified sprint, slide, dive and prone twice. Frame gaps up to 117 ms. See docs/evidence/M1-05-E.
M1-05-E tested implementation 6822f4a.
M1-05-F READY FOR REVIEW | Dynamic stick, stance feedback and training HUD. 175 checks. See docs/evidence/M1-05-F.
M1-05-F implementation c985b62.
M1-02-B READY FOR REVIEW | ControlDesk two-column bindings and cross-tab rollback. Studio solo verified 11 remapped press/release pairs and reset. Physical input and old mouse suppression open. See docs/evidence/M1-02-B.
M1-02-B tested implementation ffbdcde. Two clients loaded 11 bindings each and passed observer regression. 107 ms gaps remain. Edit clean of test scripts, 34 sources matched.
M1-05-G and M1-06-B READY FOR REVIEW. Timing reports, HUD top inset, hold/toggle, simulated Touch capture and desktop old mouse checks in docs/evidence/M1-05-G and docs/evidence/M1-06-B. 186 pure checks. Hardware and frame pacing gates open. First incomplete M1-02. M2-01 depends on M1-06.
Combined build multiplayer retry passed after one incomplete report. Observer median 98.70 ms, p95 125.50 ms. No stable performance win verified. See docs/evidence/M1-05-G.
M1-05-G and M1-06-B tested implementation 764d3bd. Local checkpoint, no other dirty files.
M4-02-A ZERO synthetic study READY FOR REVIEW. M1-05-H BLOCKED after low virtual memory and unexpected host restart. 186 pure checks and solo shell verified. Multiplayer and physical input gates open. M2-01 NOT STARTED. See docs/evidence/M1-05-H.
Implementation dcf64fc. Local verification only. Multiplayer interrupted. Recovery files outside Git. No uncommitted source changes.
M1-05-I READY FOR REVIEW. Original place recovered in Edit, two stale test scripts removed. Single-client mixed pose median 1.45 to 0.70 ms, no stable whole-frame win. 196 checks. Device candidate local only. Severe phone throttling, no Roblox app. M1 hardware and multiplayer gates remain open. See docs/evidence/M1-05-I.
M1-05-I tested implementation 86bf3fd. Local files only, device and multiplayer signoff pending.
M1-05-I private S22 test authorized by owner after initial checkpoint. Roblox Studio Open Cloud create returned HTTP 403, MCP token unsupported. No experience created or uploaded. No audience changes. Studio original remains in Edit. No desktop UI controller available for File > Publish to Roblox. Use places/Vanta-S22-private-M1-05-I.rbxl as a NEW personal private experience with phone support. Never overwrite original. Recheck phone thermals before testing. Latest USB read status 3, battery 43.1 C. Roblox app missing.
M1-05-I timing build supersedes earlier candidate. Run lune run tests/BuildDeviceCandidate.luau timing (new tag for repeats). Local places/Vanta-S22-private-timing.rbxl SHA256 1CA0C1BB538426CA43365CBD6B957A5AE8452842B97C4BE6883355566829EF1E. 36 scripts including DeviceTiming, 16 mesh references. Two Studio Play runs 750x381, ZERO solid, touch controls, no client errors, 5 s samples after 3 s warmup. First 291 frames, 58 fps, p50 16.9 p95 21.0 ms. Second 297 frames, 59 fps p50 17.4 p95 19.2 ms with temporary Play health increase. Studio only. Stopped to local Edit. Physical phone disconnected. Next use File > Publish on this candidate only as new personal private game, keep original unchanged. Verify owner-only admission and asset loading after upload.
Timing implementation e041d9a. Studio verified, local only.
