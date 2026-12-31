# LOBBY-06 — menu type scale, spacing, and safe areas

Status: READY FOR REVIEW (2026-12-24). Local PlaceId 0 only. No commit, publish, upload, or live-place open.

## Build

- Branch: `codex/harbor-gameplay` (dirty tree preserved)
- Review place: `places/LOBBY-06-review.rbxl`
- Place SHA-256: `DDD93B51BC06F616C35375B3F5930CC70E0F838B8547226177438141AB7EDE2F`
- Work session: `places/LOBBY-06-work.rbxl` (same hash after save)
- Baseline preserved:
  - `places/LOBBY-05-review.rbxl` SHA-256 `694B09DDFE83EE84B7C7AFBAA99F32EBAC3A2822C05622A4BBA480A7A95F3333`
  - `places/RESCUE-01-review.rbxl` SHA-256 `C498A94568F3E0A054721D63C6DE4E2B0F8AA052C902DAB45A8B78F46EDF906D`
  - `places/LOBBY-04-review.rbxl` SHA-256 `2D1AC8EFFF068C67073FA3381E68A64165DE8E34FD22FC5F000142DB55164A1D`
  - `places/LOBBY-03-review.rbxl` SHA-256 `553EB0C10D7CA77C80E6BA26B6EA82E05FAA96399BA79A47CC04EAB060FA4FF9`
  - `places/ZERO-ARM-01-work.rbxl` SHA-256 `9C53B6A90D59305515EE6279279BB6917930330CDA6FF51F74B2DD08B09C71F9`
- Studio default Play viewport **873×484** (window resized **1280×752** for desktop captures)
- Narrow Play viewport **573×372** (window **980×640**)
- Reopened review Studio id after close: `01485d7b-2706-4de2-938c-c665776c8d8c`
- Tools: Rojo 7.7.1, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0

## Live diagnosis (before stills)

Inspected live Studio on `places/LOBBY-05-review.rbxl` first. Edit mode, PlaceId 0. Source sync reported 117 mapped scripts unchanged; no unsaved Studio script drift. Copied that place to `places/LOBBY-06-work.rbxl`. LOBBY-05-review hash stayed `694B09DD…F3333` after close without save.

The three largest remaining menu defects:

1. **PLAY chrome cramped** (`00_before_play.png`). Briefing, kit and DEPLOY sat close to the header and footer.
2. **Secondary pages tight** (`00_before_settings.png`, `00_before_operators.png`, `00_before_store.png`). Small type, short cards, footer credit close to the last visible row.
3. **Narrow pages collided** (`00_before_narrow_play.png`, `00_before_narrow_operators.png`). PLAY hid or crushed OBJECTIVE; OPERATORS cards were small and tight.

## What changed (source)

- `src/shared/Config/MenuTheme.luau` — readable type scale, shared `ChromeLayout` margins/header/footer, compact header padding, short-landscape chrome.
- `src/client/menu/MenuApp.luau` — applies the shared chrome; stacked nav uses the chrome gap.
- `src/client/menu/LobbyStage.luau` — camera reserve follows the same chrome metrics.
- `src/client/menu/Screens.luau` — page header 30/13, card gaps 16, PLAY briefing spacing, SETTINGS row height, STORE chips kept on the first fold.
- `src/client/menu/Components.luau` — BACK minimum 96×40; compact page header option.
- `src/client/menu/Armory.luau` — OPERATORS/LOADOUT header spacing; short landscape OPERATORS uses a 3-column compact roster with readable names and EQUIPPED.
- `src/client/menu/RankBadge.luau` — rank/level/XP type sizes raised.
- `tests/menu.spec.luau` — 265 checks, including LOBBY-06 type, margin, footer and compact-header assertions.

Original VANTA FRONT / error302 branding and the current ZERO design were kept. No new models or folders. Combat, weapons, targeting, tactics, music and audio were not changed.

## Commands run

```
lune run tests/menu.spec.luau                 # 265 checks passed
selene src/shared/Config/MenuTheme.luau src/client/menu/MenuApp.luau src/client/menu/Components.luau src/client/menu/Screens.luau src/client/menu/Armory.luau src/client/menu/LobbyStage.luau src/client/menu/RankBadge.luau
stylua --check src/shared/Config/MenuTheme.luau src/client/menu/MenuApp.luau src/client/menu/Components.luau src/client/menu/Screens.luau src/client/menu/Armory.luau src/client/menu/LobbyStage.luau src/client/menu/RankBadge.luau tests/menu.spec.luau
python docs/evidence/LOBBY-06/studio_open_work.py
python docs/evidence/LOBBY-06/studio_capture.py 00_before LOBBY-06-work
python docs/evidence/LOBBY-06/studio_probe_layout.py
python docs/evidence/LOBBY-06/studio_capture.py 05_after LOBBY-06-work
python docs/evidence/LOBBY-06/studio_save_review.py
python docs/evidence/LOBBY-06/studio_reopen_review.py
python docs/evidence/LOBBY-06/studio_capture.py 21_reopen LOBBY-06-review
```

