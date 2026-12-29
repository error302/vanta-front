# GAMEFEEL-34 — remaining priority 1 feedback and damage direction indicator

29 December 2026. Status: **READY FOR REVIEW** (offline checks pass; solo Dead Harbor
checks ran in canonical Studio Play; several items remain unobserved, listed under
"Not checked").

## What changed

- **Damage direction indicator** (new, shared + server + HUD)
  - `src/shared/HurtDirection.luau`: pure math. `Bearing(look, origin, source)` returns
    degrees clockwise from the camera heading (0 ahead, +90 right, 180 behind, pitch
    ignored); `Opacity(age)` holds then fades over 1.15 s; `Visual(age, flash)` keeps
    the marker visible at every Reduce flash level (Off 1.0, Low 0.825, Full 0.65).
  - Server marks the victim character right after damage: `VFHitFrom` = attacker
    position, `VFHitAt` = server time (position first, then stamp). Sites:
    `HarborOpponents.fireShot`, `PracticeBot` (shot), `DuelDamage` (PvP, gun and melee).
  - `src/client/HudEvents.luau`: two pooled markers in `VF_AimLayer` (dark halo, bright
    red arc and tip) placed around the screen centre at the hit bearing, radius 22% of
    the smaller viewport side (clamped 64–160 px). While a marker is visible the uniform
    red edge tint is skipped; the steady low-health edge veil stays.
- **Reload**: `src/client/Pulse.luau` adds a small downward camera tap
  (`motionFX.punch(-0.3)`) on the existing magazine-seat beat (phase 0.66), scaled by
  Reduce camera shake.
- **Jump / land / sprint**: `src/client/MovementFX.luau` plays `JumpTakeoff` only when
  leaving the ground with upward speed > 12 (a ledge drop stays quiet), `LandThud`
  after a fall below -10 studs/s (volume follows the fall), and `SprintStart` on
  entering Sprint.
- **Spawn / death / pickup**: `HudEvents` plays `HarborDrop` on a harbor arrival (as
  before), `SpawnReady` for every other spawn, `DeathDown` on the lethal frame, and
  `HudPickup` only for a real pickup: RepairPatch (`VFRepairAt`) and the guard-kill
  health reward (`VFRelayGunKill`). Passive health regeneration is not treated as a
  pickup. `KitDisplay` plays `Pickup` and brightens the count when gear is resupplied.
  (`FieldHUD.luau` is not required by any client script, so it was left untouched.)
- **Round start / end**: `src/client/MatchOverlay.luau` adds a short header pop when
  the countdown turns Active and a pop when the results card appears; both follow
  Reduce camera shake (Off doubles the default pop, Full removes it). Solo relay
  start/finish cues stay the existing arrangement (`HarborDrop`, `RelayLink`).
- **Audio**: six new cues in `GameAudio.luau` sources and `AudioMixer.LocalClips`
  (`JumpTakeoff`, `LandThud`, `SprintStart`, `SpawnReady`, `DeathDown`, `HudPickup`),
  all built-in `rbxasset://sounds/*` clips already used by the project.

## Offline checks

- `lune run tests/hurtDirection.spec.luau`: 232 checks pass (bearing round trips at 5°
  steps, degenerate inputs, opacity curve, Reduce flash scaling, server attribute
  contract and order, HUD wiring, cue sources and clips, site wiring).
- `tests/matchAudio.spec.luau`: 26 checks pass, including the match start pop at the
  default level, Off doubling it, Full removing it, and both pops settling.
- Full suite: **57 suites pass, 0 fail** (baseline 56 + the new spec).
- `selene`: 0 errors, 0 warnings, 0 parse errors on all changed files.
- `stylua --check`: clean on all changed files.

## Studio verification (29 December 2026, solo Play, place 85291622942077)

Preflight: `sync_studio_mcp.py --identity-only` returned canonical Edit, Rojo 7.7.1 on
the canonical place, and the dry run matched 150 mapped scripts (Rojo had already
pushed the edits to Edit). Scripts: [verify_feel.py](verify_feel.py),
[verify_hurt_death.py](verify_hurt_death.py). Viewport 1251×484, FPS view.

