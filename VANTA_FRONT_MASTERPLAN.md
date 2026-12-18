# VANTA FRONT — Master game development manual

**Studio:** error302 Studios | **Platform:** Roblox | **Revision:** 2.1 | **Date:** 2026-12-17

**Status:** design specification, not an implemented game. **Owner-selected title:** VANTA FRONT; formal clearance and logo selection pending. Internal project key: `vf`. All weapons, locations, factions, brands, and equipment in this manual are fictional game assets. All numerical balance values and budgets are starting targets, not measured results or real-world equipment specifications.

## 0. How to use this manual

This is the authoritative product specification for a complete cross-platform arcade-tactical multiplayer shooter. Read `AGENTS.md` before editing. Use `docs/PROJECT_STATE.md`, `docs/BACKLOG.md`, `docs/DECISIONS.md`, `docs/ASSET_REGISTER.csv`, `docs/HANDOFF.md`, and `tests/ACCEPTANCE.md` as living records in the repository. The supplied records are initialized to NOT STARTED; never infer implementation from this design. The owner approves major scope, monetization, branding, and public release changes. The agent is responsible for independently completing small engineering decisions and recording them.

Do not attempt a one-shot build. Build one vertical slice, test it, commit it, record the evidence, and continue with the next dependency-ready ticket. Every milestone ends with a runnable game. Do not replace working systems wholesale. Do not report that a feature works merely because scripts compile. Do not invent asset IDs, test runs, permissions, place IDs, or completed publishing steps.

### 0.1 Product priorities

1. Input, camera, movement and feedback must feel exceptional on keyboard/mouse, touchscreen and gamepad.
2. Fair multiplayer: server owns outcomes; clients own immediate presentation; no paid power.
3. Original stylized realism: readable silhouettes, vibrant visual accents, fictional world, no copied maps or trademarked weapon designs.
4. Complete loops: lobby → match → results → rewards → return; offline failure and reconnect handled.
5. Sustainable development: free tools, no mandatory external hosting or AI APIs, no paid assets without permission.
6. Device scalability: first-class mobile, PC and console. Accessibility and performance are release requirements.

## 1. Product identity and creative direction

**Tagline:** When the grid falls, the fight begins. Two fictional competitive teams, Lumen and Vanta, recruit independent contenders of all styles to compete for control of a failing energy network in an invented near-future region called the Meridian Reach. No real-world governments, conflicts, terrorist groups, flags, schools, or actual attack locations. The world is colorful industrial sci-fi: turquoise emergency signage, amber machinery, blue storm skies, red warning lights, concrete, weathered metal and clean interface typography. Avoid both muddy monochrome and excessive neon glare. Keep human-shaped stylized R15-compatible operators, expressive silhouettes and non-graphic elimination effects. Do not depict gore, dismemberment, civilian harm or realistic injury.

**Pillars:** fluid skill-based action, two perspectives, distinctive energy-grid events, objective teamwork, earned customization. Target 6v6. Casual match 6–8 minutes, quick requeue, readable results. Free-to-play. Use a single queue at launch to prevent population fragmentation. Competitive modes later when queue data supports them.

### 1.1 Release definition

- First playable: one graybox map, one fictional AR, one sidearm, training targets, FPS/TPS and full controls, two-client play test.
- Closed alpha: 6v6 TDM, one polished map, bot training, basic loadout and match results, at least one complete weapon in each core class.
- Public 1.0 target: three maps, eight operators, 16 weapons across six families, TDM, Domination and Gridshift (signature mode, rotate rather than split queues), training, perks, scorestreaks, camos, mastery, settings, platform-compliant publishing, verified saves and receipts if store enabled. Defer launch if controls or security fail, or trim content only with owner approval.
- Later expansion: ranked, extraction, additional maps, spectator/replay enhancements and optional seasonal content. These are not prerequisites for the first public release.

### Roblox quality benchmarks and first playable environment

Adopt MAXIMILLIAN's [FRONTLINES](https://www.roblox.com/games/5938036553/FRONTLINES) and [FRONTLINES VERSUS](https://www.roblox.com/games/123804558118054/FRONTLINES-VERSUS) as technical quality references. Evaluate visible results and response to input. Never extract, trace or reproduce another game's code, meshes, maps, textures, interfaces, animation tracks or recordings. Use original fictional designs and cleared sounds. See the [comparative audit](docs/QUALITY_BENCHMARKS.md) and [production bible v1.1](VANTA_FRONT_OPERATOR_MAP_AND_ANIMATION_BIBLE.md) §§1–6. Record source and approvals in [ART_LOCKS](docs/ART_LOCKS.md). The masterplan governs scope, progression, security and dependencies. The bible supplies proposed production standards until each lock is approved.

**First playable environment.** Keep the working Foundry training range. Use its existing traversal and target routes as the test harness. After A-00 inventory and A-01 calibration, develop ZERO's body, sleeves and ARC-7 in one 16×16 Training Facility cell (A-02/A-03), then integrate that cell into a playable training route (A-04). Prove spawn → sprint → slide → mantle → acquire target → fire → reload → switch perspective → respawn. Review the same route on low and high settings. Preserve training IDs, server outcomes and collision while iterating. A single attractive still cannot close this gate.

1. Finish M1 input, response, camera and traversal checks first. Preserve remappable controls, concurrent touch actions, controller focus, reduced motion, both perspectives and immediate interruption recovery.
2. Polish one ARC-7 cycle with ZERO. Establish WP-00 matched baseline, WP-01 original audio, WP-02 hand contacts and authored FPS/TPS actions, WP-03 server reconciliation and mixer, WP-04 owner review. Require §5.2 sight alignment, recovery, reload, equip, inspect and Gunsmith proof. Keep Spark as the required M2 companion. No arsenal expansion before M4 and WP-04.
3. Establish spatial depth through material contrast, directional lighting, legible cover and landmarks. Test silhouette, shoulder clearance, indoor/outdoor sound and multiple approaches in motion. Reuse the approved kit in Dead Harbor, the first competitive map. Validate its M3 TDM blockout before M4 art and final observer/audio sign-off. Training approval precedes content expansion. WP-04 still requires the Dead Harbor comparison.
4. Retain eight original contenders (§9.5), shared hit volumes, mobile customization, FPS/TPS parity, fair progression, Gunsmith, perks and scorestreaks. NOVA follows the ZERO proof. Keep the remaining six operator tickets, Sector Zero and The Grid in the existing release order. No paid power.

**Evidence gate.** Apply §14 budgets and [acceptance checks](tests/ACCEPTANCE.md). Compare fixed-route footage with matched camera, device, settings and audio levels. Preserve before/after evidence, failure cases and rollback. Separate Studio measurements from physical devices and visual reference impressions from performance data. An untested category stays open.

## 2. Development environment, source control and architecture

Use Roblox Studio, Luau with `--!strict` for typed modules, Blender for art, Audacity or equivalent for audio, Git and optionally Rojo for versioned source synchronization. Check installed versions and repo conventions first; pin tools in a reproducible tool manifest. Use existing project files if present. On the owner's Ryzen 7 5800U / 16 GB laptop, avoid giant texture sets and simultaneous expensive rendering processes. Use Galaxy S22 as one physical test device, plus a lower-end device and controller where available. Do not claim performance on hardware not tested.

Rojo is a proposed workflow, not a requirement to discard existing Studio work. Verify actual mapping before sync; never overwrite a place containing unexported changes. Script source lives in Git; Studio-only scene, mesh and animation changes must be exported as versioned `.rbxl`/`.rbxlx`/`.rbxm` or supported source assets with import instructions. Keep large binary sources in an agreed storage strategy; if using Git LFS, verify quota and retrieval before adoption. No secrets or Roblox auth cookies in Git. Keep a private dev universe separate from production.

```text
AGENTS.md
VANTA_FRONT_MASTERPLAN.md
README.md                      # install/build/test steps and project entry point
src/
  shared/                      # types, config, pure rules, remote contracts
    Config/                    # weapon, perk, mode, score, map, cosmetics
    Net/                       # remote schema and version
  server/                      # server-only services and canonical state
  client/                      # input, movement presentation, camera, HUD, audio
  ui/                          # components and theme tokens
assets/
  source/{characters,weapons,maps,ui,audio,vfx}/
  exports/                     # reviewed exports and manifests
  studio/                      # scene/model backups or reproducible import recipe
maps/                          # map descriptors, tags, spawn/objective metadata
places/                        # dev place backups, not credentials
scripts/                       # build, verify, generate manifests
tests/                        # pure tests, integration scripts, acceptance checks
 docs/                         # state, backlog, ADRs, assets, evidence, handoffs
```

