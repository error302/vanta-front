# MOTION-49 | ZERO foot placement and stance recovery

READY FOR REVIEW. Canonical Windows Studio 0.751.0.7511608, universe 10787650062, place 85291622942077, version 416 at preflight. Solo Dead Harbor Relay, op_zero, Medium, 1251 x 484. Tested on top of dc2af8e with concurrent local changes. [Metrics](metrics.json) includes Git blob IDs of the six working sources. TrainingSession included two pre-existing death review changes excluded from this commit. No place publication or new asset upload. Returned to Edit.

## Implementation

- `src/shared/ZeroMotion.luau` advances the stride by measured horizontal distance with bounded fallback. It also resolves local jump contact and sets the side-step support interval.
- `src/client/Footwork.luau` holds the planted shoe in world space, staggers passing feet and lets the torso settle on braking. View changes preserve the jump and landing clock. A new character resets it.
- `src/client/MovementFX.luau` finishes a braking stride without adding a footstep sound and keeps support until the evade is acknowledged.
- `src/client/TrainingView.luau` uses local contact for both views and waits for the current dive before using its server clock.
- `src/server/Motion.luau` and `src/server/TrainingSession.luau` handle transient floor loss while the collider settles and publish the evade start time for a buffered action launched on landing. New prone entry still needs contact. The support check requires a previously accepted low stance, a 0.62 s window, no jump, a floor within 0.26 studs of the saved height and normal Y at least 0.7. A small rebound measured at 1.61 studs/s is allowed only in native Running up to 3 studs/s. Other allowed states retain the 1.5 upper bound. Standing clearance is still checked.
- Reused the eleven existing [CC0 Mesh2Motion channels](../MOTION-47/CREDITS.md) with the procedural ZERO rig. No new retarget, FBX import or other operator verification. No changes to input bindings, speed settings, combat, progression or loadout.

## Reproduction

Use the canonical Studio in Edit, with exclusive access. Verify the place and run the dry comparison below. Start solo, deploy to Relay and use the flat spawn near (55, 3.59, 71). Keep the same view direction. Input sequences below use Studio keyboard events. Plus holds, minus releases, a bare key taps and each integer waits that many ms. Files are local Studio captures in this directory. The intermediate captures are excluded from the comparison.

**Matched route**. Start in first person, jump, prone, crawl, return to stand, switch to third person, reverse strafe, walk backwards, tactical sprint, slide, jump and crawl again.

```text
+W 340 Space 660 -W 320 P 520 +A 500 -A P 470 V 600 +D 750 -D 380 +A 780 -A 440 +S 800 -S 390 +LeftShift +W 460 C 560 -LeftShift -W 460 Space 660 P 590 +D 580 -D P 520
```

**Traversal route**. Switch to third person. Mantle at 4.172 s, raised idle at 4.674, airborne at 5.610, walk at 5.768, backward dive at 5.926, walk at 6.531, crouch at 7.404 and prone at 8.774.

```text
V 640 +A 372 -A 420 +W 2740 -W 570 +S 590 X 880 -S 520 +C 210 +D 630 -D -C 490 P 750 P 750
```

Client render samples at Last + 5 over the first 12.4 seconds with recording active. Percentiles and worst frame are in ms.

| Local clip | Studio recording | Frames | FPS | p50 | p95 | p99 | Worst |
|---|---|---:|---:|---:|---:|---:|---:|
| baseline.mp4 | wob-23204000005 | 388 | 31.30 | 31.92 | 39.65 | 49.31 | 57.29 |
| final.mp4 | wob-23204000013 | 336 | 27.14 | 36.11 | 48.43 | 56.43 | 65.33 |
| climb.mp4 | wob-23204000012 | 337 | 27.21 | 35.95 | 46.24 | 55.75 | 66.39 |

Recorded frame pacing regressed on the matched route. Load and lighting varied across runs. The sample cannot isolate the cause. Recheck at fixed lighting with alternating builds and identical capture settings before accepting performance.

**Foot contact**. Reconstruct left and right ankles using the rendered VF_CyberZero foot CFrames, undo the CyberView mesh centers and apply the bind point (±0.47, 0.448, 0). Round to 0.001. For the matched route compare consecutive samples per shoe before 7.9 s, both within 0.006 studs of Y 0.448 on the flat deck, both in TPS at 17–19 studs/s. Maximum horizontal frame displacement fell from 0.590 to 0.015 studs. Mean fell from 0.06215 to 0.001. Five of 27 pairs exceeded 0.04 before and zero of 15 after. The traversal sample had zero of 22 over threshold and a 0.013 maximum. Different frame rates change the number of qualifying pairs. These samples do not establish slip-free motion on slopes or at all speeds.

**Prone recovery**. With reduced motion temporarily enabled, repeat `P 265 P 890` seven times. Observed server acknowledgment tokens 1 through 14 with seven entries and seven exits and no false airborne state. Then `P 740 Space 1020 +LeftShift +D 450 -D -LeftShift 800` gave prone, genuine airborne, idle, tactical, walk and idle. Restored reduced motion.

**Unrecorded timing**. Use a fresh deployment, repeat the following sequence with state checks and count only a full deployed minute. An earlier attempt crossed into the lobby and was discarded.

```text
+A 620 -A +D 620 -D +W 880 Space 500 -W +S 1360 -S +C 120 +A 700 -A -C +D 470 -D P 480 +A 650 -A P 460 V 400
```

60.005 s deployed, 3,077 frames, 35.430 s moving over 1 stud/s. Overall 51.28 FPS, first person 52.21, third person 50.32, moving 51.20. Frame p50/p95/p99 19.21/24.47/27.82 ms, worst 41.94 ms, zero over 50 ms. Below target. This run has no matching unrecorded baseline.

## Verification

Pre-change checks passed for 16 mapped scripts, 8 workspace tests, 11,377 operator motion checks and 523 ZERO checks. Final [69 suites](lune.txt) passed including 6,138 checks in `tests/stride.spec.luau`. Scoped Selene had no errors, warnings or parse errors. Final Edit comparison returned same=6. To repeat from PowerShell in the canonical workspace, run

```powershell
python scripts/studio/sync_studio_mcp.py --identity-only
.\Start-VantaRojo.ps1 -Check
python tests/test_canonical_workspace.py -q
python scripts/studio/sync_studio_mcp.py --only src/shared/ZeroMotion.luau --only src/client/Footwork.luau --only src/client/MovementFX.luau --only src/client/TrainingView.luau --only src/server/Motion.luau --only src/server/TrainingSession.luau
selene src/shared/ZeroMotion.luau src/client/Footwork.luau src/client/MovementFX.luau src/client/TrainingView.luau src/server/Motion.luau src/server/TrainingSession.luau tests/stride.spec.luau
Get-ChildItem tests -Filter *.spec.luau | ForEach-Object {
    lune run $_.FullName
    if ($LASTEXITCODE) { throw $_.Name }
}
```

Open gates include controlled frame pacing, slope and obstacle contact, limb and prop intersections, controller-only lobby through results, physical S22 and tablet touch, remote observers and two-human match consistency. No gamepad or Android device was attached. Preserve other writers' changes when rolling back the movement commit.
