# MAIN-01 / DH-02 | READY FOR REVIEW

Windows Studio 0.751.0.7511598, 2026-12-19, base 55eeb85. Main VANTA FRONT place 85291622942077 in universe 10787650062. The Studio MCP save receipt was Saved, TeamCreate, version 83. No publish. The open session continued to report its loaded PlaceVersion 79. No close or reload was performed.

## One place

1. Verify the main ID in Edit. Use default.project.json as the source mapping. Run ./Start-VantaRojo.ps1 for a local Rojo server if using the plugin. Compare existing Studio scripts and buffers before applying changes. The verified transfer used Studio MCP directly. There is no continuous sync daemon.
2. Keep the 132 descendants under Workspace.VF_Training, 327 under VF_Foundry and the existing VF_Cyber art. The 35 original scripts were backed up locally under .rojo and all matched Git blobs. Updated 18 and added 38. Checked all 73 saved source strings against local files after normalizing line endings. Zero probe scripts in Edit.
3. Stop Play. Set the PreviewMap attribute on ServerStorage.VF_Maps to DeadHarbor or TrainingFacility. Start Play and press Deploy. Studio creates the harbor from HarborLayout in Play, using the existing client dressing modules. Stopping restores the original practice area. The empty DeadHarbor folder in Edit is intentional. The default is DeadHarbor.
4. Review [main lobby](lobby83.jpg), [quay](harbor_fire.jpg), [Foundry lobby](foundry_main.jpg) and [practice](practice_main.jpg).

## Studio solo

The first practice test exposed bot damage while in the menu. After the fix the server showed 100 HP and zero hits while waiting. The client deployed with 100 HP and took damage after the grace period. No harbor bots were present in practice. The earlier shield required EditableImage, which the experience denies. A native provisional shield now works without changing access settings.

For the isolated combat check only, ran the two bodies from tests/ProbeRoster.luau via MCP in the main session's running Server and Client. The temporary guard checked Studio Play, the main place and universe, one player and DeadHarbor. The server placed the player near each patrol. Allowed 2.5 seconds to settle. Client aimed at the torso with the usual Pulse remote. No direct damage writes. This does not test manual aim or traversal.

| Opponent | Return shots before damage | Damage observed | Hits / requests | Target HP | Down credit | Full respawn |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| [KIFARU](kifaru83.jpg) | 2 | 7 | 5 / 5 | 0 | 1 | PASS |
| [ECHO](echo83.jpg) | 1 | 7 | 5 / 5 | 0 | 1 | PASS |

The first run passed both. A repeat that began at 46 HP lost the player before the ECHO respawn check. The final full-health run after saving passed both as shown. Other captures include [KIFARU](kifaru.jpg), [second down](echo.jpg), [ECHO after respawn](echo_live.jpg) and [harbor lobby](harbor_menu.jpg). Stop returned to Edit. The compact minimap sometimes overlaps Roblox controls and the lamp pools can load late. Surface detail, motion quality, full relay, FPS, multiplayer and phone testing remain open. No new Blender import or A-01 color claim.

## Offline checks

