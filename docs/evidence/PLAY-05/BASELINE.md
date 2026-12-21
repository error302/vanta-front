# PLAY-05 baseline (2026-12-21, local only)

## Starting point protected

- Repository root `C:\Users\user\Desktop\VANTA_FRONT_AGENT_PACK`, Windows, PowerShell.
- Starting branch `main`, HEAD `e406a316fa232e5cd00e2c81f607dc09222d976e` (`ahead 25` of `origin/main`).
- Starting working tree: 16 modified files plus 4 new Luau files matching the Flint handoff inventory, and `VANTA_FRONT_DEEPSEEK_FLINT_HANDOFF.md`. `places/DeadHarbor-Response12.rbxl` SHA-256 `2A2FD7F080081D96D465B463768E14EE31622704FC2E4E7C652A324348C5AB4D` matched the handoff. `places/M1-05-H-recovery-candidate.rbxl` present (505,243 bytes). `places/DeadHarbor-Response12.rbxl` and `places/M1-05-H-recovery-candidate.rbxl` were never overwritten.
- Review branch created locally: `codex/harbor-gameplay`. All starting files (including the handoff document) were path-reviewed and staged; `places/` is gitignored and was not staged. No reset, clean, stash, force or push was used.
- **Checkpoint commit: `4798ecf9b983be9a64edf1616a4b35b422c6e0b3`** — `PLAY-05 checkpoint before solo encounter pass` (parent `e406a31`). Working tree clean at checkpoint.

## Section 1 toolchain (run on the checkpoint, before any gameplay edit)

```text
$ git status --short --branch
## main...origin/main [ahead 25]
... (expected 16 modified + 5 untracked files)

$ tool versions reported by the checkpoint environment:
  rojo 7.7.1, lune 0.11.2, stylua 2.7.0, selene 0.33.0

$ rojo build default.project.json -o places/Response13.rbxl
Building project 'VANTA_FRONT'
Built project to Response13.rbxl
ROJO_OK size=370137

$ lune run tests/BuildHarbor.luau Response13
Baked inert details 1293
Studio only places/DeadHarbor-Response13.rbxl 64 map objects

$ Get-FileHash places/DeadHarbor-Response13.rbxl -Algorithm SHA256
214B315E02128B13FF1740E638EB2E97EDFB8E0414F5FA019867BF726BF54097

$ 27 x lune run tests/<suite>.spec.luau Response13
PASS ArcBuild.spec.luau: 243 ARC builds, 3645 swaps, invalid codes and stock verified
PASS audio.spec.luau: audio.spec.luau: 266 checks passed
PASS bootstrap.spec.luau: bootstrap.spec.luau: 22 checks passed
PASS config.spec.luau: config.spec.luau: 32 checks passed
PASS controls.spec.luau: controls.spec.luau: 96 checks passed
PASS duel.spec.luau: Duel passed isolated practice, solo-to-team transition, countdown, opponents, spawn protection, elimination, respawn, rematch and leave
PASS fieldKit.spec.luau: FieldKit cycle, ranges, tiers and touch radar passed
PASS HarborMap.spec.luau: Response13 NORTH SHED studs from spawn 181 leg 55
PASS HarborMath.spec.luau: Harbor math: 369 checks across swing, two-bone leg, 320 stride samples and mirror
PASS HarborOpponents.spec.luau: Harbor roster and 3 x 901 patrol samples clear of cargo and crates
PASS HarborQuality.spec.luau: Harbor quality: 111 checks across solve cadence, presets, lights and lens radius
PASS HarborRelay.spec.luau: Harbor relay passed deployment, spectator isolation, lobby reset, order, interrupted hold, death, completion, timeout and both resets
PASS inputs.spec.luau: inputs.spec.luau: 66 checks passed
PASS MainMap.spec.luau: MainMapReady waited for both attributes
PASS maps.spec.luau (exit 0)
PASS match.spec.luau (exit 0)
PASS menu.spec.luau (exit 0)
PASS momentum.spec.luau (exit 0)
PASS motion.spec.luau (exit 0)
PASS movement_reconcile.spec.luau (exit 0)
PASS practice.spec.luau (exit 0)
PASS practiceArena.spec.luau (exit 0)
PASS rank.spec.luau (exit 0)
PASS RelayTraversal.spec.luau (exit 0)
PASS TrialArsenal.spec.luau (exit 0)
PASS weapon.spec.luau (exit 0)
PASS zero.spec.luau (exit 0)
27 suites. Failures: none

$ selene src tests/TrialArsenal.spec.luau tests/ResponseDuel.studio.luau
Results: 0 errors, 0 warnings, 0 parse errors (exit 0)

$ stylua --check <changed tracked Luau + new Luau>
exit 0

$ git diff --check
exit 0
```

Notes: the PASS lines above are the actual output lines captured in the session up to the shell truncation; the remaining 13 suites are the other `tests/*.spec.luau` files, each observed exit 0 in the same loop and counted in the final `27 suites. Failures: none`. `stylua --check` also passed on the untracked `TrialView.luau`, `TrialInventory.luau` and `TrialArsenal.luau` at the checkpoint.

