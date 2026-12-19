# MENU-07 | Verification record | IN PROGRESS (offline pass)

2026-12-19. This pass could not reach Roblox Studio, so no visual, input or frame-time check was run. The offline gate passed. Studio Play, device and performance checks below are NOT RUN and the ticket stays IN PROGRESS.

## Offline checks run

Toolchain: Rojo 7.7.1, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0, luau-lsp 1.71.0, Python 3.14.

| Command | Result |
|---|---|
| `for t in tests/*.spec.luau; do lune run $t; done` | All 12 specs exit 0: bootstrap 22, config 32, controls 71, inputs 10, menu 84, momentum 9, motion 61, practice 10, weapon 586, zero 20, HarborRelay pass, HarborMap pass (905 checked assertions plus harbor outputs). |
| `stylua --check src tests` | Exit 0. |
| `selene src tests` | 0 errors, 0 parse errors. |
| `luau-lsp analyze --platform=standard` on the five new shared modules | Exit 0 (no type errors). |
| `rojo build default.project.json --output %TEMP%/VF_menu_check.rbxl` | Built. ReplicatedFirst/VantaStartup, shared, server, client/menu and ui are included. |
| `python scripts/audio/generate_menu_audio.py` | Wrote seven original WAV sources under `assets/audio/menu/`. |

What the new specs cover:

- `menu.spec.luau`: tokens, four viewport layouts, safe-area insets, destination list, eight operators, starter ownership, map playability, truthful zero profile, progression levels, challenge progress, queue refusal/accept/cancel, deploy guard and back history.
- `weapon.spec.luau`: ARC-7 cadence and latency tolerance, burst reset, deterministic recoil curve bounds, stance spread ordering, bloom cap/decay, deterministic scatter inside the unit disc.
- `motion.spec.luau`: original 46 checks plus roll from prone (standstill and after cooldown), slide to dive chain, dive from crouch.

## What was implemented and is ready to try in Studio

1. Startup (`ReplicatedFirst/VantaStartup/Startup`): skippable error302 Studios intro with reduced-motion path and optional uploaded logo/audio, then the VANTA FRONT loading screen with stage text, determinate/indeterminate progress, 14 s timeout, Retry and Continue Anyway. It removes the Roblox default loading screen and never adds a wait beyond the 2.4 s intro.
2. Lobby (`VF_Menu`): procedural staging facility built client-side (weathered concrete slabs, graphite panels, amber overhead lights, cyan displays, slow camera drift, operator placeholder with breathing, weight shift and inspection cycle). Low graphics preset uses a static camera pose.
3. Navigation and screens: PLAY (Quick Play queue status, Training Facility deploy, Dead Harbor only in the harbor build), LOADOUT (slot tabs, interactive ViewportFrame preview with drag/rotate/zoom, truthful weapon facts, planned Gunsmith and camo), OPERATORS (eight cards, owned/equipped/locked, preview accent update), CAREER (session stats from server attributes), CHALLENGES (session-truthful progress), STORE (closed empty state), SETTINGS (graphics, music/ambience/interface volume, reduce motion, camera motion, FOV, perspective, mouse and ADS sensitivity, read-only binding list and controller/touch notes).
4. Deployment loading (`VF_Deploy`): map-specific screen with name, mode, objective, tip, procedural illustration or uploaded image, real stage text driven by server acknowledgement (`VFDeployReady`), timeout, Retry and Return to Lobby, fade into gameplay. Sector Zero and The Grid are not deployable.
5. Input lock: opening the menu sets the Inputs context to `Menu`, anchors the character, switches the camera to Scriptable, hides core HUD types and restores everything on close. F2 reopens the menu in the range.
6. Fire feel: server cadence 0.108 s with 12 ms tolerance, server-side deterministic spread seeded per session, session shot/hit counters; client virtual recoil (returns to zero), bloom-scaled crosshair, muzzle flash, reload cycle from `WeaponFeel`, reduced-motion suppression.