### Session 1 — [feel-check.json](feel-check.json)

- **Deploy**: Dead Harbor, entry `QUAY ROAD`, health 100, charge 30. Sounds created
  while deploying: `VF_HarborDrop` (arrival), `VF_Arc7Equip`, menu cues.
- **Jump**: Space → `VF_JumpTakeoff` and `VF_LandThud` both created; peak vertical speed
  33.5 studs/s, rise 2.8 studs.
- **Sprint**: holding W + LeftShift → `VF_SprintStart` created (with `VF_GearLift` and
  footsteps); the server `VFMode` attribute read `Tactical` during the hold.
- **Reload** (R, 1.85 s, charge back to 30, one reload per level):

  | Level | Reload observed | Lowest camera pitch | Pitch after reload |
  |---|---|---:|---:|
  | Off | yes | -0.258° | 0.000° |
  | Low | yes | -0.129° | 0.000° |
  | Full | yes | 0.000° | 0.000° |

  Low is half of Off; Full removes the tap; the camera pitch returns to 0.
- **Damage direction**: first guard hit took health to 93. Server source was straight
  ahead; expected bearing 0.0°, marker rotation 0.0°, visible, arc transparency 0.17
  (Low keeps 0.825) and tip 0.46. All four `ImpactEdge` frames stayed at transparency
  1.00 while the marker showed. The marker was hidden again after 1.4 s.
- **Console**: 0 game script errors (only the expected ProfileStore DataStore API-off
  notice).

### Session 2 — [hurt-death-check.json](hurt-death-check.json), captures

- Real guard hit while strafing: expected bearing -14.5°, slot 2 rotation -14.2°
  (slot 1 from the previous hit -12.6°), arc transparency 0.17, halo 0.49. Two
  markers were visible at once, which confirms the pooled slots.
- Capture [hurt-ahead.jpg](hurt-ahead.jpg): the real marker over the red container,
  readable because of the dark halo. For the picture only, the same recorded source
  position was re-stamped locally every 0.15 s so the frame lands at full opacity.
- Capture [hurt-right-synthetic.jpg](hurt-right-synthetic.jpg): synthetic bearing
  (source 20 studs right, 6 studs ahead → 73.3°); the marker rotated to 73.3° and sat
  on the right of the centre.

### Session 3 — death and respawn — [death-check.json](death-check.json)

Sound objects created in order (seconds after DEPLOY): `VF_HarborDrop` -0.05,
`VF_Arc7Equip` 0.03, footsteps 1.98–2.90, **`VF_DeathDown` 30.49** (death detected at
30.5 s), **`VF_HarborDrop` 32.73** and `VF_Arc7Equip` 32.80 (respawn 2.2 s after death,
health 100). No `VF_HudPickup` during the life, so health regeneration no longer
triggers the pickup cue. Console: 0 game script errors.

An earlier pass of the same check (before the death cue moved to its own signal) showed
the noise problem: `VF_HudPickup` every second from regeneration, and no `VF_DeathDown`,
because the live HUD render stops when `Health` reaches 0. The cue now uses the
humanoid `Health`/attribute signals directly, and the pickup cue uses `VFRepairAt` and
`VFRelayGunKill` only.

## Not checked

- `SpawnReady` (non-harbor spawn cue) and `HudPickup` (repair patch / guard-kill
  reward) were not triggered in Studio; they are wired through the same
  `GameAudio.Play` path as the cues that did play, and the static spec checks the
  wiring. The gift resupply `Pickup` cue/highlight was not triggered either.
- Left/right/behind markers in live play (the rotation math is covered offline at 5°
  steps; the 73.3° right case was a synthetic client-only source).
- Round start/end pop in a live PvP match (only the offline `matchAudio` checks and the
  existing solo relay cues ran). PvP needs two players.
- Touch, controller, low-end hardware and frame-time during hits.
- Audio was checked by the created `Sound` objects, not by listening.
