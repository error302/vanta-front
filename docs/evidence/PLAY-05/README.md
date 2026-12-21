# PLAY-05 | Dead Harbor encounter review

**READY FOR REVIEW** on codex/harbor-gameplay. Response19 follows 47721c1 and seven uncommitted encounter and test files left by the previous agent. The earlier PLAY-05 checkpoint is 4798ecf. No publication or cloud write.

## What changed in play

Quay could be captured before NOVA's first shot. At Exchange the inherited radius check blocked attacks for as long as the player stayed near the pad. Entering during a warning could hold the single attacker slot indefinitely. KIFARU now breaks aim to move sideways for up to 1.05 s, then must warn again. Moving beyond 21 studs resets the 16-stud approach trigger. North Shed's ECHO prefers a lateral angle and gives 1.6 s recovery after moving. A server threat flag turns the existing visible nameplate amber with exclamation marks before fire. Downing a guard or suspending solo clears the warning.

The local solo objective now rewards winning the fight. The pad's own guard with a clear sightline halves capture speed, smoke or cover restores normal speed, and a downed guard doubles it. A fully exposed link takes about 4 s, clear 2 s, secured 1 s. Progress responds immediately to changes. Standing outside the pad or dying still clears progress. No hard kill requirement. The HUD reports pressure, links, elapsed completion time, session best and next-run countdown. The sound uses a pitched bundled UI clip. No new external assets.

## Measured evidence

- 29 untagged suites passed on the inherited tree. Response18 passed all 29 tagged suites. Windows Studio 0.751.0.7511598, solo, desktop, normal Deploy click and keyboard events through Studio tools. Response18 completed all three pads without shooting at roughly 21 health. This showed the lack of a capture incentive even after guard changes.
- Same simulated Quay route at 24 studs/s in the production opponent adapter, before and after the capture rule. Arrival 2.02 s, first shot 4.70 s, capture 4.02 → 6.02 s, hits before capture 0 → 2. Zero further hits during 8 s behind cargo. Controlled clock and sight fixtures. Separate relay service tests cover changing sightline, guard down, no-kill win, timeouts and 1 → 2 → 1 during capture, combat and both results.
- Response19 SHA-256 77CF6C2A1EB5A666A7CC294F0FBBA1CD41B3F2CD2B41644192C5FBDEAB874DAC. Windows Studio solo, via normal input, no direct fire remotes, teleport or health edits. Deploy, Shift+W to Quay, A/W/A past cargo, S onto Exchange, Shift+W to North Shed. Quay and North Shed reported EXPOSED. Server RelayIndex 0 and RelayFinishTime 33.2574 s, health 19.57 and 30 rounds remaining. Different movement timing across runs prevents a direct comparison of total times. A no-shot win is still possible.
- [Response19 solo excerpt](Relay19.mp4) is 27.54 s with audio. First 2.5 s trimmed, player label masked and re-encoded. The 30 s source did not capture the finish. Around 5 s see Quay pressure, 10 s the route past NOVA, 20–24 s Exchange, then the run north. This is an automated keyboard run with pauses. No human enjoyment claim or FPS benchmark.
- Following restart, normal mouse fire, R reload and H cycle returned ARC-7 to 30/108 after 12 shots. B consumed smoke. Two successive V round trips returned the same look vector in a stationary check. Q input exercised. No independent shoulder alignment measurement. Some missed bursts, no complete combat-focused round or 10-respawn signoff.
- Studio repeated an asset type warning for 203785492 on both builds. No attribution to a specific script established. Opening a third editor for the first Response19 attempt logged RBXCRASH OutOfMemoryGraphics. Editor connections disappeared. Response19 reopened alone and completed the run. No save over an existing place. Check any Studio recovery prompt with the owner.

## Reproduction

From the repository root using Rojo 7.7.1 and Lune 0.11.2. Response19 already exists. Choose a fresh tag for a rebuild. The recovery place must be present locally.

    rojo build default.project.json -o places/Response19.rbxl
    lune run tests/BuildHarbor.luau Response19
    Get-FileHash places/DeadHarbor-Response19.rbxl
    foreach ($spec in Get-ChildItem tests -Filter '*.spec.luau') { lune run $spec.FullName Response19; if ($LASTEXITCODE) { throw $spec.Name } }
    selene src tests/HarborEncounter.spec.luau tests/HarborOpponentsAdapter.spec.luau tests/HarborRelay.spec.luau tests/RelayTraversal.spec.luau
    stylua --check (git diff --name-only 47721c1 -- '*.luau')
    git diff --check 47721c1
    adb devices -l

Baker 1293 inert details / 64 map objects. All 29 tagged suites passed. Selene 0 errors, warnings or parse errors. StyLua and whitespace checks produced no diagnostics. ADB device list empty.

## Next checks

First unfinished work remains PLAY-05 validation. Open only places/DeadHarbor-Response19.rbxl. Compare the same route with an actual aimed guard down and a smoke link. Record the complete results screen, a loss and restart. Ask a willing fresh tester whether they choose another round. No new tester feedback yet. Review session input releases and smoke clearance on physical touch and controller. Run tests/ResponseDuel.studio.luau from isolated Studio Edit with sufficient graphics memory and inspect VF_DUEL_RESULT. The graphics crash prevented safe multi-instance validation here. Verify actual join and leave separately with two normal clients. Scripted checks do not establish movement or enjoyment. No change to the arsenal gates. Roll back this pass by reverting its implementation commit on a review branch.