## Manual Studio checklist (NOT RUN)

1. Open `places/Vanta-Studio-M1-04-H-r4.rbxl` or build with Rojo and press Play. Expect: intro, loading screen, then the lobby with PLAY.
2. Intro: wait 2.4 s, then click/tap to skip. Toggle Reduce motion in Settings, restart, confirm the intro is 0.45 s and has no scale motion.
3. Lobby: confirm operator stands center-right and the whole body is visible at 1920x1080, 1366x768 and a mobile-landscape emulator. Set Graphics preset to Low and confirm the static camera.
4. Navigation: mouse click, keyboard Up/Down + Enter + 1..7 + Backspace, gamepad D-pad/A/B and L1/R1, touch taps. Confirm no gameplay action fires while the menu is open.
5. PLAY: Quick Play shows "Matchmaking is not active yet." with a disabled button. Training Facility DEPLOY shows stage text, reaches "ENTERING TRAINING FACILITY" and drops into the range with controls restored.
6. Failure handling: disable the server or block `VFDeployReady` and confirm the deploy screen fails after 8 s with Retry and Return to Lobby; block `VF_MenuReady` and confirm the startup screen fails after 14 s with Retry and Continue Anyway.
7. Gameplay: confirm sprint -> C slide, slide -> X dive, crouch -> X dive, prone (P) -> Z roll, and that firing shows recoil, bloom and muzzle flash with ammo still server-owned. Toggle Reduce motion and confirm kick/flash are suppressed.
8. Performance and device checks remain open: frame time in the lobby, low preset, Galaxy S22 thermals, real controller.

## Known gaps (do not treat as done)

- No before/after screenshots or footage yet (MENU-08 blocked on Studio).
- Lobby stage and operator preview are procedural DEV_ONLY placeholders. The canonical ZERO rig, approved outfits and animations are not attached; `LobbyStage` has no rig attachment yet.
- Brand logo, map images and audio IDs are 0. Original WAV sources exist in `assets/audio/menu/` but are not uploaded; menu cues are silent until IDs are added to `BrandAssets`.
- Settings persist for the session only (player attributes); profile persistence is M7-01.
- OPERATORS equip changes the preview accent and profile attribute only; gameplay appearance is unchanged.
- LOADOUT weapon selection highlights and previews; Spark and Gunsmith modules are clearly marked as not implemented.
- STORE is closed; no products exist.
- Keyboard remapping, controller dead zone/inversion and touch layout editing stay in the in-game Controls panel.

## 2026-12-19 delta — menu-stack static audit and minimal fixes (offline only)

Base: `3ca5063` plus uncommitted working-tree changes. Owned scope only: `src/client/menu/**`, `src/shared/Config/MenuTheme.luau`, `src/shared/MenuState.luau`, `src/shared/MenuData.luau`, `src/shared/Config/BrandAssets.luau`, `src/replicatedFirst/Startup.client.luau`, `tests/menu.spec.luau`. `src/server/MenuService.luau` and `src/client/Inputs.luau` were read for context only and not modified. Concurrent owner work in `src/client/Harbor*` and `tests/Harbor*` was not touched.

Status: MENU-07 remains **IN PROGRESS**; MENU-08 remains **IN PROGRESS**. No Studio runtime, visual, input, device or footage check was run (Roblox Studio MCP not connected).

### Defects fixed in this pass

