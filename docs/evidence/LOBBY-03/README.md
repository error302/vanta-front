# LOBBY-03 — lobby presentation and responsive pass

Status: READY FOR REVIEW (2026-12-24). Local PlaceId 0 Play of `places/LOBBY-03-review.rbxl`. Approved harbor and ZERO placeholder stay. NACRE/Rocketbox/KINETIC were not edited. No commit, publish, upload, or live-place open.

## Build

- Branch: `codex/harbor-gameplay`
- HEAD: `f6e344a` plus the preserved dirty tree
- Place: local `places/LOBBY-03-review.rbxl`
- Place SHA-256: `553EB0C10D7CA77C80E6BA26B6EA82E05FAA96399BA79A47CC04EAB060FA4FF9`
- Previous review preserved: `places/RECOVERY-02-review.rbxl` SHA-256 `B7623C7D62EACD2788D2AF9455F2D2437FEDB0FB428BBB2301A9B12AB2DC9207`
- PlaceId 0. Live place `85291622942077` was not opened.
- VANTA FRONT logo: local `vanta front logo.png` SHA-256 `38AA5BB8D487002CB9D89438AA939ACE8568A8513A99CFCEF99FFD14DC74E807`
- error302 Studios mark: local splash crop SHA-256 `7B6D482FC64D2EE0615176D7C61013C2698EB65D223A8EC24E0C98FFE5325565`

## What changed

- PLAY camera reserves GuiInset, top bar, stacked nav and footer so the helmet clears the navigation.
- ZERO faces the PLAY/OPERATORS camera in three-quarter. Harbor lane is unchanged.
- Header uses the local VANTA FRONT emblem. Lobby credit uses the local error302 mark.
- SETTINGS/OPERATORS BACK stays visible. Short OPERATORS keeps EQUIPPED on screen.
- Returning from a match releases the cursor (`MouseIconEnabled` true, `MouseBehavior` Default).
- Narrow PLAY uses the content-frame size. At 573x372 the briefing, kit and DEPLOY no longer cover each other, and DEPLOY stays on the right so ZERO remains visible.

## Commands

- `lune run tests/menu.spec.luau` — 259 checks passed
- `python docs/evidence/LOBBY-03/studio_final_capture.py`
- `python docs/evidence/LOBBY-03/studio_verify.py`
- `python docs/evidence/LOBBY-03/studio_confirm_lobby03.py`
- `python scripts/studio/sync_studio_mcp.py --apply` on the LOBBY-03 copy only
- `save_place` wrote `places/LOBBY-03-review.rbxl` only

Studio default Play viewport **873x484**. Captures are **1746x968**. Narrow window Play viewports **693x432** (capture 1386x864) and **573x372** (capture 1146x744).

| Check | Result |
|---|---|
| Desktop PLAY | `01_lobby.png` — helmet gap 32.0 px below navBottomView 105; soles Y=419.103 |
| Desktop OPERATORS | `02_operators.png` — BACK 88x36 visible; ZERO EQUIPPED |
| Desktop SETTINGS | `03_settings.png` — BACK visible |
| Return to lobby | `08_return_lobby.png` — menu open, cursor released, ZERO still planted |
| Mid PLAY 693x432 | `09_narrow_lobby.png` |
| Narrow PLAY 573x372 | `12_narrow_play.png` |
| Narrow SETTINGS / OPERATORS | `13_narrow_settings.png`, `14_narrow_operators.png` |
| Saved-place Play | `15_lobby03_place_play.png` |

## Limitations

- Exact 1344x756 and 750x381 were NOT RUN. Device Simulator cannot set those sizes through MCP. This display is 1280x800.
- Touch, gamepad and two-client NOT RUN.
- 573x372 PLAY hides the error302 credit because safe height is under 340. ZERO is smaller than the desktop framing.
- BrandAssets IDs remain 0. Logos render from the local pixel decks through EditableImage on this PlaceId 0 session.
- No weapon/loadout mechanics or combat systems were edited.