Use actual Rojo mappings for `ReplicatedStorage` shared modules and remotes, `ServerScriptService` server code, `ServerStorage` unreleased content and map templates, `StarterPlayerScripts` local controllers, and `StarterGui` interfaces. `Workspace` contains active map and replicated runtime objects, not authoritative persistent data. Validate map metadata before enabling a map. Add a bootstrapper with explicit service initialization order, dependency injection where useful, controlled startup failure, cleanup, and one connection owner per feature.

| Module/service | Ownership and contract |
|---|---|
| InputController | Action contexts, rebinding, touch layout, device switching |
| CameraController | FPS/TPS/ADS, collision, FOV, shoulder, spectator, camera cleanup |
| MovementController | Input and local motion presentation; server validates legal states |
| AnimationController | R15 and viewmodel animation playback, markers, cancellation |
| CombatService | Server-authoritative virtual weapon state and match outcomes |
| LoadoutService | Validates ownership, slot/class restrictions, equip requests |
| MatchService | Team assignment, phase clock, spawn, score, end results |
| ModeService | Pure mode rules; no duplicate scoring across modes |
| GridService | Seeded map event schedule, phase state, safe restoration |
| PerkService | Validated modifiers, stacking rules, clear lifecycle |
| StreakService | Earn/spend/expire streak tokens, event dedupe, cooldowns |
| ProfileService | Versioned player data, migrations, safe save/load, session ownership |
| RewardService | Idempotent grants; server-derived objectives, XP, mastery |
| CommerceService | Receipt handling and entitlement reconciliation, disabled until ready |
| QueueService | Local queue first; cross-server queue only when needed |
| SecurityService | Schema/rate checks, anomaly logging, graduated responses |
| AudioController/VFXController | Local and spatial presentation, budget, cleanup |
| UIController | Lobby/HUD/results/settings via view-state, not game authority |
| AnalyticsService | Minimal non-sensitive events, aggregates, error counters |

Use explicit typed APIs (`Init`, `Start`, `Destroy` or equivalent), stable IDs, versioned configuration, and event ownership. No circular require chains. Shared modules must not include secrets or server-only state. Keep balance configuration independent of models and UI. All debug/admin capabilities server-authorized, disabled in public builds by default.

## 3. Input and control specification

Use Roblox Input Action System where supported and test compatibility; otherwise use one adapter around ContextActionService/UserInputService. Preserve familiar default movement unless intentionally replacing it. Never bind both default and custom action handlers to the same input without testing. Define `Gameplay`, `Menu`, `Spectator`, `Training`, and `TextEntry` contexts. Clear held actions when focus is lost, menu opens, device changes, character dies or respawns. Analog values are sampled continuously, not only on change events. Mouse wheel and controller navigation cannot change loadout while scrolling a menu. Touch actions should not swallow camera gestures.

| Action | Keyboard/mouse default | Gamepad default | Touch default |
|---|---|---|---|
| Move | WASD | Left stick | Dynamic left joystick |
| Look | Mouse | Right stick | Drag right-side empty space |
| Fire | LMB | RT/R2 | Right fire button; optional left duplicate |
| Aim | RMB (hold/toggle) | LT/L2 | ADS button hold/toggle |
| Sprint | Left Shift | L3 | Stick outer ring or sprint toggle |
| Jump/vault | Space | A/Cross | Jump context button |
| Crouch/slide | C / Left Ctrl while sprinting | B/Circle contextual | Crouch contextual; slide while sprinting |
| Reload/interact | R / F | X/Square tap / hold with prompt | Reload / contextual interact |
| Primary/secondary | 1/2 or wheel | Y/Triangle | Weapon strip tap |
| Equipment | G / 3 | LB/L1 | Equipment button |
| Ability/streak | 4,5,6 | D-pad right opens picker | Streak tray |
| Melee (fictional short-range action) | E | R3 | Melee button optional |
| FPS/TPS | V | D-pad up | View button |
| Shoulder swap (TPS) | Q | D-pad left | Shoulder button |
| Team ping | Middle mouse | RB/R1 | Ping button |
| Scoreboard | Tab | View/Touchpad as available | Score tap |
| Map | M | D-pad down | Minimap tap |
| Menu | Esc / platform menu | Menu/Options | Settings icon |

Avoid hard dependency on platform-reserved buttons; test actual controller mappings. Provide remapping and conflicts dialog; gamepad inversion, dead zones, acceleration curve; separate horizontal/vertical and ADS sensitivity; mouse raw-input behavior if supported; hold/toggle options; motion reduction; aim assistance on eligible inputs only, no auto-fire or aim through cover. Input-method detection must respond to switching mouse, keyboard, touch or controller mid-session. Cross-input fairness measured before ranked. Gyro optional only if supported and tested; fallback touch always works. No mandatory sensor or microphone.

Mobile default: left joystick lower-left; aim space right; fire near right thumb; aim above fire; reload and weapon strip reachable; jump and crouch near lower right; HUD editor accessible outside match. Support left-handed, two-thumb and optional claw layouts, size/opacity/position reset, safe areas and aspect ratios. Persist normalized coordinates, clamp after rotation/resolution changes, no overlaps with critical controls. Landscape-first design; handle unsupported orientations gracefully. Use controller focus graphs and explicit back action. Every action has pressed/released/cancel semantics. Input test overlay in dev only.

## 4. Dual camera and movement

Single character and combat state for both perspectives. FPS uses client-only arms/viewmodel, first-person FOV initial target 80 (Roblox vertical FOV convention; confirm desired feel), adjustable safe range 65–90; TPS initial target 75, configurable shoulder offset and follow distance; ADS transitions smooth and cancellable. Values are tunable gameplay parameters. Separate first/third-person animation layers; do not create duplicate damage, hitbox, ammo or inventory state. Hide only local body parts that clip in FPS; restore transparencies on switch, death and cleanup. Use a collision-safe TPS camera that retracts from walls and returns gradually; never allow camera clipping or interaction through solid geometry. Camera visibility alone does not authorize a game hit. Crosshair alignment uses the same shared virtual aiming contract in both perspectives; server resolves legal outcomes from canonical state. Cosmetic effects follow the authoritative result. Shoulder swap respects map collision. Prevent perspective switching during restricted states (spectating, respawn transition, certain menu states). Casual permits switching while alive; ranked perspective lock if playlists become viable. No first-person body parts blocking the screen.

Movement state machine: Idle, Walk, Sprint, Airborne, Crouch, Slide, Vault, Stunned (virtual), Down/Eliminated, Spectator. Explicit allowed transitions and priority: eliminated > menu/disable > forced game state > traversal > ordinary movement. Use default Humanoid behavior where suitable; server validates speed, displacement, state and cooldown with latency tolerance, not per-frame hard teleports. No repeated connection creation on respawn. Initial fictional tuning: walk 14 studs/s, sprint 20, crouch 9; slide 0.65 s and 1.25 s recovery; vault only approved tags and clear landing. Jump uses consistent height, no stacking air boosts. Sprint cancels ADS; firing during sprint follows shared state rules; reload/vault cancellation documented. Slope handling, stairs, ledges and surface friction must be tested. Separate movement animation from server state; prevent stuck states on death, ragdoll, input loss, device change, teleports and match end. Camera shake, bob and motion blur adjustable to zero. No excessive head bob, stamina micromanagement or unavoidable animation locks. All values subject to playtest; prioritize responsive control over simulated realism.

### 4.1 Animation deliverables

R15 body: idle, walk/run forward/back/strafe, sprint, crouch idle/walk, jump start/loop/land, slide enter/loop/exit, vault low, equip/holster, aim, reload, virtual fire, inspect, hit reaction (non-graphic), elimination, respawn and lobby idle. FPS viewmodel: separate arms rig; idle, walk, sprint, ADS in/out, virtual fire, reload, equip, inspect and interrupted recovery. Author per class first; variants only if silhouette/pose requires it. Use compatible rig, named joints, animation priorities, blend weights and markers for cosmetic effects. Gameplay deadlines server-owned, not dependent on a client animation marker. No foot skating, floating hands, extreme clipping or abrupt snaps. Test with every operator and equipment combination. Export animations under correct group ownership; record animation IDs and moderation status.

## 5. Fictional arsenal and virtual balance

No copied real firearm trademarks, manufacturer logos, accurate internal mechanisms, or real-world dimensions. Use original external silhouettes and invented cosmetic elements, with clearly game-specific stats. The goal is arcade balance, not real-world training or weapon simulation. Weapon roles and numeric values refer solely to Roblox gameplay. Each item must be usable in FPS/TPS on every input, have a complete presentation set, and provide no paid combat advantage.

