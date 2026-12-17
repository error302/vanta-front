# Implementation backlog — live dependency order

All tickets NOT STARTED unless marked otherwise. Use exact IDs in commits and evidence. Split a ticket into child IDs when necessary; keep parent incomplete until children pass. Dependencies separated by commas. Milestone gates in manual override individual completion. Do not mark DONE with unrun required tests.

| Ticket | Depends on | Deliverable / acceptance | Status |
|---|---|---|---|
| M0-01 | — | Audit repo, Studio place, tool versions, owner files; record branch and backup | DONE |
| M0-02 | M0-01 | Set reproducible sync/export workflow, README, private dev project; open clean scene | DONE |
| M0-03 | M0-02 | Typed bootstrap, module hierarchy, dev test harness; clean startup/shutdown | DONE |
| M0-04 | M0-03 | Shared config, stable ID/remote registry, feature flags, basic CI/lint if supported | DONE |
| M1-01 | M0-04 | Graybox training scene and R15 rig, basic collision and spawn | DONE |
| M1-02 | M1-01 | Input contexts keyboard/mouse, remap and cancellation tests | READY FOR REVIEW |
| M1-03 | M1-02 | Touch controls/HUD editor and gamepad bindings, focus and device-switch test | IN PROGRESS |
| M1-04 | M1-02 | FPS and TPS camera, switch/shoulder, collision, ADS presentation scaffold, cleanup | IN PROGRESS |
| M1-05 | M1-03, M1-04 | Movement state machine, sprint/crouch/slide/vault/jump, animation hooks | IN PROGRESS |
| M1-06 | M1-05 | Sensitivity, hold/toggle, accessibility and physical device controls gate | NOT STARTED |
| M2-01 | M1-06 | Arc-7/Spark fictional config, equip/inventory and virtual action lifecycle | NOT STARTED |
| M2-02 | M2-01 | Server-owned virtual combat, schema/rate/state validation and two-client test | NOT STARTED |
| M2-03 | M2-02 | FPS/TPS prop placeholders, viewmodel/body animation, proper sight alignment, time-based virtual recoil and shared outcome parity | NOT STARTED |
| M2-04 | M2-03 | HUD, feedback, partial/empty reload transitions, inspect, temporary sound/VFX clearly tagged, training targets | NOT STARTED |
| M2-05 | M2-04 | Optic preview, one functional fictional sidegrade, combat parity and security regression gate; no lost state on switch/respawn | NOT STARTED |
| M3-01 | M2-05 | Dead Harbor graybox, spawn/objective metadata, map validator | NOT STARTED |
| M3-02 | M3-01 | Match state machine and TDM scoring/timer/teams | NOT STARTED |
| M3-03 | M3-02 | Spawn/respawn, join/leave, spectator, match cleanup | NOT STARTED |
| M3-04 | M3-03 | Results/requeue and 2/6/12-client tests as available, 20-round leak check | NOT STARTED |
| M4-01 | M3-04 | Blender calibration and export recipes; shared materials/kit sources | NOT STARTED |
| M4-02 | M4-01 | ZERO and NOVA R15 operator designs, animations, first-person arms | NOT STARTED |
| M4-03 | M4-01 | Final Arc-7/Spark FPS/TPS models, icons, camos and cosmetic slots | NOT STARTED |
| M4-04 | M4-01 | Dead Harbor art, lighting, collision, audio zones, low graphics | NOT STARTED |
| M4-05 | M4-03, M4-04 | Licensed/original audio pack and mixer, footsteps, UI cues, music | NOT STARTED |
| M4-06 | M4-02, M4-05 | VFX tiers, animation/audio integration, asset permission and device profiling gate | NOT STARTED |
| M5-01 | M4-06 | Complete Flicker SMG end-to-end | NOT STARTED |
| M5-02 | M5-01 | Complete Bastion LMG end-to-end | NOT STARTED |
| M5-03 | M5-01 | Complete Breakwater shotgun end-to-end | NOT STARTED |
| M5-04 | M5-01 | Complete Zenith sniper end-to-end | NOT STARTED |
| M5-05 | M5-02, M5-03, M5-04 | Remaining 10 variants to reach 16 weapons; split per item, apply asset checklist | NOT STARTED |
| M5-06 | M5-01 | Full Gunsmith, loadout editor, 3D preview, functional sidegrades, slot and equip validation | NOT STARTED |
| M5-07 | M5-06 | 18 camos (15 core + 3 seasonal candidates), mastery rules and previews | NOT STARTED |
| M5-08 | M5-06 | Utilities and 9 perks, server modifier and lifecycle tests | NOT STARTED |
| M5-09 | M5-08 | Five scorestreak choices, capped scoring, token lifecycle, cues | NOT STARTED |
| M5-11 | M4-06 | Six additional operators, modular fit matrix, previews, voices, first-person arms; split per operator | NOT STARTED |
| M5-10 | M5-05, M5-07, M5-09, M5-11 | Content/role balance, input parity and no paid advantage gate | NOT STARTED |
| M6-01 | M5-10 | Domination and objective-state UI | NOT STARTED |
| M6-02 | M6-01 | Gridshift schedule, warning/restore, objective rules, route safety | NOT STARTED |
| M6-03 | M6-01 | Sector Zero original map blockout→art→tests | NOT STARTED |
| M6-04 | M6-02 | The Grid original map blockout→art→tests | NOT STARTED |
| M6-05 | M6-03, M6-04 | Map/mode compatibility and rotation, streaming and event cleanup gate | NOT STARTED |
| M7-01 | M5-06 | Versioned profile, safe test stores, load/save/session and migration tests | NOT STARTED |
| M7-02 | M7-01, M6-05 | Idempotent XP/mastery/medals/challenges and persistence | NOT STARTED |
| M7-03 | M7-02 | Lobby/Play/Operators/Career/Challenges and training tutorial | NOT STARTED |
| M7-04 | M7-03 | Full results flow, settings, responsive touch/controller UI, accessibility | NOT STARTED |
| M7-05 | M7-02 | Commerce only if approved; receipts and entitlement tests, default off | NOT STARTED |
| M7-06 | M7-04 | Queue/rejoin; evaluate local versus MemoryStore/Teleport based on load | NOT STARTED |
| M8-01 | M7-06 | Full security and save failure test, verify rollback snapshot | NOT STARTED |
| M8-02 | M8-01 | Published private test, device performance, multi-client and non-owner asset access | NOT STARTED |
| M8-03 | M8-02 | Safety, content questionnaire, asset licenses, name clearance and audience eligibility | NOT STARTED |
| M8-04 | M8-03 | Owner release approval, store off unless M7-05 passed and authorized, actual capture marketing | NOT STARTED |
| M8-05 | M8-04 | Public release only if authorized, monitor and verify production | NOT STARTED |
| M9-01 | M8-05 | Live metrics, bug triage, balanced update and rollback drill | DEFERRED |
| M9-02 | M9-01 | Ranked feasibility and perspective queues based on measured population | DEFERRED |
| M9-03 | M9-01 | Extraction, Sunspire/Frost maps and seasonal expansion proposal | DEFERRED |

