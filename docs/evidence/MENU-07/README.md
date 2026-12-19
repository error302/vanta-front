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
