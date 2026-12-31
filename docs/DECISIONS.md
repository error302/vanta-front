FRAME-71 / BAY-76 READY FOR REVIEW | 02f8f608d593 on f273754 + shared changes. Two Studio clients replicated Domination through capture. Six wearable LODs passed offline Blender checks. Foundry gate aligned three targets, reviewed two passes. High 720 buffer Dead Harbor 59.20 FPS, p95 19.31 ms. Sustained 60 IN PROGRESS. See docs/evidence/FRAME-71/README.md. Anchor cosmetic panels to the actual cloned deck, keep practice collision persistent, and reject interrupted camera timings. Never lower saved quality to pass a frame gate.

FIELD-70 | Keep stride offsets, foot reach and impact poses visual so prediction and server collision stay aligned. Slow recorded final-shot playback only. Use replicated deltas for short medal displays. Preserve server XP. Restore the imported ZERO head and stage the unbound glove, hand and vest offline.

LANDSCAPE-64 | Use the current square game icon with Fit and real readiness events. Keep stable profile bits separate from the active vote and bind Leave to the displayed ballot. Keep practice collision persistent and remove only vetted inert cladding on idle servers. Preserve landscape-only QA and hold full performance acceptance for device tests.

PROPORTIONS-63 | Landscape only. Keep the same top navigation, left session goals and right map and Deploy across screens. Maintain touch heights independently from type size. No new assets.

SURGICAL-61 | Leave the server payload and input timing unchanged. Apply local shot visuals after the held model is positioned. Focus blur only on High desktop. Skip fallback exterior only with a mounted interior gallery. No new art or licenses.

MATCH-55 | Keep outcome, award and save authority on the server. Show pending until the round matches. Use the replicated roster and round stats without inferring objective counts. Shed decorative weather before sacrificing input or animation frequency. No new assets.

LAUNCH-54 | Solo Relay uses a full-screen passive debrief with the lobby map photo and validated server award. Missing awards stay pending. Session-only saves remain explicit. Damage markers retain the incoming world direction and use the current camera. Runtime inventory excludes Git classification from the fingerprint so a scoped commit alone cannot invalidate measurements.

PACE-53 | Medium reduces cloud, water and optional post effects after two active 1.25 s windows below 58 FPS. If three further windows stay slow, drop global shadows during Dead Harbor play. Low starts without those shadows. High keeps them. The earlier FEEL-52 56 FPS rule is superseded. Keep objective UI and controls independent of graphics.

FEEL-52 | Use two consecutive sub-56 FPS windows on deployed desktop Medium before dropping clouds and water refraction. Hold through the deployment for stable presentation. Use the mode-specific server counter for elimination feedback and retain the local shot as the only tracer source.

MENU-AUDIO-51 | Owner rejected the Breakwater mood. Use local synthesis for an original audition. Keep the existing registered track and mixer intact pending review and upload approval.

HARBOR-50 | Keep the wharf effect local to Dead Harbor and let native emitters handle motion. Share the weather limit and clear the outlets on Low, reduced motion and menu transitions.

MOTION-49 | Sample horizontal travel for visual stride timing and ignore teleport-sized steps. Use a short server floor check only for an accepted prone stance during a height change. Preserve the headroom test, jump input and server ownership of movement. Reuse the in-place MOTION-47 channels.

MENU-AUDIO-48 | Play the registered stereo master through the existing Music group. Only load the procedural score if no asset ID is configured. Keep menu ambience silent without an approved loop.

MOTION-47 | Sample local CC0 action channels in place. Keep authoritative movement and native collision. Read the deployment destination from rotation state and use a vote or training label when no preview applies.

STREAK-42 | Map the 22 reference roles to original arena rewards. Reuse three stable defaults, server-owned life tokens and existing controls. Keep area effects bounded, protect teammates, and exclude direct streak points from ability eliminations.

STREAK-40 | Reward IDs retain their original costs, availability, durations and effects. Activation positions follow the server-owned order captured for the life. Store the ID triplet only and reject unavailable or duplicate entries.

