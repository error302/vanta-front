# LOBBY-05 — mouse BACK focus, gallery floor, character lighting

Status: READY FOR REVIEW (2026-12-24). Local PlaceId 0 only. No commit, publish, upload, or live-place open.

## Build

- Branch: `codex/harbor-gameplay` (dirty tree preserved)
- Review place: `places/LOBBY-05-review.rbxl`
- Place SHA-256: `694B09DDFE83EE84B7C7AFBAA99F32EBAC3A2822C05622A4BBA480A7A95F3333`
- Work session: `places/LOBBY-05-work.rbxl` (same hash after save)
- Baseline preserved:
  - `places/RESCUE-01-review.rbxl` SHA-256 `C498A94568F3E0A054721D63C6DE4E2B0F8AA052C902DAB45A8B78F46EDF906D`
  - `places/LOBBY-04-review.rbxl` SHA-256 `2D1AC8EFFF068C67073FA3381E68A64165DE8E34FD22FC5F000142DB55164A1D`
  - `places/LOBBY-03-review.rbxl` SHA-256 `553EB0C10D7CA77C80E6BA26B6EA82E05FAA96399BA79A47CC04EAB060FA4FF9`
  - `places/ZERO-ARM-01-work.rbxl` SHA-256 `9C53B6A90D59305515EE6279279BB6917930330CDA6FF51F74B2DD08B09C71F9`
- Studio default Play viewport **873×484** (window resized **1280×752** for desktop captures)
- Narrow Play viewport **573×372** (window **980×640**)
- 1920×1080 window try yielded Play viewport **888×547**, not 1344×756
- Reopened review Studio id after close: `3cec8e2c-0fa1-4b98-812e-e0ead4ea6317`
- Tools: Rojo 7.7.1, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0

## Live diagnosis (before stills)

Inspected `places/LOBBY-05-work.rbxl` copied from RESCUE-01-review. Helmet clearance, full limbs, and narrow DEPLOY from RESCUE-01 still held. Planted idle played as `menu-idle-clip`. The three largest remaining lobby defects:

1. **Gold PLAY focus box after mouse BACK** (`00_before_back_focus.png`). Probe after SETTINGS BACK: `selected=Players.ronin_716.PlayerGui.VF_Menu.Root.Nav.Nav_play`, preferred KeyboardAndMouse.
2. **Character still washed olive/flat** (`00_before_art.png`).
3. **Gallery floor still light/primitive** (`00_before_art.png`, `00_before_lobby.png`).

## What changed (source)

- `src/client/menu/MenuApp.luau` — ScreenGui `VFFocusRing` starts false. Mouse/touch clears it. Gamepad or keyboard nav keys set it. BACK restores `SelectedObject` only when the focus ring is wanted; otherwise it clears selection.
- `src/client/menu/Components.luau` — `SelectionGained` paints the gold box only for Gamepad preferred input or `VFFocusRing==true`.
- `src/client/menu/LobbyGallery.luau` — darker concrete floor/inlay; key 3.35; rim 6.2; fill 0.38.
- `src/client/menu/LobbyStage.luau` — gallery Ambient `161C26`, OutdoorAmbient `243444`, Brightness 0.72, Diffuse 0.18, Specular 0.56, Exposure -0.18.

ZERO remains the approved human placeholder (`117912996699104`). Idle stays `menu-idle-clip`. No walk-in, weapons, combat, upload, or audio work. KINETIC/Rocketbox/NACRE were not resumed.

## Commands run

