# VANTA FRONT · movement, stance and item delivery

**READY FOR REVIEW** · 28 December 2026 · canonical place 85291622942077, universe 10787650062. Studio solo on Windows. Team Create and the existing Rojo link remained in place. No place published or restored, no additional experience. The published-only history request returned HTTP 200 with an empty version list. That result did not establish the public build's contents.

The [scoped checkpoint](checkpoint.zip) contains the exact incremental changes.diff for the mixed baseline. The source and shared project records remain in the working tree to preserve pre-existing edits. Screenshots, clips and the extracted diff are local evidence in this checkout. Only this ticket's text, traces and compressed patch belong to the checkpoint commit.

## Inspect the game

| Subject | Before | After |
|---|---|---|
| Signal Sweep, same short desktop viewport | [15](15-rewards.jpg) | [71](71-sweep.jpg) |
| Relay Drone, same viewport | [16](16-drone.jpg) | [72](72-relay.jpg) |
| Moving, aiming and changing stance | [baseline](baseline-keyboard.mp4) | [corrected](after-keyboard.mp4) |
| Rig motion | | [side view](side-view.mp4) · [frames](gait.jpg) |

The recordings are silent excerpts of Studio capture. The side view uses a temporary diagnostic camera in Play. Its angle is independent of the normal view. The later frames in the full diagnostic recording encounter scenery. The first two clips use the actual gameplay camera. [Baseline trace](Baseline-trace.json) and [corrected trace](After-trace.json) retain the per-frame data. The original recordings are retained locally under `local-work/TACTICAL-ART-27/internal-checks`.

### Movement

Repro in Solo Dead Harbor used Studio VirtualInput keyboard and mouse events through the actual game. W → W+D → W → S, then W with aim and primary action held, C down, tap P, release C, tap P to stand. V to switch perspective, repeat while moving, reload, Shift+S and repeat from stationary. These are engine-dispatched events. No physical key travel, latency or physical controller was measured.

- A fresh W step and full reversal retain native response. The diagonal change went from an immediate (0.71, −0.71) to (0.52, −0.86), (0.66, −0.75), then (0.69, −0.72). Movement speed and input mappings are unchanged. The existing input owner smooths grounded keyboard turns only.
- Before, the camera rose 0.61 studs in first person and 0.59 in third person immediately after the request to go prone from crouch. The matching six-frame windows after the fix started at 4.09 and 3.99 and peaked at 4.08 and 3.98. Both views remained responsive while aiming and expending the magazine. [Four final moving cycles](mixed-final.txt) alternated W and S in FPS and TPS with aim held, primary pressed during descent and a reload between cycles. All four reported Crouch → Prone → Focus, standing hip recovery and decreasing ammunition. The server retains stance authority. The camera accounts for physical hip displacement.
- ZERO's stride phase now advances in crawl. Weight stays on the bent legs at prone entry. The side capture showed alternating legs, a forward sprint carry and a continuous prone transition. A single angle does not establish zero foot slip, perfect arm clearance on all items, ECHO playback or observer replication. The [next stress pass](stress.txt) exposed a second failure. After the dive the character sometimes reported air during a flat-floor descent and cleared prone. In ten stationary entries the first build [kept 6](support-before.txt). The server now checks the actual floor only during a short already-accepted descent if native support disappears. It kept [10/10](support-after.txt) including transient air readings. The window does not change eligibility to start a new action.
- [Regression clip](stance-regression.mp4) and [final retest](stance-final.mp4) show the same crouch, view switch, prone, view switch, stand, jump, dive, prone and Z sequence. [Final trace](stress-final.txt) shows hip 1.59 through V during crouch, 0.35 through V during prone, jump to Airborne and back, Dive, Prone, Roll, Idle. A separate [W + Space mantle](mantle.txt) used the existing Landing at X 68, Z 45. The test placed the player at the approach in private Play. Root Y moved from 3.6 to 7.1 and anchoring cleared. The [post-check frame](80-ledge.jpg) does not show the climb. The transition evidence is the logged server attributes and height.
- In private Play only, place temporary solid beams across the spawn lane near Z 62 and 50 with undersides 4.19 and 2.82 studs above the floor. Start at Z 71, hold W in crouch, release C under beam one, go prone and advance under beam two, try to stand, walk out. [Before](roof-before.txt) the player stalled near Z 66.6 even in prone. [After](roof-after.txt) standing was blocked at Z 62.41 and 50.16. Once clear the avatar recovered standing height 2.59 at Z 32.51. Temporary geometry ended with Play.
- A forced solo respawn after prone recovered 100 health, hip 2.59 and standard movement. [Lobby return](mobile.txt) cleared the height/offset and redeployment worked. [Touch follow-up](touch-followup.txt) records native control events at 807×429 and 429×835, hold LOW for 520 ms, move 35 px downward from the original point, release, then tap to stand. Both views passed. Thumb drags advanced 8.30 and 6.75 studs and stopped on release. Earlier landscape attempt returned Idle. Rechecking the contact delta with a fixed start point reproduced a reliable transition. Some separate MCP calls restored the previous scriptable camera, so camera acceptance uses the uninterrupted keyboard trace. [Retest on the final build](touch-final.txt). No physical multitouch test.
- Studio saw zero connected gamepads and rejected virtual ButtonB as a CoreGUI binding. The mapping assertions cover ButtonB and DPadDown. Physical-pad behavior remains open.

