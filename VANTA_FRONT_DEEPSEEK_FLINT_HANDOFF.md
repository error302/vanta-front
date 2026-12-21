# Vanta Front | Gameplay handoff for DeepSeek and Flint 1.1

**Owner request** — A first-time player found the game boring. Make Dead Harbor worth playing again. Codex will audit the work when the owner returns. Local development only. No publication, spending, external uploads or new account access.

**Start here** — Read the shared brief and your assignment below. DeepSeek owns the solo encounter and integration. Flint 1.1 owns player controls, weapon feel and presentation. Work on the same baseline. Deliver one playable, reproducible build with before/after evidence. Preserve the existing game.

### First instruction for both agents

After protecting the baseline, **audit before editing**. Map `VantaShared` → `src/shared`, `VantaClient` → `src/client` and `VantaServer` → `src/server`. Reuse the existing Rojo paths. Trace input bindings, camera writes, render priorities and cleanup through respawn and redeploy. Confirm one action per press and one owner per camera adjustment. Preserve intentional pre-camera and post-camera steps. Fix proven conflicts before adding features.

**Test one system at a time in this order.** Keep the baseline playable throughout.

1. Spring — verify recoil and sway settle consistently at 30, 60 and 120 Hz in `Pulse` and `TrialView`.
2. CameraController — verify `TrainingView` and `Inputs` handle V, Q, ADS and wall clearance without double toggles or drift.
3. CombatController — verify `Pulse`, `WeaponFeel` and `TrainingSession` give immediate local feedback and server-confirmed hits. Retest all three systems together.
4. MovementController — add movement changes through `Motion` and `TrainingView`. Repeat sprint → slide → aim → fire after respawn.
5. ScorestreakServer — verify `FieldEquipment` and `FieldKit` award, spend and reset streaks exactly once.

Record each result and build ID before proceeding. Fix regressions before integrating the next change. Flag blocked tests explicitly. DeepSeek can gather solo encounter evidence in parallel.

## 1. Protect the starting point

- Windows project root is `C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK`. At handoff, branch `main`, HEAD `e406a316fa232e5cd00e2c81f607dc09222d976e`. **HEAD alone is missing PLAY-05.** The uncommitted files below are part of the starting game. Preserve them, including all four new Luau files. A fresh clone from Git will be incomplete.
- Read `AGENTS.md` and its startup documents, especially masterplan sections 5.2 and 9.5, `docs/DECISIONS.md` ADR-017 and ADR-022, and `docs/evidence/PLAY-03/README.md` and `PLAY-04/README.md`. Compare the live worktree with the inventory below. Leave unrelated edits and Studio windows alone. Verify Studio file identity and mode before any operation. Never save over an owner place.
- DeepSeek records branch, HEAD, status, untracked paths, diff and baseline tests first. Put the working code under a **local** review branch such as `codex/harbor-gameplay` with a separate, path-reviewed PLAY-05 checkpoint before splitting into worktrees. Include this handoff. Do not blindly stage other work. Record the checkpoint hash. Both agents must start there. If using a single checkout, work sequentially and exchange file lists. Only the integrator updates shared tracking docs and operates Studio. No resets, cleans, stashes, force operations, pushes or publishes.
- If given only this Markdown, locate the actual workspace and baked source assets before coding. Never reconstruct the game from the prompt. If either agent is remote, transfer no secrets, credentials, user logs or private assets. Stay local unless the owner separately authorizes sharing.
- Keep the first unfinished ticket PLAY-05 marked IN PROGRESS. Record this as a gameplay and validation pass with named subtasks, baseline, evidence and acceptance. Preserve older tickets and outstanding M4, operator and A47 gates.

### Expected working tree before agent changes

