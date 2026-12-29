# Vanta Front: one canonical workspace

The only Vanta Front project on the Desktop is VANTA_FRONT_AGENT_PACK. Do all development here. Do not create sibling project copies. Existing Git history, working tree, source, assets, and places stay in their existing locations. Use Git branches and targeted patches; do not overwrite work in progress.

## Source of truth

The only working experience is VANTA FRONT: Studio name `vanta front`, PlaceId `85291622942077`, universe `10787650062`. Do all Studio work there. Do not open, save, or create another experience or another review place.

## Leftover local copies

These PlaceId 0 files are historical agent copies. They are not the destination. Do not open them.

- Latest leftover lobby copy: `places/LOBBY-07-review.rbxl` SHA-256 `4F36C3ACF8F2898DDAAB3944898F542186EF237DE15D3C9F1EB3355F37E3226C` (same bytes as `places/LOBBY-07-work.rbxl`). Evidence `docs/evidence/LOBBY-07/README.md`.
- Previous lobby presentation review, preserved: `places/LOBBY-06-review.rbxl` SHA-256 `DDD93B51BC06F616C35375B3F5930CC70E0F838B8547226177438141AB7EDE2F` (private, local PlaceId 0). Evidence `docs/evidence/LOBBY-06/README.md`.
- Previous lobby presentation review, preserved: `places/LOBBY-05-review.rbxl` SHA-256 `694B09DDFE83EE84B7C7AFBAA99F32EBAC3A2822C05622A4BBA480A7A95F3333` (private, local PlaceId 0). Evidence `docs/evidence/LOBBY-05/README.md`.
- Previous lobby recovery review, preserved: `places/RESCUE-01-review.rbxl` SHA-256 `C498A94568F3E0A054721D63C6DE4E2B0F8AA052C902DAB45A8B78F46EDF906D` (private, local PlaceId 0). Evidence `docs/evidence/RESCUE-01/README.md`.
- Previous lobby gallery review, preserved: `places/LOBBY-04-review.rbxl` SHA-256 `2D1AC8EFFF068C67073FA3381E68A64165DE8E34FD22FC5F000142DB55164A1D`. Evidence `docs/evidence/LOBBY-04/README.md`.
- Previous lobby presentation review, preserved: `places/LOBBY-03-review.rbxl` SHA-256 `553EB0C10D7CA77C80E6BA26B6EA82E05FAA96399BA79A47CC04EAB060FA4FF9` (private, local PlaceId 0). Evidence `docs/evidence/LOBBY-03/README.md`.
- Previous lobby recovery review, preserved: `places/RECOVERY-02-review.rbxl` SHA-256 `B7623C7D62EACD2788D2AF9455F2D2437FEDB0FB428BBB2301A9B12AB2DC9207` (private, local PlaceId 0). Evidence `docs/evidence/RECOVERY-02/README.md`.
- Previous recovery review, later rejected for floating ZERO: `places/RECOVERY-01-review.rbxl` SHA-256 `D9A1CDE5FFA3BBAF9403C64A2C6C2C87493AE79A9657508461E16F23BC51E1EC`.
- Previous integrated lobby art: `places/ART-INTEGRATE-01-lobby-review.rbxl` SHA-256 `1F198097C7F9A2FC80E13A613A22E22A36CCB0EB72F8991D410766227A1E4F71`.
- Previous menu-only rollback: `places/MENU-INTEGRATE-01-after-review.rbxl`.
- ART/MENU evidence remains in `docs/evidence/ART-INTEGRATE-01/README.md` and `docs/evidence/MENU-INTEGRATE-01/README.md`. These retain their historical original paths for provenance.

## Relocated local work

The folders below are preserved under `local-work/`, ignored by Git, not competing source trees. Old handoff paths starting with the Desktop sibling names resolve to the new locations below. Do not rerun archived generators blindly; use the current repo or update their output paths first.

### art-sources

