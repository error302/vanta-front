# Practice bot | READY FOR REVIEW

Date: 2026-12-16. Source baseline: `d9ba5a1` on `main`. Implementation commit: `02cc2fc`. Studio Play verified in the existing `vanta front` place `85291622942077` / universe `10787650062`, one Windows client, persisted phone-size viewport 750x381. No new places, uploads, saves, publishes or pushes. Studio returned to Edit.

## What was added
- `src/server/PracticeBot.luau` (9710 bytes): DEV_ONLY server-owned training bot. Moves left and right along `x = -4..24` at `z = -30`, speed 7 studs/s with a small vertical bob. Builds 12 parts with a 100 health billboard bar. Pulses that hit any queryable bot part deal 20 damage; 5 hits destroy it. On zero health it becomes non-queryable, shows `TARGET DOWN / RESETTING`, and respawns after 3 seconds with 100 health. While alive it fires every 1.35 seconds at the nearest living player within 125 studs, with 0.85-stud spread, a line-of-sight raycast, neon tracer/flash parts, and 8 damage per hit (`Humanoid:TakeDamage`). It sets `VFBotHitsTaken` on the player.
- `src/shared/PracticeMath.luau` (526 bytes): pure lane-position and health-clamp helpers.
- `src/server/TrainingSession.luau` (6581 bytes): starts/stops the bot, accepts bot parts as valid Pulse targets, counts hits, and calls `PracticeBot.Hit(20, player, hitPosition)`.
- `tests/practice.spec.luau`: 10 pure checks.
- No character collision or hitbox changes to players. Bot parts are non-colliding; the bot is a training prop, not production enemy AI.

## Checks run
- `lune run tests/bootstrap.spec.luau` -> 22 passed.
- `lune run tests/config.spec.luau` -> 32 passed.
- `lune run tests/controls.spec.luau` -> 20 passed.
- `lune run tests/motion.spec.luau` -> 41 passed.
- `lune run tests/practice.spec.luau` -> 10 passed. Total 125.
- `selene src tests` -> 0 errors, 0 warnings.
- `stylua --check src tests` -> PASS.
- `rojo build default.project.json` -> PASS.
- Studio Edit source byte sizes matched local: `PracticeBot` 9710, `PracticeMath` 526, `TrainingSession` 6581.

## Studio Play evidence
- Spawn: `VF_PracticeBot` existed with 12 children, `VFBotHealth=100`, `VFBotDown=false`, at lane position x=26.08, z=-30. Initial return fire hit the player 15 times (`VFBotHitsTaken=15`) by the first inspection.
- Movement and return fire (2 s server sample): bot X ranged 17.34 to 37.47, tracer parts seen in 4 samples, flash parts in 4 samples, player health fell to 1.26, hits taken increased by 3, bot health stayed 100.
- Player shooting: after `LoadCharacter()` reset health to 100, six Pulse requests were sent through the live `VF_Request` path at the moving bot Torso. Five responses were hits (hit totals 1 through 5); the sixth shot missed after the bot was down. Bot health went 100 to 0 and `VFBotDown=true`; player health was 50.3 from return fire.
- Respawn: after 3.6 s bot health was 100, `VFBotDown=false`, Torso `CanQuery=true` and transparency 0; it moved about 4.98 studs in the next 0.8 s (x 34.04 to 29.06).
- Shifted lane retest after moving the path left for visibility: bot X ranged 17.09 to 24.00 in the sample (`inLane=true`), bot X=22.55 at query, tracer seen in 5 samples, player health fell 66.08 to 53.11, hits taken increased by 2, bot health 100.
- `BotInPlay.jpg` shows the bot and `PRACTICE BOT 100` bar near the centre-right of the training lane. Recording artifact: `wob-13088000070`.
- Stop returned to Edit with no `VF_PracticeBot` in Workspace and `VF_Training` at 126 children (unchanged).

## Limitations / NOT RUN
- DEV_ONLY training feature; no production AI, rewards, progression, damage scoring, or publishing.
- Tested solo in a simulated phone viewport, not a physical phone, controller, multiplayer client, or under network latency.
- Bot weapon feel, damage (8 per hit) and fire rate (1.35 s) are first-pass values and need play tuning. Cover blocking uses a raycast but was not separately asserted in Play.
- No persistence of bot health or player hit count across sessions.
