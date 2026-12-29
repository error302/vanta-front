# GAMEFEEL-33 — priority 0 audit and priority 1 effect feel slice

**READY FOR REVIEW** · 29 December 2026 · canonical place 85291622942077, universe 10787650062.
Branch `codex/harbor-gameplay`, base `763ee0f` plus the mixed uncommitted working tree.

The studio verification, before/after clips and performance comparison for the new
source are **NOT RUN**. The canonical Studio was in an active **Play** session for the
whole pass (lobby menu open, viewport 1251×484) and `scripts/studio/sync_studio_mcp.py`
refuses Play mode. Another task in this workspace was also editing the tree at the same
time (files stamped 06:04–06:20). The session was not stopped, so nothing was
interrupted. What was run is listed below with its exact output.

## Priority 0 — stability audit (read-only)

Command: `python docs/evidence/GAMEFEEL-33/studio_probe.py before`
Output: [before-runtime.json](before-runtime.json) · capture: [before-studio.jpg](before-studio.jpg)

| Probe | Result |
|---|---|
| Studio | `vanta front (placeId: 85291622942077)`, universe 10787650062, mode Play, persisted to cloud |
| Client LogService | 0 errors, 2 warnings (both `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type`, logged as pre-existing since M0-03) |
| Server LogService | 1 error: `DataStoreService: StudioAccessToApisNotAllowed … GetAsync, Data Store: VF_Profiles_v2` — expected without Studio API access; ProfileStore keeps the session-only fallback and writes nothing |
| Client state | `ronin_716`, `VFDeployReady` nil (lobby), menu open, health 100 |
| Frame sample (90 Heartbeat frames, lobby) | mean 25.69 ms, p95 34.30 ms, worst 48.69 ms at 1251×484 on this Windows host |
| Earlier sample (solo Dead Harbor deployed, same Play session) | 0 client errors, 1 server error (same DataStore notice) |

This shows the running build has no script errors in Studio. It does not measure a
device, a sustained match or two clients. No source was written to Studio in this pass.

Second probe about 20 minutes later ([after-runtime.json](after-runtime.json)): Studio was
still in the same Play session with the lobby menu open. Client 0 errors, server 1
expected DataStore notice, 90-frame sample mean 27.10 ms / p95 32.58 ms / worst 56.29 ms.
`VFReduceShake` and `VFReduceFlash` read `nil` in the live client, which confirms the new
source is not in that running Play session.

## Priority 1 — game feel slice

### Settings (Off / Low / Full, default Low)

| Setting | Values | Default | Where |
|---|---|---|---|
| Reduce camera shake | `VFReduceShake`: Off, Low, Full | Low | SETTINGS row "Reduce camera shake" |
| Reduce flash | `VFReduceFlash`: Off, Low, Full | Low | SETTINGS row "Reduce flash" (replaces the old boolean "Reduce flashes" row) |

`src/shared/EffectLevels.luau` (new, pure) is the single definition used by the client:

| Level | Camera shake (`Shake`) | Flash (`Flash`) | Viewmodel kick (`Kick`) |
|---|---|---|---|
| Off | 1.0 (previous full feedback) | 1.0 | 1.0 |
| Low (default) | 0.5 | 0.5 | 0.8 |
| Full | 0 (no camera shake) | 0 (no muzzle/impact/damage flash) | 0.55 |

- `ProfileSchema` stores and validates both settings as `option` rules. Old profiles
  gain `Low`; the legacy boolean attributes `VFReducedFlash` and `VFReducedMotion` stay
  accepted. `VFReducedFlash = true` still means Full.
- The SETTINGS stepper moves one level per press and clamps at both ends
  (`EffectLevels.Step`), then saves through the existing `SaveSetting` path.
- Weapon kick never reaches zero, so a shot still reads as a shot and recoil still never
  moves the aim point.

### Effects that now respect the levels

| Effect | File | Level used |
|---|---|---|
| Muzzle flash size, opacity and point-light brightness | `src/client/Pulse.luau` | Reduce flash (Full hides it) |
| Impact sparks (spread/flash still shows the trace) | `src/client/Pulse.luau` | Reduce flash (Full removes sparks) |
| Fire hit-marker pop scale | `src/client/Pulse.luau` | Reduce camera shake |
| Viewmodel recoil amplitude (still above zero) | `src/client/Pulse.luau` | Reduce camera shake |
| Short fire camera punch (new) | `src/client/MovementFX.luau`, called from `Pulse.pulse` | Reduce camera shake |
| Landing camera dip | `src/client/MovementFX.luau` | Reduce camera shake |
| Red damage edge and top line | `src/client/FieldHUD.luau` | Reduce flash (plus Reduce motion) |
| HUD damage edge frames | `src/client/HudEvents.luau` | Reduce flash |
| Score pop and streak-banner travel | `src/client/HudEvents.luau` | Reduce camera shake |
| Deploy fade overlay | `src/client/menu/MenuApp.luau` | Reduce flash (Full skips it) |

