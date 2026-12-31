# VF-UI-07 | Lobby, Armory and marksman pass

- **Status:** READY FOR REVIEW
- **Date:** 2026-12-22
- **Branch:** `codex/harbor-gameplay`
- **Base:** HEAD `f6e344a` plus preserved owner working-tree edits (ControlDesk,
  HarborHorizon, MatchOverlay, TrainingView, LobbyStage, MenuApp, Screens,
  MenuState, MenuData, GameModeConfig, Backlog/Handoff/State/Changelog,
  MAP-10 evidence, menu spec, plus the untracked CameraPolicy, camera.spec and
  cursors.spec). None of the owner edits were reverted.
- **Rollback:** `06e2f21` for the MAP-10 layer; reverse only the VF-UI-07 files
  listed below if a narrower rollback is wanted.

## What changed

1. **PLAY follows the reference lobby layout** (`src/client/menu/Screens.luau`).
   The briefing card now carries `CURRENT PLAYLIST // <map>`, an in-fiction
   grid line, the operator/primary/mode line, a large map preview with a mode
   strip, HARBOR/PRACTICE buttons, a full-width DEPLOY button with a
   `MATCHMAKING // FINDING SESSION...` subtext while queued, the local queue
   action, the map/mode rotation expander, and a GAME MODES row
   (Harbor Relay, Team Deathmatch, Domination, Free-for-All). The equipped-kit
   card stays bottom-right on wide screens. Every control calls the same
   server actions as before; nothing new is claimed as available.
2. **Inner pages** (`Screens.luau`). CAREER gained a next-rank readout and the
   full six-band rank ladder with CURRENT/PASSED/LOCKED states. STORE gained a
   server-owned credits wallet card and a planned-category catalog
   (operator skins, weapon camos, emotes, charms), each explicitly `PLANNED`;
   the store remains closed and no product was invented.
3. **Gunsmith freedom** (`src/shared/ArcBuild.luau`, `src/client/menu/Armory.luau`,
   `src/client/menu/LobbyStage.luau`). Sockets grew from five to six (STOCK
   added) and the code space from 243 to 729 builds. Codes stay positional, so
   every old five-slot code keeps its exact meaning. Each socket exposes three
   named choices with honest effect text and live stat deltas. The inspection
   sheet derives its slot list and descriptions from ArcBuild instead of a
   duplicate hard-coded table. `MenuData.GunsmithImplemented = 6`; the
   remaining three masterplan categories stay listed as planned.
4. **Marksman models** (`src/client/menu/WeaponPreview.luau`,
   `src/shared/MenuData.luau`). Added an original procedural ZENITH marksman
   rifle (fluted barrel, muzzle brake, bipod, large optic, bolt, magazine,
   skeleton stock, named parts for slot focus). `sr_01`/`sr_02` now preview as
   marksman rifles, sidearms as sidearms, everything else as the ARC-7 pattern.
   The weapon catalog now lists all eleven ranged trial kits, each labelled
   Studio trial preset except the shipped ARC-7/Spark.
5. **Baseline repairs.** `src/server/ModeEngine.luau` used `elseif` inside a
   Luau if-*expression*, which is a syntax error; rewritten as a statement with
   the same winner logic. `tests/RelayTraversal.spec.luau` assigned
   `attrs.VFRelayGunKill` before `attrs` existed; the redundant line was
   removed (the value is set later in the same spec). Both were committed at
   HEAD and failed the baseline run before this pass.

## Verified offline (exact commands)

```
Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName }
```
All 33 suites pass, including the previously failing `duel.spec`,
`Modes.spec` and `RelayTraversal.spec`. Highlights:
- `ArcBuild.spec`: `729 ARC builds, 13122 swaps, invalid codes and stock verified`
- `menu.spec`: `201 checks passed`
- `Modes.spec`: `Five mode lifecycles and map footprints passed`
- `duel.spec`: `Duel passed isolated practice, solo-to-team transition, countdown, opponents, spawn protection, elimination, respawn, rematch and leave`
- `RelayTraversal.spec`: `Offline 12 stud/s relay walk 191 studs 21.92 s 0 solids checked`

```
stylua --check src tests     # exit 0
selene src                   # 0 errors, 0 warnings, 0 parse errors
rojo build default.project.json -o places/VF-UI-07.rbxl   # exit 0
```
`selene src tests` still reports pre-existing warnings in older test files
(missing assert messages, one mixed table); none are in files touched here.

## Blender output (real headless render)