2026-12-29 UI-39 | Keep aim clear and put the server-derived health and ammunition on existing HUD anchors. Reuse pooled stage markers. Keep solo choices amber and team choices cyan with distinct silhouettes and words. Preserve full objectives on wide cells and action summaries on narrow ones. An unavailable mode takes precedence over a pending vote.

2026-12-29 FPS-38 | Touch steering belongs to the finger that started on fire or aim. Mouse gain uses the current native input delta. Default pad axes keep native response. Switches resolve only to server-owned slots. Use authored color on Medium, all three maps on High with pressure fallback, and preserve Low pavement and the physical Asphalt floor. Existing restricted assets only.

2026-12-29 FEEL-PASS-34 | Gameplay feedback and damage direction indicator. Server marks the damaged character with VFHitFrom (attacker position) and VFHitAt (server time), position first; sites: HarborOpponents.fireShot, PracticeBot, DuelDamage. The client draws a pooled marker at the hit bearing relative to the camera heading. The damage direction marker is information, not a flash: Reduce flash only lowers its opacity (Off 1.0, Low 0.825, Full 0.65) and never removes it. While a directed marker shows, the uniform red edge tint is skipped except the steady low-health veil. Reload seat tap, match start pop and results pop follow Reduce camera shake. Pickup cues fire only for real pickups (VFRepairAt, VFRelayGunKill, gear resupply), not for passive health regeneration (Roblox default regen adds about 1 HP per second). New built-in cues: JumpTakeoff, LandThud, SprintStart, SpawnReady, DeathDown, HudPickup. FieldHUD.luau is not loaded by any client script. (It was changed later by the GAMEFEEL-33 damage flash fix; it is still not loaded.) See docs/evidence/GAMEFEEL-34/README.md.
2026-12-29 FEEL-PASS-33 | Effect accessibility: add persisted option settings VFReduceShake and VFReduceFlash with values Off, Low, Full and default Low. Off keeps the previous full feedback, Low uses half the shake and flash scale, Full removes camera shake and the muzzle, impact and damage flash. The viewmodel kick scale is Off 1, Low 0.8, Full 0.55, so firing still reads; recoil never changes aim. Head bob and sway stay under Camera motion; landing dip, the reload tap, the fire punch, the hit-marker pop and the HUD score and banner pops follow Reduce camera shake. The damage direction marker never hides: Reduce flash only lowers its opacity. A valid VFReduceFlash or VFReduceShake level always wins. The legacy boolean VFReducedFlash is used only when VFReduceFlash is missing (it means Full), and a v0 profile with that toggle migrates to VFReduceFlash = Full so the SETTINGS row shows the reduction that plays; VFReducedMotion stays accepted as extra reduction. The camera punch is presentation only: a pitch and roll offset applied after camera input and undone each frame in MovementFX, with no change to spread, cadence, aim validation or outcomes. The SETTINGS row "Reduce flashes" is replaced by the two three-way rows. See docs/evidence/GAMEFEEL-33/README.md.

2026-12-28 MOVEMENT-STANCE-27 READY FOR REVIEW | Use one server stance state and a bounded same-floor check during a prone descent when the replicated root lags hip height. Reuse a single approved image identity for each menu and HUD item. Keep the high-poly model and audition WAVs out of runtime. See docs/evidence/MOVEMENT-STANCE-27/README.md.

RECOVERY-16 / VISUAL-UX-04 | Use the live operator and existing curated environment for kit browsing. Reserve the isolated weapon view for inspection and customization. Keep the existing ECHO roster fallback until the missing maps render correctly. Retain the server and Studio trial gates. Check effective stage flags alongside any graphics preset timing.

ART-15 | Preserve existing texture IDs as the shipping fallback. Only explicitly approved SurfaceAppearance templates may supply the new atlases. Field and inspection props share the same sockets and pivot. Offline Cycles images demonstrate geometry and maps only.

POLISH-12 | Use Classic touch camera only while deployed. Follow turned the operator during a shoulder transition with no swipe. Restore the previous value on either lobby exit path. The server VFQueue field confirms session readiness. Render distant relay directions from shared map coordinates and hide obsolete square pads as geometry streams in. Keep inspection local to the menu and server ownership unchanged. Render the capture dial on the deck using server percentages.

