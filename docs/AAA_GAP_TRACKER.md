# VANTA FRONT AAA gap tracker

Living plan for closing the gap between the current build and the owner's quality references:
FRONTLINES (Roblox) for readability and production values, Call of Duty: Warzone for movement
fluidity, and Black Ops 6 for omnidirectional movement feel.

Baseline: `main` after the 2026-12-19 polish pass, working tree with concurrent agent changes.
This file tracks *gaps*, not completed tickets; the source of truth for ticket state stays in
`docs/BACKLOG.md`, `docs/PROJECT_STATE.md` and `docs/HANDOFF.md`.

## What "high quality" means here

1. **One coherent read.** Every screen and map uses the same art direction, spacing rhythm,
   typography and accent language; no placeholder text in shipped surfaces.
2. **Responsive movement.** Snappy, frame-rate independent, omnidirectional, with clear
   state transitions (sprint, slide, dive, roll, mantle, prone) and no camera snapping.
3. **Authoritative and honest.** Server owns outcomes; the UI never claims a feature,
   asset or measurement that does not exist.
4. **Complete loop.** Lobby -> map choice -> deploy -> match -> results -> lobby.
5. **Input parity.** Keyboard/mouse, touch and controller can reach every action.
6. **Performance discipline.** Measured frame times on target hardware, low-graphics
   fallback, no unmeasured claims.
7. **Accessibility.** Reduced motion, captions, text scale, color-independent signals.

## P0 - blocks an AAA read

| # | Area | Gap | Evidence | Next step | Status |
|---|---|---|---|---|---|
| 1 | Menu/UX | Menu cannot be reopened on touch or gamepad after deploying (F2 only) | `MenuApp.luau` reopen handler | Add touch menu button + gamepad Start/Options binding | Implemented; device check pending |
| 2 | Combat | ARC-7 presentation is primitives with no authored ADS/reload/equip/inspect | `Pulse.luau`, bible 5.8 | Author `vm_aim_in/out`, `vm_reload`, `vm_equip` on ZERO arms | In progress (procedural equip/aim/reload/inspect state machine + FPS hands in code; weapon spec 692; Studio visual NOT RUN) |
| 3 | Audio | No gameplay audio system (weapon, footsteps, impacts) | no `Sound` in gameplay sources | Build mixer + ARC-7 shot layers + surface footsteps | In progress (AudioMixer/GameAudio + 24 source WAVs; IDs are 0 so runtime silent; audio spec 114; Studio NOT RUN) |
| 4 | Map | Dead Harbor has no competitive loop (teams, objectives, match lifecycle) | `HarborLayout`, `Main.server` | Minimal TDM phase/score service before more art | In progress (MatchRules/MatchService minimal TDM: teams, countdown/active/results, score limit/time; 42 pure checks; Studio smoke: phase Active clock ticking scores 0/0 in Dead Harbor; no kill/objective wiring yet) |
| 5 | Movement | No server reconciliation of character position/aim | `MOVEMENT_SYSTEM.md` | Bounded correction with latency tolerance + tests | Partial (facing yaw + horizontal teleport-scale position correction with latency tolerance; 44 pure checks; Studio smoke not isolated; no client position report channel) |
| 6 | Combat | Client-supplied aim target is not validated against the player's view | `TrainingSession` shot path | Validate look direction / legal cone server-side | Done (18 deg shot / 80 deg view cone; Studio: off-cone rejected, charge unchanged) |
| 7 | Content | Only ZERO has body identity; other 7 operators are data/recolors | `Zero.luau`, `HarborKit` | Finish A-02, then NOVA as the next operator ticket | Open |

## P1 - noticeable quality ceiling

- **Map selection:** practice arena unreachable because the server boots one map (`PreviewMap`); runtime staging/selection in progress.
- **Dead Harbor:** finish missing pieces, lighting to the locked palette, zone plan from bible 4.4, collision and perf fallbacks.
- **Practice arena:** align to the TRN spec / 16x16 calibration cell (A-03).
- **Camera:** TPS collision only probes the shoulder; add follow-distance retraction with spring return.
- **Animation:** procedural poses only; author slide enter/loop/exit and aim enter/exit first.
- **Vault:** mantle is name-gated (`Launch`/`Landing`); use a `Vaultable` tag and add low-clearance vault.
- **Weapons:** Spark, swap, melee, equipment, perks, streaks absent; finish M2 before expanding.
- **Operators:** distinct silhouettes per operator, lobby preview shows only ZERO.
- **Persistence:** settings, remaps, profile and progression are session-only.
- **Performance:** no streaming/LOD/budget report; measured Studio Play baseline p50 24.7 ms, p95 40 ms, worst 62 ms (2026-12-19, desktop, full graphics). 2026-12-19 pass consolidated Harbor solvers (one RenderStepped loop, distance-tiered cadence), culled minimap draws to lens, throttled glints, gated lights/rain on menu/Low, reused server tracers/RaycastParams; HarborQuality 111 checks. Post-pass Studio frame measurement NOT RUN.
- **Accessibility:** text scale (100/115/130%) and a color-blind status palette are now in SETTINGS with pure tests; captions, HUD text wiring and gamepad deadzone/inversion are still missing. Studio visual check pending.
- **Screens:** no pause, results, spectator or first-run tutorial screens.
- **Menu audio:** 7 original WAVs exist but asset IDs are 0, so the menu is silent.

## P2 - polish and depth

- Recoil curves/optic overlay authored; pooling for tracers/flashes; shared opponent solver.
- Map audio zones, Gridshift circuits, streaming boundaries.
- Operator voice/lobby/victory personality content.
- Announcer/voice, music layers, interior/exterior mixes.
- Team identity markers and HUD redundancy for color-blind players.
- Persistence-backed camos, Gunsmith sidegrades, loadout slots.

## Reference notes

Reference games were not measured directly. Claims about them come from
`docs/QUALITY_BENCHMARKS.md`, which summarizes public descriptions and footage analysis.
No reference assets are used in this project.