| ID | Name | Class | Gameplay identity | Unlock |
|---|---|---|---|---|
| ar_01 | Arc-7 | Assault rifle | Flexible starter, forgiving handling | Starter |
| ar_02 | Solstice | Assault rifle | Burst rhythm and precision | L4 |
| ar_03 | Meridian | Assault rifle | Steady mid-range choice | L12 |
| smg_01 | Flicker | SMG | Agile close-range starter | Starter |
| smg_02 | Pulsefin | SMG | Controlled short bursts | L6 |
| smg_03 | Jolt | SMG | Fast handling, narrower useful range | L14 |
| lmg_01 | Bastion | LMG | Sustained objective presence, slower movement | Starter |
| lmg_02 | Dynamo | LMG | Large virtual capacity, slow recovery | L15 |
| sg_01 | Breakwater | Shotgun | Wide close-range game effect | Starter |
| sg_02 | Shatter | Shotgun | Alternate cadence, shorter effective zone | L11 |
| sr_01 | Zenith | Sniper | Deliberate long-range play, clear tradeoffs | Starter |
| sr_02 | Parallax | Sniper | Lighter handling, less forgiving impact | L18 |
| sr_03 | Vesper | Sniper | Slow, precision-oriented game archetype | L24 |
| side_01 | Spark | Sidearm | Universal fallback | Starter |
| side_02 | Nimbus | Sidearm | Faster equip, modest impact | L8 |
| side_03 | Relay | Sidearm | Deliberate burst-style game action | L16 |

All six class families available from the start. Level unlocks are sidegrades; no stronger paid gear. Do not launch 16 unfinished items: build Arc-7 + Spark end-to-end, then one representative of each class, then variants. Distinct silhouette, icon, animation timing, UI description, equip state, sound identity, camos, and test case for every item. Every weapon has stable `weaponId`, `classId`, `modelIdFPS`, `modelIdTPS`, `animationSetId`, `audioSetId`, `vfxSetId`, `iconId`, `balanceVersion`, `unlockRule`, `virtualCapacity`, `virtualActionInterval`, `virtualEffectProfile`, `reloadDuration`, `equipDuration`, `movementModifier`, `allowedCosmeticSlots`. Use game-only abstract stats, test with dummy targets in fictional maps; avoid real ballistics. Separate display metrics from authoritative config. All variants must meet comparable usefulness across maps and input types. Cap any stacking modifiers; apply modifier order consistently. Aim feedback, reload and equip are interruptible under documented rules, with reconciled HUD on denied action. Show virtual capacity, reserve and reload progress. No client-supplied damage, reward, target ownership, inventory or score accepted as truth.

### 5.1 Loadouts, attachments, equipment and camos

Five saved loadout slots; two available initially, others earned. Primary, secondary, one utility, three mutually exclusive perk slots, three streak choices and cosmetic skin per equipped item. Equip during lobby or spawn screen, not instantly in active match. Each class supports the full fictional Gunsmith system in §5.2. Functional modules are earned sidegrades; purely decorative slots have no gameplay effects. The initial combat slice may use neutral modules, but the full release requires functional, tested trade-offs. No actual construction instructions or mechanical diagrams. Utility: Echo Beacon (brief local game-object ping), Barrier Node (temporary visible cover object with safe placement and decay), Pulse Screen (short stylized visual screen effect, reduced-flash option), Repair Cell (limited self recovery). Utility must not make objectives impassable or clip into players; server verifies placement, duration and ownership. No paid utility strength.

Camouflage collection: 6 starter/basic (Slate, Dune, Frost, Moss, Cobalt, Ember); 6 earned patterns (Circuit, Tide, Prism, Hex, Drift, Static); 3 mastery (Auric, Obsidian, Ion); 3 seasonal candidates (Afterglow, Aurora, Reactor). Original texture patterns authored from scratch or rights-cleared. Keep identical collision/size and readable team indicators; no camouflage can make a player or equipment invisible. Preview rotation and zoom, material finish, earned requirement and equip/unlock status. Color-blind variants for UI/team cues, not camo advantage. Use class-wide reusable material masks and consistent UV layout to reduce texture memory. Keep cosmetic ID stable; no duplicates or lost unlocks. No random paid loot at launch.


### 5.2 Full Gunsmith and ADS quality contract

Use Call of Duty as a reference for responsiveness, animation continuity and menu usability only. All artwork, audio, code, fictional equipment and UI must be original. This is an arcade video game, not a simulator of real equipment. Do not import real weapon specifications, physical construction data, or realistic attachment-performance mappings. All controls and values are abstract game tuning and must be tested on fictional targets.

**Presentation pipeline:** maintain a local viewmodel rig independent of the server character; use a neutral camera reference, visual aim marker and sight alignment marker for each optic asset. Blend hip and ADS poses using a time-based interpolation, not a frame-count increment. Align the visible reticle to the screen aim reference at full ADS, independently of camera effects. For an optic preview, render the appropriate fictional reticle and scope overlay; use a single-camera scope presentation on lower graphics settings. Scoped overlay must have readable borders, accessible reticle contrast and separate sensitivity; don't require expensive dual rendering. TPS aim narrows the camera and uses a shoulder-safe animation, with an optional scoped first-person overlay only if designed and explicitly tested. Perspective switching must preserve the current aim intent, ammo, reload phase and cooldown; if a transition is interrupted, reconcile to the current canonical state, not the animation's start pose.

**Virtual recoil presentation:** separate camera impulse, cosmetic viewmodel animation, sway and player-controlled look. Use time-based game-only curves and independently configurable accessibility scaling of visual shake. Reducing screen shake must not change authoritative balance or grant a competitive advantage. Distinct fictional profiles should be recognizable and learnable without reproducing real equipment behavior. Use repeatable seeded test sequences for QA, check at 30/60/120 FPS where supported, and ensure input remains responsive during the visual effect. No aim movement should continue after input cancellation, death, menu or unequip. No automatic player aim correction or real-world aiming instruction.

**Reload and equip contract:** state machine `Ready`, `Aiming`, `Acting`, `Reloading`, `Equipping`, `Disabled` with explicit transition table; `Aiming` may be an orthogonal flag if that simplifies state management. Define whether each virtual animation can be interrupted by sprint, swap, elimination, menu, or traversal. Server owns reserve/capacity and a single transaction boundary; a cosmetic animation marker never grants ammunition. Differentiate partial and empty reload presentation; if a cancellation occurs before the transaction boundary, no change; after it, preserve the committed state. UI displays predicted presentation then reconciles from authoritative snapshot. Weapon inspection is presentation-only and can be interrupted. Avoid animation locks, repeated audio markers, and extra state commits on device/perspective change.

| Slot | Fictional options for production | Game/UI requirement |
|---|---|---|
| Optic | Clearline, Halo, Frame, Horizon | Unique reticle/overlay and abstract handling budget; all visible at low settings |
| Muzzle exterior | Crest, Halo Cap, Ridge | Original silhouettes and audiovisual variants; no real equipment performance model |
| Barrel exterior | Swift Shell, Trace Shell, Core Shell | Fictional stat-budget variants only; abstract trade-off labels |
| Underbarrel | Loop, Prism, Arc Handle | Original exterior prop and animation clearance |
| Rear grip | Hex Wrap, Softline, Grid Wrap | Abstract handling trade-off, compatible gloves |
| Stock exterior | Compact, Railform, Crest | Original exterior cosmetic, game-budget variants |
| Magazine exterior | Cell A, Cell B, Cell C | Virtual capacity variants if approved; animation compatibility |
| Laser/indicator | Signal Dot, Trace Glow | Cosmetic visible effects, off on reduced effects where appropriate |
| Camo, reticle, charm | 18 patterns, reticle packs, charms | Cosmetic only; independent ownership and no stat changes |

Initial full-release loadout permits up to five functional modules across eligible categories, plus cosmetic slots. This cap is a proposed balance choice, not a copy of another game's schema. Every functional item has an explicit abstract benefit and cost within a bounded budget (e.g. a game-specific handling rating versus mobility rating), and no premium-only modules. No single build may strictly dominate every tested alternative; compare outcome statistics and usability in fictional gameplay, not real-world performance. Server computes effective stats from base configuration and validated module IDs in deterministic slot order; cap modifiers and validate incompatible pairs. Never trust UI ratings or client-computed effects. Expose simple understandable labels, positive/negative delta indicators, a reset button, and a short description of each trade-off. Invalid or removed item IDs fall back to a valid neutral configuration with a message rather than deleting the player's entire loadout.

**Gunsmith flow:** Loadout → choose primary or secondary → open Gunsmith → browse category → preview in 3D using ViewportFrame or equivalent → compare current versus candidate → equip if owned and compatible → save named build → test privately in training → return with unsaved changes confirmation. Show locked criteria, no fake unlocks, loading and asset error states, controller focus, touch pinch/drag alternative and keyboard navigation. Allow comparison without equipping or purchasing. Keep preview instances isolated from real gameplay state. Save per weapon and per loadout; apply server-validated changes on lobby/spawn, not mid-action. Version the item and configuration catalogs. Use no arbitrary user-entered text without supported filtering; preset build names are acceptable initially.

