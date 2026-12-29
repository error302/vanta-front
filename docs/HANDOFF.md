2026-12-29 HARBOR-RELAY-35 READY FOR REVIEW (commit 11b0eda) | Solo Harbor Relay slice verified and captured in canonical solo Studio Play; no source change. Studio left in Edit, Rojo dry run 150 same. Clips, stills and logs in docs/evidence/HARBOR-RELAY-35/. Verified: ZERO/ARC-7/SPARK lobby and deploy, HUD, kit cycle with ammo and knife, sound objects, solo win "ALL RELAYS ONLINE" 21.73 s with return to lobby, timer/death return to lobby, FPS and TPS walk/sprint/jump/fire/reload metrics, 0 game script errors. Not verified: mouse-look, human input feel, TPS shoulder offset, touch/gamepad, frame time, TIME EXPIRED banner. Next: pick the next ready ticket from docs/BACKLOG.md (priority 2). Needs from Moe: a human solo relay playtest with real mouse and keyboard; approval before any publish.
2026-12-29 GAMEFEEL-34 READY FOR REVIEW (commit 427ecba) | Priority 1 remaining feedback plus damage direction indicator. Changed: new src/shared/HurtDirection.luau, AudioMixer, GameAudio, HarborOpponents, PracticeBot, DuelDamage, MovementFX, Pulse, KitDisplay, HudEvents, MatchOverlay, new tests/hurtDirection.spec.luau, tests/matchAudio.spec.luau. 57 suites pass, selene 0/0/0, stylua clean. Verified in canonical solo Play (Dead Harbor): deploy, jump, sprint, reload tap per level, damage marker for a real guard hit (two screenshots), death cue and respawn cue; 0 game script errors. Not observed: SpawnReady, HudPickup/Pickup triggers, live PvP round pop, touch/pad, frame time. Studio left in Edit, 150 mapped scripts same. Rollback only with git apply --reverse --check --ignore-space-change docs/evidence/GAMEFEEL-34/changes.diff. Next: priority 2 from docs/BACKLOG.md (owner list); before/after clips for priority 1 are still open.
2026-12-29 GAMEFEEL-33 READY FOR REVIEW | Priority 0 stability audit plus priority 1 effect slice. Read-only probe of the canonical Play session: no script errors (only the expected DataStore API-off rejection and pre-existing asset 203785492 warning). Studio stayed in another task's Play session, so the slice is not synced or run in Studio yet. Changed: EffectLevels, ProfileSchema, Pulse, MovementFX, FieldHUD, HudEvents, MenuApp, Screens, effectLevels.spec, ProfileSchema.spec. 56 suites pass, selene 0/0/0, stylua clean. Keep the working tree: the same files carry other authors' uncommitted work. Rollback only with git apply --reverse --check --ignore-space-change docs/evidence/GAMEFEEL-33/changes.diff. Next: wait for canonical Edit, preflight, sync the ten files, then run the SETTINGS and Dead Harbor checks and capture before/after clips in docs/evidence/GAMEFEEL-33/README.md. First unfinished priority after this slice: the rest of priority 1 (reload, jump, sprint, pickup, spawn, death, round start/end feedback).

2026-12-28 MOVEMENT-STANCE-27 READY FOR REVIEW | Local checkpoint 9bab373 contains evidence and the verified incremental patch. Keep the dirty src, tests and shared docs as well as the untracked local captures. Mixed build 39f8173791f0a3e0. Start with python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check. Profile the large viewport on the final build and run VF_Recovery03 with memory headroom. Rollback check only with git apply --reverse --check docs/evidence/MOVEMENT-STANCE-27/changes.diff. Preserve the prior mixed changes. See docs/evidence/MOVEMENT-STANCE-27/README.md.

2026-12-28 MOBILE-HUD-26 READY FOR REVIEW | Open local-work/MOBILE-HUD-26/studio-evidence/compare.html and FOLLOWUP.md. Mixed build 5b24fccd7aac5239, 48 suites passed. Next test concurrent movement and aim on real hardware. Check the isolated rollback with git apply --check --reverse --ignore-space-change local-work/MOBILE-HUD-26/studio-evidence/left-thumb.patch before any reversal. Preserve the shared tree. Canonical Edit restored. No publication.

RECOVERY-16 / VISUAL-UX-04 / LOBBY-RENDER-20 READY FOR REVIEW | 2026-12-28. Tested the mixed working tree 9d4f54a382cd62b0 on base 06d3b28. All 144 mapped scripts matched canonical Edit after private play. The 46 suites passed. Keep the working tree and local-work/RECOVERY-16/tested23.json together. This pass preserves the parallel loadout, UI-MOTION-18 and movement changes. No publication. First open gate is the two-client test after a Windows memory failure. On a machine with sufficient headroom run python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check, then python local-work/RECOVERY-16/studio.py multi. Check for VF_TEST_CHECK before marking anything complete. Compare against the local before and review-input snapshots, never revert another author's work. See docs/evidence/RECOVERY-16/README.md for the exact scope, files and other blockers.
Local checkpoint c9e7a44 contains the isolated gallery, presentation, props and server corrections. The exact Play build includes additional shared source and tests. Keep the current workspace. The combined source delta is local-work/RECOVERY-16/combined-c9e7a44-9d4f54a382cd62b0.diff. It includes other authors. Its reverse check passed without changing files. Do not apply it to this working tree.

UI-MOTION-18 READY FOR REVIEW | 2026-12-28. Reference-matched Equipment and Score Rewards pages in Armory.loadout (original silhouettes, real trial/equipped/locked states, FieldKit HUD rail, 300/550/850 per-life rail) and locomotion repair in MovementFX/Inputs/TrainingView/HarborDrop. Actual Studio Play: desktop 1344x776 and phone-sim 807x429 captures, equip ZENITH/restore ARC-7, Gunsmith open/return, touch-open phone Loadout, FPS/TPS crouch-pron-dive-view/respawn samples with level camera and clean recovery; focused Lune motion/inputs/controls/camera/menu/mobileLayout/loadout pass; Selene 0/0/0; Rojo build; dry run 144 same. Canonical place 85291622942077 / universe 10787650062 v301, Studio instance changed 481e3513... -> 2b2601e8... during session. Blocked for DONE: no physical controller/phone hardware playtest; no two-human match; no locomotion video. Next: hardware controller + phone in-game touch run, then review. Evidence docs/evidence/UI-MOTION-18/README.md. Rollback local-work/UI-MOTION-18/backup; no commit/push/save/publish; Studio back in Edit.

INTEGRATION-17 BLOCKED (ECHO materials, menu icons) | 2026-12-28. Canonical Edit v301, 144 mapped scripts same. ECHO skinned preview idle/walk/front/back verified in actual Play, but body image 128982249020689 still white, head/hair images absent from owner inventory, upload_directories empty and Studio Play image decode failed for existing map art. Ten Forge icons cleaned locally (green matte removed) and staged in docs/evidence/INTEGRATION-17/preview.html; upload-ready copies now sit inside the candidate directory at candidate/icons_clean (10 PNGs) and candidate/echo_upload (body/head/hair: ECHO_body_color.png, ECHO_head_color.png, ECHO_hair_opacity.png); upload_directories is still empty (2026-12-28); no icons uploaded or wired, no source change (Screens hash restored), no save/publish. RIVET and concept sheets remain local/not import-ready. Next: owner adds upload directory and approves restricted head/hair images; then recheck Studio image delivery and wire. See docs/evidence/INTEGRATION-17/README.md.

ART-15 READY FOR REVIEW | 2026-12-27. Dead Harbor freight, helmet, first-person gloves, ARC-7 sockets, Spark and original PBR maps. Base 242b0e4. See docs/evidence/ART-15/README.md. Existing Play preserved. Next isolate the four owner reports on stance, melee, equipment and health. After Play ends independently run python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check.

FRONTEND-14 / TRAVERSAL-13 / POLISH-12 READY FOR REVIEW | Implementation ea43ea2. See docs/evidence/POLISH-12/README.md and local-work/POLISH-12. Leave the active Play session running per owner. On the next available Edit session run `python scripts/studio/sync_studio_mcp.py --identity-only`, `.\Start-VantaRojo.ps1 -Check` and `python tests/test_canonical_workspace.py -q` in the canonical Edit session. Recheck the 34 changed scripts with the scoped command in the evidence. First unfinished check is the two-client rerun for the final contest and capture indicators. The original two-client match passed with a shortened clock. Run a full human Domination match on production settings after the rerun. Check two eligible accounts for voice, physical phone and controller aiming and selection after rejoin. Confirm trial gear scope and A47. Rollback reference a546aec with local-work/POLISH-12/before and baseline.txt. Preserve the 75 inherited status entries plus later controller and trial loadout work. The local status has 86 entries after the scoped commit. No publish.

HUD-11 READY FOR REVIEW | Implementation 5516b19. Last tested with the integrated local changes on 4a598cc. Start with python scripts/studio/sync_studio_mcp.py --identity-only then .\Start-VantaRojo.ps1 -Check and python tests/test_canonical_workspace.py -q. Read docs/evidence/HUD-11/README.md. First unfinished gate remains a full two-human Dead Harbor Domination round with physical touch, pad and eligible voice. Confirm release kit scope and A47 before release. Rollback point is 4a598cc plus local-work/HUD-11/before. Preserve the 75 pre-existing status entries listed in local-work/HUD-11/baseline.txt. Studio is back in Edit.

MOB-10 READY FOR REVIEW | Implementation 9863602. Run python scripts/studio/sync_studio_mcp.py --identity-only then .\Start-VantaRojo.ps1 -Check and python tests/test_canonical_workspace.py -v. Use only the canonical Edit session. See docs/evidence/MOB-10/README.md. First unfinished gate is a complete two-human Dead Harbor Domination run with hardware touch, pad and eligible voice. Confirm production kit scope first. For rollback use 48bd04a plus the inherited state in local-work/MOB-10/before. Do not reset the shared workspace.

HUD-09 READY FOR REVIEW | Implementation 1bd1439 and the integrated local changes. Start with python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check. Confirm local-work/HUD-09/before remains available. Watch the captures listed in docs/evidence/HUD-09/README.md. First unfinished gate is a full two-human Dead Harbor Domination match with actual devices and voice. Rollback b30733a plus the pre-run files. Do not reset the combined worktree.