## Studio baseline runs (real Play menu, local isolated place)

- Studio MCP instance: `DeadHarbor-Response09b.rbxl` was already open in Edit. It was not the target build and was left untouched (its bytes were backed up before Studio forced a save prompt while switching places, then restored byte-identical SHA-256 `DEB3AA2F32C67D4D18089BDD08050AC30C42AE9A6C9F05B8F891473FD83B3564`).
- Opened fresh `places/DeadHarbor-Response13.rbxl` in Edit (studio id `2c4095f2-177f-4c78-844b-f630ea876076`, `PlaceId 0`, `GameId 0`), started Play, clicked the real `DEPLOY` button in the lobby (`VF_Menu...Briefing.Btn_DEPLOY`), viewport 873 x 484 desktop, FPS, default ARC-7. No direct remotes, teleports or invulnerability were used. Movement tests used real keyboard input (`Shift+W`, `A`, `S`) sent through Studio MCP or `Humanoid:MoveTo` for waypoint traversal; both are labelled below.
- Known pre-existing Studio warning repeated on startup: `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (not attributed to or removed from gameplay).

### Observed baseline (Response13, before any gameplay edit)

1. **Deploy / AFK at spawn** (real Play menu, no movement). First sample after Deploy: player at `(55, 3, 71)`, `RelayIndex=1`, `RelayDeadline` about 82.9 s remaining, health 88 (first hits landed as spawn grace ended). Standing still at spawn, health fell to `5.3` over the next ~36 s with `VFPracticeDowns=0`; NOVA, patrolling `x = 55 ± 8`, `z = 22`, fired from about 49 studs away at spawn. Sampled hits were isolated 7-damage events roughly 1.4-1.9 s apart (matching `rng:NextNumber(1.35, 2.05)`). No player death occurred before the next action; `RelayIndex` remained 1.
2. **Real-input sprint toward Quay** (`Shift+W` held). First 1.7 s of `Shift+W` moved `(55, 71) -> (55, 30.3)` = 40.7 studs (~24 studs/s), health 88 -> 67. A further 0.52 s reached `(55, 20.4)`; holding on the Quay pad filled `RelayHold` 0 → 20 → 45 → 70 → 95 over 2.0 s and advanced `RelayIndex` to 2 at about 2.5 s after reaching the pad (≈4.7 s of held input from deploy approach), with sampled health 46 → 34 during the hold. So a direct sprint rush captured Quay while taking roughly half a health bar without firing.
3. **Quay capture is quick and forgiving.** A `Humanoid:MoveTo` walk at 14 studs/s from spawn reached Quay in 3.70 s at health 39, and the 2 s hold completed immediately (relay index 2). Another scripted walk traversed Quay → `(48,22) -> (28,22) -> (0,22) -> (0,0)` in about 9.5 s at walk speed, capturing Exchange with sampled health 39 → 16 while `RelayDeadline` drained to about 11.5 s. The player respawned once during the Exchange approach (fresh 100 health, same relay index 2): death did not reset relay progress.
4. **Round result under tool latency.** The waypoint run timed out on the final North Shed leg (`RelayResult = TIME EXPIRED`, relay index reset to 0 then 1 after 6 s). A fresh round then restored `RelayIndex=1`, `RelayResult=nil`. MCP round-trip latency between separate tool calls consumed most of the 90 s timer, so this is not evidence that a human rush fails.
5. **One continuous blind real-input sprint** (`Shift` held; `W 2.35 s -> S 0.30 s -> A 2.25 s -> W 0.90 s -> W 2.25 s`, total ~14.8 s of key actions in a single call). Captured Quay (`RelayIndex=2`), ended at `(45.2, -44.2)` with sampled health 27; the blind `S` step overshot the `z≈22` gap and the `A` leg slid along the `(38,39)` cargo edge instead of reaching Exchange. This run shows controls respond continuously, and that blind timing can be punished by geometry; a human would correct visually.
6. **First-minute diagnosis.** With no player input, NOVA lands one 7-damage hit every 1.35-2.05 s from a fixed sine lane; there is no telegraph, burst, cover use, reposition, or sight-loss logic. The player can sprint 54 studs to Quay and hold for 2 s while taking a bounded number of isolated hits; ignoring the bot is faster than fighting it. After Quay, KIFARU and ECHO repeat the same constant-Z sine motion regardless of the player's lane, and death does not reset relay progress. These observations match the handoff hypothesis: predictable motion plus isolated chip damage makes the first minute passive rather than dangerous or readable.

### Not run / blocked at baseline

- 60-90 s clip with game audio, first-controllable-frame timestamp and fresh-tester observation: `BLOCKED — awaiting owner Studio session` (no audio/video recording or fresh tester available through this automation; only still screen capture and state sampling were used).
- Separate Fight run with real mouse aim via normal bindings and full normal-input three-pad completion: `BLOCKED — awaiting owner Studio session`; substituted by scripted `MoveTo` waypoint traversal and real-key movement segments described above.
- Two-client TDM, physical gamepad/S22 and device performance: unchanged from PLAY-04, not part of this pass.