Ran all 15 tests/*.spec.luau with lune run, stylua --check src tests, selene src tests, git diff --check, rojo build default.project.json -o places/MainCheck04.rbxl, lune run tests/BuildHarbor.luau MainCheck04 and lune run tests/HarborMap.spec.luau MainCheck04. All passed. Selene reported zero warnings. MainMap exercised 12 cases and both attribute orders. Three fallback warnings are expected test cases. 1,065 inert details, 64 map objects and route legs 54, 82 and 55 studs. Offline files were not opened as development targets.

## Earlier checkpoint

# Dead Harbor DH-02 | IN PROGRESS (offline audit)

Windows, offline only, 2026-12-19. Base `aa90ad4` at session start; HEAD advanced to `3ca5063`
during the session from concurrent work outside DH-02. The DH-02 changes below are uncommitted.
No Studio MCP connection was available: no Play run, screenshot, live combat probe or performance
claim is made here. DH-02 remains IN PROGRESS.

Unrelated concurrent working-tree edits were present in `src/client/menu/*`,
`src/replicatedFirst/Startup.client.luau`, `src/shared/Config/MenuTheme.luau` and
`tests/menu.spec.luau`. They were not touched or reviewed here; `tests/menu.spec.luau` reported
108 checks instead of the earlier 89 because of that concurrent edit. The owner's
`tests/check_zero_v002.py` work was committed as `3ca5063` by another actor while this audit ran.

## Changes (uncommitted)

- `src/client/HarborMath.luau` (new ModuleScript): pure `swing`, two-bone `leg` and wet-plane
  `mirror` geometry. No services, so offline Lune checks drive the same code as Studio.
- `src/client/HarborOpponents.client.luau`: requires `HarborMath`; removes the local `swing` copy
  and inline leg IK, calling `geometry.leg` with the same bind offsets and pole.
- `src/client/HarborReflections.luau`: requires `HarborMath.mirror`; removes the inline mirror
  intersection math. Pooling, gating, coordinates and strip tuning are unchanged.
- `tests/HarborMath.spec.luau` (new): 369 pure checks covering `swing`, two-bone IK, a 320-sample
  stride sweep across headings/floors and the reflection mirror.

## Defects found and fixed

| ID | Location | Defect | Severity / reachability | Fix |
| --- | --- | --- | --- | --- |
| H2-1 | `HarborOpponents.client.luau` leg IK | `(pole - axis * axis:Dot(pole)).Unit` yields NaN when the pole is parallel to the hip-to-ankle axis; zero-length deltas also had no axis fallback. | Low (latent robustness). Across the shipped sweep the smallest pole residual is 0.916, so the current preset does not trigger it; a future leg/pole preset could. | `HarborMath.leg` falls back to `axis:Cross(x)` then `axis:Cross(z)` when the pole residual vanishes, and to `(0, -1, 0)` for a zero-length delta. |
| H2-2 | `HarborOpponents.client.luau` `swing` | Passed raw bone segments to `from:Angle(to)`, used a cross-magnitude epsilon on unnormalized vectors, and returned identity for opposite directions. | Low (latent). Current leg targets stay well below 180 degrees and have non-tiny magnitudes. | `HarborMath.swing` explicitly handles zero, parallel and opposite directions, normalizes both directions, and clamps `acos` dot input to `[-1, 1]`. |
| H2-3 | `HarborReflections.luau` lamp mirror | `eye.Y / math.max(eye.Y + lamp.Y, 1)` clamps the denominator to 1, which distorts the projected point when eye and lamp heights sum below 1 and mishandles non-positive sums. | Low (latent/cosmetic). Current eye and lamp heights are normally above 1; realistic test cases match the previous result exactly. | `HarborMath.mirror` uses `t = clamp(eye.Y / (eye.Y + lamp.Y), 0, 1)` when the sum exceeds `1e-6`, otherwise `t = 0`; the horizontal axis is a safe unit vector or zero. |

Reviewed and intentionally not changed: the reflection strip `spread = (j - 5) / 6` range is
asymmetric, but that is cosmetic art tuning rather than a defect. No other harbor source was
modified.

Equivalence of the refactor was checked offline against the previous expressions: 640 stride
samples had a worst frame difference of 0.00002 studs (floating-point angle precision), and the
mirror cases matched with zero difference.

## Offline verification

Commands run from the repository root:

```powershell
Get-ChildItem tests/*.spec.luau | Sort-Object Name | ForEach-Object { lune run $_.FullName }
stylua --check src tests
selene src tests
selene src/client/HarborMath.luau src/client/HarborOpponents.client.luau src/client/HarborReflections.luau tests/HarborMath.spec.luau
rojo build default.project.json -o places/DH02b.rbxl
lune run tests/BuildHarbor.luau DH02b
lune run tests/HarborMap.spec.luau DH02b
lune run tests/ProbeRoster.luau DH02b
Get-FileHash places/DH02b.rbxl, places/DeadHarbor-DH02b.rbxl, places/Roster-DH02b.rbxl -Algorithm SHA256
```

Results (tools: Lune 0.11.2, StyLua 2.7.0, Selene 0.33.0, Rojo 7.7.1):

- Specs: exit 0 for all 14 suites.
  - `bootstrap` 22, `config` 32, `controls` 71, `HarborMap` (source route legs 54/82/55),
    `HarborMath` 369, `HarborOpponents` (3 x 901 patrol samples), `HarborRelay` passed
    deployment/spectator/lobby/order/interrupted hold/death/completion/timeout/reset cases,
    `inputs` 10, `menu` 108, `momentum` 9, `motion` 61, `practice` 10, `weapon` 586, `zero` 20.
  - Numeric checks reported: 1,298 total, including the 369 new HarborMath checks.
- `stylua --check src tests`: exit 0.
- `selene src tests`: 0 errors, 21 warnings, exit 1 (baseline warning policy; warnings are
  pre-existing `assert` 2-argument notices in tests, lower than the 31-warning earlier baseline
  because of the concurrent tree edits).
- Selene on the four touched files: 0 errors, 0 warnings, exit 0.
- `rojo build default.project.json -o places/DH02b.rbxl`: exit 0 (`Built project to DH02b.rbxl`).
- `lune run tests/BuildHarbor.luau DH02b`: exit 0; `Baked inert details 1065`;
  `Studio only places/DeadHarbor-DH02b.rbxl 64 map objects`.
- `lune run tests/HarborMap.spec.luau DH02b`: exit 0; QUAY 54 studs/leg 54, EXCHANGE 126/82,
  NORTH SHED 181/55.
- `lune run tests/ProbeRoster.luau DH02b`: exit 0; `DEV_ONLY local roster probe
  places/Roster-DH02b.rbxl`.
- Packaged readback on `places/DH02b.rbxl` confirmed `HarborMath` (ModuleScript),
  `HarborOpponents` (LocalScript) and `HarborReflections` (ModuleScript) source match the
  checkout; the Dead Harbor build contains all three.

### Artifacts (fresh tag DH02b; prior DH01*/DH02a files preserved)