DH-PLAY-08 READY FOR REVIEW | Implementation c36a43e and the integrated local changes. Combined tree on 86baae4. First run python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check. Preserve the five integrated files in docs/evidence/DH-PLAY-08/integration.patch. They are already applied here. Watch local-work/DH-PLAY-08/Dead-Harbor-Playtest.mp4. Next test two human players through a complete Dead Harbor TDM round and verify voice and controls. See docs/evidence/DH-PLAY-08/README.md for rollback and other open gates.

RECOVERY-07 READY FOR REVIEW | Implementation 86baae4. Base 1b17e83 plus local work. Verify with python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check. See local-work/RECOVERY-07/HarborLap.mp4 and docs/evidence/RECOVERY-07/README.md. Verify human cornering and tap timing in the same place next.

RECOVERY-06 READY FOR REVIEW | Implementation 1b17e83. Base 90f1968 plus local changes. Verify with python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check. Review local-work/RECOVERY-06/Movement06.mp4, Harbor06.mp4 and docs/evidence/RECOVERY-06/README.md. Keep the three interleaved presentation files on disk. Next run a sustained private movement test before progressing the arsenal.

RECOVERY-05 READY FOR REVIEW | Local commit 90f1968 plus unstaged Pulse, TrainingView and MovementFX integration. Base 73e10c3. Start with python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check. Review local-work/RECOVERY-05/CameraComparison.mp4 and docs/evidence/RECOVERY-05/README.md. Keep overlapping Pulse, TrainingView and MovementFX changes intact.

RECOVERY-04 READY FOR REVIEW | Local commit 73e10c3. Tested with existing unstaged gameplay changes. Read docs/evidence/RECOVERY-04/README.md. Start with python scripts/studio/sync_studio_mcp.py --identity-only and .\Start-VantaRojo.ps1 -Check. Preserve uncommitted harbor and controls work. Recheck ECHO folder visibility. Rollback base b51e496.

ECHO-05 BLOCKED | Local commit b51e496. Canonical Edit rechecked with default device and 22 matching menu scripts. Concurrent gameplay and existing documentation changes remain uncommitted here. Studio-only motion inspector and ZERO mesh fallback tested on canonical solo Play. See docs/evidence/ECHO-05/README.md for commands, rollback ac76891 and local captures. Next check Studio upload directories and existing body delivery. Head and hair only approved as restricted images at zero cost. No authorizations for a new body, model or publication.

ONE EXPERIENCE | Source of truth is the single VANTA FRONT experience: Studio name `vanta front`, PlaceId `85291622942077`, universe `10787650062`. Extra local PlaceId 0 review and work files are leftover copies, not the destination. Do not open them. Do not create another experience, another place file, or another Desktop folder. Do not publish.

2026-12-24: Studio was on `places/MENU-INTEGRATE-01-after-review.rbxl` (PlaceId 0). That file was closed without saving. `vanta front` was opened. Mapped scripts were synced into it (16 updated, 5 created, then dry-run `same=117`). Overwritten Studio sources are backed up at `%TEMP%\opencode\studio-sync-backup\20261224-160358`. The already-owned human ZERO model `117912996699104` was inserted as `ReplicatedStorage.VF_HumanZeroAssets_DEV_ONLY.HumanZero` (11 MeshParts, 19 Bones, 0 animations). Curated harbor was already in the place. `save_place` reported Team Create version **157**, status Saved, not published. After Play, `game.PlaceVersion` still read **156**; record both. Solo Play at 873×484 on PlaceId `85291622942077` showed the LOBBY-07 PLAY, STORE, and CAREER screens, including STORE/CAREER titles at the top and the current olive human ZERO in the terminal gallery. Logo is the procedural shield because EditableImage is not accessible. DataStore load failed because Studio API access is off. **1344×756, 573×372, touch, gamepad, two-client, and SETTINGS/CHALLENGES/LOADOUT/OPERATORS captures on this place: NOT RUN.** Not AAA. Not DONE. No commit, no push, no publish.

Local leftovers were not deleted. `places/LOBBY-07-review.rbxl` and `places/LOBBY-07-work.rbxl` still hash `4F36C3AC…226C`. Studio's local start-page list is still cluttered by those agent copies. First unfinished check: owner review of VANTA FRONT Play, then 1344×756 / narrow / touch / gamepad / two-client. Rollback: place version history before the version-157 save, or the Studio source backup above. Dirty tree preserved.

LOBBY-07 historical local review | Local `places/LOBBY-07-review.rbxl` SHA-256 `4F36C3ACF8F2898DDAAB3944898F542186EF237DE15D3C9F1EB3355F37E3226C`, PlaceId 0, not published. Those stills are historical only. Do not open that file as the working place. Evidence `docs/evidence/LOBBY-07/README.md`.

LOBBY-06 READY FOR REVIEW | Last tested build: local `places/LOBBY-06-review.rbxl` SHA-256 `DDD93B51BC06F616C35375B3F5930CC70E0F838B8547226177438141AB7EDE2F`, PlaceId 0, not published. Open that file and review `docs/evidence/LOBBY-06/00_before_play.png`, `00_before_settings.png`, `00_before_narrow_play.png`, `00_before_narrow_operators.png`, `21_reopen_play.png`, `21_reopen_settings.png`, `21_reopen_operators.png`, `21_reopen_store.png`, `21_reopen_narrow_play.png`, `21_reopen_narrow_settings.png`, `21_reopen_narrow_operators.png`. LOBBY-05 `places/LOBBY-05-review.rbxl` hash unchanged (`694B09DD…F3333`). RESCUE-01 / LOBBY-04 / LOBBY-03 / ZERO-ARM-01-work hashes unchanged. First unfinished check: owner review of the spacing stills, then 1344×756 / touch / gamepad / two-client. Remaining: not fully AAA, dense LOADOUT, compact narrow OPERATORS without portraits, SETTINGS/CHALLENGES/CAREER scroll, STORE chips close to the footer, olive ZERO, primitive gallery. Rollback: open `places/LOBBY-05-review.rbxl`. Evidence docs/evidence/LOBBY-06. Dirty tree preserved. No commit.

LOBBY-05 READY FOR REVIEW | Last tested build: local `places/LOBBY-05-review.rbxl` SHA-256 `694B09DDFE83EE84B7C7AFBAA99F32EBAC3A2822C05622A4BBA480A7A95F3333`, PlaceId 0, not published. Open that file and review `docs/evidence/LOBBY-05/00_before_back_focus.png`, `00_before_art.png`, `21_reopen_lobby.png`, `22_reopen_back_focus.png`, `23_reopen_narrow.png`, `24_reopen_narrow_back.png`, `02_art.png`. RESCUE-01 `places/RESCUE-01-review.rbxl` hash unchanged (`C498A945…F906D`). LOBBY-04 hash unchanged (`2D1AC8EE…64A1D`). ZERO-ARM-01-work hash unchanged (`9C53B6A9…C71F9`). First unfinished check: owner review of the BACK focus stills and remaining olive ZERO, then 1344×756 / touch / gamepad / two-client. Remaining: planted idle only, primitive gallery, combat HUD during harbor walk, olive/flat ZERO. Rollback: open `places/RESCUE-01-review.rbxl`. Evidence docs/evidence/LOBBY-05. No commit.

RESCUE-01 READY FOR REVIEW | Last tested build: local `places/RESCUE-01-review.rbxl` SHA-256 `C498A94568F3E0A054721D63C6DE4E2B0F8AA052C902DAB45A8B78F46EDF906D`, PlaceId 0, not published. Open that file and review `docs/evidence/RESCUE-01/00_before_lobby.png`, `00_before_narrow.png`, `21_reopen_lobby.png`, `23_reopen_narrow.png`, `07_operators.png`, `15_harbor_walk.png`, `18_return_lobby.png`, `walkthrough.mp4`. LOBBY-04 `places/LOBBY-04-review.rbxl` hash unchanged (`2D1AC8EE…64A1D`). ZERO-ARM-01-work hash unchanged (`9C53B6A9…C71F9`). First unfinished check: owner art review, then 1344×756 / touch / gamepad / two-client. Remaining: planted idle only, primitive gallery, combat HUD during harbor walk, gold PLAY focus ring after some tab clicks. Rollback: open `places/LOBBY-04-review.rbxl` or `places/ZERO-ARM-01-work.rbxl`. Evidence docs/evidence/RESCUE-01. No commit.

LOBBY-04 READY FOR REVIEW | Last tested build: local `places/LOBBY-04-review.rbxl` SHA-256 `2D1AC8EFFF068C67073FA3381E68A64165DE8E34FD22FC5F000142DB55164A1D`, PlaceId 0, not published. Open that file (or the matching work copy) and review `docs/evidence/LOBBY-04/00_before_lobby03.png`, `01_art_only.png`, `03_lobby.png`, `07_narrow_play.png`, `04_settings.png`. LOBBY-03 `places/LOBBY-03-review.rbxl` hash unchanged (`553EB0C1…4FF9`). Parked benchmark for next noncombat visual pass: `docs/evidence/VISUAL-REF-THREADS-01/README.md` (Threads scumlordart clip; presentation/lighting/camera/movement only). First unfinished check: owner art review, then 1344×756 / touch / gamepad / two-client. Rollback: `LobbyEnvironment.InteriorGallery = false` or open LOBBY-03 place. Evidence docs/evidence/LOBBY-04. No commit.

LOBBY-03 READY FOR REVIEW | Last tested build: local `places/LOBBY-03-review.rbxl` SHA-256 `553EB0C10D7CA77C80E6BA26B6EA82E05FAA96399BA79A47CC04EAB060FA4FF9`, PlaceId 0, not published. Open that file and review `docs/evidence/LOBBY-03/01_lobby.png`, `09_narrow_lobby.png`, `12_narrow_play.png`, `08_return_lobby.png`. First unfinished check: owner review, then 1344x756 / 750x381 / touch / gamepad / two-client if a session can set those sizes. Keep harbor and ZERO until art passes. Do not open live place 85291622942077 unless asked. Rollback: `places/RECOVERY-02-review.rbxl` SHA-256 `B7623C7D62EACD2788D2AF9455F2D2437FEDB0FB428BBB2301A9B12AB2DC9207`. Evidence docs/evidence/LOBBY-03. No commit.