**Vertical slice acceptance:** Arc-7 must prove clean sight alignment, reversible ADS, reload transaction correctness, viewmodel/body parity, distinct firing and reload cues, inspection, a neutral and one alternate optic preview, one functional abstract sidegrade with server validation, keyboard/mouse and touch/controller support before additional models scale. Record videos of ADS in/out, movement interruptions, repeated switching, sound audition and multiple frame-rate settings. Reject static zoom-only ADS, floating or clipping hands, disappearing cosmetics, unresponsive camera, duplicated ammo and silent cues. M2 can use explicitly marked development art; M4 gate requires approved original art and audio before expansion. M5 completes every category and compatible item matrix.

### 5.3 Virtual weapon content production card

For each of the 16 IDs create a ticket and a content record containing original silhouette reference, palette, FPS/TPS source files, texture maps, pivot/visual anchors, compatible cosmetic slots, animation set, audio set, VFX, icons, unlock condition, abstract stats, QA screenshots and approval state. Build a class archetype first, not sixteen copy-pasted scripts. Sniper archetype needs original scope UI and distinct scoped animation; shotgun archetype needs a readable stylized multi-effect feedback event; LMG needs a distinctive sustained-action audio loop with clean stop; SMG needs compact animation silhouette; AR needs flexible handling; sidearm needs clean swap behavior. All use shared canonical game services and independent data profiles. Document unavailable assets rather than fabricating IDs. Use safe, non-graphic effects.

## 6. Perks, scorestreaks and game economy inside matches

Perks are optional sidegrades; use one per group, available to all via gameplay. Starting set:

| Slot | Perk | Fictional game effect / tradeoff |
|---|---|---|
| Mobility | Flow | Faster transition out of traversal; no extra top speed |
| Mobility | Anchor | More stable game camera on landing; no damage advantage |
| Mobility | Courier | Modest sprint recovery improvement; no permanent sprint boost |
| Support | Relay | Team utility markers last slightly longer |
| Support | Fieldwork | Faster objective interaction with a cap |
| Support | Steward | Assist-related personal score bonus with cap; no infinite loop |
| Utility | Capacitor | Small utility cooldown reduction |
| Utility | Reserve | One extra virtual utility charge only where balanced |
| Utility | Clarity | Less cosmetic HUD disruption; accessibility settings remain free for all |

All modifiers server-computed; no additive runaway stacking. No perk bypasses accessibility. Lock perk/loadout selection for current life, preview next spawn. Add per-perk tests for equip, removal, death, match end, stacking and disconnect. If a perk is dominant or pointless, adjust or remove rather than inflate the catalog.

Scorestreaks reward objective work and assists as well as eliminations. Initial per-life personal streak points: elimination 100, assist 50, capture 150, defend objective 50 (event deduped, cooldown), team utility assist 25 (capped). Not the same as team match score or account XP. Initial streak milestones: 300 / 550 / 850. Example choices: Signal Sweep (brief abstract objective-area team pulse, no exact through-wall opponent view), Relay Drone (temporary support marker), Shield Relay (short capped objective-team support), Grid Surge (temporary fictional zone effect with warning and counterplay), Overcharge (brief utility recharge, no infinite chain). Streaks use a separate earned token, one activation per earned threshold per life, no paid tokens. Personal accumulation resets on elimination and round end; earned unused tokens expire on elimination for launch simplicity. No streak grants more streak points from itself. Validate state, cooldown, placement and team at server; ensure overlapping effects do not stack uncontrollably. Announce effects with visible and audible signals; provide reduced-flash alternative. Show selected streak icons, progress, available/used/locked states. Save selected streak configuration, not in-match streak points. No real-world attack simulation, airstrike replicas, or realistic military targeting tools.

## 7. Game modes and multiplayer lifecycle

Match state: Boot → Waiting → Countdown → Active → Overtime (if defined) → Results → Cleanup → Waiting. Server publishes phase, deadline, team scores and map state. All clients derive countdown from synchronized time; server decides finish. Handle disconnect, join-in-progress, team balancing and late join safely. Start testing with two clients; use 2+ humans or dev-only bots for small private tests. Public TDM target 12 players, minimum viable player count configured after queue tests. Never count bots as real players or deceive users. Bots for training first: simple target behavior and movement on authored navigation points; no production bot opponents without label and separate testing.

| Mode | Initial rules | Completion |
|---|---|---|
| TDM | 6v6, 8 min, one team point per valid elimination, 75 score target | First to 75 or highest at timer; tie → draw or configured short overtime |
| Domination | Three energy nodes; periodic points per controlled node; contest pauses capture | First to 200 or highest at 8 min; tie overtime only with defined rule |
| Gridshift | Rotating energy objectives; 3 grid states (normal, brownout, restore) | First to 150 objective points or highest at 8 min |
| Training | Private tutorial, dummy targets, control drills, loadout testing | No public XP farming; exit anytime |
| Ranked (later) | Perspective locked, no mid-game join, clear abandon/rejoin rules | Fair team results, rating updated once |
| Extraction (later) | Fictional PvPvE objective recovery with separate inventory rules | Explicit success/failure, no shared progression exploit |

Spawn: map-tagged spawn groups per team; evaluate occupancy and legal safe area; no spawning inside props or active zone effects. Brief configurable spawn protection ends on offensive action; show visual indicator; no abuse. Respawn delay initial 4 seconds. Team damage disabled at launch. No player-versus-civilian content. Post-elimination screen: short non-graphic feedback, respawn timer, spectator teammates only where enabled, no live enemy tracking. Match-end freeze actions, award once using match ID, show results with team contribution, allow replay/return. Cleanup all transient instances, remotes/listeners/timers and round state; run 20 consecutive test rounds to catch leaks.

### 7.1 Signature event system — Gridshift

This is the original identity, not merely a map going pitch black. Power cycles alter cosmetic lights, signposted safe routes or objective availability in a fair, symmetric way. State machine: Normal → Warning (8 s) → Brownout (20 s) → Recovery (5 s), initial values configurable. Use deterministic server schedule and replicated state so reconnecting players see same event. No flicker/strobe; essential HUD, silhouettes and accessible navigation remain visible. Never trap players behind a closing route; validate alternative paths, occupancy and recovery. Limit route changes to prebuilt tags and server-controlled toggles; no expensive dynamic destruction. Each map has authored grid circuit metadata. Reduced-effects option turns dynamic flicker into steady lighting changes. End match resets all event flags. Test event transitions, join mid-event, low graphics, streaming, disconnect and map unload. In TDM use optional cosmetic-only power changes to avoid mode confusion; in Gridshift events change objectives.

## 8. Original maps and world-building pipeline

No scans of real locations, no direct copies of popular shooter layouts, no copyrighted signage, no recognizable real military or civilian attack sites. Use fictional industrial architecture with East African coastal color/material inspiration as a creative influence, not an actual replica. Build reusable modular kits to avoid asset-production overload. Start with graybox geometry, then navigation tests, then art. Initial footprint ranges in Roblox studs are design targets; tune after testing movement and time-to-objective. All art should support readability at low quality.

| Map | Theme | Initial footprint | Distinctive visual hook |
|---|---|---|---|
| Dead Harbor | Invented freight terminal on a stormy coast | 200×170 | Turquoise water, amber cranes, modular freight units, bright signal gantry |
| Sector Zero | Fictional energy district, commercial plazas and service corridors | 210×200 | Rooftop silhouettes, illuminated signage, orange/blue circuit sectors |
| The Grid | Invented hydro-electric research facility | 230×180 | Blue turbine halls, white concrete, green indicators, dramatic water backdrop |
| Sunspire Works (later) | Fictional solar array and workshop district | TBD | Gold desert sky and panel geometry |
| Frost Relay (later) | Fictional mountain research relay | TBD | Ice-blue exterior, warm interior refuge |

Map design recipe: write a one-page map intent, build blockout in Studio using snapped primitives; create balanced team halves and equivalent objective access, connected loops, readable landmarks, alternate paths, clean collision, and safe respawn groups. Use height variation without inaccessible ledges. Reject dead-end frustration, hidden collision, forced camera clipping, inaccessible stairs, overloaded decorative cover and spawn imbalance. Add obvious boundary and fall recovery. For 6v6, measure time from spawn to objective, congestion, eliminations by area, win rate by team, and frame time. No real-world tactical layout or replica. Initial symmetry can be functional rather than visual. Review maps with both perspective modes and every device before adding detail.

Dead Harbor kit: freight module, corner/edge trim, warehouse walls/doors/roof, gantry support, walkway, railing, stairs, bollard, crates, power node, signs, cables, stylized water plane and backdrop. Sector Zero reuses wall/floor/stairs plus façade and plaza modules. The Grid reuses structural modules plus turbine-like fictional set dressing, control panels and bridge modules. Reuse materials and collision proxies; use terrain only where required. Make skybox/background non-playable and low cost. Never add expensive decorative props with unnecessary scripts.

