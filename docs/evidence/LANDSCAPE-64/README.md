# LANDSCAPE-64 and HUD-68 • 31 December 2026

**READY FOR REVIEW on disk. BLOCKED for release.** Branch codex/harbor-gameplay, starting tree 786506e2b2cf over 513b998. Peer QA commits c501e5d and 56b1f15 arrived during the work. Final [disk inventory](verified.json) 90bbe305fe83 covers 197 runtime scripts, including 31 untracked and 3 ignored. This is a local snapshot, not a deployable Git checkout or a Studio parity certificate. [Exact scope](paths.txt) includes 27 runtime files, 8 tests and one art generator. Two menu files also contain settings and phone changes from other work. Preserve them.

## What changed

- Landscape HUD uses a shared scale and safe-area policy for radar, event text, relay, clock, compass, health and ammo. Separate stable overlays from frequently changing information. Preserve the sight, health plus, native jump and joystick, bindings and touch target size. HUD-68 integrated from the reviewed patch. At 542×374 the View and Focus intersection of 2.24 px became a 3 px gap. The modeled default Focus versus View/Reload sweep fell from 456 overlaps to 0 across 5,784 pairs. No physical touch or custom layout guarantee.
- Opening uses the existing branded GameIcon with Fit and the existing Dead Harbor photograph. The title moves subtly and respects reduced motion. The rail follows replication, menu and profile readiness and releases on lobby readiness. Optional art never gates the lobby. A successful Studio start reported 3.49 s and logo ready. The working thumbnail is 150×150. Higher resolution remains desirable if an approved replacement is supplied.
- Six original mode crests share one packed source and cached gradients. TDM, Hardpoint Relay, Domination, Kill Confirmed, Search & Destroy and the existing last-standing Free for All use the same identity across menu, ballot, deployment, countdown and results. Preserve the [3DWorkbench credit](../FEEL-45/CREDITS.md) for the modified replay profile. The final always-visible HUD uses a lightweight silhouette after the 60-row profile doubled UI calls. Rebuild art locally with Node 24+ and `node scripts/art/mode_crests.mjs`. Keep [art preview](crests.png) separate from Studio captures.
- Same-server Quick Play stores six stable profile bits. Empty selection disables search. The server intersects selected modes, checks present party members, favors least recently played modes, offers two maps plus Random and resolves votes at a server deadline. A server admission ID, matching deck, character spawn marker, limited preloads and roster acknowledgments gate a shared seven-second start. Missing clients time out after 30 seconds. The existing result receipts drive the transition to another ballot. Leave is scoped to the displayed vote. A stale cancellation and lobby return originally removed players from their next vote. The new regression failed before correction, then passed all three rounds. Clear also leaves a route to Select All. Same-place solo practice and exploration remain separate. No cross-server queue, separate private match builder or reconnect reservation was added.
- Practice keeps collision and traversal geometry persistent. Only the 327 known anchored, noncolliding, nonquerying, nontouching cladding parts can leave replication while Foundry is idle. Unknown or mixed geometry stays. The last exit starts a ten-second grace period. Preserve structural shadows and trim small details. Distance fade for local spill lights leaves solids unchanged. Existing lighting, VF_QuayDetail and native visibility/streaming remain in use. No camera-driven collision removal. Existing outdoor wind and menu cues use fades and layering. No new mesh, PBR pack, generator charges, upload, publication or change to ownership.

### Asset receipt