TRAVERSAL-13 / FRONTEND-14 | Use the same ledge query on client and server. Accept only authored platforms and low arena cover. Keep position, clearance, session and cooldown checks on the server. Show one startup sequence with live type, one status indicator and the existing Dead Harbor image. Keep the empty catalog off the tab bar. Start each interface review with Pinterest searches for FPS game UI design and the task on that page, then check real play. See docs/evidence/POLISH-12/README.md.

HUD-11 | Reserve the center for aim and brief hit feedback. Keep fire, aim, stance and Menu in place. Present movement and reload in context and retain configured shortcuts. Keep ready streaks actionable and show only the next locked target briefly on score gain. Reuse the existing match menu for view and Controls. Preserve server authority and trial scope.

MOB-10 | Put the live map name and current playlist on one transparent target. Share the free part of the native top bar only if it fits. Turn the local touch and pad operator with the camera in active combat. Preserve the authoritative aim cones, server counters, test-only arsenal scope and user layout overrides.

HUD-09 | Keep HUD and game camera separate. Scale each cluster uniformly. Share FieldKit scoring and per-life server tokens. Reward short elimination chains and critical-health wins visually without extra score. Use existing built-in sound clips until original assets are approved. Retain inherited work and do not publish the trial arsenal.

DH-PLAY-08 | Use the server placement stamp for entry feedback. Score cover and enemy distance above variety. Limit the cancelable aerial view to Solo Relay and honor reduced motion. Keep the deployed rig in the lobby while human textures fail delivery. Permit same-server queues in the canonical place and Studio only. Cross-server matching stays gated.

RECOVERY-07 | The existing input path can flag a quick tap. Only the server can validate slide entry and determine speed and duration. Keep tap and hold distinct when replication is late. Schedule 30 Hz movement with fractional credit and real elapsed time.

RECOVERY-06 | Keep native keyboard movement, speed caps and server authority. Remove only opposing momentum on strong grounded reversals. Limit a shoulder animation step during a hitch without slowing input. Judge frame times with and without capture separately.

RECOVERY-05 | Preserve server movement bounds. Preview ordinary locomotion from local input and accept an early slide only with server velocity. Camera and model share a single aim curve. No changes to weapon rules or inventory access.

RECOVERY-04 | Existing trials require Studio plus offline place zero or the exact canonical place and universe. Reuse existing assets. The carry pose follows the primary slot. Preserve server ownership and the optical center.

MAP-09 | Keep structural walls, piers and the West Cut header authoritative. ArenaLandmarks supplies decorative silhouettes to all rendering tiers. The train, turbines, optical rings and spreader are static. Rain shelter is camera-based. Blackout Pier retains the Dock20 warehouse.

MAP-08 and LOBBY-10 | Use ArenaLayout for server partitions, lintels and roofs. Derive portal art from the same coordinates. Keep same-server pairing optional in Studio and immediate solo deployment available. VFDeployReady remains authoritative.

MAP-07 | Keep authoritative collision in ArenaLayout and HarborLayout. Attach one local scenery shell per active arena, preset and deployment. Use the shared kit in Play dioramas, the isolated camera gallery and the offline geometry export. Studio captures are the reference for actual gameplay lighting. Blender studies use a separate renderer.

PLAY-06 | First deployed player selects the local 2+ mode. Solo keeps its existing replay loop with one confirmed firearm down required. Server rotates without immediate repeats after multiplayer results. Uncontested presence drives timed site interactions. New arenas remain local blockouts. See docs/evidence/PLAY-06/README.md.

# Decision log / ADRs

| ID | Decision | Rationale | Status |
|---|---|---|---|
| ADR-001 | Roblox Studio + typed Luau | Cross-platform game and low initial infrastructure cost | Proposed baseline |
| ADR-002 | VANTA FRONT selected by owner; `vf` internal key | Replaces earlier working titles | Name selected; legal clearance pending |
| ADR-003 | Shared combat state, dual FPS/TPS client presentation | Avoid divergence and duplicated logic | Proposed baseline |
| ADR-004 | One casual queue, ranked perspective lock later | Fairness and avoid splitting small population | Proposed baseline |
| ADR-005 | Fictional modular maps and external-only stylized weapon models | Originality, reasonable production scope and non-graphic content | Proposed baseline |
| ADR-006 | 16 weapon catalog, staged after 2-weapon slice | Content after gameplay foundations | Proposed baseline |
| ADR-007 | Server authority, idempotent progression and commerce | Multiplayer integrity | Proposed baseline |
| ADR-008 | Rojo optional pending repo audit | Preserve existing Studio content | Open |
| ADR-009 | No paid power or mandatory recurring infrastructure | Fairness and budget | Proposed baseline |
| ADR-010 | Private dev universe and separate stores | Protect production state | Proposed baseline |