| Severity | File:line (post-fix) | Defect | Fix |
|---|---|---|---|
| High | `src/replicatedFirst/Startup.client.luau:501-531` | Retry was one-shot: after the first retry also timed out, Retry/Continue were shown again but the wait loop had exited, so Retry did nothing. | Wrapped wait/retry/attempt in `while loading do` with `retryNow` re-armed after each failed retry; breaks on `dismiss()`/cleared loading. `dismiss()` guarded by `dismissStarted` (`:390-395`). |
| High | `src/client/menu/DeployScreen.luau:31,323-331`; `src/client/menu/MenuApp.luau:452` | Deploy failure window was hard-coded to `14` s, while checklist step 6 expects failure after 8 s; MenuApp readiness wait had a separate hard-coded 8 s. | Added shared `MenuTheme.Timeout = { Startup = 14, Deploy = 8 }` (`src/shared/Config/MenuTheme.luau:92-95`); used in DeployScreen, MenuApp readiness wait and Startup `waitForReady` (`Startup.client.luau:446`). |
| Medium | `DeployScreen.luau:252-265,323-326` | After `showFailure`, RenderStepped kept running; with `fraction` non-nil it overwrote `pct.Text = "FAILED"` and a late frame could re-enter failure. | RenderStepped returns when `done or failureMessage ~= ""`; `showFailure` returns if `done`; `setStage` clears failure state. |
| Medium | `DeployScreen.luau:239-240,263-264,276-277` | Hidden Retry / Return to Lobby buttons stayed `Selectable = true` at creation and Return was never restored selectable on failure. | Both `Selectable = false` on creation and in `setStage`; both true in `showFailure`. |
| Medium | `src/client/menu/Screens.luau:654`; `src/client/menu/Components.luau:24-27` | Operator cards use a manual TextButton `hit` connected only to `Activated`, so keyboard Return via `Components.Invoke` found no handler. | Added `Components.Bind(button, onActivate)` (handler map + `Activated`) and wired operator `hit` through it; `Components.Button` uses the same helper. |
| Low | `src/client/menu/Components.luau:8` | `handlers` used strong keys, retaining destroyed screen buttons across rebuilds. | Weak-key table `setmetatable({}, { __mode = "k" })`. |
| Low | `DeployScreen.luau:248,296-320` | Fade task after `finish` kept mutating the GUI and called `onDone` even if the menu closed / handle was destroyed first. | Added `cancelled` checks around waits; `destroy` sets `done`/`cancelled`, disconnects render and destroys the GUI. |
| Low | `src/client/menu/MenuApp.luau:941-962` | `script.Destroying` cleaned stage/audio but left menu open state, camera/character/Inputs context and GUI behind. | On destroy, calls `closeMenu()` if open (restores camera, character, core and Inputs context `Training`) then destroys GUI. |
| Low (maintenance) | `MenuApp.luau`; `LobbyStage.luau:5,299-301` (removed unused `sway` at old `:358`); `Screens.luau:153-154,183,305,354,654,1001,1017,1104` | Selene-flagged dead locals (`RunService`, `rightLower`, `rightGlove`, `sway`, `boolAttr`, `refreshSignal`, `valueLabel`), unused `rebuild` param on `loadoutScreen`, redundant `if available then 84 else 84`, `UDim2.new` scale forms. | Removed/cleaned with behaviour unchanged; scale forms are equivalent. |

### New pure checks (`tests/menu.spec.luau`)

Menu spec grew 89 -> 108 checks (+19):

- Timeouts: `Timeout.Startup == 14`, `Timeout.Deploy == 8`, deploy precedes startup.
- Layout/theme: 320x200 minimum viewport, 3840x2160 clamp/columns, inset clamping, `Ease` before-start/zero-duration.
- Truthful data: two weapons (ARC-7 capacity 24, Spark marked `Not implemented`), unknown weapon nil, nine Gunsmith categories including `Optic`.
- Profile/state: `NewProfile()` owned-table independence, level 2 `Contender` tier, 999 XP stays level 1, destination validation, supplied operator/fresh owned, invalid `Select` leaves state unchanged, ownership checks, invalid history reset via `Back`.

### Verification run (2026-12-19, offline, uncommitted working tree on base `3ca5063`)