OPERATOR-02 REJECTED | NACRE failed director review. Sketchfab download blocked; do not bypass Chrome or keep hunting. Preserve NACRE/Rocketbox/KINETIC sources. Do not replace ZERO. Evidence docs/evidence/OPERATOR-02. No commit.

OPERATOR-01 IN PROGRESS | KINETIC failed the visual gate; do not resume procedural reconstruction. Rocketbox Male_Adult_04 local review is in local-work/art-sources/ROCKETBOX_MIT_REVIEW/local_review (blend/glb/renders, LICENSE_RECEIPT.txt). Evidence docs/evidence/OPERATOR-01 including rocketbox/. Native rest is valid; idle/walk deform; hands still clip the jacket. Next: director review of rocketbox/Male_Adult_04_deform_contact.png and rest turnarounds. Do not replace olive ZERO or upload. RECOVERY-02-review.rbxl unchanged. No commit.

RECOVERY-02 READY FOR REVIEW | Local PlaceId 0 Play of places/RECOVERY-02-review.rbxl SHA-256 B7623C7D…9207. Capture 1746x968: ZERO boots meet the harbor asphalt and contact shadow; helmet clears the top nav. Idle plays from the locally baked VF_ZERO_MenuIdle_Prototype_4s clip. 1344x756 and 750x381 NOT RUN. Shield logo fallback. Next: owner review of 01_lobby.png and 02_feet_contact.png, then original non-military character art in Blender. Do not open live place 85291622942077 unless asked. Evidence docs/evidence/RECOVERY-02. No commit.

RECOVERY-01 REJECTED | 15_verify_lobby.png showed ZERO floating above a detached oval. Do not treat that occupancy claim as grounded.

PLAY-FEEL-01 READY FOR REVIEW | First playable-fight slice. Local PlaceId 0 Play of places/ART-INTEGRATE-01-lobby-review.rbxl SHA-256 1F198097…4F71 recorded lobby → deploy → fight → death → respawn. Holding W alone had started tactical sprint at speed 26 / FOV 88; keyboard and gamepad now walk at 14 / FOV 80 until Sprint is held, and Shift+W still reaches tactical. Stop residual stayed ~0. Fire consumed ammo 30 → 29 after the gate. Nova now uses encounter defaults (2 shots × 7 damage); Studio walk retest left health 87 instead of ~20. The review rbxl on disk was not saved; retests synced the changed Luau files into the open Edit session. Next: ARC-7 hit feedback, then two-client Dead Harbor. Do not open live place 85291622942077 unless the owner asks. Evidence docs/evidence/PLAY-FEEL-01. No commit.

ART-INTEGRATE-01 READY FOR REVIEW | Last tested build: local places/ART-INTEGRATE-01-lobby-review.rbxl SHA-256 1F198097…4F71, PlaceId 0, not published. Human ZERO and curated harbor are visible in the lobby; ZERO is a static cosmetic preview because the imported model has no Animation clip. Next: recapture 1344x756 and 750x381 on that local file only. Do not open or sync live place 85291622942077 unless the owner asks. Rollback: reverse only this pass's lobby art files. No commit.

MENU-INTEGRATE-01 READY FOR REVIEW | Canonical repo now holds the candidate menu polish and lobby visual correction. Last tested build: local `places/MENU-INTEGRATE-01-after-review.rbxl` SHA-256 `5893BA1C…9488`, PlaceId 0, not published. First unfinished ticket remains the existing physical/device gates; next menu action is recapture 1344x756 and 750x381 on that local file only. Do not open or sync live place 85291622942077 unless the owner asks. Folder archive notes are in docs/evidence/MENU-INTEGRATE-01/README.md. Rollback: reverse only this pass's menu/lobby files. No commit.

CURATED-ART-01-A READY FOR REVIEW | Private import integrated into lobby 85291622942077 behind Config/LobbyEnvironment (asset 112379228547797, isolated group ReplicatedStorage.VF_CuratedHarborAssets_DEV_ONLY, runtime Workspace.VF_LobbyStage.CuratedHarbor). Map/logo/operator/fallback preserved. Desktop 1344x756 and compact 750x381 captured. Native 17.06 ms avg / 19.73 p95 vs 16.67/18.19 before; 16:9 emulated 29.92/40.25 vs 26.00/30.45. Three lobby-practice-lobby loops pass with real keyboard movement (deploy/return via VF_Menu remote, not physical buttons or two clients). Place v154, NOT PUBLISHED. Runtime blocker: EditableImage is disabled in the experience, so the logo shows the procedural shield fallback in Play; no security setting changed. Real touch/gamepad, two clients and phone performance NOT RUN. Evidence docs/evidence/CURATED-ART-01.

CURATED-ART-01 READY FOR REVIEW | Curated harbor lobby candidate rendered in Blender at 1344x756 (43,471 tris) from a few CC BY/CC0 assets; Danly operator and full container pack excluded. Roblox import BLOCKED on owner approval for an upload directory + GLB upload. Native lobby measured 16.67 ms avg / 18.19 p95 (60 FPS cap); 16:9 emulated 26.00 / 30.45. No place or source overwritten, no upload or publish. Evidence docs/evidence/CURATED-ART-01.

FREE FOR ALL mode | Added mode id `FREE FOR ALL` (last standing wins): GameModeConfig entry (teamSize=1, scoreLimit=1, timeLimit=480, killPoints=0, livesPerRound=1), ModeEngine totalAlive/last-standing finish (reason `LAST STANDING`, winner Lumen/Vanta/Draw), Armory playlist entry (FFA), MatchOverlay icon `✚` and status `LAST STANDING`. All 33 Lune suites pass, stylua clean on changed files, selene no new errors; Studio runtime NOT RUN. See docs/evidence/FFA-01. Rollback base 06e2f21.
QUALITY-01-BRAND READY FOR REVIEW | The real VANTA FRONT logo now renders in the lobby/header and loading screen from the owner's local pixel deck; the bypass that forced the procedural shield is gone and BrandAssets IDs stay 0 (no invented ID, upload or permission change). Studio at 1344x756 and 750x381 confirms the emblem and a compact layout with no overlap and Deploy visible. StudioMark remains the studio-intro fallback. Transient intro/loading frames not captured; two-client, touch and device checks open. Place saved v150, not published. Evidence docs/evidence/QUALITY-01/README.md. Rollback: place version history.

QUALITY-01 READY FOR REVIEW | Recovery sprint on the existing project (no new features). Lobby restructured to the reference: minimal left briefing, dedicated playlist view, kit plus one bottom-right DEPLOY, six tabs with CAREER on the rank badge, accessibility text scale, narrow-screen stacking; operator camera reframed and the tested menu-only LobbyPerformance idle adopted; harbor moved to darker dusk with fog, wet puddles and calmer rain. Baseline frame times 21.99 ms avg / 28.51 p95 / 34.12 worst at 873x484; residual stop momentum recorded for the game-feel pass. 35 suites, selene src, stylua and rojo build pass. Studio 16:9 lobby, the 3x lobby-practice-lobby loop and frame times now verified on place 85291622942077 (saved v148, not published). Multi-client, touch and device checks remain open. Next: reconnect Studio to 85291622942077, sync, capture 1344x756 and device sizes, run the loop. Evidence docs/evidence/QUALITY-01/README.md. Rollback: place version history.

MERGE-01 READY FOR REVIEW | One VANTA FRONT: the full repo (110 source files) is merged into place 85291622942077 with Rojo 7.7.1 and saved as place version 141 (NOT PUBLISHED). Studio Play at 873x484 booted clean and the lobby, CAREER and STORE rendered; a real playScreen parent bug was found and fixed. DataStore round-trip is blocked until Studio API access is enabled (the fallback correctly wrote nothing). Next: enable API access and test save/rejoin, then input/two-client/device checks and the ZENITH GLB import. Evidence docs/evidence/MERGE-01/README.md. Rollback: place version history.

M7-01-A READY FOR REVIEW | Profile persistence foundation. Pure ProfileSchema (58 checks) + server ProfileStore (DataStore, dirty autosave, BindToClose, failed load never saves). Wired settings, remaps, operator, Gunsmith build, shots/hits; saved binds apply silently; Armory starts from the saved build. 34 suites pass, selene src 0/0/0, stylua clean, rojo build exit 0. Studio DataStore round-trip, rejoin, API-off fallback and two-server checks NOT RUN. Known limitation: last-write-wins across servers. Next: enable API Services, open places/M7-01-A.rbxl, change a setting/remap/attachment/operator, stop, rejoin, verify. Evidence docs/evidence/M7-01-A/README.md. Rollback 06e2f21 plus preserved owner edits.

VF-UI-07 READY FOR REVIEW | Lobby/Armory/marksman pass on codex/harbor-gameplay. PLAY rebuilt toward the reference (playlist header, map preview mode strip, Harbor/Practice, Deploy subtext, game modes), CAREER rank ladder, STORE wallet/planned catalog, Gunsmith 6 sockets / 729 builds with named options, sniper procedural previews, and a real Blender 5.3 build/GLB/render of ZENITH. Repaired HEAD ModeEngine syntax and RelayTraversal attrs bugs. All 33 Lune suites pass, selene src 0/0/0, stylua clean, rojo build exit 0. Studio visual/input/multiplayer/device checks NOT RUN (no Studio connected); Blender MCP NOT CONNECTED (local headless render used). Next: open places/VF-UI-07.rbxl and check the lobby at 1920x1080, 873x484 and 750x381; then LOADOUT -> ZENITH inspection and all six Gunsmith sockets. Evidence docs/evidence/VF-UI-07/README.md. Rollback 06e2f21 plus preserved owner edits.

MAP-10 READY FOR REVIEW | Offline rebuild tag Atlas24 (rojo build, Harbor bake, gallery bake, all Lune specs, selene 0/0/0, stylua clean) with preserved owner edits in ControlDesk, HarborHorizon, TrainingView, LobbyStage, MenuApp, Screens, MenuState, tests/menu.spec plus new CameraPolicy, camera.spec and cursors.spec; tests/inputs.spec gained Lobby13 reproduction checks (77 checks). Studio runtime, device and performance gates NOT RUN (no connected Studio session). Evidence docs/evidence/MAP-10. Scenario matrix and logs in docs/evidence/MAP-10/README.md. Rollback 06e2f21.
MAP-09 READY FOR REVIEW | Implementation b163dda, Atlas22 on codex/harbor-gameplay. Four revised arenas and a five-map comparison at docs/evidence/MAP-09/index.html. All 31 suites, Selene and StyLua passed. Open docs/ATLAS22_AGENT_HANDOFF.md and begin MAP-10 with Studio Server and three clients in places/DeadHarbor-Atlas22.rbxl. First test same-server pairing, then leave with two still playing. Use places/MapReview-Atlas22.rbxl only for visual inspection. Multiplayer, physical controls and performance remain open. Rollback e90f028.