```text
Modified
  docs/BACKLOG.md
  src/client/FieldHUD.luau
  src/client/GameAudio.luau
  src/client/KitDisplay.luau
  src/client/Pulse.luau
  src/client/RangeMap.luau
  src/client/TrainingView.luau
  src/client/menu/Armory.luau
  src/client/menu/MenuApp.luau
  src/client/menu/WeaponPreview.luau
  src/server/FieldEquipment.luau
  src/server/HarborOpponents.luau
  src/server/MenuService.luau
  src/server/TrainingSession.luau
  src/shared/AudioMixer.luau
  tests/ResponseDuel.studio.luau
New, previously untracked
  src/client/TrialView.luau
  src/server/TrialInventory.luau
  src/shared/TrialArsenal.luau
  tests/TrialArsenal.spec.luau
```

Local baseline artifact `places/DeadHarbor-Response12.rbxl`, SHA-256 `2A2FD7F080081D96D465B463768E14EE31622704FC2E4E7C652A324348C5AB4D`. Required bake input `places/M1-05-H-recovery-candidate.rbxl` was present locally. Build with fresh tags. Never overwrite either file. Confirm the local candidate opens before counting it as tested.

### What the prior evidence actually proves

- Response12 built, 27 Lune suites passed and Selene reported zero warnings/errors on the checked scope. The latest HUD spacing, Spark shell, melee appearance and confirmation changes still need integrated Studio review.
- Earlier temporary module run in isolated Response09b verified Loadout → Trials → Pulsefin, deployment, 26/104 → 19/104, changing to Spark and Relay Rod with H, switching back and reloading to 26/97. Pulsefin produced no new ping. Spark produced 1.25 seconds. TPS zoom moved from 4.65 to 3.65 studs. A scripted headshot elimination displayed both awards. These were partial solo checks on earlier code.
- Response09 completed a scripted two-client TDM 50–4 with 53 respawns. The harness sends requests directly at stationary opponents. It bypasses movement, target acquisition, real trigger input and camera control. This does **not** prove the new build, enjoyable gameplay, real aim, 6v6, touch or controller readiness.
- A later Studio child process reached sign-in and exited with a nil result. A retry was launched with no confirmed match result at handoff. Temporary replacement modules were restored and both exact test scripts removed from the isolated Edit place. Check outstanding Studio windows before retrying. Never authenticate on the owner's behalf. No attached phone was found. Label unavailable checks BLOCKED and continue independent local work.
- A previous Studio run repeatedly warned about asset ID 203785492. Trace the requesting instance before attributing it to gameplay. Do not remove unrelated assets on speculation.

## 2. Establish why the first minute falls flat

**Run this before editing gameplay.** Deploy through the real Play menu into Dead Harbor with the default ARC-7. Capture a 60–90 second clip with game audio and normal input. Start timing when pressing Deploy. Separately timestamp the first controllable frame. Use the same machine, graphics level, camera, route and loadout after changes.

1. **Rush run** — Sprint directly through the three pads without firing. Record each capture, damage taken, deaths, cover used, longest uneventful stretch and whether ignoring opponents is the easiest win.
2. **Fight run** — Engage NOVA at Quay, approach Exchange by a different route, take cover, reload, switch perspective, recover after a death, and finish North Shed. Record missed inputs, moments of confusion, why each fight ended and when the next target became clear.
3. **Repeat run** — Take the same first route again. Check whether bots repeat the same motion and whether the player's choices change. Record a loss or timeout as well as a win. Test one return to lobby and redeploy without restarting Studio.
4. If a willing fresh tester is available, give no coaching. Observe the first choice, any point they stop moving and whether they start another round. Ask afterward what they thought the objective was, what felt unfair and when they wanted to quit. Keep notes anonymous. Never invent feedback or contact anyone without authorization.

**Leading hypothesis** — `src/shared/HarborPatrol.luau` moves three bots on fixed sine paths at constant Z. `src/server/HarborOpponents.luau` has four seconds of player grace, then isolated seven-damage hits every 1.35–2.05 seconds when eligible. It takes 15 clean hits to remove 100 health without regeneration. `DeadHarbor.luau` puts Quay 54 studs from spawn. At a theoretical 26 studs/s that is about 2.1 seconds of straight running before the two-second hold. Measure the actual timings. The opening encounter may barely affect a player who keeps running. More speed alone could make this worse.