| Command | Result |
|---|---|
| `lune run tests/<each>.spec.luau` | All 14 specs exit 0: bootstrap 22, config 32, controls 71, HarborMap pass (output), HarborMath 369, HarborOpponents pass (output), HarborRelay pass (output), inputs 10, **menu 108** (`menu.spec.luau: 108 checks passed`), momentum 9, motion 61, practice 10, weapon 586, zero 20. |
| `stylua --check` on each changed owned file + `tests/menu.spec.luau` | Exit 0. Full `stylua --check src tests` exits 1 only on untracked owner file `tests/HarborMath.spec.luau` (outside menu ownership, not modified). |
| `selene src tests` | 0 errors, 21 warnings, 0 parse errors (exit 1 from warnings). All 21 warnings are in Harbor test/support files `tests/AuditHarbor.luau`, `tests/BuildHarbor.luau`, `tests/HarborOpponents.spec.luau`, `tests/HarborRelay.spec.luau`, `tests/ProbeHarbor.luau`; none in `src`. |
| `selene` on owned scope (`src/client/menu`, `src/replicatedFirst`, shared menu modules, `tests/menu.spec.luau`) | 0 errors, 0 warnings, 0 parse errors, exit 0. |
| `rojo build default.project.json -o places/MENU-07b.rbxl` | Exit 0; built `places/MENU-07b.rbxl` (250,045 bytes, 2026-12-19 13:38:52 local). |
| `luau-lsp analyze --platform=standard` on changed shared modules (`MenuTheme`, `MenuState`, `MenuData`, `BrandAssets`) | Exit 0 (tool warning only: no definitions file provided by client). |
| `luau-lsp analyze --platform=standard tests/menu.spec.luau` | Exit 1 with 5 pre-existing type errors at lines 76, 81, 82, 88 (x2), 99; the same 5 errors reproduce on unmodified `HEAD` baseline at lines 67, 72, 73, 79 (x2), 83. No new errors introduced by this pass. |

### NOT RUN in this pass

- All 8 manual Studio checklist items above, specifically: open/Play intro-loading-lobby (1); intro timing/skip and reduce-motion restart (2); lobby layout at 1920x1080/1366x768/mobile and Low preset (3); mouse/keyboard/gamepad/touch navigation and gameplay lock (4); Training deploy to range (5); induced 8 s deploy failure/retry/return and 14 s startup failure/retry/continue (6); gameplay movement/roll/dive/fire feedback (7); performance, thermals and real controller (8).
- MENU-08 before/after screenshots and footage.
- Audio playback (`BrandAssets` audio IDs are 0; cues are silent).
- Any real device, frame-time, input-device, multiplayer or visual check.

### Residual risks / known gaps from this static pass

- Gamepad B/Back relies on native GUI selection handling; no explicit handler was added or verified (checklist step 4).
- Keyboard Return may trigger both native `Activated` and `Components.Invoke` depending on Roblox focus/input routing; a double activation cannot be ruled out offline (step 4).
- Reduced-motion is session-only (player attribute) and not persisted across restart, so checklist step 2's restart expectation cannot pass until profile persistence (M7-01/MenuService) exists. `MenuService.luau` was not modified.
- Deploy failure has two 8 s watchdogs (DeployScreen and MenuApp readiness wait) that can race; either failure path shows Retry/Return, but exact message wording may vary (step 6).
- Existing documented gaps remain: procedural DEV_ONLY stage/placeholder, silent audio IDs, session-only settings, closed STORE, Spark/Gunsmith not implemented, canonical rig/outfits not attached.

### Integrator addendum (same day, after combined tree)

- Combined-tree final gate: all 14 Lune specs exit 0 (menu 108), `stylua --check src tests` exit 0, `selene src tests` exit 0 with 0 errors and 0 warnings (harbor test assert messages added by the DH-02 pass), `rojo build` exit 0. The menu source was not changed after the audit above. All Studio checklist items remain NOT RUN; MENU-07/MENU-08 stay IN PROGRESS.
