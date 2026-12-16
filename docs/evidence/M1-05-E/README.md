# M1-05-E two-client movement

Baseline 27dbac4. Studio place 85291622942077, universe 10787650062. Rojo 7.7.1 server running. Studio plugin did not automatically pick up two edits after restart, so both scripts were compared against HEAD before applying. After testing, all 33 sources matched and both VF05D scripts and the result attribute were absent. No publish or explicit cloud save.

## Reproduce

Run tests/ZeroMultiplayer.studio.luau in Studio Edit plugin context. It launches two Studio clients with StudioTestService and uses an elevated flat test-only course to avoid hazards. Both clients wait for 30 consecutive frames under 320 ms after suit creation. Actor uses Humanoid movement and sends normal gameplay requests. Observer follows from the side. Read workspace:GetAttribute("VF05DResult") after the run. Save the JSON after the true prefix then clear the attribute. Run ./tests/Check-ZeroMultiplayer.ps1 docs/evidence/M1-05-E/verified.json.

- baseline.json before fix. All modes seen. Four slide samples, no intermediate slide height, largest slide hip delta 1.575 studs. Idle contained a spawn placement outlier. No viewport field in baseline.
- stalled.json after observer change. A 994 ms sprint frame and no observed slide. Failed. Harness now waits for steady rendering and repeats slide on both passes. The warm-up does not solve runtime stalls.
- verified.json after warm-up. Two players, same two Sprint Slide Sprint Dive Prone sequences. Player2 saw 16 parts and local fallback transparency 1. Of 205 total suit frames, all 122 requested mode frames projected inside the viewport. Sprint 39, slide 14, dive 19, prone 50. Max sprint foot separation along travel 1.997 studs. Slide and dive had 2 and 4 intermediate samples. Largest absolute hip step relative to the root for slide 0.6773, dive 0.6801 or less, prone 0.00004 or less. Longest requested-mode frame 116.7 ms. Stats pool repeated modes so travel includes intervening states. Hip step bound 0.72 is a regression tolerance for this flat test. In-view is a geometric check. No live WAN, physical phone, steady frame rate, role reversal or full lobby signoff.
- Lune 0.11.2 run each tests/*.spec.luau, 149 checks passed. Stylua --check on three changed Luau files and rojo build default.project.json -o places/M1-05-E.rbxl passed.
