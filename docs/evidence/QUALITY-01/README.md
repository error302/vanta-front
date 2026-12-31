# QUALITY-01 | Quality recovery sprint, lobby baseline and correction

- **Status:** READY FOR REVIEW. Studio 16:9 composition, three lobby-practice
  loops and frame times are verified; touch, two-client and physical-device
  checks remain open.
- **Date:** 2026-12-23
- **Branch:** `codex/harbor-gameplay`, working tree with preserved owner edits.
- **Place:** `85291622942077`, universe `10787650062` (Team Create), version 141
  at the start of the sprint.
- **Rollback:** place version history; reverse only this pass's files against
  the working tree. Nothing was reset or published.

## Baseline observed before changes

Captured in Studio Play on the merged place, 873x484 logical viewport:

- Lobby: the left card measured roughly 430x730 logical-equivalent, 1.5x too
  wide and ~2.8x too tall against the reference, and contained map choice,
  deploy, queue, rotation and mode tiles. Deploy sat inside that card instead of
  bottom-right. The harbor was bright blue daylight with flat container hues
  and no visible wet-floor depth. The header had no player/currency cluster.
- Gameplay (Dead Harbor, keyboard): 228 frames over 5 s,
  **avg 21.99 ms (~45.6 FPS), p50 21.56 ms, p95 28.51 ms, worst 34.12 ms**.
- Movement probe: W start produced `MoveDirection > 0.1` after **0.061 s**, max
  speed 26. After release, `MoveDirection` reached 0 in **0.024 s**, but speed
  was still 4.41 at 0.7 s, consistent with residual slide/momentum rather than
  a clean stop. This is recorded for the game-feel pass, not yet fixed.
- Console: no client stack errors after the MERGE-01 fix. `StudioAccessToApisNotAllowed`
  for the DataStore, and a pre-existing asset-type warning for `203785492`.

## Corrections implemented in source

1. **Lobby composition** (`Screens.luau`, `MenuApp.luau`):
   - Briefing card reduced to map title, mode, squad row and one real session
     objective with its progress bar.
   - Playlist, map choice, practice, queue, rotation and all mode tiles moved
     into a dedicated overlay opened from the card's chevron.
   - Kit summary and the single gold DEPLOY action moved bottom-right, outside
     the scrolling content, so they can never scroll away.
   - Bottom-left session strip shows real squad count, measured ping and the
     equipped operator.
   - Last-match result card moved bottom-left on replay.
   - Six nav tabs (`PLAY`, `LOADOUT`, `OPERATORS`, `TRIALS`, `STORE`, `SETTINGS`);
     CAREER is reached by activating the rank badge.
   - Active tab now uses the amber underline only (no filled brown block).
   - Removed the permanently hidden "Season" label.
   - Lobby text uses explicit `TextSize` so the 100/115/130% accessibility
     setting actually applies.
   - Narrow phones (<620 px) stack the briefing on top and make Deploy a
     full-width bottom bar instead of letting the columns overlap.
2. **Operator** (`LobbyStage.luau`, `ZeroPreview.luau`, new `LobbyPerformance.luau`):
   - PLAY camera reframed to ~70% viewport height with the head/torso/boots band
     centred lower.
   - Adopted the tested menu-only performance track (gradual breath, glance,
     settle, return) after diffing it against the existing rig; the rest of the
     rig was preserved.
3. **Harbor atmosphere** (`LobbyStage.luau`), following the owner-approved
   `DeadHarbor_Cinematic_V2` render as direction only:
   - darker blue-gray dusk, lower exposure, tighter fog;
   - stronger wet-floor reflectance plus 20 deterministic reflective puddles;
   - calmer rain; the offshore feeder is pulled toward the dusk palette.
4. **Layout defects fixed while in the area** (`Armory.luau`):
   - six mode tiles at 0.2 width overflowed the row to 1.2; they now divide
     the row evenly;
   - `Armory.playlists` returns its row so a caller can place it.

5. **Game-feel fixes from the read-only audit** (`LeaveMatch.luau`,
   `MouseLook.luau`, `TrainingView.luau`, `ControlDesk.luau`):
   - Pause now anchors the character and zeroes movement, restores the previous
     anchor state on dismiss and re-freezes a character that respawns while
     paused (H1).
   - Cursor rotation restore captures the player's original `RotationType` at
     load, fixing the FPS-first → TPS/menu restore defect (M1).
   - TPS/FPS perspective flips snap the shoulder camera offset instead of
     sliding for ~0.2 s (M3).
   - The F4 panel's APPLY now persists reduced motion, FOV, camera motion and
     perspective, and no longer collapses an explicit Fists choice to FPS.
   - Remap CANCEL already re-sends the restored snapshot through the
     `Inputs.remapped` signal added in M7-01-A.
   - Left open because they need real device/touch testing: dual touch movement
     writers (H4), body facing during latched dodges (M2), aim re-send after a
     blocked window (M5), reload/evade reject buffering (M6), prone swipe gating
     (M7), pose double-bend (M9) and death/out ordering (M10).

## Verified offline

```
lune run tests/LobbyPerformance.spec.luau   # loop continuity, bounded motion, reduced motion
Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName }  # all 35 suites pass
stylua --check src tests                    # exit 0
selene src                                 # 0 errors, 0 warnings, 0 parse errors
rojo build default.project.json -o places/QualityRecovery01.rbxl  # exit 0
```

## Studio proof (2026-12-23)

Studio MCP reconnected to place `85291622942077` with Rojo 7.7.1 on port 34872.
The lobby was captured at an exact **16:9 content viewport of 1344x756**
(Device Simulator set to 1344x777 because Studio reserves a 21 px top inset).

