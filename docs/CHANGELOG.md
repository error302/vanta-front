GITHUB-77 READY FOR REVIEW | 4ae3f39 integrates FRAME-71 and peer contributions on codex/harbor-gameplay. Runtime 0485422d92dc includes 202 tracked scripts plus three ignored EchoLocal preview scripts. Baseline 73 landscape runs, Rojo build and 22 cutout checks passed. Five client files differ from the FRAME-71 Studio snapshot. No new Play verification. Next check canonical Edit parity for ControlDesk, Inputs, RelayDisplay, TrainingTouch and TrainingView before matched High frame pacing, private wearable fitting and a full two-client round. Preserve local evidence and original assets.

FRAME-71 / BAY-76 READY FOR REVIEW | 02f8f608d593 on f273754 + shared changes. Two Studio clients replicated Domination through capture. Six wearable LODs passed offline Blender checks. Foundry gate aligned three targets, reviewed two passes. High 720 buffer Dead Harbor 59.20 FPS, p95 19.31 ms. Sustained 60 IN PROGRESS. See docs/evidence/FRAME-71/README.md.

FIELD-70 / PLAYLIST-69 | Landscape Settings, rank wings, map gallery and vote, six combat medal cues, restored ZERO face, shaped sleeves, stride and landing adjustments, shade adaptation, solo guard falls and replay timing. [Limits and test record](evidence/FIELD-70/README.md).

LANDSCAPE-64 / HUD-68 | Startup logo and loading rail, responsive field HUD, touch clearance, six mode crests, same-server Quick Play, server load gate, rotation and stale Leave guard. Idle Foundry replication, light fade, existing audio transitions and cheaper HUD silhouette. Local working tree and test limits in docs/evidence/LANDSCAPE-64.

SETTINGS-67 / HUD-68 | Added offline focus, slider, lobby and control geometry checks and a read-only client inspection script. Local candidate patches only. No game source or asset changes.

PROPORTIONS-63 READY FOR REVIEW | Landscape lobby and Loadout. Working tree 786506e2b2cf over 513b998 with peer edits. See docs/evidence/PROPORTIONS-63/studio/README.md. Run python scripts/studio/release_inventory.py --verify docs/evidence/PROPORTIONS-63/studio/verified.json before further work. Studio Edit. Physical S22, controller, performance and multiplayer remain open.

SURGICAL-61 READY FOR REVIEW | Post-pose flash and streak, focus curve and shoulder synchronization, movement weight transfer, CROSSHAIR-62 artwork, cached camera filters and conditional lobby construction.

MATCH-55 READY FOR REVIEW | Shared solo and multiplayer results styling, ranked team lists and XP sources, eliminated-player phase updates, event-driven objective indexing, adaptive cosmetic detail, landing compression and consolidated headshot tally.

LAUNCH-54 READY FOR REVIEW | Replaced the Solo Relay XP grid with a responsive debrief and rank display. Incoming damage markers now follow camera turns and expire by server time. Added local release inventory, real Studio captures and DeepSeek assignments.

PACE-53 READY FOR REVIEW | Improved frame pacing in Dead Harbor, camera-aware route labels, jump lead and ankle articulation, landing blend and pooled surface impacts. Existing materials and art only.

FEEL-52 READY FOR REVIEW | Added a desktop Medium cloud and water fallback, directional ankle roll, gaze stabilization, arena dressing aligned with expanded layouts and distinct fading confirmation marks. Suppressed duplicate tracer playback and PvP cue sources. No new assets.

MENU-AUDIO-51 | Rendered a darker original lobby score for listening review. Breakwater remains configured pending owner review.

HARBOR-50 | Added distant crosswind steam to Dead Harbor using existing scenery and a built-in particle texture.

MOTION-49 | ZERO now finishes a step when braking and transfers weight into turns. Changing view keeps the landing in progress. Rapid prone presses are less likely to trigger a false fall. Buffered dives and rolls get a fresh animation clock on touchdown.

MENU-AUDIO-48 | Added the full 64-second Breakwater lobby loop, distinct menu cues and protection against duplicate music on repeated opens. Removed the slowed falling sound from the lobby.

MOTION-47 | Added licensed gait and traversal channels, one landing response, wider TPS framing and an interactive map photo above Deploy.

STREAK-42 | Added 19 rewards, 3D icons, a scrollable selection grid and an equipped-slot preview. Combat cards reflect the chosen abilities and next equipped threshold.

STREAK-40 | Added numbered Move To buttons, server-confirmed slot swaps and profile migration for the three existing scorestreaks. The gallery stays sorted by points and the HUD shows the equipped order.

2026-12-29 UI-39 READY FOR REVIEW | FPS-38 implemented in 374a1a9. Play, kit shortcut, loadout, operators, mode objectives and live combat readouts checked in canonical solo Studio. 60 suites, 8 workspace tests and 151/151 mapped scripts passed. See docs/evidence/UI-39/README.md. Next run python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check, then test sustained tablet combat, physical inputs and multiplayer. Rollback 374a1a9. No publication.

2026-12-29 FPS-38 READY FOR REVIEW | 7d7943a + inherited edits. Two-thumb fire/aim steering, mouse wheel and direct slots, LT + Y gun swap, controller prompts and adaptive Harbor materials. 60 Lune suites and 8 routing tests passed. See docs/evidence/FPS-38/README.md. Next finish UI-39, then validate physical inputs, sustained tablet performance and multiplayer. No publishing.

2026-12-29 RELEASE-DAY-36 | READY FOR REVIEW in Studio. Public release BLOCKED. Local rollback ef1229e. See docs/evidence/RELEASE-DAY-36/README.md for source identity, test logs, captures and release gates. Improved contrast under crane lights, unboxed field and party names, scaled the social drawer and added rematch and accessibility regressions.