Append new decisions with date, context, options considered, chosen approach, consequences, affected tickets, owner approval if needed and supersedes ID. Do not silently rewrite previous decisions. No decision above means implementation has happened.

## Revision 2.0 decisions

| ID | Decision | Rationale | Status |
|---|---|---|---|
| ADR-011 | Eight diverse operators; teams independent of appearance | Owner requested non-military creative freedom | Approved direction; names and concepts proposed |
| ADR-012 | Functional fictional Gunsmith with neutral starter and balanced sidegrades | Owner requested premium shooter handling and meaningful customization | Approved direction; tuning proposed |
| ADR-013 | Logo concept 3 recommended, no final selection | Broad operator identity and legibility | Awaiting owner approval |
| ADR-014 | M2 sight/reload/recoil proof before content; M5 roster gate | Avoid unchecked asset expansion | Proposed baseline |

## M0-01 decisions

| ID | Decision | Rationale | Status |
|---|---|---|---|
| ADR-015 | Use the official built-in Roblox Studio MCP and official Blender Lab MCP; disable the pre-existing community Blender add-on without deleting its source | Official support, Blender 5.3 compatibility, and one bridge on port 9876 | Accepted 2026-12-14; live-verified |
| ADR-016 | Treat the untouched planning pack commit `15a7acb` as the initial rollback baseline and link the empty `error302/vanta-front` repository as `origin` without pushing | Recoverability without overwriting owner work or publishing code | Accepted 2026-12-14 |

## M0-02 decisions

