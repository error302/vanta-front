# LAUNCH-54 | Solo results, damage feedback and release review

READY FOR REVIEW. Branch codex/harbor-gameplay over 7cbbbfe with concurrent edits. The tested runtime is the working tree in release.json. Its fingerprint starts f21714063a5c. The local Git snapshot alone does not contain every dependency. Follow [the DeepSeek handoff](../../DEEPSEEK_LAUNCH_HANDOFF.md) before any release decision.

## What changed

- RelayDisplay mounts SoloDebrief. Full-screen Dead Harbor artwork, elapsed result, objectives, relevant sources of XP, level insignia, current and next XP, honest save state and lobby timer. Passive UI, stacked portrait layout, text scale support and optional 480 ms progress fill. The menu signal closes it immediately. Zero XP includes a first-link tip. Missing, stale or mismatched awards remain pending. Existing ResultProgress validates the server receipt. No change to awards, profile, server clock, PvP scoreboard, settings or gameplay control.
- The old uncommitted solo receipt hookup was isolated in local-work/pending-patches/LAUNCH-54/original-relay.patch. ResultReceipt and ResultProgress remain with the previous author. The new UI expects their working-tree progression flow. The owner of the reward label sizing hunk in HudEvents retains that hunk.
- HudEvents and HurtDirection freeze the received world direction at impact, age the hit by server time and reproject against the current camera heading. No attacker tracking. Added eight math checks. New local Python inventory tool compares normalized source, class, Studio path and project mapping. It never writes Studio, uploads files or captures source text.

## Studio observations

Canonical Windows Studio, universe 10787650062, place 85291622942077, 1251 x 484, Medium, Solo Relay, Dead Harbor, FPS. Start from Edit. Use the native Deploy control. Once the clock is running from the north-facing Quay spawn near X 55 and Z 71 hold W for 2990 ms, release near Z 17 and wait for expiry. Sample relay index, match and XP attribute deltas, result labels and return state during the six-second result window. See observations.json. The a and b suffixes denote result and lobby samples. The shown flag remembers whether a result appeared at any time. The enabled flag is instantaneous. Hit intervals count visible marker transitions, not damage events.

| Capture | What actually happened |
| --- | --- |
| [Before](solo54.jpg) | Peer receipt, one relay, +65 XP and +1 match. Working tree 08a72b28267a with the directional feedback edit. Magenta rectangle next to ARC-7 needs investigation. |
| [Combat](combat54.jpg) | Real Quay engagement on the second typography pass. The white weapon fallback appeared. No AssaultProfile ImageLabel was found in that run. |
| [After](final54.jpg) | Working tree 5227ff7869f7. One link, +35 match and +30 objective XP, +65 total, 65 / 1000, 935 remaining, +1 match. Image loaded. Zero clipped labels. The first lobby sample still had the underlying screen enabled, so an immediate menu listener was added. |
| [Zero links](zero54.jpg) | Final f21714063a5c. Stay at spawn until timeout. +0 XP, guidance shown, 0 / 1000, +1 match. Image loaded, zero clipped labels. Lobby true and debrief disabled at the same sample. |

Both real awards were session-only in Studio. No persistence claim. The one-link capture precedes the final menu-listener edit. Retest one-link return on the final integrated build. Intermediate local captures and manifests are preserved only in local-work/LAUNCH-54. First typography pass was rejected because TextWrapped disabled automatic sizing despite TextFits. The accepted result uses a specified text size and scaling.

Additional isolated checks on the zero-link run used a temporary duplicate UI with synthetic data and a separate client-only hit direction probe. Neither changed server awards. Execute layout-check.luau as a Client script during an owned test. It creates and destroys its own GUI. Six simulated sizes from 320 x 568 to 1920 x 1080, four link counts per size, 24 cases and 354 visible label checks, no overflow. Includes pending, zero, level crossing and close. These are container sizes, not device measurements. For the direction probe set the local hit source 20 studs east, bind a temporary north then east camera for 210 and 230 ms and inspect marker rotations at the same hit stamp. Slot 2 rotated from 93 to 0 degrees. Unbound the view and restored the local attributes. This is a projection test, not network latency evidence.

## Reproduction and limitations

- Rojo 7.7.1. Both canonical preflight commands in the handoff passed. Final Studio mode Edit. Named read-only comparison returned same=16. Run `python scripts/studio/sync_studio_mcp.py --only src/client/FieldHUD.luau --only src/client/ResultReceipt.luau --only src/client/MatchOverlay.luau --only src/client/RelayDisplay.luau --only src/client/DeathReview.luau --only src/shared/ResultProgress.luau --only src/shared/RewardSelection.luau --only src/server/MatchService.luau --only src/server/MenuService.luau --only src/server/HarborRelay.luau --only src/server/ProfileStore.luau --only src/server/TrainingSession.luau --only src/client/SoloDebrief.luau --only src/client/HudEvents.luau --only src/shared/HurtDirection.luau --only src/client/AssaultArt.luau`.
- Lune 0.11.2. Serial lune run per tests/*.spec.luau, 69 passed as listed in lune.txt. Hurt direction 240 checks and peer receipt 330. Python workspace tests 8 and inventory tests 2 passed. Selene 0.33.0 clean on the handoff list plus layout-check.luau.
- Run `python scripts/studio/release_inventory.py --verify docs/evidence/LAUNCH-54/release.json`. The pre-commit inventory had 192 scripts with 129 tracked unchanged, 30 modified, 30 untracked and 3 ignored. Staging a reviewed file changes Git classification only. This comparison cannot prove full Studio parity or asset availability.
- No phone via ADB. No standalone, physical pad, two-player, saved rejoin, actual three-link success, tablet, or new frame-time result. No public or private publication. The last PACE-53 timings do not establish stable 60. Progression and controller release briefs remain open.
- Rollback starts from the reviewed 7cbbbfe hunks only. Preserve concurrent edits. Reapply the original peer RelayDisplay patch after reversing the LAUNCH-54 hookup if reverting this feature. Never reset the shared tree.