**Proposed review targets** — These are initial tuning goals, not historical measurements or changes to release criteria. Report actual values and explain deviations.

| Question | Evidence to capture |
|---|---|
| Is the goal obvious? | Within 2 seconds of gaining control, the next pad and a viable approach are readable in FPS and TPS. |
| Does anything demand attention? | A visible or audible, avoidable threat or route choice within 3–5 seconds. No damage during spawn protection. |
| Does the pace survive the first capture? | In three normal runs mark any interval over 8 seconds with no threat, route decision, recovery or objective progress. Explain and address recurring dead stretches. |
| Can the player react? | Every damaging attack has a readable source and opportunity to break line of sight. Show one successful evade and one understandable failure. |
| Is replay worthwhile? | Show two viable approaches and a different enemy response when the player takes the alternate lane. Record whether a tester voluntarily retries if observed. |
| Does input feel immediate? | A legal trigger press produces visible local feedback by the next rendered frame. Log rejected shots separately. No stuck input across 10 death/respawn cycles and 3 lobby returns. |

## 3. DeepSeek assignment — make solo Dead Harbor a fight

**Own** `src/shared/HarborPatrol.luau`, `src/server/HarborOpponents.luau`, `src/server/HarborRelay.luau`, related tests and any necessary server integration. Coordinate changes to `DeadHarbor.luau`, `TrainingSession.luau`, `Motion.luau` and shared contracts before editing. Maintain the existing relay and TDM state machines.

### First deliverable — Quay alone

1. Run the rush and fight baselines. Sketch reachable cover and both approaches using the actual baked map. Check collision, visibility from spawn, and sightlines around containers. Preserve the original route as a comparison.
2. Replace predictable shuffling for NOVA with a small server-controlled behavior loop. Patrol a short authored route, notice a visible player, telegraph, fire a bounded burst, pause, then change position or fall back. On lost sight, search the last seen location briefly, then disengage. Respect walls, smoke, death, spawn grace, movement speed and safe approach lanes. Give the player a punishable pause. Never track through cover.
3. Prefer authored safe waypoints with verified walkable connections and bounded updates. Avoid per-frame whole-world scans, instant pivots across obstacles, respawns on top of players and bots firing as they materialize. Keep the same target instances and damage validation interfaces where possible. Cap simultaneous attackers. Log decisions in a DEV_ONLY mode.
4. Run both baselines again. If first contact still feels passive, adjust one variable at a time. If the player dies without seeing the shooter, fix warning and visibility first. Do not solve boredom through more health, constant damage, a forced kill lock or a shorter timer.
5. Save a reviewable Quay commit with before/after timings. Flint reviews the clip before expanding the behavior.

### Second deliverable — a three-beat round

- **Quay** teaches the threat and offers immediate agency. A quick player can attack, evade to cover or take another route.
- **Exchange** forces a different decision. Let KIFARU relocate when the player commits to a lane. Preserve a safe alternative and an opening to cross. Confirm the active pad stays readable after a death.
- **North Shed** gives the final capture a clear payoff. ECHO can contest the approach from another angle, then leave a recovery window. Provide a short, unmistakable completion cue and a legible result before replay. Do not add a long unskippable sequence.
- Keep the current 90-second solo timer, three pads, two-second holds, six-stud radius and six-second result reset as the comparison. Keep objective progress server-owned. If a change is justified, isolate it, document the reason and test timeout, death, leaving the pad, rejoin, lobby return and replay.
- Verify **1 → 2 → 1 deployed players** during capture, combat and results. Disable solo opponents and clear traces, pings, deadlines and pending damage in PvP. Restore a clean solo round after the second player leaves. No solo progress, equipment or damage leaking across sessions or into Practice.
- Preserve the current TDM configuration during this pass. The local default is 50 points, 480 seconds, three-second countdown and four-second results. The masterplan's 75-point target is a separate design decision.