Map descriptor fields: `mapId`, `version`, `displayNameKey`, `supportedModes`, `bounds`, `spawnGroups`, `objectiveNodes`, `gridCircuits`, `navigationTags`, `cameraBounds`, `audioZones`, `lightingPreset`, `thumbnailId`, `budgetReport`, `assetManifest`. Use CollectionService tags `SpawnTeamA`, `SpawnTeamB`, `Objective`, `Vaultable`, `GridLight`, `GridRoute`, `AudioZone`, `OutOfBounds` or typed equivalents; validate IDs and attributes. Every map loads/unloads from a versioned template; no hard-coded map instance paths in gameplay services.

## 9. Blender, asset authoring and import production bible

Use a source-first pipeline: concept sketch → blockout → approval of silhouette → low-poly model → UV → materials → rig/animation where needed → export → Studio import → collision/attachment setup → low/medium/high test → manifest → commit. Never ship downloaded models blindly. Make a reference board of original shapes; retain attribution and licenses for every external reference/asset. Do not rip models from other games. Prefer Blender procedural materials baked to texture maps and original geometry. Use separate collections for high-poly source, optimized mesh, collision proxy and export. Apply transforms deliberately; ensure consistent forward/up axes and test scale with an R15 calibration dummy and 1-stud test cube. No blind assumption that Blender meters equal studs; save import presets after validating the conversion. Object origin at usable placement pivot, positive scale, clean normals, no duplicate vertices, no accidental hidden faces. Triangulate export copy as needed, preserve editable source.

### 9.1 Asset naming and budgets

Names: `vf_<category>_<family>_<variant>_<purpose>_vNN`, e.g. `vf_weapon_arc7_base_fps_v01`, `vf_map_harbor_wall_a_v01`. Stable gameplay ID remains independent of version. Assets use consistent UV density, no accidental seams in hero view, one or two materials per small prop, shared materials for environment kits. PBR maps: ColorMap (sRGB), NormalMap, RoughnessMap, MetalnessMap (non-color); verify orientation and baked appearance in Studio. Use SurfaceAppearance where beneficial, fallback low-cost look. Budgets below are internal targets, not platform limits; verify current importer specs. Roblox has asset-type-specific mesh and rig constraints; validate each exported object against the current official specification before import.

| Asset | Initial triangle target | Texture target | Notes |
|---|---:|---|---|
| FPS equipment visual | 4k–9k total | 1024 atlas, 512 option | First-person close-up; separate visual moving components only |
| TPS equipment | 1k–3k total | 512 atlas | Shared silhouette, lower detail |
| FPS arms | 2k–5k total | 512–1024 | Shared rig across compatible outfits |
| Operator body/outfit | 6k–12k total | 1024 atlas | R15-compatible; validate asset-specific limits |
| Small map prop | 100–800 | 128–512/shared atlas | Simple collision proxies |
| Structural module | 200–2k | 512–1024 tiling | Reusable modular kit |
| Hero set dressing | 2k–8k | 1024 | Only where justified by visibility |
| Distant skyline object | 50–500 | Shared atlas | No gameplay collision |

Use built-in mesh render fidelity/LOD behavior where suitable; author lower-cost meshes when profiling warrants. Do not impose fixed high quality or exceed texture/device budgets just for a menu preview. Material variants for camos; bake detail instead of geometry. Texture atlases must preserve sufficient padding. No textures sourced from search-engine images without permission. Save original `.blend`, editable textures, exported `.fbx` or `.gltf`/`.obj` as supported for asset type, and import recipe; animated rigs require a format that preserves bones/animation and explicit importer checks. Avoid unsupported modifiers or dependencies in exported files.

### 9.2 Virtual weapon model checklist

Create concept sheets with front/side/three-quarter silhouette for *fictional props*, not accurate physical blueprints. Distinguish families by visual mass, color accents and silhouette. Build nonfunctional exterior geometry only, with stylized panels, decorative seams, invented energy cells and game-facing animated objects. No internal working mechanisms. Create a primary FPS mesh, simplified third-person world mesh, thumbnail/preview asset, shared skin masks and attachment cosmetic slots. Use consistent model root and visual anchors (`GripAnchor`, `ViewAnchor`, `EffectAnchor`, `AudioAnchor`, `CosmeticSlotA/B`); align them in Studio using the common character/viewmodel rigs. Keep moving cosmetic elements separate only when animation needs them; do not model functional real-world mechanisms. Disable collisions on held visuals, weld/motor or rig as appropriate; never allow the visual mesh to become a separate authoritative player hitbox. Validate hand clipping, ADS screen alignment, transitions, camo UV coverage, culling and low-quality readability. For every weapon complete icon, name localization, animations, sound set, VFX, unlocked/locked view, server config, tests, visual review, asset registration and fallback. Never show a weapon in the store until its assets are approved and usable.

### 9.3 Character and environment modeling

Operators: use R15-compatible rigs and standardized humanoid proportions; distinct but consistent hit volumes. Base outfit with modular hair, hoodies, jackets, trousers, sneakers, helmets, vests, gloves, backpacks and boots as cosmetic shapes; synthetic bodies and stylized outfits are supported through shared rig contracts. Operators are not restricted to military styling or faction membership. No copied commercial military uniforms or real faction insignia. Skin weights clean; max influences and joint requirements checked against Roblox rig docs. Test shoulders, wrists, knees, crouch and vault poses. Accessories must not obstruct view or alter gameplay collision. Team identity via configurable Lumen amber and Vanta cyan outlines/markers plus shapes and labels, not color alone. Neutral outfit options free. Build lobby pose and preview rotation. Start with ZERO and NOVA, expand to eight operators after the core quality gate; see §9.5.

Map kit: use snapped 2/4/8-stud architectural modules as a design convention; structural surfaces must align, avoid visible gaps/z-fighting. Build simple invisible collision for stairs and detailed props where appropriate; test collision fidelity and camera collision independently. Decorative objects default non-collidable where safe, non-queryable/non-touchable where not used, anchored; gameplay tags use deliberate collision groups. Lighting: directional key, readable ambient, restrained atmosphere, selective emissive signage, no gameplay visibility determined solely by premium graphic quality. Use particles sparingly, pool transient effects and avoid per-object scripts. Author map audio zones, surface tags, objective anchors and grid circuit tags in the blockout before polishing. Store scene exports or rebuild script plus dependencies. Imported assets must load under production ownership; verify using a non-owner playtester.

### 9.4 UI art and marketing asset checklist

Create original scalable SVG/vector sources or raster exports as supported, with monochrome icons plus accent states. Produce lobby background, class silhouettes, map thumbnails, mode cards, perk and streak icons, medal emblems, rarity patterns, store previews, error/empty states. Keep safe padding, contrast and legible typography. No copyrighted franchise logos, screenshots or misleading thumbnails. Verify current Roblox upload dimensions and safe zones before exporting final experience icon, thumbnails and promotional screenshots. Capture actual builds, not concept art represented as gameplay. Do not generate final logo until title approved. Asset manifest stores creator, source URL, license, source hash/path, export path, Roblox ID, owner, approval state, version and dependent features.


### 9.5 Operator universe: eight original launch contenders

The game is a stylish competition, not a military-only franchise. Teams are match assignments, not restrictions on character selection. Any operator may appear on either side and choose any legal loadout. Team UI markers and consistent collision communicate allegiance. Operators have no special combat powers, health, movement speed, damage, or aim advantages. Perks and streaks are independent. All names are creative proposals until individual concept/IP review.

| ID / name | Collection | Design brief | Availability proposal |
|---|---|---|---|
| op_zero / ZERO | Cyber District | Graphite technical street jacket, red accent visor, tapered trousers, modular gloves; calm and precise voice | Free starter |
| op_nova / NOVA | Street Circuit | Violet/teal racer bomber, sports trousers, sneakers, bright hair accents; energetic voice | Free starter |
| op_phantom / PHANTOM | Outlanders | Hooded charcoal streetwear, graphic mask, subdued blue trim; understated dry humor | Early earned |
| op_echo / ECHO | Elite Society | Cream/black futuristic tailoring, utility accessories, geometric visor; confident voice | Earned |
| op_ronin / RONIN | Heritage | Contemporary Japanese-inspired textiles and asymmetric technical jacket; original, respectful patterns | Earned |
| op_kifaru / KIFARU | Heritage | Contemporary East African-inspired geometric textile accents, graphite/bronze clothing; warm commanding voice | Earned |
| op_protocol09 / PROTOCOL-09 | Synthetic | Humanoid robot exterior, white/charcoal panels, restrained red status light; synthesized voice | Earned |
| op_wraith / WRAITH | Black Division | Traditional charcoal tactical-inspired outfit, original face covering and restrained crimson accent | Earned |