MAP-08 + LOBBY-10 READY FOR REVIEW | Implementation ce7d896, Dock20, codex/harbor-gameplay. Local only. See docs/evidence/MAP-08/README.md for warehouse rooms and docs/evidence/LOBBY-10/README.md for stage checks and the Studio video. Play places/MapReview-Dock20.rbxl and press 5 to inspect the dock. Use places/DeadHarbor-Dock20.rbxl for the game. First unfinished gate is multiplayer and device verification. Run Server & Clients with two players, cancel and rejoin the local queue, add a third and confirm a departure leaves two playing. Test death during pause, results, Play Again and rotation. Rollback 301ea9f.

MENU-01/02 captured baseline and layout. MENU-03/04 checked Zero, Nova and all seven tabs. MENU-05/06 checked local cancel and three solo return cycles. MENU-07 recorded Deploy.mp4. MENU-08 added respawn input guards and tests. Detailed paths, evidence and pending steps are in [the stage log](evidence/LOBBY-10/README.md).

MAP-07 READY FOR REVIEW | Implementation cb8367d, Map08 on codex/harbor-gameplay. Open docs/evidence/MAP-07/index.html for five Studio captures and five Blender studies. Play places/MapReview-Map08.rbxl for the gallery, or places/DeadHarbor-Map08.rbxl for gameplay. All 31 suites, Selene and StyLua passed. Next check a two-client exit and new deployment, then 6v6 readability and low-device performance. See docs/evidence/MAP-07/README.md. Rollback 9c322f8.

PLAY-06 READY FOR REVIEW | Implementation 092559a, Response23 on codex/harbor-gameplay. Five local modes, server rotation and firearm-gated solo Harbor. 30 suites pass. Studio solo win 24.10 s on Response20. Response23 playlist replication verified, visual retest blocked at 1x1. First unfinished check is live multiplayer. Open places/DeadHarbor-Response23.rbxl alone on a graphics-capable machine and start two clients for Kill Confirmed as detailed in docs/evidence/PLAY-06/README.md. Rollback 000f7d8 predates inherited Gemini changes.

PLAY-05 READY FOR REVIEW | Response19 implementation 4c93490 on codex/harbor-gameplay. Three solo encounters, warning indicators, sight-dependent capture speed and session best. 29 suites and solo keyboard win in 33.26 s. See docs/evidence/PLAY-05/README.md. Next run the aimed and smoke routes in places/DeadHarbor-Response19.rbxl alone. Multiplayer blocked by Studio graphics memory crash, physical controls and new tester assessment open. Rollback 47721c1.

PLAY-05 IN PROGRESS | Deliverable A (Quay/NOVA alone) committed on local branch `codex/harbor-gameplay` from checkpoint `4798ecf`; build `Response16` SHA-256 `31F2A7AB1BA0AF109BB30CFD7E5F9EB9BA5CF3A2857C42D0E888C99CC57BBAF1`. Baseline and before/after Quay timings: `docs/evidence/PLAY-05/BASELINE.md`, `DELIVERABLE-A.md`, `logs/Response16-gates.txt`. 29 suites pass untagged and tagged, selene 0/0/0, stylua clean, `git diff --check` clean. Studio Play, full normal-input 60-90 s clip, two-client TDM join/leave and device checks: `BLOCKED — awaiting owner Studio session`. Next action: implement Deliverable B (Exchange KIFARU lane-commit relocation with safe alternative, North Shed ECHO flank + recovery window + unmistakable completion cue/result, enable brain on all lanes, verify 1->2->1 deployed in capture/combat/results, clean solo restore, Practice isolation), build fresh tag and run full gates. Rollback point `4798ecf`. No push.

PLAY-04 READY FOR REVIEW | Response10 implementation 7699925 on PLAY-03 c84ea9d. ZERO Blender clips and detailed v004 scene, shared gameplay motion curves and forward sprint control. 26 suites and local solo module run passed. See docs/evidence/PLAY-04/README.md. Open places/DeadHarbor-Response10.rbxl in Studio Edit and run tests/ResponseDuel.studio.luau. Peer animation, S22 and controller checks remain. No uploads. Rollback c84ea9d.

PLAY-03 READY FOR REVIEW | Response09 completed scripted TDM 50-4, 53 respawns. Response09b passed solo but multiplayer retry timed out waiting for both clients at 780s. Run tests/ResponseDuel.studio.luau in isolated local Response09b Edit with Studio connectivity restored. Physical phone and controller still unavailable. See docs/evidence/PLAY-03/README.md. Rollback 1d0e3b5.

PLAY-02 READY FOR REVIEW | Local Response08b implementation c2a16db from 5791fa3. Input recovery, local shot feedback, two-client 3�1 and simulated touch verified. Evidence docs/evidence/PLAY-02/README.md. Rollback 5791fa3. First open check is physical input. Run adb devices -l and verify S22 identity before an owner-authorized private device test. No public deployment. Controller, physical multitouch and higher streak tiers still open.

VF-UI-06 / PLAY-01 | READY FOR REVIEW | Local Tempo07d implementation 3d0cb07 from 18c298c. Shared lobby header, session classes, cosmetic roster, FPS default, faster handling and uninterrupted solo Harbor respawn. See docs/evidence/VF-UI-06/README.md. Rollback 18c298c. First unfinished check is input recovery on focus and respawn. Open places/DeadHarbor-Tempo07d.rbxl, Play, deploy Harbor, switch away and back during death, verify VF_Training.Enabled, movement and shots on the first live frame. Then run two-client TDM and physical touch/controller checks. VF-UI-05 acceptance and release gates remain open.

# VF-UI-05 | IN PROGRESS | 2026-12-20

VF-UI-05 IN PROGRESS | Owner-approved local Studio equipment exception. Status strip, radar, perspective, peer names and test gear. Baseline VisualUI04c, 24 specs. Local test builds now enable Frag/Smoke and the scorestreak triggers (300/550/850 tiers drive sweep, blackout and squad resupply); slot taps cycle Gun->Knife->Fists; kit display shows real weapon names (ARC-7/Knife/Fists); "EDIT HUD" became "EDIT KEYS"; Fists added to the perspective options; mobile map sizing unified. Offline gates: all Lune specs pass, selene 0/0/0, stylua clean. Studio verification in the built local test place still NOT RUN. Rollback VisualUI04c.

# VF-UI-04 | READY FOR REVIEW

VF-UI-04 READY FOR REVIEW | [Shared stance and visual comparison](evidence/VF-UI-04/README.md). Open places/DeadHarbor-VisualUI04c.rbxl and test LOW swipe, dive queue and chat overlap with two clients and touch. Rollback VisualUI03.

# VF-UI-03 | READY FOR REVIEW | 2026-12-20

VF-UI-03 READY FOR REVIEW | [Combat overlays](evidence/VF-UI-03/README.md). Open places/DeadHarbor-VisualUI03.rbxl for two-client and phone contrast checks. Rollback VisualUI02b.

# VF-UI-02 | READY FOR REVIEW | 2026-12-20

Open places/DeadHarbor-VisualUI02b.rbxl in a separate Studio session. Compare Play, Operators and Loadout at 873 × 484, then check NOVA exposure and the mobile match overlay. Rollback visual baseline is places/DeadHarbor-VisualUI01d.rbxl. [Evidence and remaining checks](evidence/VF-UI-02/README.md).

# WP-01 audio sources (CC0) | IN PROGRESS | 2026-12-20

Eight CC0 1.0 tracks from the OpenGameArt Dark Sci-Fi Audio Pack under assets/audio/cc0 with manifest, register rows and the pure source mapping src/shared/Cc0Audio.luau (audio.spec 265 checks). Runtime silent until owner upload/registers IDs; no seamless loops. See docs/evidence/WP-01.

# VF-UI-01 | READY FOR REVIEW | 2026-12-20

Open `places/DeadHarbor-VisualUI01d.rbxl` and follow [the device and match checks](evidence/VF-UI-01/README.md). The first unfinished task is two-client, physical touch and controller verification for the visual pass, alongside the existing M1-02-C gate. Source changes are local on `main` at `6dd33b9`, layered over existing in-progress edits. For rollback, use that commit as the reference and reverse only the VF-UI-01 UI and presentation changes. Do not reset the mixed working tree. The asset register is unchanged because the new UI uses programmatically drawn elements and existing typefaces.

# In-game cursor, crosshair, and run-fire polish | VERIFIED IN STUDIO | 2026-12-20

Uncommitted working tree on `main` (no commit, push, save or publish). Main place `85291622942077`, solo Play on Dead Harbor, returned to Edit after checks.

- `src/client/MouseLook.luau`: gameplay lock now hides the mouse arrow; F4, text entry, alt-tab, menu, death, touch and gamepad show it again. Lock/rotation restore and delta guard stay.
- `src/client/Pulse.luau`: centered aim dot and outlined ticks, wider running/bloom spread, reload progress bar, scaled red hit marker, and light first-person movement bob.
- `src/client/FieldHUD.luau`: red edge damage and low-health vignette.
- Verified with real OS input in Studio: TPS idle/run icon=false, LockCenter, centered crosshair; Shift+W+left click stayed Tactical and moved 55,57.75 -> 55,39.25 with ammo 24 -> 19. Reload 30% bar then ammo 24. V FPS hip/ADS switched dot and crosshair. F4 open icon=true/Default, closed icon=false/LockCenter. Text entry icon=true then release icon=false/LockCenter. Alt-tab blur icon=true then return icon=false/LockCenter. Low-health veil 0.91 -> 1.00 restored. Hit marker confirmed at scale 1.16. No new client errors.
- Run and shoot already works with left click while holding Shift+W; right-click aim still drops to Focus speed by design. Selene 0/0/0, stylua clean, all 24 specs pass, Studio sync 85 same.
- Exact next action: owner review; then touch/gamepad and two-client checks. No publish or save by agent.