## 4. Flint 1.1 assignment — movement, gunplay and readable feedback

**Own** client scripts and associated tests. Start with `Inputs`, `TrainingView`, `ControlMath`, `TrainingTouch`, `MovementFX`, `Footwork`, `CyberView`, `Pulse`, `TrialView`, `FieldHUD`, `KitDisplay`, `RangeMap`, `RelayDisplay` and `GameAudio`. Edit only files required by reproduced issues. Coordinate any changes to shared `MovementConfig`, `MovementReconcile`, `WeaponFeel`, `ZeroMotion`, `ZeroCurves` or `AudioMixer`. DeepSeek owns server edits.

### First deliverable — one uninterrupted movement and shooting sequence

- Record Walk → Sprint → Tactical → Slide → ADS → fire → reload → switch weapon → crouch → dive → recover → mantle → shoulder swap → FPS/TPS toggle. Repeat near a wall, on stairs and after respawn. Include releasing and holding fire or ADS through each interruption. Test normal, reduced motion and toggle settings.
- Default controls include Shift, C, X, P, Z, R, H, V, Q, primary fire and secondary aim. Verify the actual bindings, remaps, touch and gamepad equivalents in source. Check Roblox menu state, focus, text entry, character lifetime and input context when diagnosing missed inputs. A previous V failure occurred with the Roblox menu open. Distinguish intended blocking from a genuine stuck state.
- Trace the press, first local response, server acknowledgement, movement state, ADS alignment and first legal shot after recovery. Use monotonic local timings for durations and a common synchronized clock for client/server comparisons. Sample in DEV_ONLY, keep a bounded buffer and disable instrumentation for performance checks.
- Baseline speeds in studs/s are 14 walk, 22 sprint and 26 tactical. Tactical delay is 0.125 seconds, slide 0.65, dive 0.78, mantle 0.63 and input buffer 0.18. First-person base FOV is 80. Measure acceleration, braking, sprint exit and camera lag before changing values. Preserve server restrictions on illegal shots, collision and movement reconciliation. Never stack speed boosts or replay a released trigger.
- Inspect foot planting, step cadence, body lean, wrist and support-hand contact, weapon clipping and camera height. The detailed ZERO v004 Blender scene and gameplay rig differ. Compare actual gameplay frames with `docs/evidence/PLAY-04/`. If animation needs rework, use the existing Blender source and shared motion curves, version the new source, check looping and ground contact in engine, and keep the existing rig and hit volumes. A Blender render cannot establish Studio quality.

### Second deliverable — ARC-7 and Spark feedback

