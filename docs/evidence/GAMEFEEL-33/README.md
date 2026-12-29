# GAMEFEEL-33 — priority 0 audit and priority 1 effect feel slice

**READY FOR REVIEW** · 29 December 2026 · canonical place 85291622942077, universe 10787650062.
Branch `codex/harbor-gameplay`, base `763ee0f` plus the mixed uncommitted working tree.

**Update 29 December 2026, 06:27–06:40 EAT — settings and effects verified in Studio.**
The leftover idle Play session from another task was stopped, the Edit preflight
passed, the eight mapped files were synced and solo Play ran on the canonical place.
The two settings rows, the saved attributes, the muzzle flash, the light, the camera
punch and the aim stability were checked in real Dead Harbor gameplay. Before/after
clips, two-client, touch and frame-time comparison are still **NOT RUN**. Details are
in "Studio verification" below.

The first part of this pass was offline only: the canonical Studio was in an active
**Play** session (lobby menu open, viewport 1251×484) and
`scripts/studio/sync_studio_mcp.py` refuses Play mode. What was run is listed below
with its exact output.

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
  gain `Low`. The legacy boolean `VFReducedFlash = true` is used only when
  `VFReduceFlash` is missing (it means Full); a v0 profile with that toggle migrates to
  `VFReduceFlash = Full`, so the row shows the reduction that plays. `VFReducedMotion`
  stays accepted.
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
| Red damage edge and top line | `src/client/FieldHUD.luau` | Reduce flash (plus Reduce motion). Full removes them; corrected 29 December, see below. |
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

## Studio verification (29 December 2026)

Preflight on canonical Edit `c3101e6c-5fb6-496c-8c36-e0d476fe11ca`: `sync_studio_mcp.py --identity-only`
returned canonical Edit; `Start-VantaRojo.ps1 -Check` reported Rojo 7.7.1 for place
85291622942077; `python tests/test_canonical_workspace.py -q` ran 7 tests OK. After the
Play stop, Rojo had patched Edit, so the dry run matched all 149 mapped scripts. The
scope sync created `EffectLevels` and updated seven scripts (ProfileSchema, Pulse,
MovementFX, FieldHUD, HudEvents, MenuApp, Screens): 8 mapped scripts, `same=8`.

### Settings rows (real virtual mouse input)

Script: [verify_settings.py](verify_settings.py) · output: [settings-check.json](settings-check.json)

- After join, client and server both read `VFReduceShake = Low` and `VFReduceFlash = Low`.
- The old "Reduce flashes" row is gone; "Reduce motion" is still there.
- Reduce camera shake: `LOW → − → OFF → − → OFF (clamped) → + → LOW → + → FULL → + → FULL (clamped)`.
- Reduce flash: the same six steps with the same values.
- After every click the shown value and the player attribute agreed, and the server copy
  read `Full`. The settings were returned to `Low` before deploying.
- Captures: [settings-full.jpg](settings-full.jpg) (both FULL), [settings-low.jpg](settings-low.jpg) (both OFF).
- Limits: Studio API access is off, so the DataStore reload across a rejoin was not
  tested. The `SaveSetting` remote did update the server session copy.

### Effects in Dead Harbor gameplay

Script: [verify_effects.py](verify_effects.py) · output: [effects-check.json](effects-check.json) · capture: [deploy.jpg](deploy.jpg)

Deployed through the lobby DEPLOY button (Dead Harbor, FPS view, health 100, charge 30,
viewport 1251×484). At each level one trigger hold fired a 6-shot ARC-7 burst. The level
was set on the client player attribute for the test only, then restored to Low.

| Level | Muzzle flash frames | Lowest flash transparency | Light frames / max brightness | Peak camera pitch change | Pitch 0.5 s later |
|---|---:|---:|---:|---:|---:|
| Off | 12 | 0.05 | 12 / 2.40 | 1.062° | 0.000° |
| Low | 12 | 0.30 | 12 / 1.20 | 0.535° | 0.000° |
| Full | 0 | 1.00 (hidden) | 0 / 0.00 | 0.000° | 0.000° |

- Low is exactly half of Off for the light and the camera punch. Full removes both.
- The camera pitch returns to 0.000° after every burst at every level: the punch does
  not move the aim.
- Not observed: impact sparks (they need a hit target; the burst hit no enemy), hit-marker
  pop on a confirmed hit, the red damage edge (no damage taken), frame time during the
  burst, two clients, touch and controller. Before/after clips were not recorded.

### Regression found in the same session

The Play console logged a repeated render-step error from another task's in-flight
utility icon change: `KitDisplay:271: attempt to index nil with 'Position'`. The layout
code still looked up the gear icon by its old name after the icon frame was renamed to
`GearIcon`. Fixed with a guarded lookup (`GearIcon` or the old id). See
[session-console-errors.txt](session-console-errors.txt). The fix needs one more Play
check with the gear icons visible.