# Desktop mouse-look | VERIFIED IN STUDIO | 2026-12-19

Uncommitted working tree on `main` (no commit, push, save or publish). Main place `85291622942077` returned to Edit after solo Play; Rojo synced.

- `src/client/MouseLook.luau`: locks the desktop cursor to center during third-person gameplay so native camera turns on mouse movement without right-click; sets `CameraRelative` rotation and turns the operator root yaw with the camera (mantles keep the server pose). Releases the cursor and restores rotation mode in the F2 menu, F4 settings, death/lobby, text entry, window focus loss and Roblox menu. First person keeps native lock.
- `src/client/TrainingView.luau`: drives MouseLook from the camera render step and releases on menu, death, character removal and lobby.
- `src/client/ControlMath.luau`: pure `heading(x, z)` helper; `tests/controls.spec.luau` 92 checks.
- `src/server/TrainingSession.luau`: rate-limited Facing reports apply directly so remote poses follow fast turns without the 12-degree correction stall.
- Offline gate: selene 0 errors/0 warnings/0 parse errors, stylua clean, all 24 specs pass, rojo build exit 0.
- Studio solo Play, Dead Harbor, real mouse input: 160 px right turned camera and root yaw together 0 -> -40° with no right-click (`LockCenter`, `CameraRelative`). 90 px down changed pitch -2.2 -> -17.6° and kept both yaws. F4 panel: cursor `Default`, mouse movement did not turn the view, real cursor click on CANCEL closed it and re-locked. F2 lobby: cursor `Default`; real cursor click on a menu button deployed and re-locked. Death/lobby also released the cursor.
- NOT RUN: two-client remote facing check, FPS V-toggle re-entry, gamepad/touch, physical device, commit/publish.

# AAA polish pass 3 | IN PROGRESS | 2026-12-19

Latest implementation commit `9000362` on `main` (not pushed). Studio: `vanta front` 85291622942077 synced (82 mapped scripts same). No publish/save.

Done (offline verified): ARC-7 procedural equip/aim/reload/inspect viewmodel state machine + rebuilt FPS hands; AudioMixer/GameAudio + 24 synthesized WAV sources (IDs 0, runtime silent until owner upload/registers); Harbor perf pass (single solver loop, distance-tiered cadence, minimap cull, glint throttle, menu/Low gating, server tracer/RaycastParams reuse). Movement: facing yaw + horizontal teleport-scale position correction (MovementReconcile, 44 checks). Dead Harbor: minimal TDM lifecycle (MatchRules/MatchService, 42 checks) wired for Dead Harbor. Gate: 22 Lune specs pass, selene 0/0/0, stylua clean.

Studio smoke (Play, Dead Harbor): match phase Active, clock ticking, scores 0/0, no VF_* Sound instances created (IDs 0). NOT RUN: isolated frame-time comparison, ARC-7 ADS/reload/inspect/footstep visual feel, audio audition, S22/mobile, multiplayer, 750x381, full MENU-07/08, M1-02-C physical input.

Open P0s: kill/score wiring + match HUD/result flow, position reconciliation beyond horizontal cap (no client report channel), ARC-7/audio Studio verification, authored weapon art.

Exact next action: wire server-side score events (bot/target elimination -> `MatchService.AddScore`) and expose a minimal match HUD; then Studio-verify frame delta vs 27.32 ms baseline and ARC-7 viewmodel states. After that return to M1-02-C physical input gate.

# DH-03 | READY FOR REVIEW | 2026-12-19

Tested implementation `e03a922`. Working tree clean after the local implementation commit.

Main VANTA FRONT only. [Two solo runs](evidence/DH-03/README.md) completed in Studio. The changed sources match Edit. Last confirmed save 83 predates DH-03. No publish. Rollback base 7d5b2a8. Keep Studio-only work.

Next check compact HUD clearance with Roblox controls visible in main place 85291622942077. Run Studio Play with PreviewMap DeadHarbor, deploy and compare Quay to the reset capture. Repeat with two clients. M1-02-C physical input remains open. Offline reproduction uses a fresh tag in place of MainCheckDH03b.

# MAIN-01 and DH-02 | READY FOR REVIEW | 2026-12-19

Implementation `ff94f95` on main. Studio save 83. Working tree clean after implementation. No push.

Use the original VANTA FRONT place 85291622942077, universe 10787650062, for ongoing development. Roblox Studio confirmed Team Create save version 83. No publish or audience change. All 73 game sources matched Edit. Keep the PROPOSED art separate from final approval.

Dead Harbor and Foundry share one project. The Edit view retains the original Foundry. Press Play and Deploy for Dead Harbor. To change maps, stop Play and set the PreviewMap attribute of ServerStorage.VF_Maps to TrainingFacility or DeadHarbor. Restart Play. The server stages the selected map in the simulation only. No separate experience or local place is required.

Both maps deployed in the main Studio session. KIFARU and ECHO passed return fire, damage, down credit and respawn checks. See docs/evidence/DH-02. Next check the occasional compact minimap overlap and full relay traversal in this same place. M1-02-C still needs physical input evidence. No multiplayer or device acceptance yet. Git rollback base 55eeb85. Preserve Studio-only changes when rolling back. The following entries are historical.

# AAA polish pass 2 | 2026-12-19 | IN PROGRESS

Follow-up on top of `895adf9`: aim validation and accessibility settings. 18 specs pass, selene 0/0/0, stylua clean. Studio-verified: normal fire decrements charge, off-cone shot rejected without spending ammo, then normal fire works (Dead Harbor). NOT verified: accessibility rows visually at 100/115/130% and color-blind ON (manual check needed; synthetic input cannot drive the menu steppers). No push/publish/save.

Exact next actions: in Play -> SETTINGS, press `+` on Text size and Color-blind palette at 873x484 and 750x381 and confirm redraw without clipping; then continue the first unfinished core ticket M1-02-C.

# AAA polish pass | 2026-12-19 | IN PROGRESS

Base `2857a5a` plus this pass's uncommitted work. Read `docs/AAA_GAP_TRACKER.md` first, then `docs/evidence/MENU-09/README.md` for the Studio checks that were actually run. Offline gate: 18 Lune specs pass, selene 0/0/0, stylua clean. Rojo live-syncs the repo into `vanta front` 85291622942077 (all mapped scripts matched at the last check).

Verified in Studio: camera recoil no longer moves the aim (0.00 deg drift over a 5-shot burst); rank badge; HUD hidden in menu; settings steppers; store empty state; map selector states; error302 intro; return-to-menu on death. NOT RUN: S22/mobile, multiplayer, 750x381, full MENU-07 checklist, MENU-08 footage, map activation without restart.

First unfinished core ticket stays M1-02-C (physical Shift focus-loss and touch slide-to-C). First open map task: runtime map switching (ADR-021) or verifying the staged Training Facility by restarting Play with `PreviewMap = TrainingFacility` in Edit.

Exact next steps:
1. In Studio Edit, set `ServerStorage.VF_Maps` attribute `PreviewMap = TrainingFacility`, Play, and run the practice-arena checks (Foundry, bot, trial display, movement). Then set it back to `DeadHarbor` and verify the relay path.
2. Owner manual camera check: aim, fire a magazine while moving the mouse; the view must follow the mouse. Repeat touch/controller.
3. Verify the LOADOUT page visual at 873x484 and 750x381 after the redesign, plus the operator previews.
4. Profile frame times on S22/low graphics before any FPS claim (desktop Studio measured avg 27.32 ms, p95 40.13 ms).
5. Do not publish or upload. `main` is ahead of `origin/main`; no push without owner authorization.

# OFF-2026-12-19 | Offline hardening pass | IN PROGRESS

Implementation commit `1fbf468` (rollback point `9c50811`; checkpoints `81823dd`, `aa90ad4`, `3ca5063` precede it). Last tested build for Studio/runtime remains DH01g `f499b4f` / MENU `5cd6be7` evidence; this pass connected to no Studio, so all run/visual/device checks in this section are NOT RUN. Working tree clean after the follow-up docs commit. No push, publish, save or upload.

First unfinished core ticket: M1-02-C (physical Shift focus-loss; touch slide-to-C and both finger release orders). First unfinished menu ticket: MENU-07 8-step Studio checklist. First unfinished harbor ticket: DH-02 Studio Play and KIFARU/ECHO roster probe. M1-06 stays gated on physical input; M2-01 gated on M1-06.

## What changed in `1fbf468`
- Harbor: new `src/client/HarborMath.luau` (pure `swing`, two-bone `leg`, wet-deck `mirror`); `src/client/HarborOpponents.client.luau` and `src/client/HarborReflections.luau` call it; fixed latent NaN/robustness cases; new `tests/HarborMath.spec.luau` (369 checks). Evidence `docs/evidence/DH-02/README.md`.
- Menu: `src/replicatedFirst/Startup.client.luau` (repeatable Retry, dismiss guard), `src/client/menu/DeployScreen.luau` (8 s timeout from `MenuTheme.Timeout`, failure render freeze, hidden buttons not selectable, fade cancel guard), `src/client/menu/Components.luau` (`Bind` helper, weak-key handlers), `src/client/menu/MenuApp.luau` (shared timeout, teardown restore), `src/client/menu/Screens.luau` (operator Return activation, dead code), `src/client/menu/LobbyStage.luau` (dead locals), `src/shared/Config/MenuTheme.luau` (`Timeout`), `tests/menu.spec.luau` (108 checks). Evidence `docs/evidence/MENU-08/audit-2026-12-19.md`, `docs/evidence/MENU-07/README.md`.
- A-02: `tests/check_zero_v002.py` FBX binary assertions; evidence `docs/evidence/A-02/offline-verification-2026-12-19.md` (also `docs/evidence/A-01/README.md`, `docs/evidence/A-02/v002/README.md` pointers; commit `3ca5063`).
- Harbor test/support asserts now carry messages; repo-wide `selene src tests` exits 0.