### The new camera punch

`MovementFX.punch(strength)` adds recoil velocity to a critically damped spring
(`k = 30`). `MovementFX.after` applies it as a small pitch plus 0.35 × roll offset after
camera input; `MovementFX.before` already removes only our own previous offset each
frame, so aim is unchanged and the offset returns to zero in about 0.1 s. At Off the
peak is about 0.9° for one ARC-7 shot; ADS scales it to 35%; Low halves it; Full removes
it; Reduce motion or the Settings menu (`desk.active()`) zeroes it. It never sets
camera type, never locks input, never changes spread, cadence or aim validation.
No slow motion, input lock, forced camera or full-screen flash was added.

### Not covered yet (rest of priority 1)

- Reload, jump, sprint, pickup, spawn, death and round start/end feedback were not
  retuned in this slice.
- Damage-direction indicator (which side was hit) is still four equal edges; the server
  does not send a hit direction.
- Sound sync and the final mix are priority 5; weapon WAV IDs are still 0.
- Particle pooling already exists for Pulse (one trace, five sparks, one flash part);
  no new live particles or loops were added. Frame cost was not re-measured in Play.

## Checks that ran

| Check | Result | File |
|---|---|---|
| Baseline Lune suites (`lune run tests/*.spec.luau`) | 55 pass, 0 fail | [tests-baseline.txt](tests-baseline.txt) |
| Final Lune suites | 56 pass, 0 fail (new `effectLevels` 54 checks, `ProfileSchema` 68, `menu` 319) | [tests-after.txt](tests-after.txt) |
| `stylua --check` on the 10 changed files | exit 0 | [static-checks.txt](static-checks.txt) |
| `selene` on the 10 changed files | 0 errors, 0 warnings, 0 parse errors | [static-checks.txt](static-checks.txt) |
| `rojo build default.project.json` | built | local only, output deleted |
| Rollback patch reverse check | `git apply --reverse --check --ignore-space-change docs/evidence/GAMEFEEL-33/changes.diff` passed | [changes.diff](changes.diff) |

One regression was caught and fixed during the run: `tests/profileStore.spec.luau`
loads `ProfileSchema.luau` without a `require` function, so `ProfileSchema` keeps literal
level lists (no require). `effectLevels.spec.luau` checks those lists match
`src/shared/EffectLevels.luau`.

## Changed files

New: `src/shared/EffectLevels.luau`, `tests/effectLevels.spec.luau`.
Edited: `src/shared/ProfileSchema.luau`, `src/client/Pulse.luau`,
`src/client/MovementFX.luau`, `src/client/FieldHUD.luau`, `src/client/HudEvents.luau`,
`src/client/menu/MenuApp.luau`, `src/client/menu/Screens.luau`,
`tests/ProfileSchema.spec.luau`.

The working tree already held other authors' uncommitted changes in several of these
files. [changes.diff](changes.diff) contains only this slice and reverse-checks cleanly
against the tree. No file was reset.

## Exact next steps (Studio, when the canonical place is in Edit)

1. `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check` must pass first.
2. `python scripts/studio/sync_studio_mcp.py --json` should list `EffectLevels.luau` as missing and the nine edited mapped scripts as different. Then `python scripts/studio/sync_studio_mcp.py --apply` (only if the Edit tree is not being edited by another task).
3. Start one solo Play. SETTINGS should show "Reduce flash LOW" and "Reduce camera shake LOW". Press − once on each: OFF. Press + twice: FULL. Plus at FULL stays FULL; − at OFF stays OFF. Re-check after rejoin once DataStore access is available.
4. Deploy Dead Harbor. In first person fire one ARC-7 burst with each level (set the attribute in a private test only). Expected: FULL hides the muzzle flash ball and light, removes sparks and the camera punch, halves the hit-marker pop, and removes the red damage edge; LOW halves them; OFF matches the old full feedback. The aim must not drift after the burst.
5. Capture one identical sequence (deploy → wait → 5-shot burst on a guard → take a hit → reload) as a clip with the old build and with the new build (default Low), compare, then repeat at Off. Record mean/p95 frame time with the same viewport and graphics preset.
6. Two-client and physical input checks remain open.
