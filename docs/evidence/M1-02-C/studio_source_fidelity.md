# M1-02-C source fidelity in the live place — 18 December 2026

Place 85291622942077 (`vanta front`), connected Studio in Play mode, one test player (`ronin_716`, userId 5772843256). Read-only pass. No script, place, save or publish action was performed.

## Method

A djb2-style 32-bit hash (h = 5381; h = (h*33 + byte) % 2147483647) was computed over each script `Source` in the Studio Edit datamodel after removing `\r` and trailing whitespace. The same hash was computed locally for every `.luau` file under `src/shared`, `src/server`, `src/client` and `src/ui`, and for the same paths in recent commits via `git show`.

## Result

33 of 37 mapped scripts match the local checkout exactly. The four differences resolve as follows:

| Script | Studio hash | Local checkout hash | Explanation |
|---|---|---|---|
| `Inputs` | `73a9106a` | `1915d9dd` | Studio holds the `06f8ebd` (pre-M1-02-C) version. HEAD `1915d9dd` is the stale-touch-slide cancellation fix from `808064a`. **Genuinely stale.** |
| `Pulse` | `06b40df7` | `5c0c3b03` | Studio matches HEAD (`06b40df7`); the local working copy carries uncommitted M1-04-F changes. Expected. |
| `ControlMath` | `0959cd9b` | `04332a35` | Studio matches HEAD (`0959cd9b`); local working copy has uncommitted changes. Expected. |
| `TrainingView` | `1a0bf24f` | `2432a49e` | Studio matches HEAD (`1a0bf24f`); local working copy has uncommitted changes. Expected. |

## Consequence

The currently running Play session does **not** contain the M1-02-C fix. No focus-loss, mixed-input or slide-cancellation result observed in this session can be used as evidence for M1-02-C. The local uncommitted M1-04-F changes are also absent from the place, as expected for uncommitted work.

## Visual record

Client view capture `VF_20261218_play_current` shows the third-person ZERO operator on the training route, the DEV_ONLY practice bot at 80 HP, the 02/TARGETS objective sign and the ZERO/ARC-7 HUD (24 rounds, 75 HP, 0 hits). This is a still of the running build only; it is not a traversal or input test.

## Next action

Stop Play in 85291622942077, bring `Inputs` to the HEAD version (`git show 808064a:src/client/Inputs.luau`) after owner confirmation that the older Studio copy was not an intentional revert, restart Play, then run the M1-02-C checklist in this file's README. Do not sync over the uncommitted Pulse/ControlMath/TrainingView work. Separately, the A-02 check still requires private place 125122094923832.