## Verified offline (2026-12-19, run from repo root)
- `Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName }`: 14/14 exit 0 (counts above; menu 108, HarborMath 369, HarborOpponents 3x901, HarborRelay pass, weapon 586, controls 71, motion 61, zero 20, bootstrap 22, config 32, inputs 10, practice 10, momentum 9, HarborMap output pass).
- `stylua --check src tests`: exit 0. `selene src tests`: 0 errors, 0 warnings, 0 parse errors, exit 0. `rojo build default.project.json -o places/DH02c.rbxl`: exit 0.
- `lune run tests/BuildHarbor.luau DH02c` (1065 details, 64 map objects), `lune run tests/HarborMap.spec.luau DH02c`, `lune run tests/ProbeRoster.luau DH02c`: all exit 0.
- `python tests/check_zero_v002.py`, `python tests/check_zero_manifest.py`, `python scripts/art/validate_asset.py assets/art/operators/op_zero/manifest_v002.json`: all exit 0.
- `luau-lsp analyze --platform=standard` on `MenuTheme`, `MenuState`, `MenuData`, `BrandAssets`: exit 0 (no definitions-file warning only); `tests/menu.spec.luau` keeps 5 pre-existing type errors.

## Artifacts (local only, places/ is gitignored)
- `places/DH02c.rbxl` SHA-256 `8E8931982695D98F697ADE218D653FB18ADF798BED924E26450E59DD255E8D85` (same bytes as `places/DH02b.rbxl`).
- `places/DeadHarbor-DH02c.rbxl` SHA-256 `D53B5A722B3FEE56DE5C8907741A15C158D8764230775F6EDA60355B66D692B1`.
- `places/Roster-DH02c.rbxl` SHA-256 `B7E545AE7FFC5539C495DABA4E69BEF851FB2CA073E78A9BA7D72EA217B0AA03`.
- `places/MENU-07b.rbxl` (250,045 bytes) and DH02b/DH01g artifacts preserved. DH02b and DH02c DeadHarbor/Roster hashes differ despite identical sources (cause not investigated; use one tag consistently).

## Exact next steps (in order)
1. Studio: open `places/DeadHarbor-DH02c.rbxl`, Play, Deploy. Watch NOVA/KIFARU/ECHO patrol and strafing (planted feet, no stretched legs), stow F2 lobby, and wet-deck lamp glints (should hide on Low graphics and when menu open). Record observations in docs/evidence/DH-02.
2. Studio: open `places/Roster-DH02c.rbxl`, Play, Deploy manually, leave controls untouched. Capture `[DEV_ONLY] ROSTER KIFARU ... result=PASS` and `ECHO ... result=PASS` output into docs/evidence/DH-02; then consider DH-02 READY FOR REVIEW.
3. Studio: run the 8-step MENU-07 checklist on a fresh `rojo build` place or `places/MENU-07b.rbxl`; pay attention to keyboard Return double-activation, gamepad B/Back, repeated Retry on startup failure, 8 s deploy failure wording, reduced-motion restart. Capture before/after screenshots for MENU-08.
4. Studio private place `125122094923832`: follow docs/evidence/A-02/offline-verification-2026-12-19.md section 7 for v002 3D Importer preview (preserve unsaved work; upload only if owner approved). Do not save/publish.
5. Physical gates unchanged: M1-02-C Shift focus-loss and touch-to-C in the original place; controller, S22 thermals, multiplayer.

## Known gaps carried forward
- Lobby/operator/weapon previews are procedural DEV_ONLY placeholders; BrandAssets IDs are 0 (silent audio, no uploaded logo); settings and reduced-motion persist for the session only (M7-01); STORE closed; Spark and Gunsmith not implemented; canonical ZERO rig not attached to lobby.
- Reduced-motion restart expectation in MENU-07 step 2 cannot pass until profile persistence exists.
- Deploy failure has two 8 s watchdogs (DeployScreen and MenuApp) that may race.
- A-02 v002 color, 1.80-stud fit, signed axes, anchors-as-Attachments and Play skinning are unverified until Studio import.

# Dead Harbor local playtest

Implementation checkpoint `f499b4f`. The tested DH01g tree also needs the six uncommitted files in src/client/menu (Components, DeployScreen, LobbyStage, MenuApp, Screens) and src/replicatedFirst (Startup). They contain earlier work mixed with the lobby and brand integration. Preserve them. Use the local package for exact playback.

DH-01 READY FOR REVIEW | 2026-12-19. Local Studio only. DH01g follows the DH01f combat test. PROPOSED ZERO kit, provisional concept 02 logo, three roster patrols and a 90 second relay. NOVA returned fire, took five hits, awarded one down and respawned. KIFARU and ECHO live combat, multiplayer, S22 and full traversal are pending. See docs/evidence/DH-01.

Open places/DeadHarbor-DH01g.rbxl in Studio. Press Play and Deploy. Test EXCHANGE and NORTH SHED against KIFARU and ECHO. Confirm that F2 removes the player from combat. First physical input gate remains M1-02-C. Rollback base d967e14. No shared save, upload or publish.

# MENU experience pass | 2026-12-19

Last tested build: offline only. Implementation commit `5cd6be7` on `main` (rollback point `ef03417`; the previously uncommitted DH-01/M1-04-H owner work is included in `5cd6be7`). Pushed to `origin/main` by owner request. No Roblox save, publish, upload or release action.

What changed: premium lobby/menu stack (`src/replicatedFirst/Startup.client.luau`, `src/client/menu/*`, `src/server/MenuService.luau`, shared `MenuTheme`, `MenuData`, `MenuState`, `WeaponFeel`, `BrandAssets`, `default.project.json` ReplicatedFirst mapping), menu-driven input lock in `Boot`, recoil/bloom/muzzle presentation in `Pulse` and `TrainingView`, sensitivity attributes in `ControlDesk`, prone roll and dive chains in `Motion` and `MovementConfig`, menu-driven Arc-7 cadence/spread and session shot stats in `TrainingSession`, original audio sources and generator under `assets/audio/menu` and `scripts/audio`, docs and evidence.

First unfinished ticket: MENU-07 (Studio functional/responsiveness/failure/performance checks) and MENU-08 (before/after footage). Existing M1-02-C physical input gate is still first unfinished core ticket.

Exact next step: open `places/Vanta-Studio-M1-04-H-r4.rbxl` or a fresh `rojo build default.project.json -o places/MENU-01-r1.rbxl` in Studio Play and run the 8-step checklist in `docs/evidence/MENU-07/README.md`. Expect: error302 intro -> loading screen -> lobby PLAY -> DEPLOY Training Facility -> controls restored. Keyboard/mouse, gamepad, touch; check F2 reopens the menu. Record screenshots in docs/evidence/MENU-08 and set MENU-07/08 status. Do not mark DONE without them.

Known gaps: procedural lobby/operator placeholder (canonical ZERO rig not attached), BrandAssets IDs 0 (silent cues, no logo images), settings session-only, store closed, operator equip changes preview/profile only, Spark and Gunsmith not implemented, controls remap stays in F4 panel.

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

Owner authorized pushing to `error302/vanta-front`. Implementation commit `9cac6af` landed all previously pending work: the production/operator bible, art locks, quality benchmarks, ZERO v001 bound body/FPS arms/proxy sources and exports, M1-04-E/F evidence, the uncommitted M1 presentation changes in `Pulse`, `ControlMath` and `TrainingView`, the art/build/audit scripts, and continuity docs. `.gitignore` now excludes Python bytecode. Working tree was clean before this docs note. No save, publish or Roblox release action accompanied this sync. Older entries below are historical.

# Studio checkpoint | f362294 | 2026-12-18

Studio reconnected on 85291622942077 (was in Play, now returned to Edit). Read-only source-fidelity check found `Inputs` at the stale `06f8ebd` revision while HEAD has the M1-02-C fix; owner approved sync. Commit `28fc82e` records the check, `f362294` records the sync: seven surgical edits brought Edit `Inputs` to hash `1915d9dd`, Play was restarted and the running client copy matched, then Play was stopped. Pulse/ControlMath/TrainingView uncommitted work was NOT synced. MCP `user_keyboard_input` set `IsKeyDown` but produced no `InputAction` events, so the focus-loss and mixed-input checks remain NOT RUN. No save, publish, upload or push. Exact next manual action: in this window hold Shift, switch windows, release outside, return; then test tap-slide to C within 0.62 s. A-02 still needs private place 125122094923832. Older entries below are historical.

# A-47 resume drill | 17e0af5 | 2026-12-18

Fresh-context agent verified offline recovery: branch `main` at `6543bd7`, 217 pure checks, selene clean, stylua clean after fix, Rojo build SHA256 `7F25049B87A8D11CCC92C38502D92893AD288C9D3F41E0810B8C8430D0350BDA`, and all A-02-B Blender/hash checks PASS. Commit `17e0af5` contains only the StyLua fix in `tests/ZeroMultiplayer.studio.luau` and `docs/evidence/A-47/resume-drill.md`. All other uncommitted owner work was preserved untouched. Studio MCP returned zero connected instances, so every runtime/Play/owner gate stays BLOCKED. Offline follow-up commit `dec8594` adds `docs/evidence/A-00-B/README.md` (AuditPreview PASS: 17 mesh bounds within 2.4e-7 studs, 15 joints structurally matched; legacy pivot drift 0.018–0.167 studs recorded as a known limitation) and `docs/evidence/A-02/axis_diagnosis.md` (v001 source transforms are identity and v001/v002 FBX export props are identical, and the apparent discrepancy came from comparing pivot dimensions with world dimensions). Exact next action: reconnect private place 125122094923832, read the CFrame of both v001 models, run the A-02-B 3D Importer preview in an isolated scene while preserving unsaved editor work, then the A-02 v001 checks. First unfinished core ticket remains M1-02-C. No save, publish, push or sync. Older entries below are historical.

# ZERO A-02 review

2026-12-18 A-02 IN PROGRESS · PROPOSED. Studio MCP found existing v001 body and FPS arms in private Edit place 125122094923832. Body scale/up axis PASS (1.798 studs; 16 Bones). FPS arms extents PASS, signed axes OPEN; seven source empty anchors did not become Attachments; no animation clip or deformation test. The bridge disconnected before screenshot save. No place save or publish was called. Exact next action: reconnect Studio, check the private place save state, capture isolated v001 images, check signed axes and grip anchors, then test skinning. v002 stays Blender-only for review. Evidence: docs/evidence/A-02/studio_v001_check.json. Rollback point for repo work: 6543bd7 plus preserved uncommitted v001 and A-01 files.