- `local-work/art-sources/VANTA_FRONT_CURATED_ART_LIBRARY`
- `local-work/art-sources/VANTA_FRONT_CURATED_LOBBY_CANDIDATE`
- `local-work/art-sources/VANTA_FRONT_K98_LICENSED_ART_REVIEW`
- `local-work/art-sources/VANTA_FRONT_LICENSED_ART_REFERENCE`
- `local-work/art-sources/VANTA_FRONT_OPERATOR_HUMAN_SHAPE_REVIEW`
- `local-work/art-sources/VANTA_FRONT_OPERATOR_KINETIC` — OPERATOR-01 KINETIC prototypes, preserved after visual-gate failure (`KINETIC_candidate.blend`, `build_kinetic_v5.py`, `LICENSE_RECEIPT.txt`, `renders/`).
- `local-work/art-sources/ROCKETBOX_MIT_REVIEW` — MIT Male_Adult_04 fallback source; review outputs only in `local_review/`. Motion staging: `local-work/art-sources/KINEMIQ_CC0_NEUTRAL_LOCmotion`. Evidence: `docs/evidence/OPERATOR-01/`.
- `local-work/art-sources/VANTA_FRONT_OPERATOR_SIMIAN_REVIEW` — Sketchfab ape source verification only; download blocked.
- `local-work/art-sources/VANTA_FRONT_OPERATOR_NACRE` — OPERATOR-02 android fallback (`build_nacre.py`, `NACRE_review.blend`, `renders/`). Evidence: `docs/evidence/OPERATOR-02/`.

### pending-patches

- `local-work/pending-patches/VANTA_FRONT_DEEPSEEK_AUDIO_POLISH`
- `local-work/pending-patches/VANTA_FRONT_DEEPSEEK_INGAME_VISUAL_PASS`
- `local-work/pending-patches/VANTA_FRONT_DEEPSEEK_MOVEMENT_RECOVERY`
- `local-work/pending-patches/VANTA_FRONT_DEEPSEEK_PLAYTEST_CANDIDATE`

### archive

- `local-work/archive/VANTA_FRONT_DEAD_HARBOR_ART_REVIEW`
- `local-work/archive/VANTA_FRONT_DEEPSEEK_MENU_POLISH`
- `local-work/archive/VANTA_FRONT_K98_MODULAR_ART_REVIEW`
- `local-work/archive/VANTA_FRONT_OPERATOR_ART_REVIEW`
- `local-work/archive/VANTA_FRONT_TACTICAL_ART_REVIEW`
- `local-work/archive/VANTA_FRONT_WEAPON_ART_REVIEW`

## Integrity and disposal

All 449 original files were checked by SHA-256 before and after moving. No files were deleted. 23 exact duplicate files (about 15.3 MiB) were found, mainly the intentional identical harbor import staging GLB and patch snapshots; keeping them preserves provenance and self-contained pending work. Archive is not runtime code. Only prune copies after their active dependencies are retired.

The local relocation map and verification manifest are at `local-work/MOVE_MAP.json` and `local-work/FILE_MANIFEST_PRE_MOVE.csv`. The original review artifacts remain intact.


## 2026-12-24 consolidation result
Creator Dashboard confirms S22 Test archived and recoverable. One active Vanta Front remains. See docs/CANONICAL_WORKSPACE.md for verified guard and first cleanup slice. Historical local places remain evidence only; no new copies.

## 2026-12-29 announcer worktree consolidation

- Removed the clean, detached sibling VF_ANNOUNCER_GLM30 Git worktree after verifying no untracked or ignored files and preserving commit 0c3d027 on archive/glm-audio-30. Exact patch and review are in local-work/pending-patches/GLM-AUDIO-30/. Candidate is not integrated; it needs actual subtitle, authoritative-state, and voice-asset review. No project or place was duplicated.
- Agents must not create sibling worktrees, clones, exported full source copies, or second Studio experiences. Use the canonical tree with scoped ownership and isolated patch files under local-work/pending-patches instead.