2026-12-29 GAMEFEEL-33 REVIEW READY FOR REVIEW | Review of the Reduce flash and Reduce camera shake wiring. Fixed: SETTINGS hints now match what each level scales; a valid level wins over the legacy VFReducedFlash toggle, and v0 profiles with the old toggle migrate to Reduce flash FULL; removed dead legacy branches. Docs now state only what the code does. 57 suites pass; Studio stepper check passed; see docs/evidence/GAMEFEEL-33/README.md.
2026-12-29 GAMEFEEL-33 FIX READY FOR REVIEW | Reduce flash Full now removes the HUD damage flash completely. The red top line and red edge frames in FieldHUD used a 35% floor at Full; a shared EffectLevels.HitFlash (Off 1.0, Low 0.675, Full 0) replaces it and only the low-health veil stays. Evidence note corrected in docs/evidence/GAMEFEEL-33/README.md. tests/effectLevels 60 checks pass, selene and stylua clean on the changed files, Rojo dry run same=150, Studio Play Full sample shows no red edge.
2026-12-29 HARBOR-RELAY-35 READY FOR REVIEW | No source change. Canonical solo Studio Play: solo Harbor Relay won with virtual keyboard input (QUAY 7.0 s, EXCHANGE 16.2 s, NORTH SHED, ALL RELAYS ONLINE at 21.73 s), result overlay and return to lobby; ZERO + ARC-7/SPARK HUD and kit cycle; FPS and TPS motion measured; clips relay-run.mp4 and fps-tps-motion.mp4 in docs/evidence/HARBOR-RELAY-35/. 57 Lune suites pass, selene 0 errors, Rojo dry run same=150. See docs/evidence/HARBOR-RELAY-35/README.md.
2026-12-29 GAMEFEEL-34 READY FOR REVIEW | Added a damage direction indicator (server hit source position from guard bots, practice bot and PvP shots; red arc with dark halo around the centre, opacity follows Reduce flash but stays visible). Added a small reload seat camera tap, jump takeoff, landing, sprint start, spawn, death and pickup sounds, a resupply highlight on gear counts, and a short match start and results pop that follows Reduce camera shake. Fixed: health regeneration no longer counts as a pickup. 57 suites pass; verified in solo Studio Play; see docs/evidence/GAMEFEEL-34/README.md.
2026-12-29 GAMEFEEL-33 READY FOR REVIEW | Added Reduce camera shake and Reduce flash (Off, Low, Full; default Low) in SETTINGS. Muzzle flash, impact sparks, viewmodel recoil, hit-marker pop, damage edge, score pop, banner travel, landing dip and the deploy fade now follow those levels, and the legacy reduce-flash/reduce-motion toggles still work. Added a short self-restoring fire camera punch that never rotates aim. 56 suites pass. Studio runtime and before/after clips not run while the canonical Studio stayed in another Play session. See docs/evidence/GAMEFEEL-33/README.md.

2026-12-28 MOVEMENT-STANCE-27 READY FOR REVIEW | Smoothed moving turns, camera and crawl in the existing controllers. Added overhead clearance and restored standing height on exit. Replaced generic reward and item imagery across the kit and HUD. Adjusted warm Harbor and lobby lighting. See docs/evidence/MOVEMENT-STANCE-27/README.md.

2026-12-28 MOBILE-HUD-26 | Raised the native idle movement hint and reserved space for sprint. Replaced the number above health with an inline medical plus. Preserved movement, native input regions, shield feedback and segmented health. Reviewed phone emulation in both perspectives.

2026-12-28 RECOVERY-16 / VISUAL-UX-04 | Rehearsed a complete lobby, Solo Relay and return flow. Added restrained bearing and results displays, operator-led equipment views, phone layouts, reduced flashes, lighting presets, corrected prop presentation, server contact handling and regression coverage. The reviewed revision includes existing shared edits. RIVET and three cosmetic finishes are offline review assets only.

2026-12-27 ART-15 | Curved the operator equipment and gloves, restored ARC-7 bevels, shared the six loadout sockets, separated Spark sights, weathered freight and added two PBR material sets. Offline review only.

POLISH-12 READY FOR REVIEW | Retuned Dead Harbor lighting, crane silhouette, surface glints and rain. Preserved the arena across pause and moved damage edges to the viewport. Corrected deployment retry, relay streaming and touch yaw. Improved the deployment briefing and compact inventory clearance. Added original inspection outfits for four locked characters, refreshed NOVA and ECHO, and kept all unlock checks.

TRAVERSAL-13 / FRONTEND-14 READY FOR REVIEW | Jump onto eligible cover, including from a standstill. Added ARC-7 metalwork and sight details, wrist motion, objective dials and quieter awards. Replaced the two startup screens with one skippable title and direct lobby handoff. Updated loadout, operator, challenges, career and settings screens. Hid the closed store until products exist. Monetization remains off.

HUD-11 | Simplified mobile combat controls, reduced health and ammo framing, timed map and perk labels, hidden depleted equipment and collapsed idle streaks. Shared match menu now uses the map title and a distinct Resume action. No gameplay balance changes.

MOB-10 | Restaged the lobby, opened the map title, added two independent trigger holds and a view switch, corrected touch and pad facing, separated the compact jump and fire hit areas, and added capacity-relative low ammo feedback.

HUD-09 | CombatHUD takes over from FieldHUD. Added live score, activity, objectives, scorestreak states, equipped perks, gear controls, squad resupply and shield. Reduced ultrawide camera distortion and Dead Harbor saturation. Studio only for equipment and trial content.

DH-PLAY-08 | Dead Harbor sector spawns and safer guard returns, solo overhead entry, cargo and beacon colors, numbered relays, separate capture and elimination feedback, upward tactical carry, ZERO and NOVA preview parity, same-server pairing scope and movement audio. Tested in private Studio.

RECOVERY-07 | Running exit on a slide tap. Keep hold-to-crouch, cancel and jump. Improved hip and leg silhouette, turn weight, camera and late replication behavior. See docs/evidence/RECOVERY-07/README.md.

RECOVERY-06 | Unified local stride and footsteps. Bounded braking on grounded reversals, shoulder travel and stance easing. Grouped distant actor pose updates and culled hidden static signs. See docs/evidence/RECOVERY-06/README.md.

RECOVERY-05 | Tap slide on keyboard and pad. ADS keeps momentum. Early input waits for measured speed. Synchronized camera zoom, shoulder transition, stride and reload presentation. See docs/evidence/RECOVERY-05/README.md.

RECOVERY-04 | Exposed existing trials in canonical Studio only. Kept the current socket open after server acknowledgement. Added a compact landscape layout, shared primary previews, ZERO carry, harbor framing and distinct ARC-7 sights. See docs/evidence/RECOVERY-04/README.md.

ECHO-05 | Added a Studio-only idle and walk inspector for ECHO using the three existing private meshes. Added the existing alternate ZERO as a local fallback on mesh failure. No unlocks, publishing, uploads or charges.

2026-12-24 ONE EXPERIENCE | Synced the current repo menu/lobby scripts into the single VANTA FRONT experience `vanta front` (`85291622942077`, universe `10787650062`) and saved it without publishing. Solo Play at 873x484 showed the LOBBY-07 PLAY, STORE, and CAREER screens. Local PlaceId 0 review files were left on disk and are not the destination. 1344x756, narrow, touch, gamepad, and two-client checks NOT RUN. Not AAA.

2026-12-24 LOBBY-07 | Merged current menu/lobby scripts into the local PlaceId 0 work/review place and saved `places/LOBBY-07-review.rbxl` SHA-256 `4F36C3AC…226C`. Play stills at 873x484 / 573x372: CAREER/STORE headers at top, SETTINGS/CHALLENGES/CAREER/STORE fit without scroll, STORE chips clear of the footer, narrow OPERATORS portraits/names/EQUIPPED readable, narrow PLAY kit labels opened, LOADOUT tray less dense. ZERO remains olive from the authored ColorMap; gallery remains a simple room. Not AAA. See docs/evidence/LOBBY-07/README.md. Historical local copy only.