| ID | Decision | Rationale | Status |
|---|---|---|---|
| ADR-017 | Use Rokit 1.2.0 with pinned `rokit.toml` tools and Rojo 7.7.1 `default.project.json` mapping only `src/shared`, `src/server`, `src/client`, and `src/ui` | Reproducible free toolchain; conservative first sync surface; supersedes ADR-008's open Rojo question for the script-source workflow | Accepted 2026-12-14; live plugin sync pending verification |
| ADR-018 | Treat the open Studio place as owner cloud-associated work (`vanta front`, internal `Place1`, placeId `85291622942077`, universe `10787650062`) and do not save/publish/close/restart around it unattended | Corrects earlier start-page audit; prevents loss of owner Studio state | Accepted 2026-12-14 |
| ADR-019 | Use a pure typed `Kernel` lifecycle (ordered Init/Start, reverse Stop with rollback) in `src/shared`, with thin server/client bootstrap scripts and Lune unit tests | Testable startup/shutdown without Roblox API leakage into lifecycle logic; M0-04 will add config/remotes/flags on top | Accepted 2026-12-14; implemented/tested in M0-03 |
| ADR-020 | Feature flags are pure typed defaults (all false) in `src/shared/Config/FeatureFlags`; remote contracts live in a pure versioned `RemoteRegistry` that creates no RemoteInstances until a ticket needs them | Server-authoritative, testable gates/contracts without faking remotes or trusting clients | Accepted 2026-12-15; implemented/tested in M0-04 |
2026-12-15 ADR-021 (M1-01). Use Studio-only server generation under Kernel instead of mapping Workspace. Preserve the existing neutral pad and create one only for an empty build. Native R15 verified in both. The graybox is visible in Play only.
ADR-022 supersedes ADR-021 preview policy. Single owner Studio place. Reuse tagged Workspace.VF_Training in Play for Edit visibility. Exclude DEV_ONLY preview before release. Never sync Workspace.
ADR-023. Client-only touch buttons and D-pad bindings share existing InputActions. Native jump and movement stay in place. No new external assets.
ADR-024 2026-12-15. Owner requested directional movement, slide cancellation and early single target experiment. Keep native direction, server speed policy and separate Studio-only pulse input. Only course panels count. No rewards, player damage or expansion of M2. Keep decorative VF_Foundry separate from collision. Remove DEV_ONLY models before release.
ADR-025. Early ZERO trial requested before full roster work. Preserve underlying native R15 avatar collision. Server stow gates the range. Fists for locomotion only, no knife. Presentation is client-local pending multiplayer tests.
ADR-026. Use the owner-supplied Cyber District ZERO turnarounds for the single operator. Keep visible human face, short twists, red wraparound visor and technical streetwear. ARC-7 is a cosmetic study. No new gameplay actions. Keep legacy DEV_ONLY gameplay until permanent asset imports pass verification.
ADR-027. Owner requested omni traversal and mobile actions. Preserve native jump and thumbstick. Studio range uses the same panel-only server contract. Local-only custom suit, original virtual recharge and session trial. Mantle restricted to Launch and Landing.
ADR-028. Hold to slide and release to cancel, or tap and tap again on mobile. Keep tactical intent across a 240 ms direction change. Independent evade recovery and shorter early slide recovery. No impact on hit volume.
ADR-029. Directional sprint uses analog magnitude with hysteresis. Keep mantle forward only. Roll and dive are explicit actions sharing recovery. Cosmetic yaw leaves collision unchanged.
ADR-030. Use server prone speed and local two-bone leg solving. P, D-pad Down or PRONE toggles stance. Retain native collision during this trial. No automatic dive to prone.
ADR-031. Blend local rotations around linked pivots and carry pelvis offset relative to the moving root. Keep native physics. Hide bearing strip on safe widths below 630.
ADR-032. 2026-12-15 M1-03-B. Keep HUD layout and camera sensitivity session-local in a client ControlDesk; no cloud persistence yet. Apply camera gain after the default camera update and freeze it while the panel is open. Store normalized touch positions, clamp to the safe area and reject overlap with controls, HUD status, launcher and edit panel. Landing dip uses downward speed and is skipped for camera/FOV when reduced motion is on. No server, collision or hitbox change.
ADR-033. 2026-12-16 M1-03-B compact layout. Shift FISTS left to x -200 below 680 px width and RUN right to x 114 below 340 px height so both stay clear of Reload and the HUD launcher without changing normal phone positions. Verified at simulated 480x270; physical phone gate remains open.
ADR-034. 2026-12-16 M1-02 session remap. Keep remapping session-local in ControlDesk KEYS tab and Inputs. Show 11 primary keyboard/mouse bindings; selecting a row then pressing a key binds directly, Return/ButtonA applies, Backspace/F4/ButtonB cancels and restores the opened snapshot, Delete resets primary bindings to defaults. Reject WASD, unsupported keys, occupied keys and LeftCtrl outside Crouch with inline feedback. Do not use Escape because Roblox core opens its menu; gamepad buttons and touch buttons are not remapped in this slice. No cloud persistence or server changes.
ADR-035. 2026-12-16 Practice bot. Add one server-owned DEV_ONLY training bot in PracticeBot with a 20-damage Pulse hit worth 5 hits, 100 health, 3 s respawn and return fire of 8 damage every 1.35 s with 0.85-stud spread and 125-stud range. Use neon tracer/flash parts and a billboard health bar; no player collision changes, rewards or production enemy AI. Lane is x -4..24 at z=-30, speed 7 studs/s. Tests cover pure lane and health math; Studio Play covers the runtime path.
ADR-032. Keep baseline speeds while measuring momentum. Share MovementConfig across views and server. Serve default.project.json on loopback. Preserve Studio-only scene and VF_Cyber in a separate local backup.
ADR-033. Solve each nearby ZERO locally using independent animation state. Replicate bounded cosmetic facing only on change. Server controls mode and action time. Restore fallback on removal.
ADR-034. Render peers after character update. Limit relative hip increments for grounded remote poses while following replicated position immediately. Exclude roll, mantle and airborne.
ADR-035. Derive touch intensity from the active dynamic stick finger. Predict local stance presentation while awaiting replicated acknowledgement. Server retains movement decisions.
ADR-035. ControlDesk cancellation restores the opening key snapshot from every tab. F4 and ButtonB exit the whole panel during capture. Backspace exits capture first. ButtonY cycles tabs outside capture. Session only.
ADR-036. Treat the second ADR-035 (ControlDesk rollback) as ADR-035b. Default sprint and focus to hold with independent session toggles. Keep touch RUN as a toggle. Clear held actions on cancellation. Preserve CoreGui except duplicate health while the Studio training HUD is active.
ADR-037. Update behind-camera peers at 10 Hz maximum beyond six studs behind the camera plane. Re-evaluate visibility each frame, retaining the existing 24 Hz distant cap. Disable shadows on decorative strips and thin trim only. No gameplay geometry change.
ADR-038. Adopt synthetic street athletes per owner, ZERO first. R15 proportions and hit volumes stay shared. Native client CSG shell avoids EditableMesh permissions. Keep legacy fallbacks and postpone final art approval.
ADR-039. Expand offscreen pose throttling to the padded camera frustum with staggered intervals and immediate return. Keep primary training Studio-only. Any phone build is separate and owner gated. No upload authorized.
ADR-040. Masterplan 2.1 adopts FRONTLINES and FRONTLINES VERSUS as technical references. See QUALITY_BENCHMARKS.md and ART_LOCKS.md. The production bible supplements the existing milestones. Establish one playable Training Facility route with ZERO and ARC-7 before expansion. The prior S22 upload permission applied only to the separate timing build.