No cultural caricatures, real-world faction logos or impersonation of real people. Do not force all operators to wear identical tactical accessories. For each operator, model a distinct face/helmet and silhouette within a shared gameplay envelope; test dark, bright and patterned outfits on all maps. Choose art direction as semi-realistic stylization rather than photorealism; avoid extreme body dimensions, floating accessories, transparent body areas or cosmetics that obscure team recognition. Synthetic character must use the same collision and movement contract as humans. Build preview turntable, front/side/back reference sheet, palette/material swatches, expression/pose sheet, first-person sleeve/glove visual and LOD/texture budget record. Each model has source `.blend`, export, imported rig, animation compatibility report, portrait and unlock thumbnail. Starter operators should be as polished as paid looks.

**Modular slots:** head/face, hair/headgear, face accessory, torso garment, leg garment, footwear, hands, wrist, back accessory, accent material, voice, lobby pose, intro/victory emote. Stable IDs for bodies, garments and fit families; compatibility matrix and documented default fallbacks. Outfit choice may alter rendered geometry, not canonical collision. Use Roblox-supported rigging/skin weighting and accessory fitting workflows; do not assume arbitrary layered garments work with all custom rigs. Start with authored compatible garment combinations, expand interchangeable clothing after fitting tests. Test neck/wrist seams, arm reach, knees, sliding, sprinting, vaulting, crouching, reload and ADS in both views. Reduce distant accessory detail, cap animation effects, no gameplay-obscuring trails. Remove first-person clipping locally only and restore body presentation on camera switch. Use consistent hands/skin/sleeves in viewmodel. No runtime dependency on public avatar inventory unless explicitly designed later.

**Lobby operator flow:** carousel or grid with filters (owned, collection, favorites), full-body preview in a neutral stage, biography, voice preview with stop control, garment slot selection, compatible swatches, unlock condition, equip and undo, inspect alternate camera angles. Use original voice acting or properly licensed synthetic voices; no cloning public figures or actors. Voice cues must be captioned where important, volume adjustable and interruptible; no automatic repeated preview. Maintain equal readable silhouettes and team markers with accessibility shapes and labels. Store operator and outfit IDs in profile; validate ownership on server, reject invalid combinations, recover from missing assets with a free starter outfit. Cosmetics do not carry into real-world identity or change competitive stats.

**Release scope:** two starters polished at M4, remaining six split into individual M5 tickets. Initial cosmetics can be fixed sets per operator with selected modular slots; full release must support validated interchangeable categories as described, with compatibility restrictions transparent in UI. Seasonal collection variants are additive after gates. Each operator needs an in-game test with every class archetype, FPS/TPS, mobile low settings and a second client. Do not claim the eight roster entries are finished until imported and tested.

### 9.6 Brand and UI art system

Use the existing four logo concepts as reference, not final approved art. Recommend concept 3 (minimal angular V) because it fits cyber, street, heritage and tactical contenders equally well. Do not lock it until the owner approves. Proposed interface tokens: graphite `#10141B`, raised surface `#1B222C`, text `#F1F4F8`, secondary text `#A9B3BF`, accent red `#E53B3F`; team markers cyan/amber, with shape and label redundancy. Keep red reserved for emphasis rather than all UI. Game environments should have varied color and visible landmarks; do not apply a monochrome filter. Use high contrast body copy, legible numeric ammo/score readouts, keyboard focus outlines and reduced motion settings. Produce logo variants (flat light/dark, icon-only, wordmark, transparent export) from approved original artwork; source vector or high-resolution editable master, avoid copying font files into deliverables. Check legal font license. Store UI sprites/icons with names, semantic meanings and disabled/hover/focus states; do not ship mockups as functional screens. Marketing deliverables: square icon, 16:9 thumbnails, actual gameplay capture, operator roster image and short trailer once tested. Current Roblox thumbnail guidance is 1920×1080 ideal; verify before upload. No public publishing without owner approval.

## 10. Sound design and music production manual

Sound is core gameplay polish, not an afterthought. AudioController routes Master, Music, UI, Effects, Ambience, Voice/Announcer (separate from platform voice). Provide independent volume sliders and mute settings, persistent values, captions for critical objective cues, reduced loudness variation option. Respect Roblox voice/chat eligibility; do not create unmoderated voice or custom chat bypasses. No voice recording/collection outside platform mechanisms. Use original synthesized stylized effects or appropriately licensed game audio, not audio extracted from other shooters.

| Category | Required library and behavior |
|---|---|
| Weapon action SFX | Distinct stylized shot sound per class, 3–5 variations, equip, holster, reload start/end, empty action, inspect, ADS transition; FPS local mix and third-person spatial mix; no real weapon sample requirement |
| Impacts | Metal, concrete, wood, dirt, water and virtual target hit confirmation; stylized non-graphic cues |
| Movement | Walk/sprint/crouch steps, 4+ variants per surface, jump/land, slide loop/end, vault and clothing rustle |
| World | Wind, coast water, industrial hum, ventilation, doors, room transitions, thunder (optional), steady emergency power sound |
| Gridshift | Warning chime, power-down tone, brownout bed, restoration sound, objective availability cues |
| Equipment/perks/streaks | Activation, available token, expiry and clear counterplay warning; no confusing overlap with objective cues |
| UI | Focus, select, back, denied, ready, countdown, unlock, medal, XP tick, victory/defeat/draw |
| Music | Original or licensed lobby loop, ambient match layer, tension cue, results motif; no copyrighted songs without rights |
| Announcer | Optional original neutral voice lines for mode, round start/end, objective and streak warning; text equivalents and cooldown |

Design a sonic family per class: Arc family crisp electronic transient; SMG light pulse; LMG heavy synthesized rhythm; shotgun broad stylized impact; sniper distinct sparse cue; sidearm short bright accent. These are fictional sound-design descriptions, not real-world acoustic signatures. Layer short transient + body + tail, vary slightly in pitch/volume, avoid stacking dozens of simultaneous samples. Use 3D emitters for world events with tuned attenuation, non-spatial UI for local controls, avoid playing both local and replicated sound to same player. Interior/exterior zones use simple mixes; implement occlusion only if affordable and never as perfect information about opponents. Footsteps based on tagged materials and movement state; do not trigger on every frame. Cap active voices (initial target 24–40 prioritized) and pool emitters. Prevent sound leaking into lobby or continuing after match end/respawn. Mix on headphones and phone speaker; do not equate loudness with quality.

Production workflow: source rights → record/generate/edit → trim silence → remove clicks with fades → normalize consistently without clipping → mono for spatial effects, stereo for music if appropriate → WAV master and OGG/WAV upload copy → audition in Studio → verify permission and playback for group universe → manifest. Initial working sample rate 44.1 or 48 kHz; export under current Roblox format/size/duration requirements. Official docs at review time support WAV/OGG/MP3/FLAC, max 48 kHz, less than 20 MB and 7 minutes per upload; verify again on import. Use meaningful names (`vf_sfx_footstep_metal_03`, `vf_sfx_arc_action_02`, `vf_music_lobby_loop_v01`). Never use a random Roblox audio ID as evidence; if unavailable, log missing asset and use clearly labeled temporary original synthesized cue in development only. Approved sources: Roblox Creator Store appropriately licensed items, self-made audio, CC0/compatible libraries (verify item-level license, redistribution rights and attribution). No recurring service required. Record licenses and approval status for every clip; replace anything revoked before release.

### 10.1 VFX and animation feedback

Use stylized virtual flashes, short-lived trails, surface sparks, dust, shield indicators, objective rings, damage direction indicator and hit confirmation. Keep visible HUD feedback synchronized to authoritative results; predicted cosmetic effect can be immediate but must never grant damage or rewards. No blood effects or gore. Visual quality tiers cap emission count, dynamic lights, decals and simultaneous particles; provide reduced motion/flash and alternate static warnings. Ensure players are equally visible on low graphics. Do not add excessive screenshake, full-screen effects or flash frequency that harms accessibility. Pool and clean up all emitters, trails, temporary objects; test 12 players performing actions simultaneously. Hit and elimination feedback must be distinct from objective feedback; no distracting audio or animation that blocks controls.

## 11. UI/UX design and accessibility

Design system: near-black navy surfaces, white primary text, muted steel secondary, amber identity accent, cyan alternate team, neutral warning and clear focus state. Color never sole indicator. Use consistent spacing, corner radii, responsive anchors/constraints, platform safe area and input hints. Native Roblox GUI using components or an existing stable UI framework; no heavy framework just for aesthetics. Text scales sensibly without tiny labels or clipped translations; gamepad focus navigates every screen. Start with English; string keys ready for Swahili and other locales. Avoid all-caps paragraphs. Clear disabled/locked state explains why. Handle loading, empty, disconnected, retry, insufficient funds, data unavailable and moderation unavailable states.

