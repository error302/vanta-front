# STREAK-40 · Ordered slots · READY FOR REVIEW

Base 35451b1, codex/harbor-gameplay, Windows, Rojo 7.7.1, canonical 10787650062 / 85291622942077. The existing gallery and [Domination indicators](README.md) remain in place. The [BO6 controls guide](https://www.callofduty.com/guides/blackops6/training/call-of-duty-guides-black-ops-6-multiplayer-training-controls) and owner sheet informed the numbered slots and readable selection feedback. Only the existing three original VANTA images are reused. No new effects, uploads, asset intake changes, purchases or publishing.

In Loadout open Rewards, select a card, then select a numbered destination under Move To. This exchanges two bindings globally across presets. The amber slot and cyan card labels follow the server order. The cost-sorted gallery retains Signal Sweep at 300, Relay Drone at 550 and Shield Relay at 850. The combat HUD uses the active life order, existing bindings and first-ready gamepad priority. Queue and deployment prevent edits. Invalid or duplicate requests leave the profile unchanged. The v2 profile under the same VF_Profiles_v2 key saves the stable IDs only. Old or corrupt slot data falls back to the original order.

## Evidence

- [Desktop 1251×484](swappedDesktop.jpg) via virtual mouse. Shield to slot 1. The server player, server humanoid and client HUD agreed after deploying Dead Harbor. All three cards locked at spawn.
- [Phone 830×439](phoneOrder.jpg) and [tablet 1375×1032](tabletOrder.jpg) via simulated touch. Relay Drone to slot 1. Tablet deployment matched. No visible TextFits failure on these three gallery views. [Readback](slots.json) excludes hidden lobby combat cards. Simulator restored to default, Edit, automatic graphics. Mapped scripts 153/153 before and 154/154 after.
- [All 63 suites](regression.txt) passed. 87 selection checks include all permutations. The server harness covers rejected requests, unchanged selections, queue, deployment and saved order. Release kit fixtures check swapped thresholds, dispatch, timer, duplicate use and respawn under all six mode IDs. The adapter tests cover migration and round trip. Eight canonical checks passed. Selene passed runtime and new spec. Existing harness files have 49 warnings outside changed lines.
- Studio API access was disabled. Actual persistence on rejoin, multiplayer parity, earned use in a live match, physical devices, 130% text and portrait remain unverified. No additional art required for these three. Other roles on the 22-item sheet still need original approved art, gameplay and testing. Haven Beacon remains unavailable.

```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python scripts/studio/sync_studio_mcp.py
Get-ChildItem tests -Filter '*.spec.luau' | Sort-Object Name | ForEach-Object { lune run $_.FullName }
python -m unittest discover -s tests -p test_canonical_workspace.py
selene src/shared/RewardSelection.luau src/shared/ProfileSchema.luau src/server/FieldEquipment.luau src/server/MenuService.luau src/server/TrainingSession.luau src/client/menu/MenuApp.luau src/client/menu/Armory.luau src/client/menu/Screens.luau src/client/KitDisplay.luau tests/rewardSelection.spec.luau
```

Next run the identity and Rojo checks. On an approved persistence-enabled session, reorder, rejoin and verify the same three bindings through a two-client Domination round and respawn. Rollback source at 35451b1, preserve unrelated files and avoid saving v2 data with older code.