Intermediate captures `01_after_*` through `04_after_*` record the spacing regressions found and corrected before save: narrow PLAY SQUAD/OBJECTIVE overlap, narrow OPERATORS collapse, STORE chip clip.

## Stills

| File | What it shows |
|---|---|
| `00_before_play.png` / `00_before_settings.png` / `00_before_operators.png` | Baseline desktop PLAY, SETTINGS, OPERATORS |
| `00_before_loadout.png` / `00_before_challenges.png` / `00_before_store.png` / `00_before_career.png` | Baseline remaining desktop pages |
| `00_before_narrow_play.png` / `00_before_narrow_settings.png` / `00_before_narrow_operators.png` | Baseline narrow PLAY, SETTINGS, OPERATORS |
| `05_after_play.png` / `21_reopen_play.png` | After desktop PLAY |
| `05_after_settings.png` / `21_reopen_settings.png` | After desktop SETTINGS |
| `05_after_operators.png` / `21_reopen_operators.png` | After desktop OPERATORS |
| `05_after_loadout.png` / `05_after_challenges.png` / `05_after_store.png` / `05_after_career.png` | After remaining desktop pages |
| `21_reopen_loadout.png` / `21_reopen_challenges.png` / `21_reopen_store.png` / `21_reopen_career.png` | Reopened remaining desktop pages |
| `05_after_narrow_play.png` / `21_reopen_narrow_play.png` | After narrow PLAY, SQUAD and OBJECTIVE separated |
| `05_after_narrow_settings.png` / `21_reopen_narrow_settings.png` | After narrow SETTINGS |
| `05_after_narrow_operators.png` / `21_reopen_narrow_operators.png` | After narrow OPERATORS, roster and EQUIPPED usable |

Logs: `studio-open-work.log`, `studio-00_before.log`, `studio-05_after.log`, `studio-save-review.log`, `studio-reopen-review.log`, `studio-21_reopen.log`.

## Before / after (honest)

| Area | Before | After (`21_reopen_*`) |
|---|---|---|
| Desktop PLAY | Tight briefing and footer | More open header, briefing and DEPLOY; still not a finished AAA frame |
| Desktop SETTINGS / CHALLENGES / CAREER | Smaller type, credit close to last row | Larger type and card gaps; last rows still scroll; credit sits below the content band |
| Desktop OPERATORS | Readable but tight cards | Same roster, more header room |
| Desktop STORE | Chips visible | Chips visible; sit close to the footer |
| Desktop LOADOUT | Dense tray | Still dense |
| Narrow PLAY | OBJECTIVE hidden or overlapping SQUAD | SQUAD and OBJECTIVE separated; kit labels remain tight |
| Narrow OPERATORS | Small 3-column cards | Compact name cards, no portraits, EQUIPPED visible, no overlap |
| Narrow SETTINGS | Steppers visible | Steppers visible; one full row plus the next row peek |
| Character / gallery | Olive ZERO, primitive gallery | Unchanged |

This is a spacing and typography pass. It is not a finished AAA studio menu, environment, or character look.

## Verified in Studio

- Reopened `places/LOBBY-06-review.rbxl`, PlaceId 0, Play desktop 873×484 and narrow 573×372.
- PLAY, LOADOUT, OPERATORS, CHALLENGES, STORE, SETTINGS and CAREER opened from the existing nav.
- Narrow SETTINGS BACK returned to PLAY; narrow OPERATORS opened after BACK.
- Probe on the work session: desktop content `835×315`, narrow content `541×190`; narrow PLAY squad ended above OBJECTIVE.
- Preserved place hashes unchanged. Live place `85291622942077` not opened.

## Known limits / NOT RUN

- The menu is cleaner and more readable. It is not yet at a finished AAA studio standard.
- ZERO remains olive/flat. Gallery and crane remain primitive.
- LOADOUT tray remains dense.
- Narrow OPERATORS drops portraits to keep names and EQUIPPED readable.
- SETTINGS, CHALLENGES, CAREER and STORE still scroll on 873×484; the last visible row is clipped by the fold.
- STORE status chips sit close to the footer credit.
- Narrow PLAY kit labels (CLASS / PRIMARY / SECONDARY) remain tight.
- **1344×756, 750×381, touch, gamepad, two-client** NOT RUN.
- Full frame-time average/p95 NOT RUN.
