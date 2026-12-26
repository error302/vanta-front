# DH-PLAY-08 · Dead Harbor

**READY FOR REVIEW** · 2026-12-26 · Windows, private Studio, codex/harbor-gameplay, base 86baae4 with inherited edits. Canonical universe 10787650062 and place 85291622942077. No publication, audience change, asset upload or paid operation.

## What to watch

Local recordings stay under `local-work/DH-PLAY-08/` and may contain private account overlays. Keep them private.

- Dead-Harbor-Playtest.mp4 is the final 26.60 s Studio capture with audio. Look at 2.8 s for entry, 6.9 s for the raised ARC and moving support arm, 15–18 s for the Exchange encounter, 26.4 s for the result. H.264 and AAC at 2224 × 864. FFmpeg volumedetect measured mean -27.2 dB and peak -5.0 dB on this recording. No device performance claim.
- Redeploy.mp4 is a separate earlier check. The server forced one death at Sea Wall, the player returned at Breakwater with 100 health. This preceded the last reticle clearance change.
- The final run used Studio virtual keyboard and mouse events and scripted camera steering toward waypoints and visible guards. Movement, ammo, damage, guard AI, timers and capture rules ran in the game. No teleports, damage overrides or objective writes in the win. First attempts included a death short of North Shed. Previous wins took 31.24 and 25.11 s. The last run logged the following.

| Relay | Links | Guard downs | Charge | HP |
| --- | --- | --- | --- | --- |
| Quay | 1 | 0 | 22 | 76.1 |
| Exchange | 2 | 1 | 16 | 87.3 |
| North Shed | 3 | 1 | 16 | 65.4 |

Server result ALL RELAYS ONLINE at 23.6466608 seconds. The visible timer rounded to 23.6 s. A human difficulty assessment remains open.

## Reproduce in the one private place

1. In PowerShell run `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check`. Require the IDs above and Edit. The first dry run had 128 matching scripts. `python scripts/studio/sync_studio_mcp.py` reported 130/130 matching at final Play. Rojo 7.7.1 on localhost port 34872. Play stopped and identity verified again.
2. Open Operators, select NOVA and press Equip. The card previews, Equip changes the selection. Play → Dead Harbor → Deploy. Press V to swap views and use Shift + W. Confirm the visor, sleeve and body, then fire and aim out of tactical sprint. Both first and third person were inspected. Studio reported op_nova on the player, sleeve and suit. Four server-induced deaths after Quay Road produced Breakwater, South Ramp, Sea Wall and West Cut with the selection intact. With reduced motion, confirm no overhead entry. Check stick, touch and mouse cancellation at spawn on physical devices.
3. Solo Relay starts at Quay Road. Hold Quay, cut around the cargo to Exchange, earn one firearm elimination and link North Shed. A six-stud ring shows the active radius. Check that capturing after a down does not repeat elimination text. A new guard entry must be at least the configured safe distance from players. One-life modes still deny re-entry.
4. For the recorded multiplayer probe two temporary Studio-only RecoveryProbe files were used and then restored byte for byte. Private test sources are saved beside the videos. The Studio Edit call was `return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(2, "VF_DeadHarbor08")`. The probe activated both TDM playlists, both map votes and the return controls, checking server attributes and both clients. Result below.

> PASS | two menus | two votes | arena built | both HUDs | tdm active | opposed BREAKWATER / TRANSFER | new placement | respawn DRY DOCK | both menus

The server forced health to zero once. This covered placement and return, before final solo camera, marker and streaming tweaks. It did not test a player-scored elimination, full TDM round, internet latency or peer voice. Next use two human players, vote Dead Harbor TDM, check a scored elimination, respawn, return and rematch, then confirm bidirectional voice with two eligible accounts. Cross-server matchmaking remains disabled.

## Verification and limits

- `python tests/test_canonical_workspace.py -v` passed 7/7. PowerShell `Get-ChildItem tests -Filter *.spec.luau | ForEach-Object { lune run $_.FullName }` passed 39/39 using Lune 0.11.2. See local suite.txt. HarborArrivals checks 12 entries, nine-stud exits, capture clearance and safety priorities. The adapter checks delayed safe revive and quiescence. Duel checks solo return and one-life rules.
- `selene $paths` (0.33.0) on all 25 files in build.csv returned zero errors, warnings and parse errors. `stylua --check` (2.7.0) passed for those files except MenuService and TrainingView, omitted to avoid formatting unrelated work. Combined working tree tested. No clean checkout or physical phone/controller signoff.
- Observed EnableDefaultVoice true, Audio API enabled, capacity 60, local voice eligibility true and AudioDeviceInput present. No peer conversation tested. Studio rejected profile access with StudioAccessToApisNotAllowed (502). Selection across sessions remains unverified. No service settings changed.
- The prior lobby could show the human preview while the field used the cyber rig. ZERO and NOVA use the field presentation now. ContentProvider failed for ZERO image IDs 136574955705992, 129171422842018, 78553299707519 and 140698771652237. Retain the source imports. Human texture delivery and the locked ECHO preview are unresolved. Pre-existing 203785492 type warnings and restricted EditableImage access remain. Do not treat the field fallback as texture clearance.
- Reviewed the two supplied Threads videos visually. Their audio could not be verified. ElevenLabs was unavailable in this session. Built-in clips provide temporary cues. Registered original audio and listening tests on real speakers are still needed.

## Source and rollback

build.csv gives LF-normalized SHA-256 values for each changed source and test before and after. The initial worktree already included uncommitted edits. Only isolated changes are staged. Five files with overlapping work are live on disk and preserved in integration.patch. Do not reapply this patch here. `git apply --check --reverse docs/evidence/DH-PLAY-08/integration.patch` verifies it against the tested files. It requires the listed pre-run versions to reapply elsewhere. Keep local-work/DH-PLAY-08/before and baseline-status.txt. The commit alone does not reproduce this combined tree.

Rollback point is 86baae4 plus the pre-run files. Stop Play, verify there are no further edits against build.csv, reverse only this integration patch and the isolated source changes, preserving all other edits. Recheck Rojo and identity. Never reset the worktree or open another place.