## Ticket work record template
- ID / title / parent / dependencies / status:
- Acceptance criteria and baseline:
- Files or assets touched:
- Test evidence links and unrun checks:
- Commit and rollback point:
- Open issues / next exact action:
M1-05 range experiment READY FOR REVIEW. M1-04/05 partial. Full M2 prerequisites unchanged.
M4-02 ZERO early study READY FOR REVIEW. Full M4-02 remains gated. Test observer visibility, late accessory loading and operator fit.
M4-01-A IN PROGRESS. Owner-directed Cyber District study against ZERO turnarounds and shared ARC-7 art. Check Blender renders, export geometry and single-place Studio preview. Baseline c30e431 with angular elbows and helmet prototype rejected. See assets/blender and docs/evidence/M4-01. Parent gates remain in force.
M4-01-A preview READY FOR REVIEW. Upload BLOCKED by empty Studio upload directory list. M1-02 remains first incomplete core ticket.
2026-12-15 | Studio Play verified Cyber District imported art and traversal prototype. M1-06 early study READY FOR REVIEW. Full gates pending. See docs/evidence/M1-06.
M1-03-A IN PROGRESS. Coordinate touch zones, directional dodge and sprint recovery. Baseline 20c1635, 23 motion checks. Review TrainingView, TrainingTouch, Inputs and Motion.
M1-03-A READY FOR REVIEW. Updated touch zones, slide release and sideways evade. See docs/evidence/M1-03-A. Physical input gates remain open.
M1-04-B IN PROGRESS. Test camera-independent lateral and reverse movement in Studio. Baseline 0fd7e20 requires forward start.
M1-04-B READY FOR REVIEW. Sprint in any direction, independent camera-facing presentation. X / R1 dives, Z / L1 rolls. Split mobile buttons. See docs/evidence/M1-04-B.