2026-12-24 LOBBY-06 | Opened menu type scale, margins, card gaps and safe areas across PLAY, OPERATORS, SETTINGS and the other existing pages. Reopened `places/LOBBY-06-review.rbxl` at 873x484 and 573x372. Narrow PLAY SQUAD/OBJECTIVE no longer overlap; narrow OPERATORS stays usable. Not a finished AAA menu. LOBBY-05 and earlier lobby places preserved. See docs/evidence/LOBBY-06/README.md.

2026-12-24 LOBBY-05 | Stopped mouse BACK from restoring a gold PLAY focus box, darkened the gallery floor, and kept gamepad/keyboard focus rings. Reopened `places/LOBBY-05-review.rbxl` at 873x484 and 573x372. ZERO remains olive/flat. RESCUE-01 and earlier lobby places preserved. See docs/evidence/LOBBY-05/README.md.

2026-12-24 RESCUE-01 | Recovered lobby PLAY/OPERATORS framing so the helmet clears navigation, full limbs stay visible, and narrow DEPLOY no longer covers ZERO. Darkened the gallery floor/plinth, kept the planted menu idle, verified SETTINGS/OPERATORS BACK, TPS harbor walk and return-to-lobby on reopened `places/RESCUE-01-review.rbxl`. LOBBY-04 and ZERO-ARM-01-work preserved. See docs/evidence/RESCUE-01/README.md.

2026-12-24 LOBBY-04 | Director art reset: new Dead Harbor terminal lobby gallery (`LobbyGallery`), portrait camera, darker practical lighting, green corridor hidden via `InteriorGallery`; quiet near-black PLAY UI tokens. Saved `places/LOBBY-04-review.rbxl`. LOBBY-03 place preserved. See docs/evidence/LOBBY-04/README.md.

2026-12-24 LOBBY-03 | Presentation/responsive pass on the private RECOVERY-02 lobby: helmet clears the top nav, PLAY/OPERATORS framing is three-quarter, local VANTA FRONT and error302 marks render, SETTINGS/OPERATORS BACK stay usable on desktop and narrow Play, and return-to-lobby releases the cursor. Saved `places/LOBBY-03-review.rbxl`. RECOVERY-02 preserved. See docs/evidence/LOBBY-03/README.md.

2026-12-24 OPERATOR-02 | Director rejected NACRE. Sketchfab ape download remained blocked; sources preserved; ZERO unchanged. See docs/evidence/OPERATOR-02.

2026-12-24 OPERATOR-01 | KINETIC visual gate failed on actual renders; prototypes preserved. Stopped procedural reconstruction and validated director-staged Rocketbox Male_Adult_04 (MIT) in local Blender 5.3: native rest turnarounds, CC0 idle/walk retarget onto the Bip01 rig, deformation contact sheet. Hands still clip the jacket. No upload; RECOVERY-02 lobby ZERO preserved. See docs/evidence/OPERATOR-01.

2026-12-24 RECOVERY-02 | Planted lobby ZERO on the harbor asphalt by scaling and grounding the visible MeshParts, removed the detached oval, added contact shadows under the boots, reframed PLAY so the helmet clears the nav, and played the local menu idle clip on the existing rig. places/RECOVERY-02-review.rbxl capture 1746x968. See docs/evidence/RECOVERY-02/README.md.

2026-12-24 RECOVERY-01 | Recovered the local lobby presentation: closer PLAY camera, harbor foreground, posed-static ZERO idle from the authored rest arms, shared translucent chrome, cursor restore, and three practice enter/return loops on places/RECOVERY-01-review.rbxl. Captures are 873x484. 1344x756 and 750x381 NOT RUN. Later director review rejected the grounded claim. See docs/evidence/RECOVERY-01/README.md.

2026-12-24 PLAY-FEEL-01 | Played the local Dead Harbor spawn-to-death loop, stopped keyboard/gamepad auto tactical sprint on W, and returned Nova to the encounter 2-shot / 7-damage burst. Walk is now the default until Sprint is held; touch stick may still auto-run. See docs/evidence/PLAY-FEEL-01/README.md.

2026-12-24 ART-INTEGRATE-01 | Retrieved the owner-approved private harbor and human ZERO models from Studio inventory into a local PlaceId 0 review place. Lobby PLAY now shows the curated container lane and a static olive human ZERO cosmetic preview, with the previous VF_Cyber and procedural harbor paths kept as fallbacks. See docs/evidence/ART-INTEGRATE-01/README.md.

2026-12-24 MENU-INTEGRATE-01 | Merged the candidate menu polish and lobby visual correction into the canonical checkout: shared page headers/BACK, condensed face, CHALLENGES tab naming, footer safe band, operator framing, darker lobby lighting and lobby-only neon damp. After the first local capture clipped the LOADOUT/OPERATORS tray at 100% text, Armory now keeps that canvas equal to available height. Local PlaceId 0 Play verified tabs, deploy and return. Live place untouched. See docs/evidence/MENU-INTEGRATE-01/README.md.

2026-12-23 CURATED-ART-01-A | Owner-approved private import (Model 112379228547797, creator 5772843256, Approved revision 1) integrated into the lobby through a reversible config. Isolated group lives in ReplicatedStorage (Workspace streaming had omitted it once); runtime clone is Workspace.VF_LobbyStage.CuratedHarbor; Scale 1.4, offset (5,8.46,-70); disabling restores the procedural lobby. Map, logo, operator and fallback preserved. Captures at 1344x756 and 750x381. Native frame time 17.06 ms avg / 19.73 p95 (58.8 FPS) vs 16.67/18.19; 16:9 emulated 29.92/40.25 vs 26.00/30.45. Three loops pass with real keyboard movement but remote-driven deploy/return. Place saved v154, not published. Play reports EditableImage inaccessible, so the logo uses the shield fallback; no security change made. Touch, two clients and phone perf NOT RUN. See docs/evidence/CURATED-ART-01/README.md.

2026-12-23 CURATED-ART-01 | Built a reversible Blender lobby candidate from the curated art library using only a few derived assets: warehouse facade, two container colour variants instanced, distant crane silhouette and four props, on PolyHaven wet asphalt with CC0 container paint. The Danly operator and the full 76k-tri container pack were excluded. Candidate: 43,471 tris, 8 materials; blend/GLB/render stay outside the repo at Desktop/VANTA_FRONT_CURATED_LOBBY_CANDIDATE, with only the render and budget committed. Native lobby frame time 16.67 ms avg / 18.19 p95 (60 FPS cap); 16:9 emulated 26.00 / 30.45. Roblox import is BLOCKED: get_permissions shows asset:write but no upload directories, so owner approval is needed to add the directory and upload the GLB. No publish, permission change or place overwrite. See docs/evidence/CURATED-ART-01/README.md.

