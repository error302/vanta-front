# MENU-01 | Interface audit and design tokens | READY FOR REVIEW

2026-12-19. Baseline `ef03417` plus preserved uncommitted DH-01 / M1-04-H owner work. No Studio session was reachable during this pass (the Roblox Studio MCP bridge returned no matching tool for studio discovery). All evidence below is offline: Lune tests, StyLua, Selene, luau-lsp and a Rojo build.

## Audit of the existing interface

| Area | File | Finding |
|---|---|---|
| Client boot | `src/client/Boot.client.luau` | Loaded `TrainingView` in Studio only. No lobby, no menu, no loading screen. |
| Touch controls | `src/client/TrainingTouch.luau` | In-match buttons only. No navigation screens. |
| Field HUD | `src/client/FieldHUD.luau` | Vitals, ammo, compass. No menu. |
| Reticle and effects | `src/client/Pulse.luau` | Reticle, hit marker and tracer tied to the training projector. |
| Controls panel | `src/client/ControlDesk.luau` | F4 panel for HUD layout, camera sensitivity and session key remapping. Reused as the in-game Controls entry point. |
| Range displays | `RangeMap.luau`, `TrialDisplay.luau`, `RelayDisplay.luau` | Training and harbor only. |
| `src/ui` | `src/ui/.gitkeep` | Empty. No shared components or tokens existed. |
| `ReplicatedFirst` | none | No custom loading screen existed. |
| Profile data | none | No profile, rank, currency or queue data existed. |

Conclusion: the game started directly in the training range with no lobby, navigation, startup presentation or deployment loading. Every menu value had to come from new, truthful sources, and unbuilt features had to be labelled as unavailable.

## Design tokens (MENU-01 deliverable)

`src/shared/Config/MenuTheme.luau` (pure, version 1):

- Palette: void/backdrop/panel/raised/line/ink/text/muted/dim, amber action accent, cyan instrument accent, red/green status, Lumen amber and Vanta cyan.
- Typography: Gotham Black display, Gotham Bold headings, Gotham body, Code mono. Reference sizes at 1920x1080.
- Spacing scale: 4, 8, 12, 18, 26, 40. Radii: 6, 8, 10, pill.
- Motion: intro 2.4 s (reduced 0.45 s), loading fade 0.5 s, screen switch, deploy, idle/inspect cycles, camera drift 26 s.
- `MenuTheme.Layout(width, height, insets)` returns scale, compact flag, top bar, nav width, padding and column count. Reference canvas 1600x900, scale clamped 0.45 to 1.25. Compact when safe width < 1100 or safe height < 520.
- Verified reference viewports: 1920x1080, 1366x768, 844x390 mobile landscape, 873x401 notched landscape with 44 px left/right and 21 px bottom insets.

Checks: `tests/menu.spec.luau` covers tokens, all four viewports, inset handling, ease boundaries and the menu catalog/state (84 checks).

## Catalog and state added for the menu

- `src/shared/MenuData.luau`: seven destinations with PLAY first and primary, the eight masterplan operators (two free starters), four map entries (Training Facility playable, Dead Harbor local prototype only when the place is the harbor build, Sector Zero and The Grid planned), the two weapon entries that match the build (ARC-7 in build, Spark not implemented), Gunsmith/reticle/camo planned lists, empty product list, two session-true challenges, progression tiers, truthful zero defaults, challenge progress, queue status text.
- `src/shared/MenuState.luau`: destination selection, history/back, operator ownership, deploy guard, queue guard. Server flag decides whether the queue can be used.
- `src/shared/Config/BrandAssets.luau`: all logo/map/audio IDs are 0, which means "use procedural placeholder" and "stay silent". No invented asset IDs.

## Not verified yet

Studio Play visual review, 1920x1080 / 1366x768 / mobile-landscape rendering, touch and gamepad focus are NOT RUN. See `docs/evidence/MENU-07/README.md`.
