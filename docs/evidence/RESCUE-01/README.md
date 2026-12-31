# RESCUE-01 — lobby framing, narrow CTA, gallery lighting recovery

Status: READY FOR REVIEW (2026-12-24). Local PlaceId 0 only. No commit, publish, upload, or live-place open.

## Build

- Branch: `codex/harbor-gameplay` (dirty tree preserved)
- Review place: `places/RESCUE-01-review.rbxl`
- Place SHA-256: `C498A94568F3E0A054721D63C6DE4E2B0F8AA052C902DAB45A8B78F46EDF906D`
- Work session: `places/RESCUE-01-work.rbxl` (same hash after save)
- Baseline preserved:
  - `places/LOBBY-04-review.rbxl` SHA-256 `2D1AC8EFFF068C67073FA3381E68A64165DE8E34FD22FC5F000142DB55164A1D`
  - `places/LOBBY-03-review.rbxl` SHA-256 `553EB0C10D7CA77C80E6BA26B6EA82E05FAA96399BA79A47CC04EAB060FA4FF9`
  - `places/ZERO-ARM-01-work.rbxl` SHA-256 `9C53B6A90D59305515EE6279279BB6917930330CDA6FF51F74B2DD08B09C71F9`
- Studio default Play viewport **873×484** (window resized **1280×752** for desktop captures)
- Narrow Play viewport **573×372** (window **980×640**)
- Reopened review Studio id after close: `c93c4606-3764-430f-860b-b5de259613f4`

## Live diagnosis (before stills)

Inspected `places/RESCUE-01-work.rbxl` copied from ZERO-ARM-01-work. Both arms were present. Planted idle played as `menu-idle-clip`. The three largest visual defects:

1. **Helmet clipped the top navigation** on desktop and narrow PLAY (`00_before_lobby.png`, `00_before_narrow.png`, `00_before_art.png`). The earlier Head-bone probe overstated clearance; the helmet mesh sits above the Head bone.
2. **Character cropped at the knees**, and the **narrow DEPLOY/kit covered the torso** (`00_before_narrow.png`).
3. **Dark washed gallery** with weak floor/character separation (`00_before_art.png`). Previous walk-in had slid; this pass kept the planted idle rather than reintroducing that failure.

Harbor deploy itself was readable (`00_before_harbor.png`). Walk used speed 14.

## What changed (source)

- `src/client/menu/LobbyStage.luau` — chrome-safe full-body gallery camera; extra helmet reserve; OPERATORS top reserve so the helmet stays below the tab bar and page title; gallery lighting held down so practicals shape the figure.
- `src/client/menu/Screens.luau` — stacked briefing and DEPLOY/kit narrowed so they no longer cover the hero.
- `src/client/menu/LobbyGallery.luau` — darker floor/inlay/plinth, lower key wash, stronger rim, readable dock window.

ZERO remains the approved human placeholder (`117912996699104`). Idle stays `menu-idle-clip`. No walk-in, weapons, combat, upload, or audio work.

## Commands run

```text
lune run tests/menu.spec.luau                    # 260 checks passed
selene src/client/menu/LobbyStage.luau src/client/menu/LobbyGallery.luau src/client/menu/Screens.luau
stylua --check src/client/menu/LobbyStage.luau src/client/menu/LobbyGallery.luau src/client/menu/Screens.luau
python scripts/studio/sync_studio_mcp.py --only src/client/menu/LobbyStage.luau --only src/client/menu/LobbyGallery.luau --only src/client/menu/Screens.luau --apply
python docs/evidence/RESCUE-01/studio_before.py
python docs/evidence/RESCUE-01/studio_before_harbor.py
python docs/evidence/RESCUE-01/studio_preview.py 04
python docs/evidence/RESCUE-01/studio_operators.py
python docs/evidence/RESCUE-01/studio_verify.py
python docs/evidence/RESCUE-01/studio_save_review.py
python docs/evidence/RESCUE-01/studio_reopen_review.py
python docs/evidence/RESCUE-01/studio_reopen_capture.py
```

Walkthrough video: Studio `screen_capture` frames in `walk_frames/` (JPEG bytes with `.png` names) converted to real PNG, then `ffmpeg -framerate 3` silent H.264. This is a continuous still sequence, not a native Studio recorder take.

## Evidence

| File | Role |
|---|---|
| `00_before_lobby.png` | Before: helmet/nav clip, knees cropped |
| `00_before_narrow.png` | Before: narrow DEPLOY covering the torso |
| `00_before_art.png` | Before: washed gallery |
| `00_before_harbor.png` | Before harbor FPS deploy |
| `05_lobby.png` / `21_reopen_lobby.png` | After desktop PLAY, full limbs, helmet clear |
| `09_narrow_play.png` / `23_reopen_narrow.png` | After narrow PLAY, DEPLOY clear of the body |
| `06_settings.png` / `22_reopen_settings.png` | SETTINGS + BACK |
| `07_operators.png` / `11_narrow_operators.png` | OPERATORS helmet clear |
| `14_harbor_tps.png` / `15_harbor_walk.png` | Neutral TPS exploration |
| `18_return_lobby.png` | Return to lobby, cursor restored |
| `walkthrough.mp4` | Silent lobby → TPS walk → return |

Logs: `studio-before.log`, `studio-before-harbor.log`, `studio-preview.log`, `studio-verify.log`, `studio-save-review.log`, `studio-reopen-review.log`, `studio-reopen-capture.log`.

## Before / after (honest)

| Area | Before | After (`21_reopen_lobby.png`, `23_reopen_narrow.png`) |
|---|---|---|
| Helmet | Crown into the nav | Helmet below nav on PLAY and OPERATORS |
| Limbs | Knees cropped | Full arms, legs, boots on the plinth |
| Narrow CTA | DEPLOY over the torso | DEPLOY/kit stay in the right band |
| Gallery | Dark wash, bright plate under boots | Darker floor, readable figure, dock window |
| Idle | Planted `menu-idle-clip` | Same planted idle; no sliding walk-in |

This is a recovery of framing and value separation, not a shipping environment. The terminal is still primitive stock materials plus reused licensed harbor meshes.

## Verified in Studio

- Reopened `places/RESCUE-01-review.rbxl`, PlaceId 0, Play desktop 873×484 and narrow 573×372.
- SETTINGS → BACK → OPERATORS → PLAY on desktop and narrow.
- Deploy, V to TPS, W walk (`z` 71.00 → -2.91 at speed 14), F2 pause, RETURN TO LOBBY.
- Cursor after return: `mouseBehavior=Default`, `mouseIcon=true`.
- One harbor walk frame-time sample: **18.44 ms**. Not an average/p95 measurement.
- Preserved place hashes unchanged. Live place `85291622942077` not opened.

## Known limits / NOT RUN

- Lobby ZERO remains a planted idle. A readable ordinary walk-in was not restored because the previous clip slid.
- Gallery and crane remain primitive composition. Poly Haven maps were not uploaded.
- Harbor exploration still shows the combat HUD, weapon viewmodel in FPS, and encounter bots. This pass did not add or test weapon/aim/combat changes.
- Narrow PLAY/OPERATORS can keep a gold focus ring on PLAY after tab clicks.
- Character lighting is still olive/flat compared with a finished hero pass.
- **1344×756, 750×381, touch, gamepad, two-client** NOT RUN.
- Full frame-time average/p95 NOT RUN.
