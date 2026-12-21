# PLAY-05 Deliverable A — Quay / NOVA alone (2026-12-21, local only)

Branch `codex/harbor-gameplay`, checkpoint `4798ecf9b983be9a64edf1616a4b35b422c6e0b3` (`4798ecf`), build tag `Response16`.

This commit changes **only** the Quay encounter (`op_nova`). KIFARU (Exchange) and ECHO (North Shed) stay on the legacy sine lane (`encounter = false`) until Deliverable B, so this slice can be reviewed before the behavior is expanded to the rest of the round.

## Before / after timings

Baseline numbers are real Studio Play runs on `places/DeadHarbor-Response13.rbxl` recorded in [`BASELINE.md`](BASELINE.md) (keyboard/mouse, 873x484 desktop, default ARC-7). After numbers are **headless simulations** of the production adapter (`src/server/HarborOpponents.luau`) and brain (`src/shared/HarborEncounter.luau`) at a fixed 60 Hz tick, with a mock raycast driven by the authored harbor geometry (`HarborPatrol.segmentClear` against `DeadHarbor` cargo, crates and bay columns). They are not Studio runs; see "Blocked" below. Reproduce with `lune run tests/HarborOpponentsAdapter.spec.luau`.

| Scenario | Before (Studio, Response13) | After (headless, Response16) |
|---|---|---|
| Spawn protection | 4 s grace; first hits right after grace | 4 s grace; 0 damage in grace in every scenario |
| AFK at spawn `(55, 71)` | Isolated 7-damage hits every ~1.35–2.05 s from ~49 studs (fixed sine lane); health 88 → 5.3 over ~36 s; no telegraph, burst, cover or reposition | First shot 5.10 s (4 s grace + 1.2 s warmup overlapping + 0.55 s turn/telegraph); 2-shot burst (0.20 s design interval, 0.25 s at 60 Hz ticks); 6 hits / 42 damage by 36 s (health 58); each burst followed by pause and relocation |
| Direct rush `(55, 71) → (55, 17)` | `Shift+W` sprint 24 studs/s: reached pad ~2.2 s, 2 s hold → Quay captured ~4.7 s; health 88 → 67 → 46 → 34 (54 damage). Scripted 14 studs/s walk reached Quay in 3.70 s at health 39 | Sprint 24 studs/s: enters 6-stud radius 2.02 s, capture 4.02 s, first damaging shot 4.70 s, **0 damage events before capture**. If the player keeps standing on the pad: 5 hits / 35 damage by 10 s |
| Holding Quay pad `(55, 17)` | Isolated chip damage with no pause; ignoring the bot was faster than fighting it | 6 hits / 42 damage by 16 s (health 58), 2 punishable pauses, first pause 4.95 s after the opening burst (1.6 s pause + relocation + 0.55 s telegraph) |
| Breaking line of sight | No cover/sight logic; hits continue through cargo while in range | 1 hit before moving behind the `(38, 39)` cargo; 0 hits in the next 8 s while behind cover (2.4 s search of last seen waypoint, then fallback disengage) |

Deviation from the review target: first damage lands at 4.70 s (rush) to 5.10 s (AFK) rather than inside 3–5 s. The 4 s spawn grace is preserved, so damage cannot begin earlier; NOVA is on its authored Quay route and visible from spawn from the first second. The direct rush still captures Quay at ~4.0 s before first damage because the 4 s grace overlaps the ~4 s sprint+hold. That is recorded honestly for Deliverable B and the owner review; the timer, hold, radius, grace and 7-damage tuning were not changed to force an earlier hit.

## What changed for Quay