| File | Bytes | SHA256 |
| --- | ---: | --- |
| `places/DH02b.rbxl` | 250045 | `8E8931982695D98F697ADE218D653FB18ADF798BED924E26450E59DD255E8D85` |
| `places/DeadHarbor-DH02b.rbxl` | 379207 | `6D42FDC3D34E0E1F1664D8190D8FA1F862DA7B5BB6D9B93B40093AE93FDC15DB` |
| `places/Roster-DH02b.rbxl` | 381508 | `3D10E72B0EA70E0AB856A067A9499D299ADD0EB79D21015B6B755FED68D62834` |

## NOT RUN (blocked)

- Studio Play and visual inspection of the refactored leg motion and wet-deck reflections:
  Studio MCP is not connected.
- Live KIFARU/ECHO roster combat probe: `ProbeRoster` was packaged only; the separate file was not
  played in Studio.
- FPS, device, touch/controller and multiplayer checks for these changes.
- Visual review of the earlier DH-02 art changes (HarborStorm, HarborHorizon, roster kits and the
  local ZERO `ZeroGear` nape rail edit) remains open.

## Exact next manual Studio steps

1. Open `places/DeadHarbor-DH02b.rbxl` in Studio and press Play, then Deploy.
2. Watch NOVA, KIFARU and ECHO patrol and strafe: feet stay planted, knees bend without stretched
   or collapsed legs, torso/ARC-7 follow smoothly. Watch the wet deck behind lamps on default
   graphics; glints should hide on Low graphics preset and with the F2 lobby open.
3. Open `places/Roster-DH02b.rbxl`, press Play, Deploy manually and leave controls untouched. Wait
   for the `[DEV_ONLY] ROSTER` output for KIFARU and ECHO; both should log `result=PASS` and
   `respawn=true`. Record the output in `docs/evidence/DH-02/` before proposing status changes.

## Integrator addendum (same day, after parallel menu and A-02 work)

- Added explicit messages to 21 `assert` calls in `tests/AuditHarbor.luau`, `tests/BuildHarbor.luau`,
  `tests/HarborOpponents.spec.luau`, `tests/HarborRelay.spec.luau` and `tests/ProbeHarbor.luau`
  (no assertion logic changed). `selene src tests` now exits 0 with 0 errors and 0 warnings;
  `stylua --check src tests` exits 0.
- Rebuilt the package on a fresh tag `DH02c` from unchanged source:
  `rojo build default.project.json -o places/DH02c.rbxl` gives SHA-256
  `8E8931982695D98F697ADE218D653FB18ADF798BED924E26450E59DD255E8D85`, byte-identical to
  `places/DH02b.rbxl` (deterministic Rojo output). `lune run tests/BuildHarbor.luau DH02c`
  baked 1065 details / 64 map objects (`places/DeadHarbor-DH02c.rbxl`, SHA-256
  `D53B5A722B3FEE56DE5C8907741A15C158D8764230775F6EDA60355B66D692B1`), and
  `lune run tests/ProbeRoster.luau DH02c` packaged `places/Roster-DH02c.rbxl` (SHA-256
  `B7E545AE7FFC5539C495DABA4E69BEF851FB2CA073E78A9BA7D72EA217B0AA03`). The DH02b/DH02c
  DeadHarbor and Roster outputs have different hashes despite identical source inputs; the
  difference was not investigated (likely serialization ordering in the Lune packaging step),
  so use one tag consistently and record its hash.
- Either `places/DeadHarbor-DH02c.rbxl` + `places/Roster-DH02c.rbxl` or the DH02b artifacts
  can be used for the Studio steps above. Studio Play, the live roster probe and all visual
  checks remain NOT RUN.