Trace arrays are seconds, frame ms, keys, state, walk speed, move X/Z, velocity X/Z, root Y, camera Y relative to root, camera distance, hip height, floor, health, aim attribute, root X/Z, camera type, magazine, camera offset Y and mouse 2 held. Add root Y to relative camera Y to reproduce the camera figures.

### Rewards and equipment

[Desktop loadout](R41-loadout.jpg) · [Signal](R42-desk.jpg) · [Relay](R43-desk.jpg) · [Shield](R44-desk.jpg) · [ready](R45-ready.jpg) · [active](R46-active.jpg) · [after expiry](R68-used.jpg) · [Harbor](R47-harbor.jpg)

[Compact kit](R48-wide-loadout.jpg) · [landscape selection](R50-wide.jpg) · [portrait selection](R60-phone.jpg) · [portrait ready](R62-phone-ready.jpg) · [portrait active](R63-phone-active.jpg) · [landscape active](R64-wide-active.jpg)

The five authorized Image assets appear through HudArt in the real kit, reward menu and match UI. List selection keeps the operator visible. Wider desktop includes a 212 px detail render. The phone uses the same identities in 45–50 px rows. Controls, item IDs, score thresholds of 300, 550 and 850, and slot state logic remain unchanged. The Relay perk is a separate perk, not the Relay Drone reward.

[Desktop](art-desktop.txt) and [emulator](art-phone.txt) record GUI ImageLabel.IsLoaded, positions, widths, activation and return to Edit. We also checked the [first compact pass](48-wide-loadout.jpg) at 15.96 px. The final compact rows use 19.32 px, phone reward timers use about 24 px, throwables 26–31 px, desktop kit 33.5 px and desktop HUD rewards 36.6 px. Small art conveys silhouette and color. Fine material detail and the distinction of Smoke without a label still need owner assessment on a real phone.

A temporary solo-only server fixture assigned 850 points. Normal 4/5/6 events on desktop and native taps on the phone produced three server tier timestamps and ACTIVE labels. The expired compact indicators hide after their brief feedback period. This run does not establish earning 850 organically, progression persistence or public server availability. No account currency or products were granted.

### Art and audio

The Dead Harbor and lobby grades use warmer sun, ambient and shadow settings. No live high-poly geometry was added. In `local-work/TACTICAL-ART-27`, `arc_finish.py` rendered the existing fictional ARC-7 art using Blender 5.3 Cycles. `ARC-7-amber.blend` and its PNG are an offline look study with 288,338 evaluated triangles versus 32,850 originally, using the packed Amber Porcelain color and roughness maps. It is stylized and unsuitable as-is for mobile geometry. The original source is intact.