- Fire from hip, ADS, sprint exit, cover and both shoulders. Preserve actual sight-to-camera alignment. Verify impact, reticle and shot direction at near and far targets, especially where the TPS camera sees beyond a blocked muzzle. Verify V and Q during ADS and reload. Existing TPS shoulder zoom is approximately 4.65 → 3.65 studs.
- Keep local trigger feedback immediate. Recoil, sound, flash, casing and smoke can be predicted. Hits, headshots, downs, ammo, cadence, range, team damage and streak points stay server-authoritative. No optimistic hitmarkers. Check for duplicate shot effects, false empty-mag feedback, delayed or repeated hit sounds, lingering brass after death and server/client divergence at low frame rates.
- Preserve ADR-022. An earlier camera recoil implementation left the camera 77 degrees upward. Use self-returning weapon motion, readable aim recovery and bounded turn sway. Check where pitch/yaw variables are actually consumed. Do not blindly apply cumulative camera rotations. Maintain a stable aiming point and reduced-motion option.
- Retain the shared `WeaponFeel.NextPulse` deadline. At a 0.10-second cycle, a two-second simulated hold produced 20 shots at 30, 45, 59, 60, 90, 120 and 144 Hz. Gemini's reset-to-full cooldown produced 15 at 30 Hz and 18 at 60 Hz. Add simulations for every trial interval, delayed frames, aim transitions, reload cancellations and switch spam. No catch-up burst after a stall. A simulation does not establish real frame rate.
- ARC-7 body damage is 20 against 100 health, nominal five hits over 0.40 seconds from first to fifth shot. Measure real moving-target results, hit registration and time to acquire separately. Keep aim and visibility fair. Do not treat one global damage increase as a fix.
- Review `TrialView` and `WeaponPreview.buildSpark` for alignment, attachments floating during swaps, silhouettes and grip. Test both melee variants and fists, suppressed and unsuppressed weapons, empty reserve, partial reload, switching back, resupply and respawn. Trial shotguns currently use a single ray with distance falloff. Report this honestly. Distinct tuning and shared shells are prototypes.
- Keep the HUD minimal. Thin dynamic white crosshair, red ADS dot, crisp white body X or amber head X with one audible tick. Check +100 elimination and +50 lethal head bonus exactly once. Verify the actual points spent and no false awards for a nonlethal head hit. Check magazine/reserve and silhouette at desktop and narrow touch sizes. Make threat direction, the next objective and final capture readable without stacking popups.
- Verify radar building outlines, a fading red snapshot at the last unsuppressed firing position for 1.25 seconds, no fresh suppressed ping, no live enemy tracking outside Sweep and no enemy data during Blackout. Check cleanup on respawn and mode changes. Keep existing Sweep, Blackout and Resupply at 300, 550 and 850 points. Do not replace them with Gemini's proposed streaks.
- Capture audible evidence for firing, hit confirmation, reload, nearby threats and relay completion. Current local sound variations include reused engine clips. Describe placeholders accurately. No new paid assets, credential use, Hugging Face uploads or imports without separate authorization and provenance checks.

## 5. Integration and verification

Use strict Luau and the existing Rojo mapping. No second input controller, camera loop, HUD, global aim state or replacement remote stack. Keep local prototypes behind **both** Studio and zero place ID checks on the server. The owner's exception covers local prototypes only. No progression, purchases, public expansion, new maps or modes in this pass. Preserve the shared lobby header, current Play, Loadout, Operators, five class presets and Gunsmith. Keep original fictional content.

Run from the project root in PowerShell. Pick a fresh tag for each candidate. Record actual versions, output and failures. If a required tool or source is absent, investigate the existing setup before changing dependencies.

```powershell
git status --short --branch
git log -5 --oneline
rojo --version
lune --version
stylua --version
selene --version
$tag = 'Response13'
if (!(Test-Path 'places/M1-05-H-recovery-candidate.rbxl')) { throw 'Missing recovery source' }
if ((Test-Path "places/$tag.rbxl") -or (Test-Path "places/DeadHarbor-$tag.rbxl")) { throw 'Choose a fresh tag' }
rojo build default.project.json -o "places/$tag.rbxl"
if ($LASTEXITCODE) { throw 'Rojo build failed' }
lune run tests/BuildHarbor.luau $tag
if ($LASTEXITCODE) { throw 'Harbor bake failed' }
Get-FileHash "places/DeadHarbor-$tag.rbxl" -Algorithm SHA256
$specs = Get-ChildItem tests -File -Filter '*.spec.luau'
$failed = @()
foreach ($spec in $specs) {
    lune run $spec.FullName $tag
    if ($LASTEXITCODE) { $failed += $spec.Name }
}
Write-Output "$($specs.Count) suites. Failures $($failed -join ', ')"
if ($failed.Count) { throw 'Regression suite failed' }
selene src tests/TrialArsenal.spec.luau tests/ResponseDuel.studio.luau
if ($LASTEXITCODE) { throw 'Lint failed' }
git diff --check
if ($LASTEXITCODE) { throw 'Whitespace errors' }
```

