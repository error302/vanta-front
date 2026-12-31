# SETTINGS-67 and HUD-68 | Private QA, 31 December 2026

**BLOCKED in Studio. Both fixes are offline candidates.** On codex/harbor-gameplay, base 513b9989c0e73cd4eba6d700d89b1d167d623a7b, the local [runtime inventory](runtime.json) has 197 scripts including 52 modified, 31 untracked and 3 ignored. The PROPORTIONS-63 check detected 25 changed and 3 added paths. PROPORTIONS-63 has its report under studio/. LANDSCAPE-64 has captures and a partial test log but no root README. The 66 snapshot matches the two current menu files after line ending normalization.

Studio repeatedly reported one existing Play client and server in place 85291622942077, universe 10787650062. Edit verification refused. Rojo 7.7.1 confirmed localhost:34872 and the correct place. This verifies routing only. The occupied session's content, version and parity are unknown. No in-session commands, inputs, sync, captures, cloud writes, purchases, asset changes, uploads or publishing. ADB found a locked and dozing Galaxy S22 SM-S901U with Roblox installed. It has no verified copy of this local revision. No device launch.

## What changed offline

Patches stay in ignored local-work/pending-patches. Never replace a whole peer file with a test fixture. Both passed git apply --check against the initial runtime. Before integration, recheck the inventory, ownership and Studio sources in Edit. Apply one patch at a time after baseline captures. Rollback is unnecessary while pending. After integration, first check git apply --reverse --check on that patch, then reverse only its hunks after reviewing intervening work.

| Candidate | Scope and check | Before | Offline result |
| --- | --- | --- | --- |
| SETTINGS-67/settings.patch | Screens and MenuApp, 7 sizes × keyboard, gamepad and touch branches | [13 failed cases](before.txt) including hidden Nav_settings and lost keyboard focus | [21 pass](after.txt), track width minimum 30 → 44 px, 677×338 unchanged at 54 |
| Same | PLAY right rail with four members and modeled safe insets | 479×191 invite ends at y46, map starts y39 | Map starts y49, 3 px clearance. Invite, map and Deploy each 44 high |
| HUD-68/hud.patch | MobileLayout, TrainingTouch, mobileLayout and portraitCombined tests | 542×374 View and Focus intersect by 2.24 × 42.62 px | 3 px horizontal gap. 456 → 0 overlapping pairs out of 5,784 |
| Same | Use RangeMap's current lens diameter and TrainingTouch's real scaled height | Stale radar formula falsely reported perk conflicts. Taller camera targets also exposed portrait header conflicts | 11,561 combined geometry checks, zero conflicts. No change to game rules or bindings |

Settings defers selection to the mounted page, checks input preference and avoids the hidden navigation bar. The harness loads the real callbacks against a minimal Lune UI and service fixture. It exercises shortcut Six, consumed and unconsumed Backspace and ButtonB, in-page Back, audio reset isolation, slider quantization, FOV limits, repeated text scaling and guide links. It does not model Roblox focus processing, real controller bindings, actual scroll, text fitting or saves.

The lobby calculation uses source expressions, no replay strip, 164 px of modeled native bar and 100% text. Other six sizes retained their geometry. At 677×280 with a 52 px lift, squad starts at 2, challenges run from 2 to 84, map 120–172 and Deploy 178–222 inside 228 px of content. The two desktop cases still report 34 px invite height. Check the 44 px requirement and roster fit live. The clearance sweep covers Focus against View and Reload for every integer width 479–960 at heights 305, 320, 338, 374, 390 and 429, default layout and small native jump. Custom positions and device insets need actual tests.

## Reproduce offline

From the project root with Lune 0.11.2, Python 3.14.10, Selene 0.33.0, StyLua 2.7.0 and Rojo 7.7.1.

```powershell
$e = 'docs/evidence/SETTINGS-67'
$s = 'local-work/pending-patches/SETTINGS-67'
$h = 'local-work/pending-patches/HUD-68'
python scripts/studio/release_inventory.py --verify "$e/runtime.json"
git apply --check "$s/settings.patch"
git apply --check "$h/hud.patch"
lune run "$e/settings.luau" docs/evidence/SETTINGS-DETAIL-66
lune run "$e/settings.luau" $s
lune run "$e/lobby.luau"
lune run "$e/lobby.luau" $s
lune run "$e/clearance.luau"
lune run "$e/clearance.luau" $h
foreach ($case in Get-ChildItem tests/*.spec.luau) { lune run $case.FullName }
foreach ($case in Get-Content "$e/offline.txt") { lune run ($case.Substring(5)) }
python tests/test_canonical_workspace.py -q
python tests/test_release_inventory.py -q
selene src tests
stylua --check --output-format Summary src tests
selene $e $s $h
stylua --check $e
rojo build default.project.json --output "$s/validation.rbxm"
```

The three baseline probes intentionally fail until integrated. [Canonical suites](lune.txt) passed 69 of 70. [Offline replay](offline.txt) passed 70 of 70, substituting the three MobileLayout consumers with locally redirected imports. The other 67 ran directly. The adjusted matchAudio fixture only redirects imports. No candidate Rojo integration is implied. Rojo built the unchanged tree as a validation model. Python passed 8 + 2. Project Selene reported 151 warnings, no errors or parse errors. Scoped lint clean, evidence formatting clean. Project StyLua flagged 113 files. The CI luau-lsp analyze --platform=standard file list reports missing Vector3 at WeaponFeel:53 and generic division at :62. No unrelated formatting or type changes.