Composition in the capture (`Quality01_Lobby_Final3_16x9`):
- slim translucent top bar with the two-line VANTA FRONT wordmark and mark,
  amber underline on the active tab, player name + `0 CR` + rank badge/XP on
  the right;
- compact left briefing (~23% width) with map title, mode, real squad count and
  one objective with progress;
- full-body operator centred, head/torso/boots visible with ground contact;
- kit summary and the single gold **DEPLOY** bottom-right;
- bottom-left session strip with real squad count, measured ping and operator.

Known gaps against the reference: the left card is ~23% wide vs the reference's
21.6%; the operator is still the procedural placeholder, not the final
anatomical ZERO; the harbor is more stylized than the approved cinematic
render; social controls are a status strip, not interactive chat.

Three lobby -> practice -> lobby loops, driven through the same `VF_Menu`
remote the UI buttons call (MCP mouse injection into menu buttons was
unreliable at this DPI):

| Loop | Deploy | After 2 s | Move in 0.5 s | Return |
|---|---|---|---|---|
| 1 | TrainingFacility, menu closed | still deployed, health 100 | 9.98 studs, Running | ready cleared, menu reopened |
| 2 | TrainingFacility, menu closed | still deployed, health 100 | 9.09 studs, Running | ready cleared, menu reopened |
| 3 | TrainingFacility, menu closed | still deployed, health 100 | 10.29 studs, Running | ready cleared, menu reopened |

The loop exposed a real bug: dying in practice reopened the lobby because the
death handler exempted only Dead Harbor. Fixed in `MenuApp.watchCharacter` to
exempt every active deployment, so TrainingSession keeps owning respawns.

Frame times (RenderStepped, 5 s, this laptop, Studio):

| Where | Frames | Avg | p50 | p95 | Worst | FPS |
|---|---|---|---|---|---|---|
| Lobby | 225 | 22.28 ms | 22.05 | 28.78 | 47.00 | 45.0 |
| Practice, no capture | 243 | 20.64 ms | 20.15 | 26.59 | 36.54 | 48.6 |
| Practice, video capture running | 170 | 29.47 ms | 29.06 | 35.95 | 39.44 | 34.0 |

The capture run is listed separately because recording inflates frame time.
Baseline before the recovery pass was 21.99 ms avg / 28.51 p95 / 34.12 worst.

Video artifact: `docs/evidence/QUALITY-01/loop-practice.mp4` (real gameplay
capture, 9.5 MB).

Bridge notes: after Play started, the Rojo plugin widget could not be
reconnected cleanly and applied partial diffs, leaving a duplicated legacy
branch in `MenuApp` and a stale line in `Screens`. The stale lines were removed
directly in Edit (content identical to the repo) and the place was saved as
**version 148** (not published). A clean Rojo reconnect is still recommended
before the next large sync.

## Branding follow-up (2026-12-23, owner directive)

- `src/shared/VantaLogo.luau` had an experience-specific bypass
  (`game.GameId == 10787650062`) that forced the hand-drawn procedural shield and
  never used the owner's real logo deck. Removed: it now uses
  `BrandAssets.LogoVanta` when an approved ID exists, otherwise the local
  `VantaLogoPixels` deck through EditableImage (verified working in this place),
  and only falls back to the procedural shield if EditableImage is unavailable.
  No asset ID was invented, no upload or permission change was made;
  `BrandAssets.LogoVanta`/`LogoStudio` remain 0.
- Small slots (header, deploy screen) request the emblem-only crop, preserving
  the deck's aspect ratio; the startup loading screen keeps the emblem crop
  because its separate "VANTA FRONT" title is the wordmark half of the lockup.
  The studio intro continues to use `StudioMark`, the local error302 fallback.
- Captured in Studio at **1344x756**: the header shows the real hexagon
  emblem with reticle and VF monogram instead of the plain diamond.
- Captured at **750x381** (iPhone 17 Pro landscape): header logo present, nav
  wraps, briefing and operator do not overlap the kit/Deploy, Deploy stays
  visible.
- The transient intro and loading-screen frames were not captured (short,
  skippable, timing-dependent); their logo paths are source-verified only.
- Place saved as **version 150**, not published.
- **Correction (2026-12-23):** the Play console reports
  `EditableImage is not accessible` for this experience, so the runtime header
  actually shows the procedural shield fallback, not the pixel deck. The
  pixel-deck path is only verified where EditableImage is allowed. No security
  setting was changed; enabling it belongs to the owner.

## NOT RUN / blocker

- Studio disconnected during the pass (`list_roblox_studios` returned no
  instances), so the corrected lobby has **no new screenshot or video yet**,
  and the responsive checks at 1344x756, 1920x1080, 873x401 and 844x390 are
  NOT RUN.
- Lobby -> practice -> lobby three consecutive times, two/three clients
  joining and leaving, touch and gamepad controls, and post-change frame times
  are NOT RUN.
- Game-feel repair of the residual slide/momentum stop and the input/camera
  audit is pending (the read-only audit was launched but had not returned).
- `zenith.glb` import is still blocked on an approved upload directory.

## Next exact steps

1. Reconnect Studio to place `85291622942077` (MCP server enabled).
2. Sync this working tree with Rojo, Play, and capture the lobby at 1344x756
   plus 873x401 and 844x390; compare against the reference regions.
3. Run lobby -> practice -> lobby three times, then two-client join/leave.
4. Re-measure frame times and the movement start/stop probe, then fix the
   residual stop behavior if it is not an intentional slide.