2026-12-23 QUALITY-01-BRAND | Restored the real VANTA FRONT logo in the lobby/header and loading screen: removed the GameId bypass that forced the procedural shield, so VantaLogo uses BrandAssets.LogoVanta when approved or the local VantaLogoPixels deck via EditableImage, with the shield only as fallback. Small slots use the emblem crop; the deploy screen uses the icon lockup; the studio intro keeps StudioMark. No asset ID invented, no upload or permission change (BrandAssets IDs remain 0). Studio captures at 1344x756 and 750x381 verified the emblem in the header and a compact layout with Deploy visible and no overlap. Transient intro/loading frames not captured. Place saved v150, not published. See docs/evidence/QUALITY-01/README.md.

2026-12-23 QUALITY-01 Studio proof | Exact 16:9 lobby capture at 1344x756 (Device Simulator 1344x777 to offset the 21 px inset). Composition matches the reference regions: slim translucent nav with two-line wordmark and amber underline, compact left briefing (map/mode/squad/objective), centred full-body operator, kit + single gold DEPLOY bottom-right, bottom-left session strip. Three lobby-practice-lobby loops passed (TrainingFacility deploy, menu closed, health 100 after 2 s, movement 9.98/9.09/10.29 studs in 0.5 s, return reopened the lobby). Fixed a real loop blocker: dying in practice reopened the lobby; the death handler now exempts every active deployment. Frame times: lobby 22.28 ms avg / 28.78 p95, practice 20.64 / 26.59 without capture (29.47 / 35.95 with video capture). Place saved as version 148, NOT PUBLISHED. Rojo applied partial diffs this session (duplicated legacy branch in MenuApp, stale line in Screens), repaired in Edit; a clean reconnect is recommended. Multi-client, touch and physical-device checks NOT RUN. Evidence docs/evidence/QUALITY-01/README.md and loop-practice.mp4.

2026-12-23 QUALITY-01 | Quality recovery sprint (no new features). Lobby rebuilt to the reference composition: minimal briefing card (map, mode, squad, real objective), dedicated playlist overlay, kit + single DEPLOY bottom-right, six tabs with CAREER on the rank badge, underline-only active tab, TextSize accessibility, stacked narrow layout; operator camera reframed and the tested menu-only LobbyPerformance idle adopted; harbor moved to darker dusk with tighter fog, reflective puddles and calmer rain; six-mode row overflow fixed. Baseline Studio Play at 873x484 measured avg 21.99 ms / p95 28.51 ms / worst 34.12 ms and recorded residual stop momentum. 35 Lune suites, selene src, stylua and rojo build pass. Studio visual proof, 3x loop, multi-client, touch and post-change perf NOT RUN (Studio MCP disconnected). See docs/evidence/QUALITY-01/README.md.

2026-12-22 MERGE-01 | Merged the full repo into the single VANTA FRONT place 85291622942077 via Rojo 7.7.1 (110 source files; owner Workspace content preserved) and saved place version 141 without publishing. Studio Play at 873x484 verified clean server/client boot, the lobby, CAREER and STORE; found and fixed a playScreen parent bug. DataStore round-trip blocked by Studio API access being disabled; the profile fallback wrote nothing. Input/multiplayer/device/performance and zenith.glb import remain open. Blender MCP is connected and validated the ZENITH blend (70 objects) without touching the open scene. See docs/evidence/MERGE-01/README.md.

2026-12-22 M7-01-A | Profile persistence foundation. Added pure ProfileSchema (versioned profile, per-setting and remap validation, v0 migration, idempotent awards; 58 checks) and server ProfileStore (DataStore load/save, dirty autosave, BindToClose, failed load never overwrites). MenuService now persists settings, remaps, operator, Gunsmith build and shot/hit totals; Inputs has silent apply plus a remapped signal; MenuApp saves settings and applies saved binds; Armory starts from the saved build. Also added the lobby results card snapshot (VF-UI-07 follow-up). All 34 Lune suites pass, selene src clean, stylua clean, rojo build exit 0. Studio DataStore/rejoin/API-off/two-server checks NOT RUN. Known limitation: last-write-wins across servers. See docs/evidence/M7-01-A/README.md.

FREE FOR ALL mode | Added mode id `FREE FOR ALL` (last standing wins): GameModeConfig entry (teamSize=1, scoreLimit=1, timeLimit=480, killPoints=0, livesPerRound=1), ModeEngine totalAlive/last-standing finish (reason `LAST STANDING`, winner Lumen/Vanta/Draw), Armory playlist entry (FFA), MatchOverlay icon `✚` and status `LAST STANDING`. All 33 Lune suites pass, stylua clean on changed files, selene no new errors; Studio runtime NOT RUN. See docs/evidence/FFA-01. Rollback base 06e2f21.
2026-12-22 VF-UI-07 | Lobby, Armory and marksman pass. PLAY rebuilt toward the reference (playlist header, map preview mode strip, Harbor/Practice, Deploy subtext, game modes), CAREER rank ladder, STORE wallet/planned catalog, Gunsmith 6 sockets / 729 builds with option text, sniper procedural previews, and a real Blender 5.3 build/GLB/render of ZENITH. Repaired HEAD ModeEngine syntax and RelayTraversal attrs bugs. All 33 Lune suites pass, selene src clean, stylua clean, rojo build exit 0. Studio checks NOT RUN. See docs/evidence/VF-UI-07/README.md.

MAP-10 READY FOR REVIEW | Offline rebuild tag Atlas24: rojo build, Harbor bake (1308 inert details, 66 map objects), gallery bake, all Lune specs (inputs 77 checks), selene 0/0/0, stylua clean. Studio runtime, device and performance gates NOT RUN. Evidence docs/evidence/MAP-10. Scenario matrix and logs in docs/evidence/MAP-10/README.md.
MAP-09 | Built West Cut, the optical core and server aisles, walk-in signal bunkers, and Meridian Station. Added four Blender renders and six local Studio captures. See docs/ATLAS22_AGENT_HANDOFF.md.

MAP-08 and LOBBY-10 | Blackout Pier is an enclosed dry dock with four workshops. Added a centered freight lobby, Studio queue and confirmed return. See stage evidence for scope.

MAP-07 READY FOR REVIEW | Map08 on codex/harbor-gameplay. Open docs/evidence/MAP-07/index.html for five Studio captures and five Blender studies. Play places/MapReview-Map08.rbxl for the gallery, or places/DeadHarbor-Map08.rbxl for gameplay. All 31 suites, Selene and StyLua passed. Next check a two-client exit and new deployment, then 6v6 readability and low-device performance. See docs/evidence/MAP-07/README.md. Rollback 9c322f8.

