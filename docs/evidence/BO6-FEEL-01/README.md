# BO6-FEEL-01 — Phase 1 + Phase 2 Gameplay Feel & HUD Recovery

Date: 2026-12-25
Scope: Non-conflicting slice outside `src/client/menu/` (GPT Astra active there) and outside shared dirty docs (`docs/PROJECT_STATE.md`, `docs/HANDOFF.md`, `docs/BACKLOG.md`, `docs/DECISIONS.md`, `docs/CHANGELOG.md`).

## Files Changed
- `src/shared/MovementConfig.luau` — Raised base/sprint/tactical/slide/dive speeds and cut slide/cancel/dodge lockouts for BO6-style chaining; widened FOV response (`FirstFov 80 -> 88`, `SprintFov 5 -> 8`, `TacticalFov 8 -> 13`).
- `src/client/TrainingView.luau` — Enabled 360-degree omnimovement tactical sprint entry/hold (forward gate kept strictly on auto-mantle raycast); added slide/dive FOV ramp and faster ADS FOV blend.
- `src/client/MovementFX.luau` — Increased slide/dive/strafe camera bank (`Slide 0.03 -> 0.115 rad`, `Dive 0.045 -> 0.14 rad`, `Tactical 0.048 rad`) and landing dip compression while preserving `VFReducedMotion` / `VFCameraMotion`.
- `src/client/FieldHUD.luau` — Stopped replacing `player.DisplayName` with `WALK`; added separate movement-state tag (`TAC SPRINT`, `SPRINT`, `SLIDE`, `DIVE`, `ROLL`, `PRONE`, `CROUCH`, `MANTLE`); moved combat feed below center reticle (`0.70`) with dark pill backing and vertical stacking; added green heal pulse when HP increases.
- `src/client/RelayDisplay.luau` — Added translucent dark backing cards (`ObjectiveCard`, `RelayNotice`) behind top-center objective HUD so signage (`EXCHANGE`, `VANTA / 07`) cannot obscure timer/hints.
- `src/client/HarborOpponents.client.luau` — Replaced solid yellow `! NAME !` banner with compact dark pill (`88x17`), threat-tinted border stroke, and backed health bar track.
- `src/client/Pulse.luau` — Added tinted glass lens and glowing center holo dot inside ARC-7 open reflex arch; slimmed tracer trail/halo/flash sizes and shortened fade (`0.12s -> 0.075s`).
- `src/client/HarborFreight.luau` — Cleared physical 3D `Flute` bars behind painted container stencil bays (`detailed` containers) so `VF / QUAY` and `DH 0X` text stop clipping.
- `tests/motion.spec.luau`, `tests/momentum.spec.luau` — Updated speed/timing assertions to match the new `MovementConfig.luau` baseline while keeping all state-machine/buffer/cooldown invariants intact.

## Verification
- Automated Lune tests (run locally with `lune run`):
  - `motion.spec.luau` (67 checks)
  - `momentum.spec.luau`
  - `movement_reconcile.spec.luau` (44 checks)
  - `weapon.spec.luau` (1141 checks)
  - `controls.spec.luau` (100 checks)
  - `camera.spec.luau` (17 checks)
  - `config.spec.luau` (32 checks)
  - `HarborMap.spec.luau`, `HarborOpponents.spec.luau`, `HarborRelay.spec.luau`, `zero.spec.luau` (394 checks)
- Static checks: `selene` (0 errors, 0 warnings), `stylua --check` on all edited files.
- **Not yet run in Studio:** Live Roblox Studio Playtest visual capture and feel check (Studio MCP `initialize` timed out and `Start-VantaRojo.ps1 -Check` was blocked by sandbox socket permissions). Status is therefore **READY FOR REVIEW** pending a live Studio playtest recording verifying the new speed, slide chaining, optic dot, HUD cards, bot nameplates, tracers, and container stencils.

## Remaining Next Slice (Outside This Pass)
- Dead Harbor movement-playground geometry pass (vaults, slide ramps, catwalks, flank windows).
- Sync shared docs (`PROJECT_STATE.md`, `HANDOFF.md`, `BACKLOG.md`, `CHANGELOG.md`) after owner review.
- Record live Roblox Studio Playtest clip verifying *sprint → slide-cancel → sideways dive → ADS snap → kill → reload* against moving bots.

## Slice 2 — Client Locomotion Preview, FPS Forearm/Reload & Agile Bots
- `src/client/ControlMath.luau` — Added pure `previewAction(mode, action, deadline, now)` helper for instant local locomotion preview (keeping `preview` intact).
- `src/client/TrainingView.luau` — Wired local preview for `Slide`, `Dive`, `Roll`, `Sprint`, and `Tactical` with `0.20–0.30s` fallback cleared immediately when server `VFMode` matches or Aim cancels.
- `src/client/Pulse.luau` — Upgraded FPS support arm from skinny olive-striped tube to sculpted slate/carbon armored tactical forearm anchored wider/higher (`-1.12, -1.16, -0.36`); reduced upward reload tilt (`0.92 -> 0.56`), kept support hand visible across the 3-beat exchange, and added a visible detachable `ReloadMag` part driven by `reload.magOut` / `magIn` / `seat`.
- `src/shared/HarborPatrol.luau` — Raised bot speeds (`patrolSpeed` `3.4–3.9 -> 7.4–8.8`, `repositionSpeed` `5.0–5.6 -> 12.2–14.0`) along the verified clear routes.
- `src/server/HarborOpponents.luau` — Slimmed enemy `HarborTrace` beam (`0.05 -> 0.022`, `Transparency 0 -> 0.36`, duration `0.09s -> 0.055s`).
- `src/shared/HarborEncounter.luau` — Increased `turnRate` (`2.4 -> 3.8`) and `searchScanRate` (`1.5 -> 1.8`) while preserving `telegraph = 0.55`, `pause = 1.6`, and `revive = 9` fairness invariants.
- `tests/controls.spec.luau` — Added 7 assertions covering `previewAction`.
- `tests/HarborEncounter.spec.luau` — Updated 9.5s burst ceiling from 2 to 3 bursts to reflect faster reposition speed.