### Correction — Full removes the damage flash (29 December 2026)

`FieldHUD.luau` still showed a red top line and red edge frames at Full. The formula was
`0.35 + 0.65 * flashScale`, so Full (`flashScale = 0`) fell back to a 35% floor. The
legacy "Reduce flashes" boolean had the same floor. That did not match the SETTINGS
hint "Full removes them" or decision FEEL-PASS-33.

- `src/shared/EffectLevels.luau`: new pure `HitFlash(level, legacy, fallback)`. Off 1.0,
  Low 0.675, Full 0, legacy toggle 0.
- `src/client/FieldHUD.luau`: the top line and the four edge frames now use `HitFlash`
  (halved by Reduce motion, as before). At 0 the top line is hidden and the damage term
  of the edge veil is 0. Only the low-health veil (health below 32%) can still show.
- `tests/effectLevels.spec.luau`: 6 new checks (60 total), all pass; selene 0 errors on
  the three files; stylua clean; Rojo dry run `same=150` after syncing the two scripts.
- Studio Play (canonical place, solo Dead Harbor, 1251×484): at Full a real guard hit
  (100 → 93 HP) left all four `ImpactEdge` frames at transparency 1.000 over 0.6 s
  (peak alpha 0.000). The hurt-direction markers showed; they are information, not
  flash. At Off the sample (86 → 84 HP) was also 1.000 because a guard hit carries a
  direction marker and the uniform edge is skipped while the marker shows. That sample
  does not show the Off edge value. 0 console script errors.
- Not shown on screen: `FieldHUD.luau` is not required by any client script, so its
  frames cannot appear in Studio. The live sample covers `HudEvents.luau` (the HUD
  wired by `CombatHUD`), which already reached 0 at Full (`0.52 * flash`).
- Data: [full-flash-check.json](full-flash-check.json). Rollback: `git apply --reverse --check --ignore-space-change docs/evidence/GAMEFEEL-33/full-flash-fix.diff` (passes). Full suite 57 pass.

### Review pass — 29 December 2026

Fresh review of the EffectLevels wiring in `Pulse`, `MovementFX`, `FieldHUD`,
`HudEvents`, `MenuApp` and `Screens`. What was wrong and what changed:

- **SETTINGS hints did not match the code.** The flash hint named "hit" flashes, but
  the hit-marker pop follows Reduce camera shake. The shake hint named "bob", but head
  bob and sway stay under Camera motion. Both hints now name only what their level
  scales: flash = muzzle flash, impact sparks, red damage edge; shake = fire punch,
  reload tap, landing dip, hit-marker and score pops.
- **The legacy toggle overrode the new row.** `VFReducedFlash = true` beat a valid
  `VFReduceFlash` level, so an old profile stayed at Full for good while the row showed
  LOW. Now a valid level wins and the legacy toggle only fills in when the level is
  missing. `ProfileSchema.Migrate` turns a v0 toggle into `VFReduceFlash = Full`.
- **Removed dead code.** `EffectLevels.Shake` had a legacy parameter that no caller
  passed; the `VFReducedFlash` branch in the menu stepper, the `quiet` flag in FieldHUD
  and the legacy check in its low-health pulse are gone.
- **Tests:** `effectLevels.spec` 61 checks (legacy precedence, migration, HitFlash);
  57 suites pass; selene 0 errors; stylua clean on the six changed files; Rojo dry run
  `same=150` after syncing EffectLevels, ProfileSchema, FieldHUD, MenuApp and Screens.
- **Studio solo Play:** both SETTINGS rows step `LOW → FULL → LOW → OFF → LOW` with real
  virtual clicks and the attribute follows; 0 console script errors. At 1251×484 the
  layout is compact and does not draw hint labels, so the new hint text is checked by
  source only, not on screen. Snapshot: [settings-hints-review.jpg](settings-hints-review.jpg).
  Rollback: `git apply --reverse --check --ignore-space-change docs/evidence/GAMEFEEL-33/effect-levels-review.diff`.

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
4. Deploy Dead Harbor. In first person fire one ARC-7 burst with each level (set the attribute in a private test only). Expected: FULL hides the muzzle flash ball and light, removes sparks and the camera punch, halves the hit-marker pop, and removes the red damage edge; LOW softens them; OFF matches the old full feedback. The aim must not drift after the burst. (Full now removes the red damage edge and top line in `FieldHUD.luau` too; see the correction above. The hit-marker pop, camera punch and score pops follow Reduce camera shake, not Reduce flash.)
5. Capture one identical sequence (deploy → wait → 5-shot burst on a guard → take a hit → reload) as a clip with the old build and with the new build (default Low), compare, then repeat at Off. Record mean/p95 frame time with the same viewport and graphics preset.
6. Two-client and physical input checks remain open.