Screens and acceptance:

| Screen | Required content and flow |
|---|---|
| Boot | Studio logo, loading progress with timeout/retry, accessibility settings accessible early |
| First-run | Optional guided controls tutorial, input detection, sensitivity, camera choice; skip/replay |
| Lobby | 3D operator preview, Play, Loadout, Operators, Career, Challenges, Store, Settings; party later |
| Play | Training and Quick Play at launch; show mode rotation, estimated queue state only if measured |
| Loadout | Five slots, class filter, weapon preview, virtual role bars, cosmetic/attachment preview, perk and streak selection, validation messages |
| Operators | Character/outfit preview, team marker visibility, owned/locked/equip actions |
| HUD | Health, virtual capacity/reserve, team score/timer, objective marker, crosshair, streak tray, equipment, team ping, minimap/compass if implemented, readable input prompts |
| Pause | Resume, settings, leave confirmation, report/mute controls; no online pause claim |
| Spawn/eliminated | Non-graphic feedback, timer, next loadout, spectator where supported |
| Results | Victory/defeat/draw, team and personal scores, objective/assist contribution, earned medals/XP/mastery, unlock summary, continue/requeue |
| Career | Rank/level, mastery, records, medals, challenge progress, data unavailable message |
| Store | Clear Robux price, preview, ownership, purchase confirmation, no paid power, receipt pending state |
| Settings | Audio, video/effects, sensitivity, remap, controller deadzones, touch editor, accessibility, reset |

HUD layout: top center score/time, top left objective/minimap, bottom left health and joystick on mobile, bottom right virtual ammo and action cluster, center unobstructed crosshair, streak tray reachable without occluding sight. On desktop reduce clutter; gamepad hints adapt to active input. Mobile touch controls must not overlap menu and gameplay UI. Aiming does not close critical HUD. Results sequence: short banner → performance breakdown → progress animation → actual unlocks → continue; allow skip. Do not require sitting through animations to requeue. No manipulative reward loops, fabricated wins, streak pressure or misleading scarcity.

Accessibility: captions on objective audio, subtitles/visual icons for key alerts, high contrast and color-blind palettes, scalable HUD and text, hold/toggle settings, no forced head bob, no forced camera shake or blur, reduced flashing, configurable audio, left-handed and remapped controls. Controller focus and touch targets tested. Use privacy-safe player names and platform-filtered communication. No player-generated text outside Roblox moderation channels. Report/mute/block via supported platform capabilities, with own contextual controls only when safe.

## 12. Progression, mastery, rewards and monetization

Server-derived progression: XP from completed matches, validated objectives, assists, eliminations and participation. Initial formula example: 150 completion XP + 20 per valid elimination + 10 assist + 30 objective contribution + 100 win bonus; cap repeated events, reject farming, no public rewards from training. Level thresholds data-driven (e.g. initial 500 + 100×(level-1), tune after tests). Mastery per class/item from meaningful participation; visual upgrades earned through clear challenges (match completions, objective involvement, mastery), not realistic harm-themed challenges. All classes have accessible starter weapons. Challenges deterministic and achievable, optional, no penalty for skipping; daily/weekly reset uses server UTC. Medal examples: Team Guardian, Grid Keeper, Relay Expert, Comeback, First Match, Pathfinder. Reward distinct objective roles. No fake claims or paid advantage. Implement test fixtures to verify exactly-once grants and unlock persistence.

Monetization optional at first release: direct-purchase original cosmetics, operator looks, banners, lobby emotes, camo bundles, optional private servers, later transparent season pass with free track. No paid damage, aim assist, speed or XP advantage affecting competition. No gambling or random paid boxes. Show correct localized price via supported platform APIs; server verifies receipts and ownership. Handle user cancel, pending receipt, duplicate receipt, purchase in wrong server, reconnect, save failure and ownership reconciliation. Do not enable purchases until these tests pass. Keep paid configuration separate from launch flags. No out-of-platform payment or Robux cash promises. Track gross Robux separately from eligible earned Robux, platform deductions and possible DevEx; owner reviews current program terms. No spending on ads until explicit approval and retention is measured.

## 13. Networking, persistence, safety and operations

Roblox client-server model: server owns player eligibility, teams, match clock, score, inventory, perk/streak effects, grants and canonical virtual combat outcomes. Client sends only necessary intent and handles responsive display. Define typed remote registry with version and bounded payload sizes; reject missing/unknown fields, invalid types, non-finite numbers, inappropriate state, replay/duplicates, excessive requests, unauthorized IDs and impossible transitions. Use Roblox guidance for virtual combat validation; server performs game-space checks, never accepts client damage or a reward grant. Do not expose other players' private inventory, debug internals or hidden server-only data. Rate limit per action and player, clean buckets on leave, isolate remote errors, log minimal reason categories. No automatic permanent ban solely from one lag spike; use evidence, cooldowns and review. Use network ownership deliberately and test high latency. Never promise perfect anti-cheat.

Persistent profile schema (example): `{schemaVersion, revision, xp, level, masteryByWeapon, ownedCosmetics, unlockedPerks, savedLoadouts, settings, lifetimeStats, challengeState, processedRewardRefs, receiptRefs}`. Keep account data small, server-owned and versioned. Use DataStoreService with `UpdateAsync` and protected calls, bounded retry/backoff, session ownership/lease or reviewed stable profile wrapper. Do not overwrite an existing profile with defaults after load failure; offer retry or safe no-progression guest mode with purchases disabled. Test migration from old fixtures; keep recent reward references bounded without breaking duplicate prevention. For receipts, use platform-approved durable processing and unique receipt IDs; do not prune in a way that permits regrant. Separate test and production stores. Autosave on a budget and on match results, player exit and bounded server shutdown; no per-frame writes. Preserve last good saves and document recovery. Reconcile failed writes and retries without duplicate rewards.

For initial local queue, one private universe and one active match server pattern is sufficient. For public scale consider lobby place + reserved match server via TeleportService, MemoryStore queue with TTL, lease and idempotent assignment. Never duplicate a player across matches, handle teleport failure and return gracefully. Teleport behavior requires published-client testing, not only Studio emulation. Regional performance and queue times should inform rollout; no unverified region guarantees. Do not build custom external infrastructure before need. Roblox DataStore for durable profiles, MemoryStore for ephemeral queues. Respect budgets and failure modes.

Analytics: minimal platform analytics or server counters for onboarding, queue start/finish, match start/end, disconnect, device/input class, match duration, map/mode win balance, errors, FPS bucket, progression, receipt failures; no invasive tracking, real names, exact location, chat transcripts or sensitive data. Aggregate only as needed. Privacy policy and retention follow platform rules. Monitor moderation and asset availability. Use release flags for disabling modes, maps, purchases or streaks without modifying unrelated systems. Maintain rollback playbook, known-good place backup and config version. Owner authorizes public release and spending; agents may work in local/private dev as allowed.

## 14. Performance targets and optimization

Targets are internal engineering budgets subject to profiling: PC/supported console 60 FPS target (16.7 ms frame), mobile Galaxy S22 60 target with lower preset, lower-tier mobile 30 FPS minimum target (33.3 ms frame), no sustained stutters under full 12-player match. Record physical device, graphics setting, map, build, player count, network and sample duration. Track median and p95 frame time; initial p95 <= 33.3 ms for low-tier, <= 25 ms on S22 medium as aspirational gate; no hard claims without measurement. Aim for first interactive lobby within 15 s on representative connection, no infinite loading; record actual results. Initial asset budgets: per-player visual rig + held prop < 20k visible triangles where practical; 512–1024 texture sets, restrict 2k to justified hero assets; active audio voices budget above; avoid per-frame loops for every object; 20 consecutive rounds should show no persistent memory/instance growth beyond warm-up tolerance. Establish baseline and set numeric device memory budgets after profiling actual clients rather than inventing platform ceilings.

Use StreamingEnabled for appropriate maps after testing; protect critical objective/spawn descriptors from streaming assumptions, tolerate absent client instances, use persistent/atomic model modes sparingly. Async load critical assets, fallback gracefully if asset permission or fetch fails. Pool effects, avoid uncontrolled connections, clean coroutines/tasks, cache config, avoid broad Workspace traversal per frame, reuse materials and mesh IDs. Use MicroProfiler, Developer Console, Stats and Studio multi-client tests, then actual published private tests. Profile CPU/GPU/network before optimizing; capture before/after. Disable costly blur, shadows and particles on low tier but keep gameplay geometry and signals equivalent. Keep UI preview off when match active. No external paid telemetry required. Device tests include keyboard/mouse, mobile touch with low graphics, controller focus, high latency and disconnect/rejoin.

## 15. Incremental milestones and gates

Each ticket must be small, implementable, reviewable, and have reproducible acceptance tests. Use `docs/BACKLOG.md` as the live queue. Order below is dependency-driven rather than a calendar promise.

