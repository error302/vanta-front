# DH-03 | READY FOR REVIEW

2026-12-19, Windows Studio 0.751.0.7511598. Main place 85291622942077, universe 10787650062. Git base 7d5b2a8. Last confirmed save 83 predates this pass. No explicit save or publish in DH-03. No new assets.

## Studio solo

1. In Edit verify ServerStorage.VF_Maps PreviewMap is DeadHarbor. Start Play. Run [the probe](walk.client.luau) once in the Client command bar, then click Deploy immediately. The archived probe includes extra scope checks. It stays outside the Rojo tree.
2. The probe drives Humanoid.Move without changing health, positions, collision, or relay state. From spawn (55,71) follow (55,17), (55,22), (26,22), (26,0), (0,0), (0,-55) in X,Z. The detour clears the container. Hold each relay for two seconds. The local clock starts when the probe is armed.
3. Read Progress and Finished on LocalPlayer.PlayerGui.VF_Range.RangeMap. Check ALL RELAYS ONLINE, six-second countdown, respawn at (55,71) and Quay marker. Stop Play.

| Solo run | Quay linked | Exchange linked | North Shed linked | HP at finish |
|---|---|---|---|---|
| Before north label adjustment | 7.6 s | 15.2 s | 20.9 s | 17 |
| Final | 7.5 s | 15.0 s | 20.8 s | 16 |

[Quay](quay.jpg) · [Finish](finish.jpg) · [Reset](reset.jpg)

At 873 × 484 logical pixels the inset was 58 px. The 125 px map began at offset 78, with title top at 61. The north label moved clear of the diamond after reset. Client captures omit CoreGui. Recheck the full window on compact touch and with two players. Physical input, performance and art acceptance remain open.

After Stop, ControlMath, RangeMap and HarborRelay matched disk in both editor and source. VF_Training retained 132 descendants and VF_Foundry 327. The probe ran in Play only.

## Offline

Run each tests/*.spec.luau with Lune. All 16 passed. Selene and StyLua passed. Rojo 7.7.1 and Lune 0.11.2 built an offline fixture only. The 191-stud walk passed against 56 solids in 21.92 simulated seconds.

```powershell
rojo build default.project.json -o places/MainCheckDH03b.rbxl
lune run tests/BuildHarbor.luau MainCheckDH03b
lune run tests/RelayTraversal.spec.luau MainCheckDH03b
lune run tests/HarborMap.spec.luau MainCheckDH03b
selene src tests
stylua --check src tests
```