A-02-B implementation 7b560ca. Manifest hash normalized in follow-up. PROPOSED. Shared checkout contains separate uncommitted calibration, production bible, v001, M1 and documentation changes. Do not reset or sync over them.

2026-12-18 · A-02-B READY FOR REVIEW · PROPOSED. Bound ZERO v002 and dedicated FPS arms use the measured A-01 mapping and S=1.0. Blender only. Run python tests/check_zero_v002.py and read docs/evidence/A-02/v002/README.md before Studio work. Inspect local 3D Importer preview in an isolated place, preserving the unsaved private editor. Verify 1.80-stud fit, texture colors, bones and anchors. No approval, upload, gameplay replacement or publishing. Owner identity review and M1-02 hardware checks remain open. Rollback f3d69a9 plus preserved v001 and A-01 measurements.

# Reticle verification pending

A-01 READY FOR REVIEW | 2026-12-18. Studio measurement done in private test place 125122094923832 (Studio 0.751.0.7511587, Edit, unsaved, not published). Model asset 86247066234035 in Workspace.A01_Calibration_Test. S = 1.0 stud per Blender unit; cube 1×1×1 matches a 1×1×1 Studio Part; axis map Blender +X→Studio −X, +Y→+Z, +Z→+Y up, front −Y→−Z, not mirrored; pivot at Blender world origin; bones CalRoot→CalJoint1→CalJoint2 keep rest offsets. Model upload drops Action and plain colors. Studio built-in 3D Importer test (2026-12-18, same unsaved place): Action PASS as KeyframeSequence `Scene` in ServerStorage.RBX_ANIMSAVES (31 keyframes, Loop true, Priority Action, CalJoint2 90° at 0.5 s); plain colors still grey. Textured test FBX variant (UVs + solid PNGs) assigns 6 Approved image TextureIDs, but rendered color is PENDING visual check. Material color stays OPEN. studioMeasured filled in assets/art/_shared/import_calibration.json. Evidence: docs/evidence/A-01/studio_measurements.json, studio_3d_importer_test.json and studio_import.png. Blender source hashes unchanged (blend 7cf8abaf…, fbx 1a8de13c…). First unfinished core ticket remains M1-02. Next exact action: reopen private place 125122094923832 and check whether `Workspace.vf_calibration_v001_textured_uv` renders the TextureID colors; mark color PASS or find a working color path. Then owner/Codex review A-01, then A-02 bound ZERO at S = 1.0. Use the 3D Importer path for animated assets. No publish, no push. M1-04-F stays READY FOR REVIEW.

M1-04-F READY FOR REVIEW | cd121e7 plus uncommitted changes. E screenshots and exact tested.patch in docs/evidence/M1-04-E. Studio Edit 125122094923832 may retain temporary E source. Automatic approval review disconnected before restore, lint recheck and commit. First compare the three scripts against E and restore only matching temporary changes to cd121e7. Then open places/Vanta-Studio-M1-04-F.rbxl locally. See docs/evidence/M1-04-F. F has 217 local checks, Studio alignment pending.

# Quality benchmark checkpoint

M1-04-E READY FOR REVIEW | rollback cd121e7. Read VANTA_FRONT_OPERATOR_MAP_AND_ANIMATION_BIBLE.md and docs/ART_LOCKS.md. A-00 and WP-00 incomplete. First core gap M1-02 focus loss. M1-04-F next. Studio stopped in Edit after testing temporary scripts. Check docs/evidence/M1-04-E before sync. Do not publish. Keep S22 idle.

# Controls checkpoint | 808064a

M1-02-C READY FOR REVIEW | Fixed stale touch slide cancellation across devices. 206 local checks, 10 simulated in Studio. First unfinished M1-02. Rollback 06f8ebd. Next verify Shift focus loss and mixed input in isolated Play per docs/evidence/M1-02-C. Private build unchanged. S22 thermal hold remains.

# S22 private test checkpoint

M1-05-I | 2026-12-17 | Private upload verified, S22 run BLOCKED. Build e041d9a at 8afb3ec. Studio File > Publish > Me, Team Create off, Next. Open Cloud GET /cloud/v2/universes/10789359474 returned 200 PRIVATE, mobileEnabled true, root place 125122094923832 (VANTA FRONT - S22 Test). Original 85291622942077 untouched. adb get-state, shell getprop ro.product.model, shell pm list packages com.roblox.client, shell dumpsys thermalservice and shell dumpsys battery confirmed SM-S901U, Roblox installed, thermal status 4 and battery 49.4 C. No phone launch. After cooling run adb shell dumpsys thermalservice and adb shell dumpsys battery before testing. Wait for normal thermals. Verify owner join, meshes, timing and A02-A08 in the new place only. M1-02 first unfinished. Local rollback 84a4fe1 does not undo upload.

# Latest device test | READY FOR REVIEW | rollback 84a4fe1
M1-05-I timing build supersedes earlier candidate. Run lune run tests/BuildDeviceCandidate.luau timing (new tag for repeats). Local places/Vanta-S22-private-timing.rbxl SHA256 1CA0C1BB538426CA43365CBD6B957A5AE8452842B97C4BE6883355566829EF1E. 36 scripts including DeviceTiming, 16 mesh references. Two Studio Play runs 750x381, ZERO solid, touch controls, no client errors, 5 s samples after 3 s warmup. First 291 frames, 58 fps, p50 16.9 p95 21.0 ms. Second 297 frames, 59 fps p50 17.4 p95 19.2 ms with temporary Play health increase. Studio only. Stopped to local Edit. Physical phone disconnected. Next use File > Publish on this candidate only as new personal private game, keep original unchanged. Verify owner-only admission and asset loading after upload.

# Current handoff M1-05-I | 2026-12-17
Rollback f730282. Run git status -sb then inspect Studio 85291622942077 in Edit, Rojo off. Original place reopened. See docs/evidence/M1-05-I. Recheck for stale VF05D scripts and preserve owner changes before sync. No publish or explicit cloud save. Follow M1-05-H memory preflight before any multi-process tests. First incomplete M1-02. Next test window focus loss with sprint held and rerun A02–A08 on suitable hardware. Phone throttled severely, no app or upload. Private upload now authorized. Roblox rejected connector creation (HTTP 403). See M1-05-I evidence for manual private setup. Wait for cool hardware. M2-01 held until M1-06. Older entries below are historical.
# Current handoff 2026-12-17 | M1-05-H BLOCKED
Windows restarted unexpectedly during two-client testing following a low virtual memory event. No Studio or Rojo running at last check. First incomplete M1-02, M1-06 device gate open, M2 held. Rollback bc4c8e9 with sync disconnected. Run git status -sb and read docs/evidence/M1-05-H/README.md before any reconnection. Compare original place 85291622942077 in Edit with sync OFF against the preserved local files. Preserve Studio changes. Never run the raw server snapshot or assume the recovery candidate has all terrain properties. No publish, save to cloud or push. Use separate hosts for timing if possible. Do not rerun the raw multiplayer script. Follow the new preflight and physical test instructions in M1-05-H and M1-06-B. Older entries below are historical.

# M1-05-B READY FOR REVIEW | 2026-12-16

Existing place 85291622942077, universe 10787650062. Run ./Start-VantaRojo.ps1 -Check and git status -sb. See MOVEMENT_IMPLEMENTATION.md and docs/evidence/M1-05-B. Rojo already connected at handoff. Baseline and rollback 4a93748 with local backup places/Vanta-4a93748-before-rojo.rbxl. Disconnect before rollback. First incomplete M1-02. Next verify real gamepad and touch action matrix and multi-client latency on slide and mantle. No publish or push.

# Practice bot READY FOR REVIEW | 2026-12-16

Only existing `vanta front` place 85291622942077 / universe 10787650062. DEV_ONLY server practice bot added in `src/server/PracticeBot.luau`, `src/shared/PracticeMath.luau`, `src/server/TrainingSession.luau` and `tests/practice.spec.luau`; synced to Studio Edit and verified in Play (moves along x -4..24 at z=-30, health bar, Pulse hits, down and 3 s respawn, return fire every 1.35 s for 8 damage). 125 pure checks, Selene, StyLua and Rojo build pass. Source baseline `d9ba5a1`; no save/publish/push. Play stopped to Edit; runtime bot removed and VF_Training unchanged at 126 children. Open: physical phone/controller/multiplayer, cover-blocking assertion and weapon-feel tuning. Implementation commit `02cc2fc`. See docs/evidence/practice-bot.

# M1-02 session remap READY FOR REVIEW | 2026-12-16

Only use existing `vanta front` place 85291622942077 / universe 10787650062. ControlDesk KEYS tab and Inputs session remap APIs implemented and synced (ControlDesk 18053 bytes, Inputs 7002 bytes, matching local). Studio Play verified reserved/occupied/modifier conflict feedback, valid bind, Apply, Backspace cancel restore (Escape removed after it opened the Roblox menu), Delete reset and View V->Y camera toggle with old V inert. All bindings restored to defaults; Play stopped to Edit. Implementation `1c22819` (baseline `afdb378`); no save/publish/push. Rollback `afdb378`. Open before M1-02 DONE: touch row-tap remap path, physical controller navigation/apply, full 11-action single-fire matrix, session-only scope. See docs/evidence/M1-02 and docs/evidence/M1-03-B.

# M1-03-B READY FOR REVIEW | 2026-12-16

Only use existing `vanta front` place 85291622942077 / universe 10787650062. Studio Play verified camera panel Apply/Cancel/Reset, menu freeze, HUD editor drag/nudge/size/opacity/overlap, 25%/200% touch sensitivity, compact 480x270 layout after `TrainingTouch.luau` FISTS/RUN shift (`issues=[]`) and landing dip with reduced motion ON/OFF. 115 pure checks, Selene, StyLua and Rojo build pass. Focus drag ratio not measured under simulated input; see docs/evidence/M1-03-B. Rollback `9414c66`. Returned to Edit, desktop viewport, no explicit save/publish/push. First unfinished core ticket: M1-02 session remap UI with conflict feedback and reset in ControlDesk/Inputs.

# M1-03-B | Studio Play blocked | 2026-12-15

