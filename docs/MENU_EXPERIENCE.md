# MENU experience guide (MENU-01..08)

Status 2026-12-19: MENU-01 through MENU-06 are READY FOR REVIEW (offline checks pass, Studio visual/input checks NOT RUN). MENU-07 is IN PROGRESS. MENU-08 is IN PROGRESS: documentation is written, before/after footage is blocked on a Studio session. See `docs/evidence/MENU-01/` and `docs/evidence/MENU-07/`.

## Entry points

- `ReplicatedFirst/VantaStartup/Startup` installs the first frame and then removes the default loading screen. The first interaction skips the title. The interactive lobby waits for the menu and server session. If a profile is delayed, Retry keeps listening and Lobby becomes available once the interface has loaded.
- `StarterPlayerScripts/client/Boot` starts the gameplay client and `menu/MenuApp`. The rank badge opens Career. Play leads to the current mode, playlist or map ballot. A successful deployment closes the menu.
- `ReplicatedStorage.shared` holds MenuTheme, BrandAssets, MenuData, MenuState and the mode and map configurations.
- `ServerScriptService/server/MenuService` publishes session and profile attributes and handles queue and deployment requests.

## Opening and closing

The lobby runs when the player is outside a deployment. Input is locked during the title and assigned to the menu while it is open. F2, the system button on a controller or the HUD menu opens the match controls. An ordinary respawn keeps the player in the match.

## Layout policy

The horizontal tab strip shares the header on wide devices. On shorter phones the brand and career controls can occupy unused native header space while the tabs remain in a separate row. The interface uses CoreUISafeInsets for interactive content. Decorative fades and the full-screen title reach the edges. Test the sizes and controls in [the Studio evidence](evidence/POLISH-12/README.md).

## Truthful data rules

- Read rank and combat counters from the server. Show session data when a persistent profile could not be loaded.
- Respect actual queue availability, server ballot state, selectable maps, equipment ownership and trial scope. Locked previews cannot equip.
- Show Store in primary navigation only when MenuData.Products contains entries. No sales were enabled.
- The game icon and map art are mapped in BrandAssets. The title retains a gradient if the image has not streamed in. AudioBus checks registered cues and uses the existing local fallback. Asset approval remains separate.

## Rebindable design tokens

Change `MenuTheme.Color`, `FontSize`, `Space`, `Radius`, `Motion` and `ReferenceWidth/Height` to restyle. Component code reads tokens only through `src/client/menu/Components.luau`. `tests/menu.spec.luau` asserts layout behaviour; update it if the layout formula changes.

## Movement and fire tuning added with this pass

`src/shared/MovementConfig.luau`: `RollProneTime = 0.7`, `ProneRollSpeed = 15.5`.
`src/server/Motion.luau`: Roll while prone rises into a roll; Evade can cancel a crouch or slide into a dive; dive, roll and cooldowns unchanged otherwise.
`src/shared/WeaponFeel.luau`: cadence 0.108 s, reload 1.45 s, recoil curve, stance spread, bloom, scatter. Used by `TrainingSession` (server spread and cadence) and `Pulse` (recoil, bloom reticle, muzzle flash).