2026-12-18 A-02-B. Keep the new FBX skeleton and FPS arms separate from the legacy GLB study. Use measured axes (−x,z,y) and S=1.0. No rescaling gameplay collision. Only review may promote the PROPOSED version.

## 2026-12-19 | MENU experience and movement/fire pass

| ID | Decision | Rationale | Status |
|---|---|---|---|
| ADR-011 | Menu UI is built in Luau under `src/client/menu` with tokens in `src/shared/Config/MenuTheme.luau`; `src/ui` stays unused for now | Matches the existing code-built UI pattern (TrainingTouch, FieldHUD, ControlDesk), keeps one Rojo mapping and pure Lune-testable tokens/layout | Implemented |
| ADR-012 | `ReplicatedFirst/VantaStartup` renders the studio intro and startup loading screen; `RemoveDefaultLoadingScreen()` replaces the Roblox default | MENU-02 requires early presentation; the script depends only on shared modules and never delays entry beyond the 2.4 s intro | Implemented |
| ADR-013 | Lobby stage, operator preview and weapon previews are client-only procedural placeholders; `BrandAssets` IDs are 0 until uploads are approved | No approved uploaded logo/map/audio assets exist; placeholder must be replaceable and no asset IDs may be invented | Implemented; placeholders remain |
| ADR-014 | `MenuService` publishes session-only player attributes and a `VF_Menu` remote; it never saves profile data | No ProfileService exists (M7-01). Session data is truthful and server-owned; settings attributes are client-side and session-only | Implemented |
| ADR-015 | Deployment requires a server `VFDeployReady` acknowledgement; only Training Facility and the harbor build (when `VFMap == "DeadHarbor"`) are deployable | Avoid spawning into an unfinished environment and avoid claiming unbuilt maps work | Implemented |
| ADR-016 | Movement: Roll while prone starts a prone roll (0.7 s, 15.5 studs/s); Evade may cancel crouch/slide into a dive | Owner feedback: movement felt unnatural; lying roll and run-to-dive chains were missing | Implemented; feel pending Studio |
| ADR-017 | ARC-7 fire cadence, reload and spread are shared in `WeaponFeel`; server owns cadence tolerance and seeded spread; client recoil is visual and returns to zero | Server authority for outcomes, predictable client feel, reduced-motion never changes balance | Implemented |

## DH01g local map and identity

Use Dead Harbor as the first local map outside practice. Keep practice separate. Use VANTA FRONT operators and ARC-7. Follow the supplied harbor references for light and armor. Keep operator geometry, logo and balance PROPOSED. No production combat or public map activation.

## 2026-12-19 | Offline hardening pass (DH-02, MENU-07/08, A-02)