Menu passed 423 checks. releaseMatch exercised simulated balloting, disconnect, replacement, Dead Harbor → Gridshift, stale votes, three Quick Play rounds, results, receipts, intermission and leave. Those are service tests. No live multiplayer, persistence or replay acceptance.

## Resume in Studio

1. Run the inventory verification above, then `python scripts/studio/sync_studio_mcp.py --identity-only`, `.\Start-VantaRojo.ps1 -Check` and the workspace tests. Require the existing session in Edit and compare the changed paths to Studio before any write. Use only default.project.json. Preserve imported art and other authors' changes.
2. In an isolated Play started for this test, collect desktop 1251×484 and 1920×1080, landscape S22 and 542×374 captures. Record actual safe sizes. Run [inspect.client.luau](inspect.client.luau) through execute_luau on Client at rest, after tab selection and after scroll. It only reads geometry and focus. It has passed lint and has not run in Studio. Keep screenshots containing account names local. Check compact squad, objectives, map and deploy, open name treatment, health plus and bar on one line without a number.
3. From Challenges open Settings, repeat FOV and sensitivity changes, test track endpoints, verify reset isolation on disposable session data, restore initial values, test 100/115/130%, scroll through Controls, B and Backspace to Challenges. Repeat from Play using controller only and pointer separately. Check focus against clipping and hidden ancestors after rebuilds. Stop only this test. Review and apply SETTINGS-67 in Edit, recheck parity and repeat. Next isolate HUD-68 with the same controls, real jump size and simultaneous movement/look. Rebuild and rerun canonical suites after each integration.
4. Performance baseline follows the matched route below. Keep M1-02 physical focus loss, S22, controller, two clients, private saved rejoin, independent ratings and D1 open. No score or release signoff.

## Frame pacing and independent assessment

These are **historical Studio minutes** from [PACE-53](../PACE-53/README.md) and [SURGICAL-61](../SURGICAL-61/README.md). The after run included concurrent work. The repeats used fresh Play. They cannot establish causality or current throughput.

| Prior run | FPS | p95 ms | >50 ms |
| --- | ---: | ---: | ---: |
| PACE final Medium | 58.80 | 19.39 | 0 |
| SURGICAL Medium before | 52.47 | 24.12 | 0 |
| Medium after | 41.57 | 42.88 | 65 |
| Medium fresh | 46.83 | 24.93 | 3 |
| Low fresh | 50.16 | 23.59 | 0 |

Use [MATCH-55 sampler](../MATCH-55/sampler.luau) and [minute inputs](../MATCH-55/inputs.json) for eight repetitions. Fresh solo Dead Harbor Quay, ZERO, ARC-7, Medium, 1251×484, 12.5 s lobby and 2.6 s deployed warmup. Sample 60 living deployed seconds without video. Retrieve CurrentCamera.VFRoute52. Repeat at least three times per variant on the same host. Keep Low and High separate. Record revision, device, preset, graphics level, resolution, free memory, network, players, start, respawns, moving time, frame count, FPS, p50/p95/p99, >33.33 and >50 ms, CPU/GPU and draw calls. Compare like conditions and keep outliers. Use separate captures for movement and MicroProfiler. Check hidden lobby animation work before changing streaming, light or detail budgets. Do not infer GPU savings from callback time.

For each independent tester, record anonymous build and device, successful unaided tasks, retries, blockers, voluntary replay, a gameplay rating and a separate polish rating out of ten with reasons. Report raw ratings and each median. Proposed threshold is both medians at least 9 with multiple independent testers, repeat play and the applicable gates passed. Missing evidence stays open. No numeric score from automated checks.

| Area | Evidence required |
| --- | --- |
| Gameplay · movement, camera, input | Keyboard, controller and simultaneous phone move/look. Count stuck or dropped actions, stance discontinuities, clipping and state loss across FPS/TPS. Repeat MOTION-49 foot contact and PACE edge checks. |
| Gameplay · performance | Matched frame distributions on real desktop and S22, aim for sustained 60 FPS. S22 Medium p95 goal ≤25 ms. Report hitches and thermal drift. 120 menu is aspirational. |
| Gameplay · full loop | Two clients choose modes and maps, vote, rotate, join, finish, return, reconnect and replay without assistance. Record failures and times. |
| Gameplay · accessibility | Controller-only traversal, focus return, 44 px controls, legibility and reduced effects. Include hardware switching and lost focus. |
| Gameplay · progression and regressions | One receipt per eligible match, no duplicate XP, real unlock retained on saved rejoin. Run suites, lint, builds and repeated-round resource checks. |
| Polish · hierarchy and HUD | Timed recognition of objective, map, squad, health, ammo and return path. Count misreads, truncation and collisions against owner references 5 and 9. |
| Polish · feedback and animation | Capture cue onset and duplicate or missing sounds, landing, aim changes and confirmed outcomes. Inspect silhouette, feet and hand alignment in both perspectives. |
| Polish · real maps | Capture the selected arena in play, check landmark recognition, missing assets, streaming stalls and occlusion on Low and Medium. |

Reference criteria draw on the owner's DESIGN-REFERENCES-03 index and original images 5 and 9, [BO6 controls](https://www.callofduty.com/guides/blackops6/training/call-of-duty-guides-black-ops-6-multiplayer-training-controls), [movement](https://www.callofduty.com/guides/blackops6/training/call-of-duty-guides-black-ops-6-multiplayer-training-movement) and [COD Mobile controls](https://blog.activision.com/call-of-duty/2019-10/Getting-a-Grip-on-the-Call-of-Duty-Mobile-Controls.html). No reference art was imported.