PLAY-06 READY FOR REVIEW | Response23 on codex/harbor-gameplay. Five local modes, server rotation and firearm-gated solo Harbor. 30 suites pass. Studio solo win 24.10 s on Response20. Response23 playlist replication verified, visual retest blocked at 1x1. First unfinished check is live multiplayer. Open places/DeadHarbor-Response23.rbxl alone on a graphics-capable machine and start two clients for Kill Confirmed as detailed in docs/evidence/PLAY-06/README.md. Rollback 000f7d8 predates inherited Gemini changes.

PLAY-05 READY FOR REVIEW | Response19 on codex/harbor-gameplay. Three solo encounters, warning indicators, sight-dependent capture speed and session best. 29 suites and solo keyboard win in 33.26 s. See docs/evidence/PLAY-05/README.md. Next run the aimed and smoke routes in places/DeadHarbor-Response19.rbxl alone. Multiplayer blocked by Studio graphics memory crash, physical controls and new tester assessment open. Rollback 47721c1.

2026-12-21 PLAY-05 Deliverable A | Quay/NOVA solo encounter: authored Quay route/fallback verified against baked solids, deterministic pure encounter brain (warmup, telegraph, bounded 2-shot burst, punishable pause, reposition, search, fallback disengage, attacker cap), server-owned LOS/smoke/grace/safe revive >=12 studs and PvP/round-end quiesce. KIFARU/ECHO stay legacy for Deliverable B. Headless timings: AFK spawn 6 hits/36 s vs isolated 1.4-1.9 s chip; rush capture 4.02 s with 0 hits before capture, 5 hits by 10 s; 0 hits in 8 s behind cargo. 29 Lune suites pass tagged and untagged; selene 0/0/0; stylua clean. Studio Play BLOCKED - awaiting owner Studio session. See docs/evidence/PLAY-05/DELIVERABLE-A.md.

PLAY-04 READY FOR REVIEW | Response10 on PLAY-03 c84ea9d. ZERO Blender clips and detailed v004 scene, shared gameplay motion curves and forward sprint control. 26 suites and local solo module run passed. See docs/evidence/PLAY-04/README.md. Open places/DeadHarbor-Response10.rbxl in Studio Edit and run tests/ResponseDuel.studio.luau. Peer animation, S22 and controller checks remain. No uploads. Rollback c84ea9d.

PLAY-03 READY FOR REVIEW | Response09 completed scripted TDM 50-4, 53 respawns. Response09b passed solo but multiplayer retry timed out waiting for both clients at 780s. Run tests/ResponseDuel.studio.luau in isolated local Response09b Edit with Studio connectivity restored. Physical phone and controller still unavailable. See docs/evidence/PLAY-03/README.md. Rollback 1d0e3b5.

PLAY-02 READY FOR REVIEW | Local Response08b from 5791fa3. Input recovery, local shot feedback, two-client 3�1 and simulated touch verified. Evidence docs/evidence/PLAY-02/README.md. Rollback 5791fa3. First open check is physical input. Run adb devices -l and verify S22 identity before an owner-authorized private device test. No public deployment. Controller, physical multitouch and higher streak tiers still open.

VF-UI-06 / PLAY-01 | READY FOR REVIEW | Local Tempo07d on 18c298c. Shared lobby header, session classes, cosmetic roster, FPS default, faster handling and uninterrupted solo Harbor respawn. See docs/evidence/VF-UI-06/README.md. Rollback 18c298c. First unfinished check is input recovery on focus and respawn. Open places/DeadHarbor-Tempo07d.rbxl, Play, deploy Harbor, switch away and back during death, verify VF_Training.Enabled, movement and shots on the first live frame. Then run two-client TDM and physical touch/controller checks. VF-UI-05 acceptance and release gates remain open.

VF-UI-04 READY FOR REVIEW | [Shared stance and visual comparison](evidence/VF-UI-04/README.md). Open places/DeadHarbor-VisualUI04c.rbxl and test LOW swipe, dive queue and chat overlap with two clients and touch. Rollback VisualUI03.

VF-UI-03 READY FOR REVIEW | [Combat overlays](evidence/VF-UI-03/README.md). Open places/DeadHarbor-VisualUI03.rbxl for two-client and phone contrast checks. Rollback VisualUI02b.

# Changelog

2026-12-20 VF-UI-05 | Kit display now shows the actual weapon name per slot (ARC-7 for Gun, Knife, Fists for the others). Frag/Smoke and the scorestreak triggers (300/550/850 tiers drive sweep, blackout and squad resupply) are enabled in local test builds (Studio with PlaceId 0), slot taps cycle Gun->Knife->Fists, "EDIT HUD" became "EDIT KEYS", Fists was added to the perspective options, and the mobile map sizing was unified. Offline gate: all Lune specs pass (audio 265, controls 96, menu 171, weapon 692, plus fieldKit/practice/duel/motion/rank checks), selene 0/0/0, stylua clean. Studio checks NOT RUN.

2026-12-20 VF-UI-02 | Reframed existing lobby rigs, opened the equipment layout, added a Dead Harbor cargo plan title and grouped the clock and scores below the minimap.

2026-12-20 WP-01 source selection | Added eight CC0 1.0 tracks from the OpenGameArt "Dark Sci-Fi Audio Pack" under assets/audio/cc0: manifest.json with SHA-256, folder README and docs/ASSET_REGISTER.csv rows. Added pure source mapping src/shared/Cc0Audio.luau (menuMusic, ambience, hover, victory, gameplayBed) with audio.spec checks (265 total). No Roblox asset IDs exist; runtime stays silently honest until the owner uploads and registers IDs. Loop analysis recorded: no seamless loops; crossfade needed for looping. See docs/evidence/WP-01/README.md.

2026-12-20 VF-UI-01 | Added PLAY mode availability, six weapon families under LOADOUT, match score and scorestreak progress, and a targeted final-shot review. Refined touch zones, hybrid input handling and the controller binding reference. Studio solo desktop and Galaxy S22 Ultra emulation verified the layouts. See [verification](evidence/VF-UI-01/README.md).

2026-12-19 AAA polish pass 3 follow-up (base 342e9b9) | Added minimal Dead Harbor TDM rules/service (MatchRules/MatchService: Lumen vs Vanta, countdown/active/results, score limit/time, team assignment) with 42 pure checks. Extended movement reconcile with horizontal teleport-scale position correction (latency-tolerant, fail-closed) + 13 more checks (44 total). Studio smoke (85291622942077, Dead Harbor Play): VFMatchPhase Active, clock ticking, scores 0/0, no VF_* Sound instances created (IDs 0). Selene/stylua clean; 22 Lune specs pass.
2026-12-19 AAA polish pass 3 (working tree, base 7d0f9e6) | ARC-7 presentation: procedural equip/aim/reload/inspect viewmodel state machine and rebuilt FPS hands (no uploaded assets), frame-rate independent; server ammo/cadence authority unchanged. Audio: AudioMixer/GameAudio buses + 24 original synthesized weapon/footstep WAV sources under assets/audio/weapons (manifested, hashes verified); all asset IDs remain 0 so runtime is honestly silent until owner upload/registers IDs. Performance: consolidated Harbor opponent/observer solves into one loop with distance-tiered cadence, culled minimap to lens, throttled wet-deck glints, gated storm lights/rain on menu/Low, reused server tracer/RaycastParams. Movement: partial facing/aim yaw reconciliation in TrainingSession with latency tolerance (MovementReconcile, 31 pure checks); position reconciliation still open. New tests: audio.spec 114, HarborQuality.spec 111, movement_reconcile.spec 31; weapon.spec 692. Offline gate: 21 Lune specs pass, selene 0/0/0, stylua clean. Studio: sync shows 81 mapped scripts same; post-pass frame measurement and ARC-7/audio visual/audible checks NOT RUN. P0 Dead Harbor TDM loop remains OPEN (subagent retry blocked by model/provider limit).

