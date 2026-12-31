# VANTA FRONT — controller-only release gate
Owner directive, 2026-12-29: every screen and supported player action must work with a controller, without mouse or keyboard. This is a game-wide release requirement, not a settings-only task. Preserve existing game identity and player data. No public release until owner approves.

## Known source baseline (not runtime proof)
- `src/client/menu/Components.luau:196-232` creates selectable buttons; disabled controls deliberately become nonselectable. `Components.Bind` uses Activated (line 25). Do not infer controller usability merely because every button has Activated.
- `src/client/menu/MenuApp.luau:875-899` explicitly links main navigation tabs and restores destination focus; `1342-1358` cycles main tabs, not all subpage controls; `1390` handles gamepad Back. Verify focus enters page content, returns to opener, and does not reset to unrelated tabs.
- Settings audit: compact controller guide skipped, row adjustments rebuild and lose focus, hints hidden and controls smaller than 44px. SETTINGS-CONSOLE-44 is active under Kilo Desktop and must not be overwritten.
- Existing screens: Screens (Play, Career, Challenges, Store, Settings), Armory (loadout/operators/customization), RewardGallery, DeployScreen, FriendsPanel, LeaveMatch, MatchOverlay and ControlDesk. Existing per-screen focus code varies; validate actual behavior rather than treating missing explicit NextSelection as proof of failure.

## Required traversal matrix
| Surface | Controller-only acceptance |
|---|---|
| First launch / lobby | Visible initial focus; select main tabs; safe return; no mouse prompt |
| Play / map / mode / queue / vote | Navigate entries and options; choose valid item; cancel; see disabled or locked reason |
| Friends / party / invite dialogs | Open, scroll, select, confirm/cancel and return to exact opener; rely on real eligibility |
| Operators / loadout / customization | Navigate grids and tabs, inspect/select/equip, switch pages and return; keep states truthful |
| Rewards / tactical equipment | Reach tiles and all slots, change choice, see equipped/locked states, no trap |
| Career / challenges / progression | Scroll every section, inspect details and return |
| Store | Browse approved catalog, preview, dismiss platform dialogs; preserve closed state if unavailable; never purchase during QA |
| Settings / control guide | Quick/Controls/Graphics/Audio/Accessibility; all existing values, repeat adjustments retain focus; reset only where supported; accurate button guide and no fabricated remapping |
| In match | All supported game actions and menu interactions work with mapped controller buttons; verify native navigation separately from custom bindings; no unrequested gameplay semantic changes |
| Pause / scoreboard / leave / respawn / results | Reach actionable controls and modal confirmations; escape dialogs; complete match and return to lobby; preserve correct modal focus |
| Reconnect / device switch | Controller-to-mouse-to-controller switching restores context; no stuck input, no focus on destroyed or hidden objects |

## Universal UI requirements
- D-pad/stick navigation follows predictable explicit directional relationships where native traversal fails; A activates, B returns/dismisses appropriate layer; button glyphs match actual mapping and device. No keyboard-only instructions.
- Focus ring visible at all times while using controller, high contrast; chosen, disabled and locked states distinct. Every modal gets initial focus; underlying UI is excluded while modal open; return focus to element that opened it, or a valid fallback if destroyed.
- Scroll follows focus. Repeated actions do not force navigation restart, lose scroll or focus, or duplicate callbacks. No dead ends or inaccessible interactive items.
- 44px minimum interaction targets; readable at TV distance, 100/115/130% text scale, 1920x1080, 1280x720, 844x390 and compact 320-wide where supported. Preserve mouse/touch usability and safe areas. A control must not be reachable if disabled, invisible, or occluded by a modal.

## Evidence and sequencing
1. Complete settings candidate review and test first. Do not compete with the active Kilo settings worker.
2. Inventory each real screen, panel, modal, transition and actual supported action from live project. Instrument a focus traversal trace in actual Studio with gamepad inputs if supported, preserving owner Play/no disruption. Distinguish static source audit, modeled tests, simulated gamepad, and physical controller.
3. Fix one screen family at a time, run applicable menu/inputs/mobileLayout/loadout/rewardSelection/match/profileStore regressions plus full suite, and capture matched before/after images and traversal trace. Test both native Roblox platform and custom actions; do not claim native action absent merely because it is absent from custom Inputs.
4. Run full lobby-to-match-to-results-to-lobby traversal with no mouse/keyboard. Require a physical controller session (Xbox/PlayStation or supported equivalent) before calling console accessibility complete. Report untested device/mode/online paths explicitly. Keep game private; no purchases, new uploads or publish without owner authorization.
