# PROPORTIONS-63 | Landscape UI

READY FOR REVIEW. Shared local workspace on codex/harbor-gameplay over 513b998, canonical Studio place 85291622942077 in universe 10787650062. No upload, publication or change to saved player choices. No new assets. The approved Back arrow uses native UI.

## Landscape comparison

The same top row carries Play, Loadout, Operators, Challenges, Store and Settings. Compact screens can put the brand and rank above that row. Session challenges remain on the left. The map and Deploy stay aligned on the right. Type and padding adapt independently of the input targets.

| Studio client | Before, intersection with session goals | After, button intersections | Settings | Deploy height |
| --- | --- | --- | --- | --- |
| Laptop 1251×484 | None | None | 44×46 | 44 |
| HD preset 1919×1079 | Play 302×56 | None | 48×56 | 68 |
| iPad 8th generation 1080×810 | Play and Loadout each 256×43 | None | 48×56 | 68 |
| Galaxy S22 Ultra 677×338 | None | None | 44×44 | 44 |

Measurements are logical pixels in Play. The laptop is the Studio window. Other views are device simulations. Compare the local laptop, hd, tablet and phone JPG pairs ending in Before and Final. Keep these captures local because the lobby includes the player name. In landscape.json the button fields are x, y, width, height and text size. Positions use the ScreenGui origin. The intersection check compares the six tabs, LobbyChallenges, Btn_DEPLOY and, for the after runs, OpenPlaylist. A one-pixel rounding tolerance applies. These checks do not cover every decorative element.

The first inventory, release.json, represents the lobby pass. At 100%, 115% and 130% text settings the four views had 31, 32, 30 and 27 visible text checks respectively. No TextFits or TextBounds failures across 360 checks. Scale tests used temporary local client attributes and a device resize, then restored the prior value. Compact captions retain their existing size floors. Other pages still need large-text acceptance.

## Reproduce

1. Run `python scripts/studio/release_inventory.py --verify docs/evidence/PROPORTIONS-63/studio/verified.json`, `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check`. Keep one place and compare source in Edit. Automatic approval review rejected a combined script check over potential overwrites. The existing Rojo connection mirrored changes. A direct read-only comparison of all six scripts matched after normalizing line endings and trailing whitespace.
2. In Play use the default laptop view, hd_1080, ipad_8th_generation and samsung_galaxy_s22_ultra in landscape. Wait for the lobby to settle. Compare AbsolutePosition, AbsoluteSize, TextFits and TextBounds, then the same active class in Loadout. Check Backspace from primary item selection and Gunsmith. Check simulated sizes separately from real touch and controller inputs.
3. Run `lune run tests/menu.spec.luau` and `lune run tests/loadout.spec.luau`. Run every tests/*.spec.luau individually with Lune, `python tests/test_canonical_workspace.py -q`, `python tests/test_release_inventory.py -q` and `rojo build default.project.json --output local-work/pending-patches/PROPORTIONS-63/validation.rbxm`. All 70 Lune suites and 10 Python tests passed, including 423 menu and 107 loadout checks. The local model build passed.

## Source scope and recovery

The delta includes src/client/menu/{MenuApp,Screens,Components,Armory}.luau, src/shared/MenuState.luau, src/shared/Config/MenuTheme.luau and tests/menu.spec.luau. The previous files include extensive uncommitted peer changes. Five paths depend on that work and fail a clean index apply check. Leave these changes together in the shared workspace. The scoped delta is local-work/pending-patches/PROPORTIONS-63/integration.patch. It includes the extension to the existing shared Back helper. Do not reapply the original design patches. Check `git apply --reverse --check --ignore-space-change local-work/pending-patches/PROPORTIONS-63/integration.patch` before any rollback and review intervening edits.

## Final checkpoint

verified.json is the final working tree, 786506e2b2cf. The previous runtime-final.json is the intermediate selection build. Selene passed with zero errors or warnings in the full run. A redundant sandbox lint attempt could not retrieve the Roblox API dump. StyLua reported differences in MenuTheme, Components, Screens, MenuApp and Armory. No wholesale reformat. Studio logged blocked API services for profiles and a content timeout. Persistence remains unverified.

Compare phoneLoadout63 to phoneOverviewFinal and phoneBrowser63 to phoneBrowserFinal. The same ARC-7 model appears in overviewFinal on laptop. Back, Category_AR and EquipSelected measure 44 high in selection on both. Backspace restored Tab_Gun. The phone gallery opened in Play with a measured inset correction for the simulated mouse. See galleryConfirmed.jpg and inspectPhone63.jpg. The earlier phoneOpticsFinal.jpg was a missed click. Open and Done are 44 high. Backspace restored OpenOpticGallery. A usage limit interrupted the intermediate Gunsmith exit readback. The final return to Nav_play was confirmed. Simulation off and Studio Edit confirmed.

Next verify real landscape S22 touch and controller-only navigation, other classes and remaining pages. Stable 60 FPS, multiplayer and persistent progression remain open per SURGICAL-61. No additional art or release actions.