2026-12-19 AAA polish pass 2 (working tree, base 895adf9) | Server now validates each shot's aim direction against the player's actual look (18 deg shot cone, 80 deg view cone) before spending cadence/ammo; `AimWithinCone` has 11 new pure checks (weapon spec 597). Studio verified: normal shots decrement charge, an off-cone request leaves it unchanged, then normal fire works. Accessibility: text size 100/115/130% and color-blind status palette added to SETTINGS as session attributes, with 15 new pure checks (menu spec 169). Studio visual check of the new rows is still manual. 18 specs pass; selene 0/0/0; stylua clean.

2026-12-19 AAA polish pass (working tree, base 2857a5a) | Camera recoil no longer rotates the view (Studio measured 0.00 deg drift; old build stuck at +77 deg). Rank badge, hidden HUD in menu, fixed settings steppers, composed store empty state, touch/gamepad menu access, return-to-menu on death, LOADOUT redesign, map selector with honest ACTIVE/STAGED/PLANNED states, Dead Harbor low-graphics/reduced-motion finishing pass, movement feel tuning, branding rebuild. 18 Lune specs pass; selene 0/0/0; stylua clean. Desktop Studio pacing measured avg 27.32 ms / p95 40.13 ms. See docs/AAA_GAP_TRACKER.md and docs/evidence/MENU-09.

2026-12-19 DH-03 | Added the active Harbor relay to the minimap, reserved top bar space, cleared stale relay results on startup and verified the three-site route twice in main Studio Play.

## 2026-12-13 — Planning pack v1.0
- Original working title proposed after public name search.
- Master design, production manual, milestone backlog and handoff conventions created.
- No game code, models, sounds, place, runtime tests or publishing completed.

Append implementation changes per ticket with date, commit and test evidence.

## 2026-12-13 — v2.0 VANTA FRONT final design pack
- Owner selected VANTA FRONT and non-military operator direction.
- Added functional fictional Gunsmith, ADS and virtual recoil quality contract, eight operators, modular wardrobe, branding and additional acceptance gates.
- No implementation, Studio runtime testing or publishing performed.

## 2026-12-14 — M0-01 environment and MCP baseline
- Initialized Git on `main`; committed the untouched planning pack as `15a7acb` and linked the empty `error302/vanta-front` repository as `origin` without pushing.
- Recorded actual Git, Roblox Studio, Blender, OpenCode, Python, Node, and uv versions.
- Configured and live-verified the official Roblox Studio MCP and official Blender MCP in OpenCode.
- Verified the default Studio hierarchy and a Studio Play start/stop integration smoke test; verified the current Blender scene through a read-only MCP call.
- Added M0-01 evidence under `docs/evidence/M0-01/`.
- No VANTA game code, saved project place, synchronization, publishing, purchase, or gameplay test was performed.

## 2026-12-14 — M0-02 toolchain and Rojo workflow (READY FOR REVIEW)
- Installed Rokit 1.2.0 from a digest-verified official release and pinned Rojo 7.7.1, Selene 0.33.0, StyLua 2.7.0, Lune 0.11.2, Wally 0.3.2, and luau-lsp 1.71.0 in `rokit.toml`; all version checks passed.
- Added minimal `default.project.json` mapping and `docs/TOOLCHAIN.md`; no gameplay Luau modules yet.
- Installed hash-verified Rojo/Luau Studio plugin files; audited Blender add-ons and found all useful bundled core add-ons already enabled.
- Built `.rbxl`/`.rbxlx` validation places with Rojo and opened the clean built scene in a disposable Studio instance; `ReplicatedStorage.shared` verified.
- Corrected Studio place identity to cloud-associated `vanta front` / internal `Place1` (`placeId 85291622942077`, universe `10787650062`).
- Live Rojo plugin sync in the owner's main Studio instance remains NOT RUN pending owner-present restart/connect verification.

## 2026-12-14 — M0-03 typed bootstrap + test harness
- Added `--!strict` shared `Kernel` lifecycle module, server bootstrap with DEV_ONLY diagnostics and `BindToClose -> Stop`, and a minimal client boot marker.
- Added Lune test harness (`tests/bootstrap.spec.luau`, 22 checks passed), StyLua check PASS, and pure luau-lsp analyze PASS for Kernel/tests.
- Verified Rojo build/XML mapping and a disposable-Studio Play run: server/client DEV_ONLY boot lines printed and Play stopped cleanly to Edit.
- No gameplay, remotes, UI, or live plugin sync was implemented/tested in this slice.