Only use the existing `vanta front` place 85291622942077. Do not open another Studio window or local place. Source baseline `9414c66`; source implementation `b049528` (Play NOT RUN). HUD layout, session camera sensitivity and landing transitions are implemented; see docs/evidence/M1-03-B. Pure checks, Selene, StyLua and Rojo build pass. Studio MCP reports no connected peer while PID 7688 (`vanta front - Roblox Studio`) is running, so place identity, script sync and Play are NOT verified. Do not sync blindly.

Next: ask the owner to reconnect Studio MCP in that existing window. Then run `get_connected_instances` and `get_place_info`, confirm place 85291622942077 in Edit, check `git status -sb`, compare Studio sources with Git before syncing and preserve `ReplicatedStorage.VF_Cyber`, `VF_Training` and `VF_Foundry`. Then run the Play checklist in docs/evidence/M1-03-B (HUD button/F4, sensitivity Apply/Cancel/Reset, touch HUD drag/overlap/reset, compact resize, menu movement/camera freeze, landing dip and reduced motion), capture evidence and return to Edit. No explicit save, publish or push. First unfinished core ticket remains M1-02 (session remap with conflict feedback and reset). Rollback `9414c66`.

# Latest M1-04-B | 85291622942077 only

M1-04-B READY FOR REVIEW. Sprint in any direction, independent camera-facing presentation. X / R1 dives, Z / L1 rolls. Split mobile buttons. See docs/evidence/M1-04-B. Baseline 0fd7e20. Next check Studio IDs and git status -sb, then test lateral foot contact and mid-dive rotation. M1-02 remapping and touch device gates remain open. No new places, uploads or publish.

# M1-03-A | Current handoff

M1-03-A READY FOR REVIEW. Updated touch zones, slide release and sideways evade. See docs/evidence/M1-03-A. Physical input gates remain open. Rollback 20c1635. First unfinished M1-02. Next verify Studio place ID 85291622942077 and git status -sb. Test simultaneous stick, slide and look on physical touch and check compact layout, then finish HUD customization. No additional windows or publish.

# Latest | Cyber District in Play | 2026-12-15

Supersedes upload blocker below. Use list_roblox_studios and check Edit 85291622942077, git status -sb, then read docs/evidence/M1-06. Never duplicate places or reupload models. Keep ReplicatedStorage.VF_Cyber and the training maps. Scripts are synced into this open window. No explicit save or publish. If templates are missing use existing approved model IDs from evidence, restore names, scale by 1/0.28 and disable collision, query and touch. Do not rotate originals. Do not sync over Studio-only work.

Next M1-02/M1-03 and early M1-06. Run Play in that window. Test real multi-touch sprint, look, roll and dive, low-height layouts, remapping, ledge approaches and avatar scaling. Check second-client visibility before claiming multiplayer. Local rollback b191ef5 and isolate only the new VF_Cyber folder after backup.

# Current handoff | M4-01-A | 2026-12-15

Only use the existing vanta front Studio window 85291622942077, universe 10787650062. No additional places. Baseline c30e431, last playable code 3cea14f. M1-02 is still the first unfinished core task. Latest owner-directed art study supersedes the previous helmet and Pulse art idea. See docs/evidence/M4-01/README.md for exact files, test results and limitations.

First run list_roblox_studios, verify Edit IDs and git status -sb. Preview via `require(game.ServerStorage.VF_CyberInspection.Preview)("carry")`, then "run" and "clear". Roll back by clearing then removing only ServerStorage.VF_CyberInspection with Review attribute vf302. Source rollback point c30e431. No playable code replaced.

Next resolve upload directory in Assistant Settings → MCP Permissions → Open Cloud upload directories. Owner already approved permanent uploads of revised CyberZero.glb and ARC7.glb in assets/exports to the owning Roblox user. Studio still showed No directories allowed on recheck. Follow rbx-import-asset. Check prior operations before retrying, never duplicate. Verify textures, placement and orientation. Use CyberRig with actual R15 driver rotations and imported mesh centers, not raw Blender origins. Keep original collision and test in Play including first person, stow, respawn and other clients. No publish or push.

# VANTA FRONT | Agent handoff | 2026-12-15
Use ONLY the already-open vanta front cloud place 85291622942077, universe 10787650062. No duplicate windows, local place launches, publish or unattended save. Owner explicitly frustrated by multiple Studio windows. Check list_roblox_studios, Edit, game.PlaceId and git status -sb first. If missing ask owner to reopen this place. Read AGENTS.md and project docs. No push. Do not sync over Studio changes.
Last tested source 3cea14f on main, Studio v7 at test, Windows solo, iPhone 17 Pro landscape simulation restored. Local Git is script source. Compare current Studio script Source to Git before additive edits. No ongoing Rojo connection assumed. Existing Workspace.Baseplate, SpawnLocation, VF_Training (126 children), VF_Foundry (327). Keep these. Restore missing DEV_ONLY visuals ONLY if absent via server.Training.build(true) with VFPreview=1 and server.Foundry() after requiring those ModuleScripts in Edit. Backup places/Vanta-v3-backup.rbxl predates work, do not open or overwrite. See docs/evidence/M1-05.
Latest request: original operator holding Pulse, stow for running with fists. DEV_ONLY operator experiment READY FOR REVIEW. Inspect git diff and Studio first. Rollback 323225f. Then test W+Shift+C release, jump cancel, Q/V, right mouse focus, Pulse on three panels. Target test at (15,4,-20) looking toward (15,5,-35). Keep Studio foreground or input cancels. Return to Edit. Lune specs bootstrap, config and motion, Selene and StyLua. No multiplayer, physical phone, gamepad, verified FPS or final asset pass. M1-02 first unfinished, M1-03 through 05 partial, M2 gated. Full release requires A47.

ZERO early study now implemented. See docs/evidence/M4-02. Server Zero dresses the runtime R15 only. Inputs, TrainingView, TrainingTouch, TrainingPose and Pulse provide H / FISTS / EQUIP / controller Y. Only local player sees held prop and pose. No melee or knife. Server TrainingSession checks VFStowed. Next check delayed CharacterAppearanceLoaded and avatar scale variants, then test Ctrl binding and simultaneous touch actions in the same window. No claim of polished assets or complete M4.
Local M4-01-A art and Edit verification checkpoint b096e5a. See current handoff above.
Latest tested implementation f3bf832. Use latest section above.
M1-03-A tested implementation 241ad59.
M1-04-B tested implementation 4243802.
M1-04-C READY FOR REVIEW. Rollback 8a2b3e9. First unfinished M1-02. Run lune run tests/motion.spec.luau and confirm Studio place 85291622942077. Next test PRONE and RISE during simultaneous stick and camera drags on hardware. Recheck D-pad Down and the stair edge in docs/evidence/M1-04-C/ProneFinal.jpg. No push, publish or explicit save.
M1-04-C tested implementation 6c568a8.
M1-04-D baseline and rollback 3468e26. First unfinished M1-02. Run lune run tests/motion.spec.luau and verify Studio place 85291622942077. Next add a session remap screen using Inputs.remap with conflict feedback and reset. Then M1-03 layout editing and simultaneous phone input. Check terrain, prone continuity, gamepad and second client before M1 signoff. See docs/evidence/M1-04-D.
M1-04-D tested implementation f373e42.
M1-05-B tested implementation f208280.
M1-05-C READY FOR REVIEW. Rollback 26c0752. Run lune run tests/zero.spec.luau then repeat docs/evidence/M1-05-C in place 85291622942077 with two clients. First unfinished M1-02 remains open. Check observer poses, gamepad, phone and latency before signoff.
M1-05-C tested implementation 94fceb5.
M1-05-D rollback ca06503. First unfinished M1-02 still open. Next run tests/ZeroMultiplayer.studio.luau in Edit plugin context for 85291622942077 on a host with sufficient headroom. See docs/evidence/M1-05-D for interrupted run and acceptance details. Confirm peer slide, dive, prone and physical phone input before closing.
M1-05-D implementation 0ff8646. Partial multiplayer verification.
M1-05-E rollback 27dbac4. Run ./tests/Check-ZeroMultiplayer.ps1 docs/evidence/M1-05-E/verified.json. Two-client flat test passed. Next check physical touch and network delay, repeat with roles swapped. First unfinished M1-02 remains open. Verify Studio vs disk before edits as automatic Rojo sync was inactive.
M1-05-E tested implementation 6822f4a.
M1-05-F rollback 6203bc0. First unfinished M1-02. Run lune run tests/controls.spec.luau then test simultaneous touch movement and camera on phone, repeat two-client HUD checks. See docs/evidence/M1-05-F for incomplete HUD scope.
M1-05-F implementation c985b62.
M1-02-B READY FOR REVIEW. Rollback 3fb6699. First unfinished M1-02. Run ./Start-VantaRojo.ps1 -Check then in place 85291622942077 use HUD > Keys on desktop and touch. Tap View, bind Y, change tab and Cancel. Verify V restored. Check RMB reassignment, both old mouse buttons and controller DPadRight, Y, B and A. Repeat simultaneous touch movement/look on hardware before closing M1. See docs/evidence/M1-02-B. No push or publish.
M1-02-B tested implementation ffbdcde. Two clients loaded 11 bindings each and passed observer regression. 107 ms gaps remain. Edit clean of test scripts, 34 sources matched.

## Current checkpoint M1-05-G / M1-06-B
Rollback c113e08 after disconnecting sync. First unfinished M1-02. Run ./Start-VantaRojo.ps1 -Check then ./tests/Check-ZeroMultiplayer.ps1 docs/evidence/M1-05-G/retry.json. Existing place 85291622942077, universe 10787650062. Check local sources against Studio. See docs/evidence/M1-06-B for Alt-Tab while holding sprint, phone multi-touch and controller matrix. Compare client frame distributions on separate hardware. Latest retry passed observer motion but p95 was 125.50 ms. One run returned no samples. No M1 signoff or M2 start. OperatorStudies01 is a proposal only. No push or publish.
M1-05-G and M1-06-B tested implementation 764d3bd. Local checkpoint, no other dirty files.
Implementation dcf64fc. Local verification only. Multiplayer interrupted. Recovery files outside Git. No uncommitted source changes.
M1-05-I tested implementation 86bf3fd. Local files only, device and multiplayer signoff pending.
Timing implementation e041d9a. Studio verified, local only.
