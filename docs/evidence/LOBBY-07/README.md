# LOBBY-07 — saved-place menu merge, layout, lighting, gallery depth

Status: **READY FOR REVIEW** (2026-12-24). Local PlaceId 0 only. No commit, publish, upload, or live-place open. Not AAA and not DONE.

## Build

- Branch: `codex/harbor-gameplay` (dirty tree preserved)
- Studio session at capture: `places/LOBBY-07-work.rbxl` (PlaceId 0, Edit after Play)
- Review place: `places/LOBBY-07-review.rbxl` (same bytes as the saved work place)
- Place SHA-256: `4F36C3ACF8F2898DDAAB3944898F542186EF237DE15D3C9F1EB3355F37E3226C`
- Previous LOBBY-07 hash `470AF233C0220B6F077A3B5D2F48BFBFFBB7E03CF6F0803505C6776D3F12BF97` is superseded
- LOBBY-06 hash stayed `DDD93B51BC06F616C35375B3F5930CC70E0F838B8547226177438141AB7EDE2F`
- Preserved hashes unchanged: LOBBY-05, RESCUE-01, LOBBY-04, LOBBY-03, ZERO-ARM-01-work
- Studio Play viewport **873×484** and **573×372**. Maximize still reported **873×484**, so **1344×756 exact was NOT RUN**
- Source gate: 117 mapped scripts matched the repo after sync (`same=117`)
- Tools: Lune menu.spec **269** checks passed

## How to open the right place

1. Open **`places/LOBBY-07-review.rbxl`** in Roblox Studio (PlaceId 0, not published). The current Studio window is the matching work copy `LOBBY-07-work.rbxl` with the same hash.
2. Play solo at **873×484** and **573×372**.
3. Compare `docs/evidence/LOBBY-07/00_before_*` and `12_final_*` with the new **`14_final_*`** stills.
4. Rollback visual baseline: `places/LOBBY-06-review.rbxl`. Do not open live place `85291622942077` unless the owner asks.

## What this pass changed

- `src/client/menu/Screens.luau` — page headers use LayoutOrder 0 and cards take the next order, so CAREER/STORE titles sit at the top. Compact SETTINGS/CAREER/CHALLENGES/STORE fit 873×484 without scroll. STORE chips stay inside the catalog card. Narrow PLAY kit labels have more padding; the narrow session strip is shortened so it does not clip.
- `src/client/menu/Armory.luau` — compact LOADOUT drops planned FRAG/SMOKE/PERKS tiles. Narrow OPERATORS portraits pull back so ZERO reads as a figure; names and EQUIPPED stay on screen.
- `src/client/menu/HumanZeroPreview.luau` — MeshPart and SurfaceAppearance colors stay white so Overlay maps are not crushed by import grey.
- `src/client/menu/LobbyGallery.luau` / `LobbyStage.luau` — cooler fill, bay paint, window column, back beam, pendant, crate stack, lobby ColorCorrection. ZERO is not replaced.

## Commands run

```
python docs/evidence/LOBBY-07/studio_inspect.py
python scripts/studio/sync_studio_mcp.py
python scripts/studio/sync_studio_mcp.py --apply
lune run tests/menu.spec.luau
python docs/evidence/LOBBY-07/studio_capture.py 13_pass LOBBY-07-work
python docs/evidence/LOBBY-07/studio_probe_scroll.py
python docs/evidence/LOBBY-07/studio_capture.py 14_final LOBBY-07-work
```

`studio_capture.py` now stops Play and saves the LOBBY-07 place. Last capture log ends with SAVE and hash `4F36C3AC…226C`, not STOPPED_NO_SAVE.

Scroll probe at 873×484 after the 13_pass save: SETTINGS, CHALLENGES, STORE, CAREER all reported `canvas=781.140015, 315 window=781.140015, 315 enabled=false`.

## Owner-facing stills (`14_final_*`)

| File | What it shows |
|---|---|
| `14_final_play.png` | PLAY at 873×484 |
| `14_final_loadout.png` / `14_final_operators.png` | LOADOUT and OPERATORS |
| `14_final_challenges.png` / `14_final_store.png` / `14_final_settings.png` / `14_final_career.png` | Secondary pages |
| `14_final_narrow_play.png` / `14_final_narrow_settings.png` / `14_final_narrow_operators.png` | Narrow 573×372 |
| `14_final_wide_play.png` / `14_final_wide_settings.png` / `14_final_wide_loadout.png` | Maximize pass; viewport stayed 873×484 |

## Defect review from saved-place stills

| Listed defect | `14_final_*` result |
|---|---|
| SETTINGS / CHALLENGES / CAREER / STORE need scroll at 873×484 | **Fixed in stills.** Full pages visible. Probe confirmed ScrollingEnabled false. |
| STORE chips sit on the footer | **Fixed.** Title and BACK at top; chips sit in the catalog card above empty space. |
| CAREER / STORE header at the bottom | **Fixed.** Titles and BACK are at the top. |
| Narrow OPERATORS portraits, names, EQUIPPED | **Fixed for readability.** ZERO portrait shows helmet and vest; PHANTOM / RONIN / PROTOCOL-09 and EQUIPPED are readable. |
| Narrow PLAY kit labels tight | **Fixed.** ASSAULT and ARC-7 · SPARK have padding; strip reads `SOLO // 2ms // ZERO`. |
| LOADOUT dense | **Improved, still busy.** Planned tray tiles are gone; five loadout slots and the stats card remain. |
| Gallery primitive | **Improved, still a simple room.** Bay paint, crate, and dock window are visible; architecture is still sparse. |
| ZERO olive / flat | **Still olive.** Mesh and SurfaceAppearance colors are white. The authored ColorMap `rbxassetid://136574955705992` still reads olive/khaki. ZERO was not replaced. |

This is a saved-place layout, lighting, and gallery-depth pass. It is not a finished AAA menu.

## NOT RUN

- **1344×756 exact** — NOT RUN. Capture maximize left the Play viewport at 873×484.
- **Touch** — NOT RUN. No touch device session in this pass.
- **Gamepad** — NOT RUN. No controller session in this pass.
- **Two-client** — NOT RUN. Solo Play only.
- Live place `85291622942077` was not opened.