Four original Higgsfield sound effects for selection, reward confirmation, stance and crawl were generated and auditioned locally. See `higgsfield-sfx.json` and the audition WAVs there. 1.4 existing credits used out of 3 approved. No new spending and no audio uploaded, mixed into gameplay or represented as live. The crawl texture needs a mix check. The asset register records image IDs and local file hashes.

## Performance and verification

Matched Solo Dead Harbor input sequence, W, C, P, release, return, V, S and C. Each 7.7–8.1 second window used the Custom camera, from the same spawn. The figures describe this Windows Studio session. They do not estimate sustained device performance. The small-window samples predate the final compact icon adjustment. Both timing sets precede the final server support check. There is no controlled comparison with earlier agents' results.

| Studio viewport | Preset | Frames | Mean FPS | p95 frame ms |
|---|---|---:|---:|---:|
| 1251 × 484 | [Low](walk-Low.txt) | 366 | 47.4 | 24.3 |
| 1251 × 484 | [High](walk-High.txt) | 343 | 44.4 | 25.8 |
| 1919 × 1079 | [Low](hd-Low.txt) | 118 | 14.7 | 88.0 |
| 1919 × 1079 | [High](hd-High.txt) | 138 | 17.3 | 76.1 |

**Performance remains blocked.** The large window ran poorly even on Low. High scoring better in these short samples is a reason to repeat under controlled load. In a separate [temporary profile](frame-cost.txt) the Low sample measured 16.3 FPS, 14.4 without bloom, 14.8 with bloom and shadows disabled, 18.5 without shadows alone and 17.2 after restoration. The small differences gave no reliable basis for a permanent downgrade. Early samples with MCP restoring a scriptable camera were excluded. Next collect a longer hardware frame trace at fixed graphics quality and compare render, UI and scripting times at the same resolution.

- Base `73390b4` on `codex/harbor-gameplay` was already extensively modified. The [baseline](baseline-manifest.json) and [final](tested-manifest.json) hashes cover 144 mapped Luau files and 49 specs using LF-normalized SHA-256. Mixed build `11f4976572cd0e8b` → `39f8173791f0a3e0`. [Incremental patch](changes.diff) covers 11 runtime and three test files only. Use `git apply --reverse --check docs/evidence/MOVEMENT-STANCE-27/changes.diff` before any rollback. Do not reset the checkout. The change record preserves previous work in those same files.
- From the workspace run `Get-ChildItem tests -Filter '*.spec.luau' | Sort-Object Name | ForEach-Object { lune run $_.FullName }`. [Baseline](baseline-tests.txt) and [final](tests-final.txt) 49/49. [Compile](compile.txt) used Lune luau.load on each source. [Selene](selene.txt) checked all changed paths with the Roblox library, zero errors or warnings. `python tests/test_canonical_workspace.py -v` [7 tests](canonical-tests.txt). Both existing ZERO manifest scripts passed. No manifest regenerated.
- [Studio](parity.txt) was checked with `python scripts/studio/sync_studio_mcp.py --identity-only`, `.\Start-VantaRojo.ps1 -Check`, and the no-write `python scripts/studio/sync_studio_mcp.py`. The source was already in sync through Rojo. Solo returned to Edit. Team Create can autosave edits. The five image submissions were the only approved Roblox uploads.
- [RECOVERY-16](../RECOVERY-16/README.md) records a two-client failure with Windows error 1455 and graphics memory exhaustion. At this checkpoint Windows had 6,197 MiB available and about 6.6 GiB commit headroom with one Studio process already committing 4.1 GiB. No additional server/client processes were launched in that margin. Next run the existing two-client `VF_Recovery03` StudioTestService fixture with sufficient memory, then check actual human voice, party/invite, profile reload, natural progression, physical pad and touch. The account voice label alone does not test peer audio. Store remains closed. No ECHO upload, animation import, SKU or monetization changes.