M1-04-C READY FOR REVIEW | Directional plants and prone recovery in CyberView, TrainingView, Inputs, TrainingTouch, Motion and TrainingSession. Baseline 8a2b3e9 passed 32 motion checks.
M1-04-D READY FOR REVIEW | HUD and movement continuity in TrainingTouch, Pulse, TrialDisplay and CyberView. Baseline 3468e26 passed 41 motion checks.
M1-03-B READY FOR REVIEW | HUD layout, camera sensitivity and landing transitions in ControlDesk, ControlMath, TrainingTouch, TrainingView and Footwork. Studio Play verified in 85291622942077 including compact 480x270 fix (FISTS/RUN), 25%/200% touch sensitivity and landing dip with reduced-motion ON/OFF. Focus drag ratio unmeasured under simulated inputs. 115 pure checks pass. Baseline 9414c66. See docs/evidence/M1-03-B.
Practice bot (M1-03-B follow-up) READY FOR REVIEW | Server-owned DEV_ONLY moving target with health bar, Pulse damage, 3 s respawn and return fire in PracticeBot/PracticeMath/TrainingSession. Studio Play verified movement, player damage, 5-hit destruction, respawn and lane bounds. 125 pure checks pass. Baseline d9ba5a1. Commit 02cc2fc. See docs/evidence/practice-bot.
M1-05-B READY FOR REVIEW | Rojo live sync, motion lab, air steering, slope-aware slides and camera. 134 checks. See docs/evidence/M1-05-B.
M1-05-C READY FOR REVIEW | ZERO sprint, slide, dive and prone blending. 149 checks and Studio solo. See docs/evidence/M1-05-C.
M1-05-D READY FOR REVIEW | Two-client ZERO creation verified. Moving peer signoff pending. Touch and server stand-in tested. See docs/evidence/M1-05-D.
M1-05-E READY FOR REVIEW | Two-client Studio observer verified sprint, slide, dive and prone twice. Frame gaps up to 117 ms. See docs/evidence/M1-05-E.
M1-05-F READY FOR REVIEW | Dynamic stick, stance feedback and training HUD. 175 checks. See docs/evidence/M1-05-F.
M1-02-B IN PROGRESS | 3fb6699 controls.spec 46 passed. Check ControlDesk and Inputs tab cancellation, capture exits and row readability. Verify in Studio.
M1-02-B READY FOR REVIEW | ControlDesk two-column bindings and cross-tab rollback. Studio solo verified 11 remapped press/release pairs and reset. Physical input and old mouse suppression open. See docs/evidence/M1-02-B.
M1-05-G IN PROGRESS | c113e08 zero.spec 10 passed. Profile client pose and HUD, reduce redundant render work in CyberView/FieldHUD. Check multiplayer and M1-06 controls.
M1-06-B IN PROGRESS | 46 baseline controls checks. Session hold and toggle, gamepad prompts, focus cancellation in ControlDesk, Inputs and ControlMath. Physical gate still open.
M1-05-G and M1-06-B READY FOR REVIEW. Timing reports, HUD top inset, hold/toggle, simulated Touch capture and desktop old mouse checks in docs/evidence/M1-05-G and docs/evidence/M1-06-B. 186 pure checks. Hardware and frame pacing gates open. First incomplete M1-02. M2-01 depends on M1-06.
M1-05-H / M4-02-A IN PROGRESS | Owner approved synthetic street athletes, ZERO first. Baseline bc4c8e9 zero.spec 10 checks. Profile render and replication, improve tests/ZeroMultiplayer, integrate synthetic ZERO with CyberView.
M4-02-A ZERO synthetic study READY FOR REVIEW. M1-05-H BLOCKED after low virtual memory and unexpected host restart. 186 pure checks and solo shell verified. Multiplayer and physical input gates open. M2-01 NOT STARTED. See docs/evidence/M1-05-H.
M1-05-I IN PROGRESS | f730282, 10 ZERO checks. Compare original Studio place offline from Rojo. Verify recovery and performance using single-editor tests without launching extra clients under memory pressure.
M1-05-I READY FOR REVIEW. Original place recovered in Edit, two stale test scripts removed. Single-client mixed pose median 1.45 to 0.70 ms, no stable whole-frame win. 196 checks. Device candidate local only. Severe phone throttling, no Roblox app. M1 hardware and multiplayer gates remain open. See docs/evidence/M1-05-I.
M1-05-I device timing build READY FOR REVIEW. Local Studio pass. Phone access and hardware testing remain blocked.

2026-12-17 M1-05-I private upload verified, S22 gameplay BLOCKED by heat. No asset changes. See docs/evidence/M1-05-I.

M1-02-C IN PROGRESS | 06f8ebd. A02/A03 cancellation in src/client/Inputs.luau. Exercise focus loss and stale touch gestures with tests/inputs.spec.luau. Baseline lune run tests/controls.spec.luau passed 57.

M1-02-C READY FOR REVIEW | Fixed stale touch slide cancellation across devices. 206 local checks, 10 simulated in Studio. First unfinished M1-02. Rollback 06f8ebd. Next verify Shift focus loss and mixed input in isolated Play per docs/evidence/M1-02-C. Private build unchanged. S22 thermal hold remains.
