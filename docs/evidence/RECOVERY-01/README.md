# RECOVERY-01 — lobby presentation recovery

Status: READY FOR REVIEW (2026-12-24). Local PlaceId 0 Play of `places/RECOVERY-01-review.rbxl` shows a larger grounded human ZERO, a readable harbor lane, thinner lobby chrome, and three practice enter/return loops. 1344x756 and 750x381 were not captured. ZERO still has no idle clip. Logo still uses the shield fallback. No commit, publish, upload, or live-place open.

## Build

- Branch: `codex/harbor-gameplay`
- HEAD: `f6e344a` plus the preserved dirty tree
- Place: local `places/RECOVERY-01-review.rbxl`
- Place SHA-256: `D9A1CDE5FFA3BBAF9403C64A2C6C2C87493AE79A9657508461E16F23BC51E1EC`
- PlaceId 0. Live place `85291622942077` was not opened.
- Built from `places/ART-INTEGRATE-01-lobby-review.rbxl` plus current source. Approved harbor `112379228547797` and human ZERO `117912996699104` remain parked in the review file.

## Baseline

Command: `python docs/evidence/RECOVERY-01/studio_baseline.py`

Studio default Play viewport was **873x484**, not 1344x756. Device Simulator was listed open, but the simulation bar was not reachable through MCP, so the requested 1344x756 baseline could not be set. The physical display on this machine is 1280x800.

Observed baseline (`00_baseline_lobby.png`):

- Human ZERO present, static A-pose, bounding height 5.30, camera Z 20.20, FOV 32
- Curated harbor present
- Distant operator, dark foreground, heavy PLAY cards, shield logo fallback
- FPS n=112 avg 57.82 p95 low 35.23 avg 17.29 ms

## After

Command: `python docs/evidence/RECOVERY-01/studio_after.py` then `python docs/evidence/RECOVERY-01/studio_verify.py`

Same 873x484 viewport. `15_verify_lobby.png` measured ZERO screen occupancy **0.688** (332.8 px of 484).

| Check | Result |
|---|---|
| PLAY lobby | `10_after_lobby.png`, `14_play_after_tabs.png`, `15_verify_lobby.png` |
| ZERO | human-posed, IdlePlayback `posed-static`, height 5.60, arms down from authored rest |
| Harbor | curated, asphalt foreground, Scale 1.55 OffsetZ -6 |
| Tabs | LOADOUT `11_loadout.png`, OPERATORS `12_operators.png`, SETTINGS `13_settings.png` |
| SETTINGS BACK | clicked `Content.ScreenScroll.Header.Back`, returned to PLAY |
| Cursor in lobby | MouseIcon true, Default |
| Practice deploy x3 | health 100, FOV 80, LockCenter, icon hidden |
| Walk W 0.5 s x3 | about 7.2 studs each loop |
| Pause F2 x3 | MATCH MENU visible |
| RETURN TO LOBBY x3 | lobby restored, cursor Default, ZERO and harbor present |
| FPS after | n=121 avg 60.27 p95 low 54.69 avg 16.59 ms |
| Save | `save_place` wrote `places/RECOVERY-01-review.rbxl` |

Logs: `studio-baseline.log`, `studio-after.log`, `studio-verify.log`, `studio-pose-probe.log`.

## What changed

- PLAY camera pulled in; default 873x484 is treated as desktop framing
- Harbor brought forward so the lane fills the foreground
- Lobby lighting lifted; hero key/rim added; contact shadow under ZERO
- Human ZERO uses authored rest arms plus a small weight shift. A first Z-roll attempt made a T-pose and was discarded after a bone-axis probe
- Shared `MenuTheme.Chrome` tokens; thinner header/cards; DEPLOY gradient removed; caption minimum 12
- Menu restores the cursor; deploy reacquires mouse lock for keyboard play

Combat and weapon source were not edited in this ticket. PLAY-FEEL-01 dirty files remain in the tree.

## Gaps

- 1344x756 and 750x381 NOT RUN. Device Simulator reports open, but MCP cannot see or click the simulation bar, and this display is 1280x800.
- ZERO idle clip still absent. Preview is a posed static stance.
- Logo still shield fallback because EditableImage is unavailable on PlaceId 0. BrandAssets IDs remain 0.
- Touch, gamepad, and two-client checks NOT RUN.
- Helmeted ZERO still reads as a stylized import, not a final cinematic hero.

Open `places/RECOVERY-01-review.rbxl` in Studio and Play. Do not open live place `85291622942077` unless the owner asks.