## 2026-12-15 — M0-04 shared config, remote registry, flags, lint/CI
- Added pure typed `FeatureFlags` (six flags, all default false), stable `Ids`, and a versioned `RemoteRegistry` contract validator (no RemoteInstances created).
- Wired flags/registry into server/client bootstraps as DEV_ONLY diagnostics; added Lune config tests (32 PASS).
- Added `selene.toml` (Selene PASS 0/0), `stylua.toml` (check PASS), pure luau-lsp analyze PASS, and `.github/workflows/ci.yml` (remote run NOT RUN — not pushed).
- Verified in disposable Studio via the owner's existing MCP: Config/Net modules present; Play logs show all flags false, `remotes=0`, `registryVersion=1`; clean Edit return.
2026-12-15 M0-02 and M1-01 | Live Rojo sync verified. Added Studio-only training deck, traversal lane, static markers and spawn test. See docs/evidence/M1-01.
M1-02 initial input and training view, visible Studio course. See docs/evidence/M1-02.
2026-12-15 M1-02/M1-03 | Tested temporary input remap, menu cancellation, default view, mouse and reset. Added training touch controls and D-pad bindings. See evidence/M1-03.
M1-02 | Confirmed text and window focus cancellation on 4043c93.
M1-04/05 | Directional sprint, crouch, slide/cancel, assisted native camera and R15 poses. Foundry detail and DEV_ONLY Pulse marker experiment. See docs/evidence/M1-05.
2026-12-15 ZERO early study | Hand-mounted Pulse, fists and server stow guard. See docs/evidence/M4-02.
2026-12-15 M4-01-A | Blender ZERO and ARC-7 rebuild, segmented exports, color check, rig and Studio Edit pose tests. Permission blocker documented.
2026-12-15 | Studio Play verified Cyber District imported art and traversal prototype. M1-06 early study READY FOR REVIEW. Full gates pending. See docs/evidence/M1-06.
M1-03-A READY FOR REVIEW. Updated touch zones, slide release and sideways evade. See docs/evidence/M1-03-A. Physical input gates remain open.
M1-04-B READY FOR REVIEW. Sprint in any direction, independent camera-facing presentation. X / R1 dives, Z / L1 rolls. Split mobile buttons. See docs/evidence/M1-04-B.
M1-04-C adds ZERO directional foot placement, prone crawl, shared camera transitions, turn smoothing and evade recovery.
M1-04-D adds a compass, split status strip, compact phone spacing, movement icons and pose blending.
M1-03-B HUD layout and controls desk: session camera sensitivity, HUD drag/size/opacity editor with overlap checks, smoothed crouch and landing dip. Pure checks pass; Studio Play blocked by disconnected MCP bridge. See docs/evidence/M1-03-B.
2026-12-16 M1-03-B READY FOR REVIEW | Studio Play in place 85291622942077 verified camera panel Apply/Cancel/Reset, menu freeze, HUD editor drag/nudge/size/opacity/overlap, 25%/200% touch sensitivity and landing dip with reduced-motion ON/OFF. Fixed compact 480x270 overlaps by shifting FISTS and RUN in TrainingTouch.luau. Focus drag ratio not measured with simulated inputs. 115 pure checks pass. See docs/evidence/M1-03-B. No save, publish or push.
2026-12-16 M1-02 session remap READY FOR REVIEW | ControlDesk KEYS tab and Inputs current/snapshot/restore/reset APIs. Studio Play verified conflict/reserved feedback, valid bind, Apply, Backspace cancel restore, Delete reset and View V->Y end-to-end with old V inert. Escape removed because it opened the Roblox menu. All defaults restored; Play stopped to Edit. Baseline afdb378. See docs/evidence/M1-02. No save, publish or push.
2026-12-16 Practice bot READY FOR REVIEW | Added DEV_ONLY moving training bot that returns fire, takes Pulse damage, goes down after 5 hits and respawns after 3 s. Studio Play verified movement, health bar, player damage, hit counting, destruction, respawn and lane bounds. 125 pure checks, Selene, StyLua and Rojo build pass. Baseline d9ba5a1. Commit 02cc2fc. See docs/evidence/practice-bot. No save, publish or push.
M1-05-B adds live Rojo verification, a Studio motion lab, F6 telemetry, measured slides, buffered landing input, stair and respawn camera smoothing and motion settings.
M1-05-C READY FOR REVIEW | ZERO sprint, slide, dive and prone blending. 149 checks and Studio solo. See docs/evidence/M1-05-C.
M1-05-D READY FOR REVIEW | Two-client ZERO creation verified. Moving peer signoff pending. Touch and server stand-in tested. See docs/evidence/M1-05-D.
M1-05-E READY FOR REVIEW | Two-client Studio observer verified sprint, slide, dive and prone twice. Frame gaps up to 117 ms. See docs/evidence/M1-05-E.
M1-05-F READY FOR REVIEW | Dynamic stick, stance feedback and training HUD. 175 checks. See docs/evidence/M1-05-F.
M1-02-B READY FOR REVIEW | ControlDesk two-column bindings and cross-tab rollback. Studio solo verified 11 remapped press/release pairs and reset. Physical input and old mouse suppression open. See docs/evidence/M1-02-B.
M1-05-G and M1-06-B READY FOR REVIEW. Timing reports, HUD top inset, hold/toggle, simulated Touch capture and desktop old mouse checks in docs/evidence/M1-05-G and docs/evidence/M1-06-B. 186 pure checks. Hardware and frame pacing gates open. First incomplete M1-02. M2-01 depends on M1-06.
OperatorStudies01.png proposes synthetic street athletes. Design exploration only. Existing character assets and roster unchanged.
M4-02-A ZERO synthetic study READY FOR REVIEW. M1-05-H BLOCKED after low virtual memory and unexpected host restart. 186 pure checks and solo shell verified. Multiplayer and physical input gates open. M2-01 NOT STARTED. See docs/evidence/M1-05-H.
M1-05-I READY FOR REVIEW. Original place recovered in Edit, two stale test scripts removed. Single-client mixed pose median 1.45 to 0.70 ms, no stable whole-frame win. 196 checks. Device candidate local only. Severe phone throttling, no Roblox app. M1 hardware and multiplayer gates remain open. See docs/evidence/M1-05-I.
M1-05-I timing build supersedes earlier candidate. Run lune run tests/BuildDeviceCandidate.luau timing (new tag for repeats). Local places/Vanta-S22-private-timing.rbxl SHA256 1CA0C1BB538426CA43365CBD6B957A5AE8452842B97C4BE6883355566829EF1E. 36 scripts including DeviceTiming, 16 mesh references. Two Studio Play runs 750x381, ZERO solid, touch controls, no client errors, 5 s samples after 3 s warmup. First 291 frames, 58 fps, p50 16.9 p95 21.0 ms. Second 297 frames, 59 fps p50 17.4 p95 19.2 ms with temporary Play health increase. Studio only. Stopped to local Edit. Physical phone disconnected. Next use File > Publish on this candidate only as new personal private game, keep original unchanged. Verify owner-only admission and asset loading after upload.

2026-12-17 M1-05-I private upload verified, S22 gameplay BLOCKED by heat. No asset changes. See docs/evidence/M1-05-I.

M1-02-C READY FOR REVIEW | Fixed stale touch slide cancellation across devices. 206 local checks, 10 simulated in Studio. First unfinished M1-02. Rollback 06f8ebd. Next verify Shift focus loss and mixed input in isolated Play per docs/evidence/M1-02-C. Private build unchanged. S22 thermal hold remains.
2026-12-17 M1-04-E. Adopted masterplan 2.1 and production bible audit. Added local Studio packaging, model-mounted ARC-7 sight, support sleeve and shared focus rules. See docs/evidence/M1-04-E for offset and limits.

M1-04-F READY FOR REVIEW. Full-screen aiming layer and interrupted focus HUD. 217 local checks. Studio alignment pending. See docs/evidence/M1-04-F.

2026-12-17 A-01 BLOCKED ON STUDIO IMPORT. Added Blender calibration source, FBX export preset, shared palette/animation/rig JSON (PROPOSED) and validate_asset.py. Blender 5.3.0 headless run and FBX reimport pass; Studio scale measurement not run. See docs/evidence/A-01.

