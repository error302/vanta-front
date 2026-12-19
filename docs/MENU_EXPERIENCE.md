# MENU experience guide (MENU-01..08)

Status 2026-12-19: MENU-01 through MENU-06 are READY FOR REVIEW (offline checks pass, Studio visual/input checks NOT RUN). MENU-07 is IN PROGRESS. MENU-08 is IN PROGRESS: documentation is written, before/after footage is blocked on a Studio session. See `docs/evidence/MENU-01/` and `docs/evidence/MENU-07/`.

## Entry points

- `ReplicatedFirst/VantaStartup/Startup` (`src/replicatedFirst/Startup.client.luau`): studio intro, then startup loading screen. Calls `RemoveDefaultLoadingScreen()`.
- `StarterPlayerScripts/client/Boot`: loads the training view in Studio, then `menu/MenuApp`.
- `ReplicatedStorage.shared`: `Config/MenuTheme`, `Config/BrandAssets`, `MenuData`, `MenuState`, `WeaponFeel`.
- `ServerScriptService/server/MenuService`: session-only profile attributes, `VF_Menu` remote, queue and deploy acknowledgement, shot/hit counters.

## Opening and closing

The menu opens at startup. F2 opens it again from the range. Closing happens only through a successful deployment or the launcher's close path. While open: Inputs context is `Menu`, the character root is anchored, the camera is Scriptable, and core HUD types are hidden. Closing restores all of them and sets the Inputs context back to `Training`.

## Layout policy

`MenuTheme.Layout(width, height)` scales from a 1600x900 reference: wide layout uses a left navigation rail and one content column; compact layout (safe width < 1100 or height < 520) uses a horizontal tab strip and a vertical scrolling list. Screens use scale-size frames and list/grid layouts so 1920x1080, 1366x768 and mobile landscape all reflow. The root ScreenGui uses `DeviceSafeInsets`.

## Truthful data rules

- Profile values come from player attributes published by `MenuService` (level 1, 0 XP, 0 credits, 0 matches, session shots/hits). No fake stats, currency or activity.
- Matchmaking is unavailable while `MatchmakingEnabled` is false; the button is disabled and says so.
- Only Training Facility (always) and Dead Harbor (only when `ReplicatedStorage.VFMap == "DeadHarbor"`) can deploy. Sector Zero and The Grid are labelled Planned.
- STORE is closed and has no products. LOADOUT marks Spark, Gunsmith modules and camos as not implemented. SETTINGS lists only wired controls plus read-only input facts.
- `BrandAssets` IDs are 0: the UI draws procedural placeholders and stays silent. Original audio sources live in `assets/audio/menu/` and can be uploaded later by setting IDs and registering them.

## Rebindable design tokens

Change `MenuTheme.Color`, `FontSize`, `Space`, `Radius`, `Motion` and `ReferenceWidth/Height` to restyle. Component code reads tokens only through `src/client/menu/Components.luau`. `tests/menu.spec.luau` asserts layout behaviour; update it if the layout formula changes.

## Movement and fire tuning added with this pass

`src/shared/MovementConfig.luau`: `RollProneTime = 0.7`, `ProneRollSpeed = 15.5`.
`src/server/Motion.luau`: Roll while prone rises into a roll; Evade can cancel a crouch or slide into a dive; dive, roll and cooldowns unchanged otherwise.
`src/shared/WeaponFeel.luau`: cadence 0.108 s, reload 1.45 s, recoil curve, stance spread, bloom, scatter. Used by `TrainingSession` (server spread and cadence) and `Pulse` (recoil, bloom reticle, muzzle flash).