Run `stylua --check` on every changed Luau file including new tests, and Selene on additional changed scripts. Check committed changes against the PLAY-05 checkpoint as well as unstaged changes. Include actual Studio analysis diagnostics. Keep test failures visible. Never relax assertions just to turn a suite green.

### Required play checks on the final integrated build

| Run | What counts |
|---|---|
| Normal solo play | Start from Play, finish a complete Relay round, retry, lose or time out, return to lobby, redeploy. Record both perspectives and the rush comparison. Use actual bindings. No direct remotes, teleports or invulnerability. |
| Controls and lifecycle | Ten death/respawn cycles across held/released movement, ADS and fire, three lobby returns, menu open/close and focus loss. Report first working movement and first accepted shot relative to control return. No ghost shots or duplicate listeners. |
| Two-client scripted | On an isolated baked local place in Edit run `tests/ResponseDuel.studio.luau` through Studio. Require populated `VF_DUEL_RESULT`, inspect score, opposing teams, successful respawns, streaks, outcome and restart. A nil result or launcher exit is a failure to run. Verify both temporary VF_ResponseCheck scripts are gone. |
| Two-client normal input | Complete a TDM with ordinary movement, cover, aiming, deaths and restart using real controls on both clients where accessible. Include a join/leave during a solo capture. Separate this evidence from automation. No claim of a populated 6v6 test. |
| Devices and performance | Check keyboard/mouse, physical gamepad and S22 when available. Log `adb devices -l` without identifiers in shared evidence. Emulation is separate. Test low graphics, normal graphics and reduced motion. Compare frame-time median and 95th percentile on matched routes, active effect counts and memory before/after repeated rounds. Flag persistent growth or a material regression. |
| Safety and compatibility | Confirm Practice isolation, invalid loadout rejection, no swaps via menu while deployed, no damage through cover or to allies, no double awards, and prototypes inaccessible outside the intended local gate. Use isolated tests. Never publish to prove a gate. |

If Studio prompts for login, leave authentication to the owner. No automated credential entry. Continue tests that do not need login. Do not overwrite Studio-only work, modify a live place or leave replacement scripts in Edit.

## 6. Return package for the Codex audit

DeepSeek consolidates under `docs/evidence/PLAY-05/`. Keep clips and images free of credentials and private data. Use local paths and hashes for large artifacts. Update backlog, state, handoff, acceptance, changelog, decisions if changed and asset register for any new assets. Use the project's status vocabulary. Keep changes in small reviewable local commits, then record the exact tested commit and any follow-up documentation commit. No push.

Provide a short `README.md` that answers these questions first.

1. Where did the baseline player lose interest? What observation supports that explanation? Did the direct rush still win without engagement?
2. What changed in the three encounters and player controls? Which change had the largest observed effect? What was reverted?
3. Where are the matching before/after clips with timestamps of first control, first choice, first shot, first confirmed hit, first capture, death, recovered control and final result?
4. Which runs used normal controls, which were scripted, and which failed to launch? Include build tag, hash, device, settings, sample count and results. Link test logs, a screenshot from each perspective and at least one recorded failure with its fix or blocker.
5. What remains rough, provisional or untested? Include outstanding release gates, branch names, checkpoint, final commit, dirty paths, rollback point and the exact next command.

**When Codex returns** — Read the evidence before editing. Inspect the diff against the preserved PLAY-05 checkpoint and the original e406a31 separately. Rebuild with a fresh tag, run all suites, then try to beat the game by ignoring the new mechanics. Replay the first minute with normal controls, compare both cameras, test an interrupted reload and a post-death first shot, confirm server authority and repeat a full match if available. Record regressions and fix the highest-impact one first. If the opening still feels passive, keep working on Dead Harbor before expanding.

**Later roadmap** — Dead Harbor Relay and TDM first. Preserve the existing M6 plan for Domination, Gridshift, Sector Zero and The Grid. Free-for-all is a reference concept pending reconciliation with the approved plan. Keep ARC-7, Spark, M4, operator and device gates open until actual evidence supports closure.
