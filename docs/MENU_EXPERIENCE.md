# MENU experience guide (MENU-01..08)

Status 2026-12-19: MENU-01 through MENU-06 are READY FOR REVIEW (offline checks pass, Studio visual/input checks NOT RUN). MENU-07 is IN PROGRESS. MENU-08 is IN PROGRESS: documentation is written, before/after footage is blocked on a Studio session. See `docs/evidence/MENU-01/` and `docs/evidence/MENU-07/`.

Status 2026-12-24 (LOBBY-06 spacing/typography pass): `tests/menu.spec.luau` 265 checks. Local PlaceId 0 Studio Play of reopened `places/LOBBY-06-review.rbxl` captured PLAY, OPERATORS, SETTINGS and the other existing pages at 873x484 and 573x372. The menu is more open and readable; it is not a finished AAA studio menu. 1344x756, touch and gamepad remain NOT RUN. Evidence in `docs/evidence/LOBBY-06/`.

Status 2026-12-24 (P0 UI polish plus lobby visual correction, integrated into this checkout): `tests/menu.spec.luau` 252 checks. Local PlaceId 0 Studio Play verified the menu tabs, footer, CAREER BACK, DEPLOY and RETURN TO LOBBY at ~873-896x484. 1344x756, 750x381, touch and gamepad remain NOT RUN. Evidence in `docs/evidence/MENU-INTEGRATE-01/`.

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

## P0 UI polish pass (2026-12-23, integrated 2026-12-24, READY FOR REVIEW)

The menu polish and lobby visual-correction patches are now in this checkout. See `docs/evidence/MENU-INTEGRATE-01/README.md`. At 100% text, LOADOUT and OPERATORS keep the page canvas equal to the available height so the tray and equip row stay on screen; 115/130% still grows the canvas.

### Shared consistency fixed first

- **One palette**: `MenuTheme.Color` gains `Glass`, `GlassDeep` and `Overlay` surface tokens. PLAY cards, the kit panel, the last-match card and the playlist overlay use them instead of hardcoded hex values. Armory (LOADOUT and OPERATORS) now reads `Amber`, `Text` and `Muted` from `MenuTheme.Color` instead of its own `FFA52D` gold palette. The DEPLOY gradient is derived from `MenuTheme.Color.Amber`.
- **One condensed face**: `MenuTheme.Font.Condensed` and `MenuTheme.FontAsset.Condensed` are the single source for the RobotoCondensed path. `Components.Face(weight)` builds the face for Screens and Armory.
- **One navigation label source**: `MenuData.NavLabel(id)` and `MenuData.ShortNavLabel(id)` own tab and short tab text. The CHALLENGES tab is no longer renamed to TRIALS in MenuApp, so the tab, the screen title and the Loadout weapon-trial picker no longer collide. Short labels: GEAR, OPS, TASKS, SETUP.
- **Header logo**: the VANTA FRONT emblem stays visible at every width. The wordmark now uses the tested `MenuState.BrandText` helper (full lockup, `VANTA`, or hidden) instead of a hardcoded width rule that hid the emblem between 420 and 1299 px.

### Controls, navigation and truthful data

- Every CAREER, CHALLENGES, STORE and SETTINGS header carries a BACK button wired to `ctx.actions.back` (history pop plus rebuild, same as Backspace).
- SETTINGS boolean steppers: minus sets OFF and plus sets ON. Before, both buttons toggled.
- PLAY compact landscape keeps the 11 px readable text minimum instead of 9 px, and the squad count shows the real player count (the expanded list still shows at most four names).
- CAREER card copy no longer says XP is session-only while the subtitle says the profile saves; it now says values save when server storage is available.
- OPERATORS: removed invented roles (ASSAULT, RUNNER, ...) and the mislabelled "ARC-7 / PHANTOM" faction tabs. Tabs are now ROSTER GROUP A/B, switching groups selects the first visible contender without changing equipment, and each tile shows truthful STARTER/EARNED availability.
- LOADOUT: FRAG/SMOKE utility tiles are labelled PLANNED; no control suggests they work. Armory buttons use an empty selection template so the focus look matches Components (border highlight only).

### Follow-up pass (LOADOUT, OPERATORS, SETTINGS)

- `Components.PageHeader` is the single page-title block (uppercase display title, subtitle, accent rule, optional BACK). CAREER, CHALLENGES, STORE, SETTINGS, LOADOUT and OPERATORS all use it; there is no duplicate header implementation.
- LOADOUT and OPERATORS have a visible BACK control wired to `ctx.actions.back`. `MenuApp.goBack` is shared by that action and Backspace. Gamepad and keyboard navigation restore focus to the previous tab (rank badge for CAREER) after the rebuild. Mouse and touch BACK leave `SelectedObject` clear so PLAY keeps the amber underline only.
- Armory text uses explicit `MenuTheme.TextSize` (100/115/130%) instead of TextScaled. The page body is a scrolling frame with a minimum canvas height that grows with the text scale. TRIALS and 3D inspect use scroll modals with readable minimum heights.
- SETTINGS hint rows wrap and grow with text scale; the keyboard and controller reference cards also wrap and grow so hints do not clip at 130%. No controls, currency or purchases changed.

### Verification boundary

- Offline: `tests/menu.spec.luau` (252 checks), StyLua check and Selene pass after the 2026-12-24 integration.
- Studio: local PlaceId 0 review place only. Tabs, BACK, DEPLOY and RETURN TO LOBBY were clicked. 1344x756, 750x381, gamepad, touch, second client and performance remain NOT RUN. ART-INTEGRATE-01 later parked curated harbor 112379228547797 and human ZERO 117912996699104 in `places/ART-INTEGRATE-01-lobby-review.rbxl`. Live place `85291622942077` was not opened. No permission, purchase or gameplay code changed in this pass.