- ADR-018 (DH-02): Extract harbor rig/reflection geometry into the pure `src/client/HarborMath.luau` module (swing, two-bone leg, wet-deck mirror) so offline Lune checks drive the same code as Studio. Numeric fallbacks must keep every frame finite (zero/parallel/opposite vectors, zero-length reach targets). No gameplay collision, hit volumes or server authority change; the harbor visuals remain DEV_ONLY PROPOSED until Studio visual review and the KIFARU/ECHO roster probe pass.
- ADR-019 (MENU-07/08): Loading timeouts live in `MenuTheme.Timeout` (`Startup = 14`, `Deploy = 8`) and are shared by Startup, DeployScreen and MenuApp. Failure UI must be reachable by keyboard/gamepad (hidden Retry/Return are not selectable) and failure states freeze progress renders. Startup Retry is repeatable. Menu teardown (`script.Destroying`) closes the menu and restores camera/character/Inputs before destroying the GUI. Menu pads, settings and profile remain session-only until M7-01.
- ADR-020 (A-02): Rely on the FBX textured-UV atlas path (embedded 512x512 PNG through one shared material) for operator color rather than plain Blender material colors, which the Studio 3D Importer dropped in the A-01 test. `tests/check_zero_v002.py` asserts FBX binary content (embedded atlas identity, UV tile insets, bone/anchor names, no animation) in addition to manifest hashes. v002 remains PROPOSED until the documented Studio preview measures fit, signed axes and rendered color.

## 2026-12-19 | AAA polish pass

- ADR-021 (map selection): One active map per server. The server stages the map package and activates only `ServerStorage.VF_Maps` `PreviewMap`; the PLAY selector reports ACTIVE / STAGED / PLANNED honestly and the server rejects deploys to a non-active map. In-session switching is deferred because `TrainingSession`, `PracticeBot` and several client modules capture `VFMap` at require time; swapping at runtime would recreate the request/response remotes that `TrainingView` holds. Until that refactor, changing maps requires stopping Play and setting `PreviewMap` in Edit. No client-trusted map choice.
- ADR-022 (recoil): Recoil never rotates `workspace.CurrentCamera`. Camera aim must always equal the player's mouse/stick aim; shot feedback is the weapon/viewmodel kick, muzzle flash, tracer and reticle bloom, decaying to zero. Studio measurement showed cumulative camera recoil left the view stuck 77 deg up. A purely visual, self-restoring camera kick needs a dedicated presentation layer and is future work.

## MAIN-01 | One development target

Owner direction supersedes the separate Studio build workflow. Use place 85291622942077 and default.project.json. Rojo serves only this place ID. Keep Workspace and owner VF_Cyber meshes outside its mapping. Compare actual Edit sources before syncing. Isolated files are disposable regression fixtures. Keep automation out of Edit. Owner approved this one save without publishing.

Tempo07d | Provisional playtest tuning. Prefer FPS on first launch, preserve explicit perspective. ARC-7 and PHANTOM are collection filters independent of teams. Keep operators cosmetic. All five session sockets use free abstract handling trade-offs. No unlock, progression or commerce changes.

PLAY-03 | Provisional local Harbor tuning. Keep the 50-point / 480 s limit and server hit validation. Carry at most 20 ms of frame drift when scheduling held fire. The isolated Harbor baker disables avatar appearance downloads because ZERO hides these cosmetics. L2 + D-pad right triggers a test streak without also evading and sprinting.

PLAY-04 | Use Blender curves for gait and dive timing on the existing visual rig. Keep server movement and hit volumes independent. Keep the detailed ZERO source for rendering and future optimization. No new arsenal, purchases or imports.

PLAY-05 | Authored patrol routes, fallback links and bay data are the single source of truth (`HarborPatrol`, `DeadHarbor.bays`), checked against baked solids rather than generated at runtime. Solo opponent decisions live in a pure deterministic brain (`HarborEncounter.luau`) so headless specs exercise the production loop; `HarborOpponents.luau` remains the server authority for targets, LOS, smoke, grace, damage, revive safety and PvP/round-end quiesce. Deliverable A enables the brain for Quay/NOVA only and keeps the legacy sine lane for KIFARU/ECHO until Deliverable B, so the Quay change is reviewable alone. Relay rules (90 s, 3 pads, 2 s holds, 6-stud radius, 6 s reset) and TDM configuration (50 points, 480 s, 3 s countdown, 4 s results) are unchanged.
PLAY-05 | Local solo only. Relay server checks visibility from the assigned guard to the player using the combat smoke and cover filters. Rates are 0.5 exposed, 1 clear and 2 secured. Keep a viable no-shot route, no new rewards or TDM changes. Test rationale in docs/evidence/PLAY-05/README.md.

