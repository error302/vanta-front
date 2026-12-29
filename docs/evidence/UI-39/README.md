# UI-39 · Front end and combat readability

2026-12-29 · READY FOR REVIEW · codex/harbor-gameplay · FPS-38 commit 374a1a9 plus inherited local edits. Canonical universe 10787650062 and place 85291622942077. Windows, AMD Radeon(TM) Graphics, Studio solo Play, automatic graphics. Restored the default simulator in Edit. No release, account change or asset upload.

## Design and evidence

The [Black Ops 6 control guide](https://www.callofduty.com/guides/blackops6/training/call-of-duty-guides-black-ops-6-multiplayer-training-controls) informed the placement of critical combat information. The [multiplayer introduction](https://www.callofduty.com/guides/blackops6/getting-started/call-of-duty-guides-black-ops-6-multiplayer-guide-cod-101-read-this-first) informed the entry flow and separation of social actions. Original VANTA FRONT controls and illustrations use existing components. No reference art included.

| Flow | Baseline | Captured result |
|---|---|---|
| Play and deploy | [Desktop](lobbyBefore.jpg) | [Desktop](lobbyAfter.jpg) · [Phone](phoneLobby.jpg) · [Tablet](tabletLobby.jpg) |
| Equipped kit opens Loadout | [Desktop](loadoutBefore.jpg) | [Desktop](loadoutAfter.jpg) · [Phone](phoneKit.jpg) · [Tablet](tabletKit.jpg) |
| Original mode emblems and objectives | Repeated abbreviations on short cells | [Desktop](desktopPlaylist.jpg) · [Phone](phonePlaylist.jpg) · [Tablet and five decoded maps](tabletPlaylist.jpg) |
| Operator selection | Existing roster | [Starter tiles and names](operatorsAfter.jpg) |
| Vitals, magazine, radar and relay | [Phone](../FPS-38/phoneFinal.jpg) · [Desktop](../FPS-38/desktopFinal.jpg) | [Desktop](hudDesktop.jpg) · [Phone](hudPhone.jpg) · [Tablet](hudTablet.jpg) |

In a fresh Play use the map title to open the playlist, close with Back, activate the equipped kit, visit Operators, return to Play and deploy. Mouse and simulated touch successfully navigated the kit shortcut. Tested visible TextFits on phone and tablet Play, kit, and mode selection and desktop mode selection. No clipped text found in those samples. The short layouts scroll vertically for map art. Lobby snapshots from before the final objective wording change show the same Play and Loadout styling. The final tablet pass also checked larger type.

In Dead Harbor the centre remains free of permanent notices. The normal live snapshots showed the first stage in amber. In a separate synthetic client-only test the second relay at 50% showed the first segment cyan, the second filled halfway and an urgent 00:08 clock. The fixture was restored before stopping solo Play. Phone and tablet simultaneous stick and right-fire drags fired six rounds, rotated 24.50° and 14.26° respectively, kept movement until stick release, and ended at rest. A phone read showed 24 in the magazine and 24 on screen. Numeric health updates at the existing HUD cadence so fractional regeneration can advance between UI updates.

## Performance

[Raw samples and checks](studio.json) · [Client probes](probes.md) · [60-suite log](regression.txt) · [Controls and render options](../FPS-38/README.md)

| Studio viewport | Preset | Frames in 10 s | Mean FPS | Median ms | p95 ms |
|---|---|---:|---:|---:|---:|
| iphone_16_pro_max 830×439 | Medium | 599 | 59.8 | 16.67 | 18.56 |
| ipad_pro_M5_13in 1375×1032 | Medium | 300 | 30.0 | 32.26 | 38.68 |
| Same tablet | Low | 319 | 31.9 | 31.05 | 35.44 |
| Default desktop 1251×484 | Medium | 569 | 56.9 | 17.18 | 20.98 |

All samples used the same stationary spawn view in a single client. The Low trial changed the local preset temporarily. The 2.5 s runs varied, including 48.5 and 49.8 FPS on desktop. No causal speedup, full match performance, independent score or device certification inferred. Tablet p95 misses even a 33.33 ms budget. Studio profile access disabled, pre-existing content warning 203785492, no game script exception observed. No attached controller or ADB phone, no multiplayer or physical device test. The shared machine had limited RAM during FPS-38. Preserve release gates.

## Reproduction

```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python scripts/studio/sync_studio_mcp.py
Get-ChildItem tests -Filter '*.spec.luau' | Sort-Object Name | ForEach-Object { lune run $_.FullName }
python -m unittest discover -s tests -p test_canonical_workspace.py
selene src/client/menu/Armory.luau src/client/menu/Components.luau src/client/menu/MenuApp.luau src/client/menu/Screens.luau src/client/KitDisplay.luau src/client/RangeMap.luau src/client/RelayDisplay.luau src/shared/Config/MenuTheme.luau tests/menu.spec.luau
```

Rojo 7.7.1 dry run matched 151/151 scripts. All 60 suites passed including 337 menu assertions. Eight routing tests passed. Selene clean. Whole-file StyLua reported differences in seven files. Applied formatting only where it overlapped this slice and preserved unrelated styles. Check the changed lines with git diff --check. Source rollback point 374a1a9. Test reversal with `git apply --reverse --check local-work/pending-patches/UI-39/owned.patch` and preserve all inherited work listed in FPS-38. No tree reset.

Next run the identity and Rojo commands above, then compare repeated 60-second active traversal samples with combat and respawn, prioritising a real tablet. Check controller focus from the lobby to the equipped kit and back, controller and real mouse aiming and a two-client match on the same build. Keep public launch blocked.