2026-12-18 A-01 READY FOR REVIEW. Imported calibration FBX into private Studio test place 125122094923832 via Model asset 86247066234035. Measured S = 1.0 stud per Blender unit, cube 1x1x1 vs Studio Part, axis map (+X to -X, +Y to +Z, +Z to +Y up), origin pivot behavior and bone rest transforms. Limits: Action not imported via Model upload path; plain colors default grey. See docs/evidence/A-01. No publish, no push.

2026-12-18 A-01 3D IMPORTER TEST (READY FOR REVIEW). Tested Studio built-in 3D Importer (MeshImporter Toggle) in private unsaved place 125122094923832. Original FBX: Action preserved as KeyframeSequence `Scene` in ServerStorage.RBX_ANIMSAVES (31 keyframes, Loop true, Priority Action, CalJoint2 90° at 0.5 s); scale, axes and bone rest offsets match prior values; plain DiffuseColor still grey (no texture/SurfaceAppearance). Textured test variant (6 solid 8x8 PNGs embedded + trivial UV layer) assigns six Approved image assets as MeshPart TextureID and keeps the Action, but rendered color is PENDING visual confirmation. Uploaded 34 mesh assets and 6 image assets to owner account. No save or publish. See docs/evidence/A-01/studio_3d_importer_test.json.

2026-12-18 A-02-B. Added PROPOSED v002 alongside intact v001, corrected atlas layout and visor, bound sleeves and gloves, tested four still poses, verified FBX weights and anchors, fixed relative-path manifest validation. See docs/evidence/A-02/v002.

2026-12-18 A-02 Studio v001 check (IN PROGRESS, PROPOSED). Existing ZERO body and FPS arms in private Edit place 125122094923832 were measured through Studio MCP. One textured MeshPart each; 16 and 7 Bones. Body height 1.798 studs follows A-01 scale/up axis. FPS arms mesh dimensions match the A-01 axis prediction; Blender empty grip anchors did not import as Attachments. No animation clip, Play skinning test, saved screenshot, place save or publish in this pass. Bridge disconnected during capture. See docs/evidence/A-02/studio_v001_check.json.

M1-04-G READY FOR REVIEW | ARC-7 now suppresses local shots during mantle and requests held Aim once after mantle or equip. 71 controls checks passed. Local Studio solo at 873 × 524 showed one aim layer and less than 0.001 px sight error at 45/55/65 degrees using scripted first-person rendering. See docs/evidence/M1-04-G. Rollback 246500a. M1-02-C remains first unfinished. Next run the Shift focus-loss and touch-to-C checks, then verify held Aim recovery against the server and repeat projection in notched landscape.

M1-04-H READY FOR REVIEW | 2026-12-18. Local Foundry harbor study with PROPOSED ZERO gear. Desktop and iPhone 17 Pro simulation passed scripted equip recovery and optical alignment at 45/55/65 degrees. Two confirmed feedback hits and a five-hit bot down with respawn passed in solo Play. 220 offline checks passed. See docs/evidence/M1-04-H. Check actual touch and Shift focus loss before closing M1.

## 2026-12-19 — MENU-01..08 slice, M1-05-J, WP-00-F

- Added MENU-01 design tokens (`MenuTheme`), truthful catalog/navigation state (`MenuData`, `MenuState`) and brand/audio ID placeholders (`BrandAssets`).
- Added `ReplicatedFirst` studio intro and startup loading screen with skip, reduced motion, stage text, timeout, retry and continue paths.
- Added client menu stack: cinematic procedural lobby stage, seven destinations, secondary screens, interactive ViewportFrame weapon preview, map deployment loading with server ack, audio bus, keyboard/gamepad/touch focus and gameplay input lock.
- Added `MenuService` session profile attributes, queue/cancel guard, deploy acknowledgement and session shot/hit counters.
- Movement: prone roll, slide/crouch to dive, roll heading from camera; config additions `RollProneTime`, `ProneRollSpeed`.
- Fire: shared `WeaponFeel` (cadence 0.108 s, reload 1.45 s, recoil, stance spread, bloom, deterministic scatter), server spread/cadence, client virtual recoil, bloom reticle, muzzle flash.
- Added original synthesized menu audio sources and generator; registered as SOURCE READY, not uploaded.
- Tests: new `menu.spec.luau` (84), `weapon.spec.luau` (586); motion spec extended to 61. CI workflow runs the new specs.
- Preserved and committed the previously uncommitted DH-01 / M1-04-H owner work in the same implementation commit.
- Not run: Studio Play visual/input/touch/gamepad checks, device performance, footage capture. MENU-07/08 remain open.

DH-01 READY FOR REVIEW | 2026-12-19. Local Studio only. DH01g follows the DH01f combat test. PROPOSED ZERO kit, provisional concept 02 logo, three roster patrols and a 90 second relay. NOVA returned fire, took five hits, awarded one down and respawned. KIFARU and ECHO live combat, multiplayer, S22 and full traversal are pending. See docs/evidence/DH-01.

## 2026-12-19 - Offline hardening pass (DH-02, MENU-07/08, A-02)

- DH-02 (IN PROGRESS, offline): added pure `HarborMath` (swing, two-bone leg, wet-deck mirror) and wired `HarborOpponents` / `HarborReflections` to it; fixed three latent NaN/robustness paths; new `tests/HarborMath.spec.luau` (369 checks). Packaged `places/DeadHarbor-DH02b.rbxl` and `DH02c`, `places/Roster-DH02b.rbxl` and `DH02c`; Studio Play and KIFARU/ECHO probe NOT RUN. See `docs/evidence/DH-02`.
- MENU-07/08 (IN PROGRESS, static audit): fixed 8 menu defects - repeatable startup Retry, shared `MenuTheme.Timeout` (Startup 14 s / Deploy 8 s), failure render freeze, hidden Retry/Return selection, keyboard Return on operator cards, weak-key handler cache, deploy fade cancel guard, menu teardown restore. Menu spec 89 -> 108 checks. See `docs/evidence/MENU-08/audit-2026-12-19.md`.
- A-02 (PROPOSED): offline verification of all five v002 files against manifest and Blender evidence; `tests/check_zero_v002.py` now parses FBX binary content (embedded atlas, UV tile insets, bones/anchors, no animation); plain-color vs textured-UV conclusion documented. Studio preview still required. See `docs/evidence/A-02/offline-verification-2026-12-19.md`.
- Lint hygiene: added assertion messages across harbor test/support files; `selene src tests` now exits 0 (0 errors, 0 warnings). All 14 Lune specs pass; StyLua and Rojo build clean.
- No Studio session was connected: every runtime/visual/device claim remains NOT RUN. No save, publish, upload or push.

2026-12-19 MAIN-01 / DH-02 READY FOR REVIEW. Unified practice and Dead Harbor in main Studio. Shared the map factory with offline checks. Fixed practice lobby damage and added four seconds of deployment protection. Applied a native shield and consistent solo menu. Verified both opponents. Roblox save 83, no publish.