- `src/shared/HarborEncounter.luau` (new): pure deterministic solo encounter brain, no Roblox services. States: `warmup` (1.2 s, no fire) → `patrol` on the authored route → `telegraph` (0.55 s, turn rate 2.4 rad/s, aim tolerance 0.18 rad) → `burst` (2 shots, 0.20 s apart, 7 damage) → `pause` (1.6 s, no fire) → `reposition` (farthest route waypoint from the player, max 2.6 s) → re-telegraph if still visible. Lost sight during telegraph/burst/pause → `search` (2.4 s moving to the waypoint nearest the last seen position, scanning 1.5 rad/s) → `disengage` (fallback link + 0.9 s hold) → `patrol`. Movement only follows authored route edges or the fallback link; segment invariant `segFrom`/`segTo`; no per-frame world scans. `cancel()` for death/PvP suspension. Deterministic LCG jitter within ±1.5 / ±1.15 / ±1.5. Tuning: notice range 52, health 100, revive 9 s, grace 4 s, safe revive radius 12 studs.
- `src/shared/HarborPatrol.luau`: added authored `route`, `fallback`, `center`, `patrolSpeed`, `repositionSpeed`, `noticeRange` and `encounter` to the three lanes plus pure geometry helpers (`routeLength`, `routePosition`, `obstacles`, `segmentClear`, `routeClear`). Quay route is an 8-point octagon around `(55, 17)` (radius ~8.2 studs, outside the 6-stud capture radius); fallback `(55, 4)`. Legacy `patrol.position(i, t)` and the original lane fields are untouched for comparison.
- `src/shared/DeadHarbor.luau`: added `bays` as the single source of truth for the four roofed bays.
- `src/server/HarborLayout.luau`: bay builder now loops over `DeadHarbor.bays`; baked map counts unchanged (16 Columns / 4 Roofs / 4 Fences / 4 Quay).
- `src/server/HarborOpponents.luau`: now an adapter around the brain for lanes with `encounter = true`; deprecated sine `legacyEngage` remains only for KIFARU/ECHO until Deliverable B. Server-owned target volumes, health and `IsTarget`/`Hit` interfaces are preserved (same `Torso`/`Legs`/`Head` parts, `VFBotHealth`, `VFBotDown`, `VFOperator`, `VFFired`, `VFPingPosition`, `VFPingUntil`, reused tracer part). Highlights:
  - Spawn grace is keyed by character (4 s) and restarts on respawn or on a clean solo resume after PvP.
  - Round start spawns on the authored route start when it is at least 12 studs from every live deployed player; otherwise, and on every revive after being downed, the farthest authored route/fallback point at least 12 studs from all live deployed players is used (waits if none exists). No bot fires during `warmup`.
  - Line of sight requires range, `FieldKit.blocked` (smoke), and a `workspace:Raycast` filtered to the proxy folder that hits the victim's character. Fire only applies damage when that same ray hits the victim's character; jitter is applied before the ray.
  - Attacker cap: only one brain-driven bot may be in `telegraph`/`burst` at a time; others hold their position until the slot frees.
  - Radar ping: every shot sets `VFPingPosition`, `VFFired`, and `VFPingUntil = now + 1.25` on the proxy; the tracer fades after 0.09 s.
  - PvP/round-end suspension (`VFPvP`, `RelayDeadline <= 0`, `RelayIndex == 0`): every proxy is set to 0 health / `VFBotDown`, `CanQuery = false`, tracer hidden, ping/fire attributes cleared, brain cancelled, grace and pending state cleared. Removing the extra player restores a clean solo round with fresh revive delays, grace and warmup.
  - Downed `Hit` increments `VFPracticeDowns` on the player's character once and revives after 9 s; hits are rejected unless the player has `VFDeployReady == "DeadHarbor"` (Practice cannot damage solo bots).
  - DEV_ONLY decision ring (48 entries) is published to `ReplicatedStorage.VFEncounterLog` only when `RunService:IsStudio() and game.PlaceId == 0`; cleared on `Stop()`.
- `tests/HarborEncounter.spec.luau` (new): 9 brain scenarios — warmup/telegraph/two-shot burst/pause/reposition timing; bounded turn / no instant 180° pivot; lost-sight search → disengage → patrol with no shots; reacquire during search; death; attacker cap; notice range; reposition choice by player lane; determinism; 45 s mixed walk staying on authored path within speed budget.
- `tests/HarborOpponents.spec.luau`: extended to verify all three authored routes, fallback links, pad clearance, the `encounter` flags and an optional baked-solid sweep against `$tag`.
- `tests/HarborOpponentsAdapter.spec.luau` (new): headless adapter spec using a lightweight Instance/workspace mock and the real source file. Covers 4 s grace, warmup silence, telegraph, 2-shot burst, pause, 1.25 s ping attributes, cover and smoke blocking fire, down incrementing `VFPracticeDowns` once, safe revive ≥ 12 studs on an authored point and no fire while materializing, Practice rejection, PvP quiesce (health, ping, tracer, queryable volumes), clean 2 → 1 solo resume with fresh grace, relay timeout, DEV log gating, and the Quay rush/AFK/hold/evade timings printed above.

## Preserved unchanged

- Solo relay rules: 90 s timer, 3 pads, 2 s holds, 6-stud radius, 6 s result reset (no change to `HarborRelay.luau`).
- TDM: 50 points, 480 s, 3 s countdown, 4 s results.
- ADR-022 self-returning weapon motion and `WeaponFeel.NextPulse`; scorestreak tiers Sweep 300 / Blackout 550 / Resupply 850; 1.25 s unsuppressed radar ping and suppressed-ping behavior (no weapon/field-kit code touched).
- No new input, camera or remote stacks; no duplicate `VantaShared`/`VantaClient`/`VantaServer` folders.

## Verification (Response16)

Full transcript: [`logs/Response16-gates.txt`](logs/Response16-gates.txt).

- `rojo build default.project.json -o places/Response16.rbxl` — OK.
- `lune run tests/BuildHarbor.luau Response16` — 1293 inert details, 64 map objects; SHA-256 `31F2A7AB1BA0AF109BB30CFD7E5F9EB9BA5CF3A2857C42D0E888C99CC57BBAF1`.
- All `tests/*.spec.luau` (29) pass without a tag and with baked `Response16`; `RelayTraversal` checked 56 baked solids; `HarborMap` reports Quay 54/54, Exchange 126/82, North Shed 181/55.
- `selene src tests/TrialArsenal.spec.luau tests/ResponseDuel.studio.luau` — 0 errors, 0 warnings, 0 parse errors.
- `stylua --check` on all changed/new Luau files — exit 0.
- `git diff --check` — exit 0 (only Git LF→CRLF informational warnings).

## Blocked / not run

- Studio Play verification of this build (real menu Deploy, rush/fight runs, 60–90 s clip with audio, fresh-tester observation, two-client TDM join/leave during capture, physical gamepad/S22): `BLOCKED — awaiting owner Studio session`. No Studio Play session was available for Response16; all after timings above are headless.
- Deliverable B items (Exchange lane-commit relocation, North Shed flank/recovery window and completion cue/result legibility, all-lane brain flip, 1 → 2 → 1 deployment across capture/combat/results): in progress after this commit.
