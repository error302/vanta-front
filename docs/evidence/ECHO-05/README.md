# ECHO-05 | Recover the existing skinned meshes

**BLOCKED on materials.** Rig inspection is READY FOR REVIEW. Starting point and rollback reference are `ac76891` on `codex/harbor-gameplay`. The initial canonical Edit check showed version 198 with 124 mapped scripts matching. The later test used Edit version 202, the local menu changes and the existing uncommitted workspace. No publish, import, asset creation, purchase, privacy or security change.

## What was recovered

The earned ECHO tile showed equipped ZERO. The Studio-only inspector now uses the three original private skinned meshes. The body (`118420973529708`), head (`126258798682052`) and hair (`97251911199976`) have 4,760 / 3,236 / 688 triangles respectively. The assets retain skin weights and 80 internal joints each, but creating the parts gave no Bone instances or texture bindings. Each part now gets its corresponding rest hierarchy and origin. The inspector reuses one model per stage and keeps the lock and equipped state intact.

The compact GLB is 6,932,808 bytes. Its full SHA-256 is checked by `scripts/art/bake_echo_preview.py`. It contains the OPERATOR-04 variant based on Microsoft RocketBox Male_Adult_04 (Microsoft 2020, MIT) and the KinemIQ/Quaternius CC0 motion documented in OPERATOR-04. No Blender source or GLB changed. The bake samples 14 moving joints at 20 Hz, compensates for the lowest weighted boot vertices and closes the loop. Local rig and animation modules are ignored by Git but mapped by Rojo. Exclude the local bake from any release sync. The previous failed HTTP 400 model import was never retried.

## Reproduce on the single canonical Studio session

1. In Edit, verify `python scripts/studio/sync_studio_mcp.py --identity-only` and `.\Start-VantaRojo.ps1 -Check`. Confirm universe 10787650062, place 85291622942077 and Rojo 7.7.1 on localhost port 34872.
2. From the repository root run `python scripts/art/bake_echo_preview.py` with Python 3.14, NumPy and SciPy and the private OPERATOR-04 compact export. Loop gaps reported zero. Verify `python scripts/studio/sync_studio_mcp.py --only src/client/menu` in dry run. All 22 mapped menu scripts matched.
3. Run `lune run tests/<name>.spec.luau` for menu (287 checks), MapBallot (membership, voting, ties, disconnects, deadlines, rotation), recoveryPicker (layout, gallery IDs, icon) and ProfileSchema (58 checks). All passed. Seven guards passed with `python -m unittest discover -s tests -p test_canonical_workspace.py`. Selene on EchoPreview, HumanZeroPreview, LobbyStage and Armory reported zero errors and warnings.
4. Solo Play with average_windows at 1365×768. Open Operators → Earned → ECHO. With ordinary graphics and motion enabled, toggle View Walk and View Idle. Check Starters → NOVA and return to Play. This is a lobby animation test only.

## Observations

Private 1920×1079 captures in `local-work/RECOVERY-03/` include EchoBefore.jpg (wrong operator), EchoAfter.jpg (idle), EchoWalk.jpg (walk) and EchoToNova.jpg (NOVA). Startup was gone, there were 240 Bone instances in one ECHO, and the equipped ID remained op_zero. In 2.6 s samples, left hand and foot travel from the starting pose reached 0.064 / 0.016 studs idle (39 samples), 0.851 / 1.359 walk (41 samples). Shared head joint separation stayed below 0.000031 studs. Both hands were visible at the sampled poses. Full-cycle clipping, all camera angles, physical mobile, multiplayer and equipped-prop integration remain unverified.

## ZERO delivery

EchoReturn.jpg shows the failure after NOVA → Play. Eleven ZERO meshes had AssetFetchStatus.Failure and Studio logged `HttpError: SslConnectFail`. A later successful preload did not immediately restore visible geometry. The local stage and portrait now watch for missing, timed-out or failed meshes and switch to the existing alternate ZERO for that preview. Remote squad presentation is unchanged.

ZeroRestored.jpg shows normal ZERO after a fresh Play and ECHO → NOVA → Play. ZeroRecovery.jpg shows a controlled missing-mesh test in the same canonical place. A temporary client fixture added an empty mesh to the Play-only source during preview creation, removed it, and isolated the resulting alternate ZERO for capture. The taller helmet now clears the header. This exercises the missing-mesh path, not a second live TLS outage. No fixture was saved. The alternate rig also depends on Roblox delivery.

Concurrent edits appeared outside the menu in FieldHUD, HarborFreight, HarborOpponents, Pulse, RelayDisplay, TrainingView and MovementConfig. They and the existing RecoveryProbe scripts were excluded from this review and commit. No full-project parity claim.

## Material blocker

The old body image `128982249020689` yielded an entirely white 1024×1024 RGBA buffer (all 4,194,304 bytes 255) in Studio, consistent with AtlasLoaded.jpg and EchoBody.jpg despite ImageLabel.IsLoaded. The compact GLB body color image at index 1 has varied RGB. Temporary neutral swatches leave the face without detail and hair cards opaque. No usable head or hair match was found in the checked inventory. The client rejected local textures with “EditableImage is not accessible. Go to the Security Tab in Experience Settings to enable this API.” The API setting was left untouched.

Next check Studio MCP `get_permissions` after the owner adds `local-work/art-sources/OPERATOR-04_ECHO_VARIANT/candidate` under Studio Background agents → Permissions → Upload directories. Last successful check returned an empty list. Recheck owner inventory and restricted delivery before any creation. Only the missing head (image 4) and hair with alpha (image 6) are approved at zero cost, once each. No body upload is authorized. Locate a usable existing body asset or obtain separate approval before replacing it. Verify actual materials, hair alpha, hands and feet in Play before KINETIC or prop work.