| Milestone | Deliverable and hard gate | Required evidence |
|---|---|---|
| M0 Foundation | Audit existing repo/place, setup source sync or export workflow, dev place, reproducible bootstrap, docs and test runner | Clean build or Studio open, exact commands/versions, source of truth, first commit |
| M1 Input/camera | Graybox training, keyboard/mouse + touch + gamepad action contexts, FPS/TPS, crouch/sprint/jump and camera cleanup | Multi-input test, switch/respawn video or notes, no stuck input |
| M2 Combat slice | Arc-7 and Spark complete virtual gameplay, ADS/viewmodel, virtual recoil, reload states, models/placeholder status, server validation, basic HUD, feedback | Two-client play, rejected invalid actions, ammo/health parity, no duplicate state |
| M3 Match slice | Dead Harbor blockout, 6v6-ready TDM, spawn, teams, match phase, results/requeue | 2/6/12-client where available, timer/tie/late join, 20-round cleanup test |
| M4 Art/audio | Polished Harbor, R15/operators, FPS/TPS assets, audio/vfx, low graphics and accessibility | Asset register, Blender sources, sound test, device profile |
| M5 Content expansion | One representative per class, then 16 total; eight operators, functional Gunsmith, camos, saved loadout, perks/streaks | Each item end-to-end matrix, unlock/ownership, no paid power, balance session |
| M6 Modes/maps | Domination, Gridshift, Sector Zero, The Grid, map validation and event state | All 3 maps × 3 modes compatibility or explicit allowed matrix; event/streaming tests |
| M7 Persistence/UI | Full lobby, tutorial, settings, career, results, safe saves and migrations; store behind flag | Save/rejoin/migration/duplicate grant tests, controller/touch UI pass |
| M8 Release hardening | Private playtest, performance, safety, security, asset permissions, moderation, release checklist | Evidence for all release gates; owner approval; rollback snapshot |
| M9 Live operations | Controlled update cycle; ranked/extraction only if justified by metrics | Changelog, safe migrations, rollback tested, measured queue health |

Parallelize art/audio only after interface and naming contracts are frozen. Keep main branch runnable. Feature flags default off until all tests pass. A blocked external step (asset approval, device access, auth, purchase permissions) must not cause a fake completion; log it and move to independent tasks. Do not keep expanding scope while core controls remain broken. Initial estimates are intentionally omitted; plan using observed throughput after M2.

### 15.1 Definition of done (every ticket)

1. Actual code/art exists and is versioned; no dummy claim of completion.
2. All affected platforms and perspectives tested where applicable; untested ones explicitly marked.
3. No relevant critical errors, known exploit regressions or lost state; errors handled.
4. Asset licenses, source and import metadata registered; all placeholders labeled.
5. Acceptance criteria and test evidence saved under docs/evidence; exact command or Studio steps, build commit, result and device.
6. Backlog status, state, handoff, decisions and changelog updated; small commit and next ticket named.
7. User-facing feature can be demonstrated in a runnable build; if not, status is IN PROGRESS/BLOCKED/READY FOR REVIEW, never DONE.

## 16. Publishing and name clearance

Public search 2026-12-13 found existing Blackout experiences and an existing Roblox shooter Blackout: Revival. Project:// Blackout is another urban shooter. Avoid BLACKOUT and Blackout Protocol branding. VANTA FRONT is the owner-selected name. Earlier naming discussion reported no obvious exact-title conflicts in a preliminary search; that is not formal clearance and was not independently repeated for this revision. Search Roblox discovery directly, Steam, itch.io, major app stores, social handles, WIPO and Kenya KIPI; consider classes 9 and 41 and other applicable classes with professional review. Do not pay for registration without owner approval. Internal `vf` IDs remain stable if branding changes; preserve already-existing IDs if a project was started under another name, with a documented migration. Keep placeholder brand assets replaceable. Four logo concept references are included in the companion pack; none is approved as the final production mark.

Current Roblox docs at review date: age-checked, good-standing account at least two days old and content questionnaire required for public reach to eligible 16+ users; broader Kids/Select access has further verification, 2FA, subscription or refundable publishing fee, evaluation and maturity criteria. The cited fee option is 1,000 Robux; do not assume every public audience is free or that this shooter qualifies for younger audiences. Requirements may change. Target non-graphic fictional moderate action where appropriate; report actual content accurately, never understate violence to gain reach. Roblox assigns eligibility; no guaranteed rating. Avoid mature themes, copied assets, hate, real attack imagery and prohibited content. Verify moderation permissions, platform terms and actual release settings before launch.

Release sequence: private dev backup → approved playtest universe → device/security/save/asset gates → content rating questionnaire → review audience eligibility and owner budget → owner approval → publish only verified build → check from non-owner account → monitor errors and rollback if needed. No agent should create new accounts, sign agreements, spend Robux, change public audience or publish production without owner authority. Record universe/place IDs and published version only after verification. Restore prior version if severe regression; use compatible profile migrations. Review thumbnail, description, tags and age settings for accuracy. Marketing from actual gameplay capture, not borrowed promotional footage.

## 17. Source references (reviewed 2026-12-13)

These are implementation references; recheck current platform docs before changing requirements. No third-party asset has been downloaded or licensed by this manual.

- Existing title: https://www.roblox.com/games/8767500166/Blackout-Revival ; https://www.roblox.com/games/81469504146963/Blackout ; https://rostats.io/games/6785343063
- WIPO Global Brand Database: https://www.wipo.int/en/web/global-brand-database ; Kenya KIPI FAQ: https://www.kipi.go.ke/node/139
- Roblox publishing: https://create.roblox.com/docs/production/publishing/publish-games-and-places
- Content ratings: https://create.roblox.com/docs/production/promotion/content-ratings
- Input and cross-platform: https://create.roblox.com/docs/input ; https://create.roblox.com/docs/projects/cross-platform
- Runtime/security: https://create.roblox.com/docs/projects/client-server ; https://create.roblox.com/docs/scripting/security/client-server-boundary
- Data and memory stores: https://create.roblox.com/docs/cloud-services/data-stores ; https://create.roblox.com/docs/cloud-services/memory-stores
- Asset modeling: https://create.roblox.com/docs/art/modeling/specifications ; https://create.roblox.com/docs/onboarding/artists ; https://create.roblox.com/docs/studio/importer
- Studio testing: https://create.roblox.com/docs/studio/testing-modes
- Audio assets: https://create.roblox.com/docs/audio/assets
- Rigging: https://create.roblox.com/docs/art/modeling/rigging
- Thumbnails: https://create.roblox.com/docs/production/publishing/thumbnails
- Kids/Select reach: https://create.roblox.com/docs/production/publishing/kids-and-select
- Asset library: https://create.roblox.com/docs/production/creator-store ; https://create.roblox.com/docs/parts/models

## 18. Agent execution and change-control protocol

Every session starts by reading AGENTS.md, this masterplan, state, handoff, backlog, ADRs, acceptance and evidence. Inspect actual Git and Studio state before trusting records. Use one dependency-ready ticket and a clean baseline, record scope and preserve owner changes. A feature is DONE only after relevant tests with evidence; code generation or an unverified upload never qualifies. At each checkpoint update docs, capture changed file/asset paths, test commands, output, actual device/input/network, known failures, current build version and next exact action. Commit small increments with ticket IDs. If runtime access is absent, label implementation READY FOR REVIEW or BLOCKED, provide exact Studio import/test procedure and continue only independent work. If a new agent resumes, verify latest commit and dirty files, recover existing work, then proceed; do not restart completed milestones or duplicate services.

Use an authorized local Studio connection or supported integration only if available. Never pretend to have accessed the user's machine. If existing repository uses different paths, adapt rather than create a parallel architecture. Before Rojo sync or replacing a place, export a backup of the exact current scene, inspect source mapping and choose the authoritative source for each asset class. Never overwrite unexported Studio work. Keep a recovery guide and pinned versions. No paid dependencies, public publication, store activation, external hosting, account changes or signing legal terms without explicit authorization. No secret credentials in files, logs or prompts.

At the end of M0, the owner should be able to open a real private/local test scene from documented steps and confirm startup; report actual runtime evidence or the precise access blocker. At the end of every milestone provide a short demo checklist, tests passed/failed/not run, unresolved blockers and a rollback point. Prioritize failed controls and multiplayer state over cosmetics. Keep a single masterplan; update it only via documented decision, and do not change acceptance criteria simply to pass failing features.

## 19. Starting instruction

Begin M0, not all milestones at once. If a Roblox project already exists, audit it and preserve working functionality. If not, create the initial private project and reproducible source tree within authorized access. Establish a test scene and document how to open it. Then implement M1 incrementally. At every stop update the handoff with exact next action. The objective is a playable, tested, polished game, not a large collection of unchecked scripts.
