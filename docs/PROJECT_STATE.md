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