```text
lune run tests/menu.spec.luau                    # 260 checks passed
selene src/client/menu/LobbyStage.luau src/client/menu/LobbyGallery.luau src/client/menu/MenuApp.luau src/client/menu/Components.luau
stylua --check src/client/menu/LobbyStage.luau src/client/menu/LobbyGallery.luau src/client/menu/MenuApp.luau src/client/menu/Components.luau
rojo build -o places/LOBBY-05-rojo-check.rbxl    # exit 0; temp file removed
python scripts/studio/sync_studio_mcp.py --only src/client/menu/LobbyStage.luau --only src/client/menu/LobbyGallery.luau --only src/client/menu/MenuApp.luau --only src/client/menu/Components.luau --apply
python docs/evidence/LOBBY-05/studio_open_work.py
python docs/evidence/LOBBY-05/studio_before.py
python docs/evidence/LOBBY-05/studio_preview.py 01
python docs/evidence/LOBBY-05/studio_back_probe.py
python docs/evidence/LOBBY-05/studio_preview.py 02
python docs/evidence/LOBBY-05/studio_wide_try.py
python docs/evidence/LOBBY-05/studio_save_review.py
python docs/evidence/LOBBY-05/studio_reopen_review.py
python docs/evidence/LOBBY-05/studio_reopen_capture.py
```

Studio `screen_capture` writes JPEG bytes even when the filename ends in `.png`.

`studio_preview.py 01` captured desktop after stills, then failed on the OPERATORS BACK path. The live OPERATORS BACK instance is `LocalPlayer.PlayerGui.VF_Menu.Root.Content.OperatorsFrame.PageHeader.Back`. `02` used that path.

## Evidence

| File | Role |
|---|---|
| `00_before_lobby.png` | Before desktop PLAY |
| `00_before_art.png` | Before art-only gallery |
| `00_before_back_focus.png` | Before: gold PLAY box after SETTINGS BACK |
| `00_before_narrow.png` | Before narrow PLAY; PLAY still selected |
| `02_lobby.png` / `21_reopen_lobby.png` | After desktop PLAY, underline only |
| `02_art.png` | After art-only: darker floor; ZERO still olive |
| `02_settings.png` / `02_back_focus.png` / `22_reopen_back_focus.png` | SETTINGS BACK, no gold PLAY box |
| `02_operators.png` / `02_ops_back.png` | OPERATORS and OPERATORS BACK |
| `02_narrow.png` / `23_reopen_narrow.png` | Narrow PLAY, DEPLOY clear of ZERO |
| `02_narrow_back.png` / `24_reopen_narrow_back.png` | Narrow SETTINGS BACK, underline only |

Logs: `studio-open-work.log`, `studio-before.log`, `studio-preview.log`, `studio-wide-try.log`, `studio-save-review.log`, `studio-reopen-review.log`, `studio-reopen-capture.log`.

## Before / after (honest)

| Area | Before | After (`21_reopen_lobby.png`, `22_reopen_back_focus.png`, `23_reopen_narrow.png`) |
|---|---|---|
| Mouse BACK | Gold PLAY box; SelectedObject = Nav_play | PLAY underline only; SelectedObject nil |
| Gallery floor | Lighter primitive concrete | Darker charcoal floor and inlay |
| Character | Olive/flat | Still olive/flat on the licensed ZERO mesh |
| Helmet / limbs / narrow CTA | Held from RESCUE-01 | Still held |
| Idle | Planted `menu-idle-clip` | Same planted idle |

This is a lobby UX and value-separation pass, not a finished environment or character look.

## Verified in Studio

- Reopened `places/LOBBY-05-review.rbxl`, PlaceId 0, Play desktop 873×484 and narrow 573×372.
- SETTINGS → BACK on desktop and narrow: `selected=nil`, `focusRing=false`, no gold PLAY box.
- OPERATORS → BACK on desktop: `selected=nil`, `focusRing=false`.
- Idle playback `menu-idle-clip`.
- Preserved place hashes unchanged. Live place `85291622942077` not opened.

## Known limits / NOT RUN

- Lobby ZERO remains a planted idle. Walk-in was not restored.
- Gallery and crane remain primitive composition.
- Character lighting is still olive/flat compared with a finished hero pass. Further lighting around the licensed mesh did not change that read.
- Harbor exploration still shows the combat HUD. This pass did not add or test weapon/aim/combat changes.
- Gamepad focus-ring restoration was implemented and not play-tested.
- **1344×756, 750×381, touch, gamepad, two-client** NOT RUN.
- Full frame-time average/p95 NOT RUN.
