# RECOVERY-02 — lobby ZERO grounding

Status: READY FOR REVIEW (2026-12-24). Local PlaceId 0 Play of `places/RECOVERY-02-review.rbxl` shows ZERO standing on the harbor asphalt, with both boots meeting the deck and a contact shadow under the soles. The rejected RECOVERY-01 float is fixed. 1344x756 and 750x381 were not captured. Logo still uses the shield fallback. No commit, publish, upload, or live-place open.

## Build

- Branch: `codex/harbor-gameplay`
- HEAD: `f6e344a` plus the preserved dirty tree
- Place: local `places/RECOVERY-02-review.rbxl`
- Place SHA-256: `B7623C7D62EACD2788D2AF9455F2D2437FEDB0FB428BBB2301A9B12AB2DC9207`
- PlaceId 0. Live place `85291622942077` was not opened.
- Built from `places/RECOVERY-01-review.rbxl` plus current source.

## Why RECOVERY-01 floated

Operator and harbor share the same Workspace camera. The float was a planting bug, not a separate viewport.

Runtime probe of the RECOVERY-01 composition (`studio-probe-ground.log`):

- Transparent `RootPart` bottom Y=420.000, screen y=414.8
- Visible boot MeshParts min Y=422.071, screen y=291–292
- Contact oval Y=420.030, screen y=413.0
- Harbor `Plane` Y=419.102
- `GetBoundingBox` included the RootPart, so scale and plant used the invisible collider. Visible soles sat about 2.97 studs above the asphalt. The director’s 1746x968 read of boots y≈580 and oval y≈826 matches those viewport projections.

## After

Commands:

- `python docs/evidence/RECOVERY-02/studio_probe_ground.py`
- `python docs/evidence/RECOVERY-02/studio_capture.py`
- `python docs/evidence/RECOVERY-02/studio_menus.py`
- `python docs/evidence/RECOVERY-02/studio_operators.py`

Studio default Play viewport **873x484**. Captures are **1746x968**.

| Check | Result |
|---|---|
| PLAY lobby | `01_lobby.png` |
| Feet / ground crop | `02_feet_contact.png` |
| Later idle frame | `03_lobby_idle_later.png` |
| Visible soles | Y=419.103 on deck Y=419.103 |
| Visible height | 5.600 |
| Helmet | below top nav |
| Boots | above footer, on the asphalt |
| Fake oval | removed |
| Contact shadows | `FootShadowL` / `FootShadowR` under the boots |
| Stance | arms at the sides, hand span ≈0.72 |
| Idle | `menu-idle-clip` from local `VF_ZERO_MenuIdle_Prototype_4s` |
| LOADOUT / OPERATORS / SETTINGS | opened; PLAY restored |
| OPERATORS full body | `06_operators.png` after camera pullback |

**Visually grounded: yes.** `01_lobby.png` and `02_feet_contact.png` show both boots on the same asphalt as the contact shadow. The head is below the top navigation and the boots clear the footer.

## What changed

- Scale and plant from visible MeshParts, ignoring the transparent RootPart
- Plant ZERO on the harbor `Plane` instead of assuming Y=420
- PLAY camera framed from that deck so the helmet clears the nav and the boots clear the footer
- Detached oval removed; per-boot contact shadows sit on the floor under the feet
- Upper-arm adduction so the imported A-pose becomes a restrained standing stance
- Cosmetic idle baked from the local GLB clip onto the existing ZERO bones. The imported place model still has 0 Animation / 0 KeyframeSequence; no upload was made
- OPERATORS camera pulled back so the taller planted figure keeps its boots above the rotate bar

Combat and weapon source were not edited in this ticket.

## Gaps

- 1344x756 and 750x381 NOT RUN. Device Simulator bar was unreachable in earlier tickets, and this display is 1280x800.
- Logo still shield fallback because EditableImage is unavailable on PlaceId 0.
- LOADOUT still shows ZERO behind the weapon bench, as in RECOVERY-01.
- ZERO remains the approved stylized import. Original character art is the next task.
- Touch, gamepad, and two-client checks NOT RUN.

Open `places/RECOVERY-02-review.rbxl` in Studio and Play. Do not open live place `85291622942077` unless the owner asks.
