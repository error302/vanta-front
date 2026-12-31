# LOBBY-04 — Dead Harbor terminal gallery art reset

Status: READY FOR REVIEW (2026-12-24). Functional LOBBY-03 behavior preserved; lobby hero art and quiet UI hierarchy replaced the rejected green container corridor. Local PlaceId 0 only. No commit, publish, upload, or live-place open.

## Build

- Branch: `codex/harbor-gameplay` (dirty tree preserved)
- Review place: `places/LOBBY-04-review.rbxl`
- Place SHA-256: `2D1AC8EFFF068C67073FA3381E68A64165DE8E34FD22FC5F000142DB55164A1D`
- Work session: `places/LOBBY-04-work.rbxl` (same hash after save)
- Baseline preserved: `places/LOBBY-03-review.rbxl` SHA-256 `553EB0C10D7CA77C80E6BA26B6EA82E05FAA96399BA79A47CC04EAB060FA4FF9`
- Studio default Play viewport **873×484** (window resized **1280×752** for desktop captures)
- Narrow Play viewport **573×372** (window **980×640**)

## What changed (source)

- `src/client/menu/LobbyGallery.luau` — charcoal terminal interior; hides green corridor meshes; cool dock window; amber practicals; readable crane silhouette; reused licensed harbor meshes as distant shapes only.
- `src/shared/Config/LobbyEnvironment.luau` — `InteriorGallery = true` (set `false` to restore LOBBY-03 harbor backdrop).
- `src/client/menu/LobbyStage.luau` — interior lighting, portrait camera (hero on right ~45%, UI band left), rain off in gallery mode.
- `src/client/menu/MenuApp.luau`, `MenuTheme.luau`, `Screens.luau` — quiet near-black PLAY panels, stronger type, thin amber rule, fewer strokes; nav/settings/cursor/responsive behavior unchanged.

ZERO remains the approved human placeholder (`117912996699104`). No operator/weapon/combat edits.

## Commands run

```text
lune run tests/menu.spec.luau                    # 260 checks passed
python scripts/studio/sync_studio_mcp.py --only src/client/menu --only src/shared/Config --apply
python docs/evidence/LOBBY-04/studio_before.py
python docs/evidence/LOBBY-04/studio_art_capture.py
python docs/evidence/LOBBY-04/studio_verify.py
python docs/evidence/LOBBY-04/studio_final_capture.py
python docs/evidence/LOBBY-04/studio_save_lobby04.py
```

Play captures focus the viewport (`user_mouse_input` on the harbor side) before `screen_capture`. Art-only still hides `VF_Menu` in client Luau first.

## Evidence (same Studio session scale; PNG bytes on disk)

| File | Role |
|---|---|
| `00_before_lobby03.png` | LOBBY-03 baseline (green container corridor, full-body ZERO) |
| `01_art_only.png` | LOBBY-04 art-only terminal portrait (UI hidden) |
| `03_lobby.png` | Desktop PLAY with quiet UI |
| `04_settings.png` | Desktop SETTINGS + BACK |
| `05_operators.png` | Desktop OPERATORS |
| `06_play_return.png` | PLAY after tab return (framing reference) |
| `07_narrow_play.png` | Narrow stacked PLAY |
| `08_narrow_settings.png` | Narrow SETTINGS |
| `09_narrow_operators.png` | Narrow OPERATORS |
| `10_narrow_return.png` | Narrow PLAY return |

Logs: `studio-before.log`, `studio-verify.log`, `studio-save-lobby04.log`.

## Before / after (honest)

| Area | LOBBY-03 (`00_before`) | LOBBY-04 (`01_art_only`, `03_lobby`) |
|---|---|---|
| Hero set | Green shipping-container lane, wet asphalt | Dark concrete/brushed-steel terminal, dock window, cool exterior |
| Lighting | Dusk ambient flattening containers | Low ambient, amber practicals + cool window rim on ZERO |
| ZERO framing | Small full-body center | Close three-quarter portrait on the right; face/goggles readable in art still |
| UI | Glassy cards over corridor | Near-black briefing/kit, amber DEPLOY, left gradient for readability |
| Crane read | Container-yard props | Licensed meshes parked outside glass; **plus** original primitive crane silhouette because imported crane mesh does not read as a crane |

This is a visible step over LOBBY-03, not a shipping-quality environment pass: materials are mostly Roblox stock plus existing imported meshes; the terminal is primitive composition.

## Verified in Studio

- Menu navigation: PLAY → SETTINGS → BACK → OPERATORS → PLAY (`studio_verify.py`).
- Cursor on menu open: `mouseBehavior=Default`, `mouseIcon=true` (verify log).
- `LOBBY-03-review.rbxl` hash unchanged after work.
- Live place `85291622942077` not opened.

## Known limits / NOT RUN

- **Imported crane**: `Cube.001_Material.001_0` (mesh `137370831671472`) is an untextured lump; readable crane is the added primitive silhouette. Full JakeBradley crane GLB was not uploaded this pass.
- **Poly Haven**: CC0 maps on disk under `local-work/art-sources/` were **not** newly imported to Roblox (no-upload rule).
- **Helmet headroom**: Desktop PLAY/OPERATORS portrait is tight under the Roblox top inset; goggles clear in `06_play_return.png` but margin is smaller than LOBBY-03’s measured pixel gap.
- **Narrow stacked PLAY (573×372)**: Full-width briefing still covers the torso; goggles can show in the right band but not a clean bust portrait.
- **1344×756, 750×381, touch, gamepad, two-client** NOT RUN.
- **Performance/frame time** NOT RUN this pass.
- **BrandAssets** IDs remain 0; local pixel-deck logos on PlaceId 0 (same as LOBBY-03).

## Rollback

- Art: `LobbyEnvironment.InteriorGallery = false` restores curated corridor backdrop without removing `LobbyGallery`.
- Place: open `places/LOBBY-03-review.rbxl` (hash above).

## Parked quality benchmark (noncombat)

Mohammed’s Threads gameplay reference (visible video only, audio not reviewed) is noted for the **next** noncombat visual review, not this LOBBY-04 scope: `docs/evidence/VISUAL-REF-THREADS-01/README.md`. Carry silhouette readability, ground contact/shadow, smooth follow camera, and value separation — not HUD, weapons, or combat staging.