The replay profile uses [Sci-Fi Rifle Concept](https://sketchfab.com/3d-models/sci-fi-rifle-concept-c1bcecfe842a4195bb8be5727f9cac36) by 3DWorkbench under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), lit in Blender with Poly Haven's [Aristea Wreck Pure Sky](https://polyhaven.com/a/aristea_wreck_puresky) (CC0). The existing orthographic render was resampled and encoded as gradient strips. No endorsement implied. Carry the credit into the released player credits. The generator requires the existing local FEEL-45 input src/client/AssaultPixels.luau, which is outside this checkpoint. Runtime consumes the packed result.

## Actual Studio evidence

Canonical universe 10787650062 and place 85291622942077 only. JPEGs stay local in this directory to avoid committing player identity. Studio captures can be scaled relative to the logical viewport. These images precede the last HUD cost and button clearance edits and the final vote callback changes.

| View | Before | After |
| --- | --- | --- |
| Opening, warm replay of the actual LocalScript in Play | [Title](startupBase64.jpg) | [Logo](logoFinal64.jpg) |
| Laptop landscape | [Before](laptopBase64.jpg) | [After](laptopCheck64.jpg) |
| Desktop landscape | [Before](hdBase64.jpg) | [After](hdCheck64.jpg) |
| Tablet emulation | [Before](tabletBase64.jpg) | [After](tabletCheck64.jpg) |
| Galaxy S22 Ultra landscape emulation | [Before](phoneBase64.jpg) | [After](phoneLive64.jpg) |
| High graphics, earlier build | [Scene](sceneBefore64.jpg) | [HUD with costly profile](hudFinal64.jpg) |

Desktop clicks selected TDM, Relay and Domination, [mask 7](hdFilter64.jpg). [Vote](hdVote64.jpg) showed one player waiting, Random recorded one vote and Backspace cleared the queue with the filter retained. No synthetic second player. [Foundry](practiceLiveShot64.jpg) and [third person](practiceTPS64.jpg) were captured in Play. The opening screenshots are warm replays, not camera captures from cold launches. Intermediate draft and failed captures are not acceptance images.

## Performance and collision

[Transcribed measurements](measurements.json) include frame percentiles, memory, draw calls and separate MicroProfiler readings. Raw trace export was interrupted. Ryzen 7 5800U integrated Radeon laptop, 60 Hz, Roblox Automatic, Vanta High, logical 1251×484, Dead Harbor, 32 active seconds. Four loops of W 1.6 s, D 1.4 s, S 1.6 s, A 1.4 s, rest 0.8 s, V and rest 0.5 s. Each result is a single sample.

| Revision | FPS | p95 ms | p99 ms | UI calls | Over 50 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Initial | 43.92 | 28.23 | 33.52 | 48.24 | 0 |
| HUD | 44.98 | 26.32 | 34.41 | 50.45 | 0 |
| First rendering run under load | 39.98 | 39.26 | 46.50 | 51.34 | 5 |
| Last measured build, before cheaper HUD | 45.95 | 23.37 | 34.86 | 109.27 | 0 |

No sustained 60 or 120 FPS result. p99 worsened slightly. The final silhouette removed the always-on 60-row rendering path, but no final frame measurement is available. Memory snapshots of 2828, 2585 and 2618 MB do not establish a sustained reduction. MicroProfiler scopes overlap. The native occlusion query was visible in samples. No independent frustum or occlusion savings established. Streaming enabled at minimum 64 and target 1024. Anchored solids held at 128 with zero mesh colliders in the audit. Shadow casters went from 505 to 178 while practice was idle. Practice went from 513 to 186 parts with all 63 solids retained and back to 513 parts on entry. A 610-sample root probe covered 124.7 studs across both views without a missing floor or a solid crossing. It observed crouch, slide, prone, walking, tactical and airborne states. This cannot certify limbs, crawling contacts, mantles, ragdolls, doors, stairs, every map, fast turns or rig weights.

## Regression record

[71 passing runs](lune.txt), [Selene clean](lint.txt), [21 StyLua differences](format.txt). Avoid sweeping formatting of shared files. The dedicated landscape invocation skips legacy portrait scenarios. The existing combined test received the HUD-68 formula updates only. Keyboard and controller links use a Lune fixture in tests/quickPlay.spec.luau at four landscape sizes. The releaseMatch simulation runs the production server services against in-memory profiles and shortened clocks. It covers three consecutive allowed modes, receipts, stale votes and loads, disjoint filters, waiting party, cancellation and timeout. It is not a live multiplayer or persistent DataStore test.

```powershell
$e = "docs/evidence/LANDSCAPE-64"
python scripts/studio/release_inventory.py --verify "$e/verified.json"
python tests/test_canonical_workspace.py -q
python tests/test_release_inventory.py -q
foreach ($case in Get-ChildItem tests/*.spec.luau) {
    if ($case.Name -match 'portrait') { continue }
    if ($case.Name -eq 'mobileLayout.spec.luau') { lune run $case.FullName landscape }
    else { lune run $case.FullName }
    if ($LASTEXITCODE) { throw $case.Name }
}
lune run docs/evidence/SETTINGS-67/clearance.luau
$files = Get-Content "$e/paths.txt" | Where-Object { $_ -like '*.luau' }
selene --display-style quiet @files
stylua --check --output-format Summary @files
rojo build default.project.json --output local-work/pending-patches/LANDSCAPE-64/validation.rbxm
```

Both Python suites passed (8 + 2). Rojo 7.7.1 validation model built. Local rollback under local-work/pending-patches/LANDSCAPE-64. Both integration.patch and its overlapping hud-final.patch subset passed git apply --reverse --check separately. Use only the reviewed hunks of one after checking for intervening edits. Do not restore whole source files. Seventeen paths already differed from the index before this work. Never stage the entire working tree.

## Next safe test

1. Studio returned to Home. Identity-only check refused sync and Rojo still reported localhost:34872 targeting the canonical place. When free, reopen only the existing place in Edit. Run the inventory command above, `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check`. Check source equality before any write. Against SETTINGS-67/runtime.json the expected changes are KitDisplay, MobileLayout, TrainingTouch, Screens, QuickPlay and MenuService. The three HUD files matched in Edit before the place closed. The latest ballot guard and controller links are disk-only. SETTINGS-67/settings.patch still passes apply check and remains separate. Do not reapply HUD-68.
2. Repeat the High route with the [existing client sampler](../MATCH-55/sampler.luau) at 32 s for comparison, then repeat at 60 s with MicroProfiler captures and memory before and after. Capture UI calls, both perspectives, Foundry entry and exit after ten seconds, quick turns, spawn floors, crawl, jump, slide, mantle and contacts. Confirm a true cold startup and touch layout in landscape. Resolve any new console errors. Check the previously observed asset type warning for 203785492 and session-only Studio profile access.
3. On a host with enough virtual memory for Studio server and two clients, repeat three real rounds with party, timeout, simultaneous leave, live join, reconnect, controller-only settings and loadout access, XP, persisted rejoin and no manual redeploy. PACE-56 previously exhausted virtual memory. Do not count the service simulation as that run. Verify Free for All individual results against the existing team-oriented presentation.
4. ADB listed no device. Test the same authorized build on the physical S22 and higher-refresh desktop, recording graphics, load time, memory, frame percentiles and thermal stability. No benchmark rating or launch clearance yet. Further map material, mesh LOD and audio work depends on measured budgets and cleared assets.

References used for the design and verification include [Quick Play](https://www.callofduty.com/guides/blackops6/getting-started/call-of-duty-guides-black-ops-6-multiplayer-guide-cod-101-read-this-first), [map voting](https://www.callofduty.com/guides/blackops6/training/call-of-duty-guides-black-ops-6-multiplayer-how-to-play), [mode hierarchy](https://www.callofduty.com/blog/2024/10/call-of-duty-black-ops-6-launch-comms-multiplayer-modes-maps-operators-intel), [loading](https://create.roblox.com/docs/players/loading-screens), [rendering](https://create.roblox.com/docs/performance-optimization/improve), [streaming](https://create.roblox.com/docs/workspace/streaming), [collision](https://create.roblox.com/docs/workspace/collisions), [Stats](https://create.roblox.com/docs/reference/engine/classes/Stats) and [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler).