## 2026-12-22 | VF-UI-07

- ADR-041 (Gunsmith socket encoding): Attachment builds are positional ternary digits, one socket per digit, with socket 1 the least significant. New sockets are appended at the end and `Arc.valid` derives its bound from `3 ^ #nodes`, so every existing code keeps its exact meaning when a socket is added. Six sockets are implemented now (Optic, Barrel, Muzzle, Underbarrel, Magazine, Stock; 729 builds); the remaining three masterplan categories stay listed as planned until they have real options and UI. Socket effects are abstract handling trade-offs whose rating deltas sum to zero, never paid power. Consequences: server validation and client preview share one source; any future socket must append, never reorder. Affected: ArcBuild, Armory, LobbyStage, MenuService, Pulse, TrainingSession.
FREE FOR ALL decision | FFA is last standing wins: match ends when total alive occupancy drops to 1; winner is the surviving team side (Lumen or Vanta); result reason `LAST STANDING`; no score awards (killPoints=0, no tagConfirmPoints). Accepted 2026-12-22; implemented and tested offline (Modes.spec FFA block, all 33 Lune suites).

PLAY-FEEL-01 | Keyboard and gamepad walk until Sprint is held. The previous 0.125 s forward auto-tactical sprint is kept only for a full touch stick, so phones can still leave walk speed without a second finger. Shift remains the documented sprint bind. Quay/NOVA uses the shared encounter burst of 2 shots at 7 damage; the 4×20 lane override made the first fight unsurvivable. Accepted 2026-12-24 for the playable-fight slice.

OPERATOR-01 | First roster art candidate under ADR-011: call-sign **KINETIC**, civilian urban-explorer direction (non-military streetwear). Built local-only in Blender; CC0 human base and CC0 neutral locomotion as inputs. 2026-12-24 visual review rejected KINETIC (toy eyes, distorted limbs, clipping). Director then ordered validation of licensed Rocketbox Male_Adult_04 as a local fallback only. Lobby ZERO from RECOVERY-02 remains authoritative until owner approves swap/upload.

OPERATOR-02 | Director pivot: original nonhuman operators are in scope. Preferred simian source is edu's Sketchfab ape (CC BY 4.0). Download requires Sketchfab login and was not performed unattended. Fallback is original android **NACRE**. 2026-12-24 director review rejected NACRE. Do not bypass the Chrome download block or keep hunting. Sources preserved. Lobby ZERO remains until art passes.

LOBBY-03 | Keep the approved harbor and ZERO placeholder. Presentation work may reframe camera, chrome, logos and navigation. No candidate-model edits, weapon/loadout mechanics, combat edits, uploads or publication.

RESCUE-01 | Keep InteriorGallery and the planted `menu-idle-clip`. Do not restore the sliding walk-in. Frame the full figure in the chrome-safe band, including OPERATORS. No weapon, combat, upload or publication work.

LOBBY-05 | Mouse and touch menu use the amber underline only. Restore GuiService selection and the gold focus box for gamepad or keyboard navigation. Keep ZERO. Do not resume rejected operator candidates. No weapon, combat, upload or publication work.

LOBBY-06 | Keep original branding and the current ZERO design. Open type scale, margins, card gaps and safe areas on the existing menu pages. Short landscape may compact chrome and OPERATORS cards so names and EQUIPPED stay readable. Do not add models or folders. No weapon, combat, upload or publication work.

2026-12-24 ONE EXPERIENCE | Owner direction: all VANTA FRONT work stays in the one experience `vanta front`, PlaceId `85291622942077`, universe `10787650062`. Local PlaceId 0 review and work files are leftovers, not destinations. Do not create another experience or place file. Do not publish unless the owner authorizes it.