Blender MCP was not reachable at `localhost:9876` in this session, so the local
Blender 5.3 install was driven headlessly:

```
"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe" --background --factory-startup --python scripts/art/zenith_sniper.py
```

Exit 0. Cycles CPU, 32 samples, 1280x720, three views. Outputs under
`assets/art/weapons/zenith/`:

| File | Size | SHA-256 |
|---|---|---|
| `zenith.blend` | 131,957 | `9c81f3c4d02b1fb4c37e763ee5eb2ea5be3006a208d8e7ac5f0766e020e8d32f` |
| `zenith.glb` | 441,208 | `2f6273bdc071159eb40fad54e7ea1a1d2ed62bbead9ae186d8cb624639d481f8` |
| `zenith_side.png` | 685,357 | `930c6c4f43b32049353306157956fd09ab10c58e26b34b027ff2f91b2c415d8d` |
| `zenith_threequarter.png` | 992,862 | `f95e60870ac8d2238953e46fb71005ce8ba44dc75e83add3c65251778cbbbbe0` |
| `zenith_top.png` | 912,836 | `7f3b0f06ddfb8e4d9e5587e7d62320d5b7d26248b2f2d42d77b04dda6a03b533` |

The renders were visually inspected: the three-quarter and side views frame the
whole rifle; the top view is intentionally thin.

## Follow-up (same session): results card

When a match reaches `Results`, MenuApp snapshots the mode, winner, team
scores and the player's round K/D before the server resets the live attributes.
On return to the lobby (`VFMenuReplay`) the PLAY screen shows a `MATCH RESULT`
card above the briefing, with `DEPLOY AGAIN OR REVIEW THE LOBBY`. Spectating
after elimination already exists in `TrainingView` (camera follows a living
teammate while `VFOut`), so no second camera path was added. Both still need
Studio verification.

## Studio follow-up (2026-12-22, main place 85291622942077)

Play was finally available after the merge (see `docs/evidence/MERGE-01`). The
lobby, CAREER and STORE rendered at 873x484. The first run exposed a real bug:
one `text(card, ...)` call passed the outer `card` helper as a parent. It was
fixed to `briefing`, re-synced and re-tested with no client error. The compact
card was also tightened (preview 96 -> 84, smaller rows) so the four game-mode
tiles fit on screen, and CAREER's subtitle no longer claims persistence is
unimplemented. Gunsmith click-through and ZENITH inspection remain unverified
at runtime because trial weapons are gated to `PlaceId == 0` and DPI-scaled
click automation was unreliable.

## NOT RUN

- Studio runtime, visual, responsive (1920x1080 / 873x484 / 750x381), focus,
  gamepad, touch, two-client and device checks. No Studio instance was
  connected (`list_roblox_studios` returned an empty list), so the new PLAY
  layout and inner pages have no screenshot evidence yet.
- Import of `zenith.glb` into Roblox (3D Importer) and gameplay use. Requires a
  Studio session and owner-approved upload directory.
- Blender MCP UI interaction; only the local headless path was used.

## Exact next steps

1. Connect Studio, open `places/VF-UI-07.rbxl`, Play, and check the lobby at
   1920x1080, 873x484 and 750x381: PLAY card, mode row, DEPLOY subtext, CAREER
   ladder, STORE wallet/catalog, and no overlap with the operator or Roblox
   controls.
2. LOADOUT -> select ZENITH -> inspect: confirm the sniper preview, six socket
   buttons, option names/descriptions and stat deltas; cycle each socket and
   confirm the stat meters and server `VFArcBuild` agree.
3. Import `assets/art/weapons/zenith/zenith.glb` in an isolated Studio place
   (3D Importer) and compare scale/orientation with the procedural preview.
4. Re-run the full acceptance matrix for input, multiplayer and device before
   any DONE status.

## Files

- `src/client/menu/Screens.luau`
- `src/client/menu/MenuApp.luau`
- `src/client/menu/Armory.luau`
- `src/client/menu/LobbyStage.luau`
- `src/client/menu/WeaponPreview.luau`
- `src/shared/ArcBuild.luau`
- `src/shared/MenuData.luau`
- `src/server/ModeEngine.luau`
- `tests/ArcBuild.spec.luau`
- `tests/menu.spec.luau`
- `tests/RelayTraversal.spec.luau`
- `scripts/art/zenith_sniper.py`
- `assets/art/weapons/zenith/`
- `.gitignore` (`*.blend1`)
