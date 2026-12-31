# MENU-INTEGRATE-01 | Lobby/menu visual integration

- **Status:** READY FOR REVIEW. Menu polish and lobby visual correction are in the canonical repo. Local Studio Play on a private PlaceId 0 review place verified the menu tabs, footer, operator framing, deploy and return. Live place `85291622942077` was not opened, saved or published.
- **Date:** 2026-12-24
- **Branch:** `codex/harbor-gameplay`, working tree with the 54 pre-existing dirty entries preserved.
- **Rollback:** reverse only this pass's menu/lobby files. Do not reset the mixed working tree.

## What was merged

From `Desktop/VANTA_FRONT_DEEPSEEK_PLAYTEST_CANDIDATE` and `Desktop/VANTA_FRONT_DEEPSEEK_MENU_POLISH`, only non-conflicting menu/lobby UI:

| Source | Files |
|---|---|
| `patches/01_MENU_POLISH.patch` | `MenuTheme.luau`, `Components.luau`, `MenuData.luau`, `Screens.luau`, `MenuApp.luau`, `Armory.luau`, `tests/menu.spec.luau`, `docs/MENU_EXPERIENCE.md` |
| `studio/visual-fix/VISUAL_CORRECTION.patch` | `MenuTheme.luau`, `MenuApp.luau`, `Screens.luau`, `LobbyStage.luau`, `ZeroPreview.luau`, `tests/menu.spec.luau` |
| Local follow-up | `Armory.luau` keeps the 100% text canvas equal to available height so LOADOUT/OPERATORS trays stay on screen at the captured Studio viewport |

Both patches applied cleanly. The eight polish files matched the candidate rollback baseline before apply. After apply, the ten UI files matched the candidate except the Armory 100% canvas follow-up.

Not merged: movement recovery, audio polish, in-game visual pass, weapon/combat code, `WeaponPreview.luau`. Logo source, `VantaLogo.luau`, curated harbor config and ZERO preview identity were left as they were, apart from the lobby-only neon damp on the cloned preview.

## Checks actually run

| Check | Result |
|---|---|
| Baseline `lune run tests/menu.spec.luau` | 209 checks passed |
| After merge `lune run tests/menu.spec.luau` | 252 checks passed |
| `lune run tests/LobbyPerformance.spec.luau` | PASS |
| `lune run tests/camera.spec.luau` | 17 checks passed |
| `lune run tests/cursors.spec.luau` | 16 checks passed |
| `stylua --check` on changed menu files | exit 0 |
| `selene src` | 0 errors, 0 warnings, 0 parse errors |
| `rojo build default.project.json` | exit 0 |
| Weapon-specific tests | NOT RUN, by request |

Local review places, gitignored under `places/`:

- Before: `places/MENU-INTEGRATE-01-before-review.rbxl` SHA-256 `F7C1E6364F178BBC83A7EFF83C2AA1DB477F3F9F022F213CD68606373F5F0974`
- After: `places/MENU-INTEGRATE-01-after-review.rbxl` SHA-256 `5893BA1CF7B71BDD65A8549C5F7BEEE88FE065D82403DEB10A5165C4C79C9488`
- Art base unchanged: `places/Vanta-Studio-M1-04-H-72a5d0e.rbxl` SHA-256 `12E891625EDE762A5C50372D168C35ED58FB27F51340C0C153AEFE23A4A02074`

Each review place keeps `VF_Cyber` from that base and replaces only the Rojo-managed source folders. `CuratedLobbyAssets=false`. Identity before Play: `placeId=0 gameId=0`.

## Studio visual result

Private local Studio only. Live place was not connected.

| Capture | Viewport | What was seen |
|---|---|---|
| `before_play.png` | 873x484 | PLAY lobby, TRIALS tab, operator boots near the footer, procedural harbor, `VF_Cyber` shell with pink neon, shield logo fallback |
| `after_play.png` | 896x484 | PLAY lobby, CHALLENGES tab, emblem visible, operator fully above the footer, session strip and `LAUNCH INTO DEAD HARBOR` fully visible, darker dusk, calmer neon |
| `after_loadout.png` / `after_operators.png` | 896x484 | Shared page header and BACK; tray and EQUIPPED fully visible after the 100% canvas fix |
| `after_challenges.png`, `after_store.png`, `after_settings.png`, `after_career.png` | 896x484 | Tabs opened; CAREER via rank badge; BACK returned to PLAY |
| `after_deployed.png` | 896x484 | DEPLOY closed the menu and spawned Dead Harbor |
| `after_leave_confirm.png` then `after_return_lobby.png` | 896x484 | F2 opened MATCH MENU; LEAVE MATCH then RETURN TO LOBBY restored the lobby |

The first after LOADOUT/OPERATORS capture at 873x484 clipped the tray (`after_loadout_clipped.png`, `after_operators_clipped.png`). Scrolling revealed the controls; the follow-up canvas fix restored the unclipped 100% layout.

Before and after viewports were both Studio default height 484, widths 873 then 896. 1344x756 and 750x381 were NOT RUN in this pass.

## Asset use vs fallback

- Logo: header shows the procedural shield. Local PlaceId 0 did not render the owner's pixel-deck lockup. No upload or permission change.
- Operator: runtime preview is the existing `VF_Cyber` shell. Lobby neon is damped. The approved human ZERO is not in the local review place.
- Harbor: procedural lobby fallback. Curated model `112379228547797` is still only in the private Studio place.
- Console: DataStore session-only on the unpublished local place; pre-existing `rbxassetid://203785492` type mismatch. No new menu script error was recorded.

## Folders

Keep, do not move or delete yet:

- `Desktop/VANTA_FRONT_AGENT_PACK` — canonical repo
- Private Studio place `85291622942077` — curated harbor and any Studio-only art
- `places/Vanta-Studio-M1-04-H-72a5d0e.rbxl` — local `VF_Cyber` review base
- `Desktop/VANTA_FRONT_CURATED_ART_LIBRARY` and `Desktop/VANTA_FRONT_CURATED_LOBBY_CANDIDATE` — curated harbor sources until a local place contains that model
- `Desktop/VANTA_FRONT_OPERATOR_HUMAN_SHAPE_REVIEW` — approved human ZERO is still not in local review places
- `Desktop/VANTA_FRONT_DEEPSEEK_PLAYTEST_CANDIDATE` — still holds the unmerged movement, audio and in-game visual patches, plus the earlier visual-fix review file
- `Desktop/VANTA_FRONT_DEEPSEEK_MOVEMENT_RECOVERY`, `..._AUDIO_POLISH`, `..._INGAME_VISUAL_PASS` — not part of this menu merge

Can be archived later, after owner review, because their menu/lobby content is now in the canonical repo:

- `Desktop/VANTA_FRONT_DEEPSEEK_MENU_POLISH`
- The visual-fix UI portion of the playtest candidate, once the remaining unmerged candidate patches are either merged or explicitly deferred

## Next

Open `places/MENU-INTEGRATE-01-after-review.rbxl` only. Confirm PlaceId 0. Recapture 1344x756 and 750x381. Do not sync this into live place `85291622942077` until the owner asks. Touch, gamepad, two-client and phone checks remain open.
