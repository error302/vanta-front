# LOADOUT-01 — Armory preset selection truth fix

Date: 2026-12-27. Branch `codex/harbor-gameplay`, dirty working tree preserved. No commit, push, publish, paid tool or new experience. Studio was not opened or synced (identity check failed; see below).

## Owner report

Selecting a different fictional equipment preset in Armory gave ARC-7 at match entry.

## Trace (before patch)

- `src/client/menu/Armory.luau` held five client-only `presets` tables, all initialized to `{Gun="ar_01", Secondary="side_01", Melee="Knife", start="Gun"}`. They were never seeded from the server-confirmed attributes and never rolled back after a rejected request.
- Choosing a weapon rebuilt the local preset with `catalog.select` and `sync()` fired up to four separate `TrialWeapon` remote events (Secondary, Melee, then the new start slot). Each call rewrote `VFStartSlot` on the server, so a rapid change or reordered delivery could leave an old slot or the default start as the last write.
- `src/server/MenuService.luau` handled `TrialWeapon` by silently ignoring it when `catalog.available(IsStudio, PlaceId, GameId)` was false, when `VFDeployReady` was set, when `catalog.valid(value)` failed, or when the player session was not yet loaded. `join()` is deferred and yields on `ProfileStore.Load`, so an early Armory selection before `VFQueue` appears was dropped. Deploy waits for `VFQueue`, so the match later entered with `VFTrialPrimary == nil` and `TrialInventory` defaulted the Gun slot to `ar_01` (ARC-7). No acknowledgement or rejection reason was sent.
- `src/server/TrialInventory.luau` spawned with `VFTrialPrimary or "ar_01"`, `VFSide or "side_01"`, `VFMelee or "Knife"`, `VFStartSlot or "Gun"`; stale/invalid ids were not sanitized.
- `src/client/menu/Screens.luau` PLAY kit read `VFTrialPrimary or profile.primary`; the default profile primary is `ar_01`, so the briefing could show ARC-7 while Armory showed a local-only choice.

## Classification of the three candidate causes

1. **Intentional Studio-only catalog gate — preserved, not the observed Armory mismatch.** `TrialArsenal.available(isStudio, placeId, gameId)` stays unchanged: offline Studio (place 0) and canonical Studio place `85291622942077` / universe `10787650062` only. Armory hides the picker when the gate is false, and published spawn still forces ARC-7. The gate now returns an explicit `Unavailable` rejection instead of silence.
2. **Stale/local-only preset — confirmed contributing cause.** Client presets were defaults with no server truth, and reopen/loadout-switch could resend `ar_01` or show an unconfirmed choice. Fixed by deriving displayed and equipped preset from server-confirmed attributes/acknowledgements only.
3. **Event-order race / missing acknowledgement — confirmed contributing cause.** Multi-event sync and silent drops (session not ready, deploy ready, invalid, gate closed) could leave the server on ARC-7 while the UI showed the chosen preset. Fixed by one atomic request per change, a token, and an explicit acknowledgement.
4. **Preview mismatch — confirmed.** Armory and PLAY read different sources. Both now read the confirmed selection; rejected or pending requests never display as equipped.

## Changes

- `src/shared/TrialArsenal.luau` — added pure `resolve`, `spawn`, and `request` with explicit denial reasons (`Unavailable`, `NotReady`, `InMatch`, `Invalid`) and slot validation. Existing `available`, `select`, balance values, defaults and catalog order are unchanged.
- `src/shared/TrialSelection.luau` — new pure client state: `idle -> pending -> confirmed | rejected`; only `confirmed` is shown and equipped; latest token wins; rejected state keeps the confirmed selection and reason text.
- `src/server/MenuService.luau` — `TrialWeapon` is now one atomic handler before the session guard. It validates the gate, session readiness (`NotReady`), deploy state (`InMatch`) and id/preset (`Invalid`); applies all four attributes only on success; always replies `TrialWeapon` with `ok`, `reason`, `requested`, `token` and the effective selection.
- `src/server/TrialInventory.luau` — spawn and every respawn resolve through `catalog.spawn`; non-Studio still forces ARC-7 and the Gun start slot.
- `src/client/menu/MenuApp.luau` — owns the `TrialSelection` state, sends one `TrialWeapon` request with a token (single id or full slot preset), handles the acknowledgement, syncs server attributes when no request is pending, and shows rejection reasons as a toast.
- `src/client/menu/Armory.luau` — removed the multi-event `sync()`; picker and loadout rows send one atomic preset request. UI shows `EQUIPPED`, `PENDING` / `SELECTING...`, or `NOT EQUIPPED` from the truthful state; slot 1 mirrors the server-confirmed preset on open. No preview or stat claim uses an unconfirmed local preset.
- `tests/loadout.spec.luau` — new focused suite, 104 checks.
- `docs/evidence/LOADOUT-01/README.md` — this record.

No profile schema, balance, movement, controller, camera, combat, default or unreleased catalog change. No unrelated file edited.

## Synthetic trace (Lune, Local checkout, offline — not Studio)

Environment: local Windows checkout, Lune pure modules, no Roblox Studio session. Requested/effective IDs and spawn sequence from the test harness:

| Scenario | Requested | Result | Effective selection | Spawn sequence |
| --- | --- | --- | --- | --- |
| Default | none | idle/equipped | ar_01 / side_01 / Knife / Gun | entry ARC-7, respawn ARC-7 |
| Primary change | `sr_01` | confirmed | sr_01 / side_01 / Knife / Gun | entry ZENITH, respawn 1 ZENITH, respawn 2 ZENITH |
| Handgun change | `side_02` | confirmed | sr_01 / side_02 / Knife / Secondary | start slot Secondary |
| Melee change | `Baton` | confirmed | sr_01 / side_02 / Baton / Melee | start slot Melee |
| Full preset | lmg_01 / side_02 / Baton / Melee | confirmed | same | entry BASTION, start Melee |
| Invalid id/preset | `unknown`, wrong-slot preset, wrong start | rejected `Invalid` | unchanged | respawn keeps previous weapon |
| Studio gate closed | `sr_01` valid | rejected `Unavailable` | unchanged | non-Studio entry ARC-7, start Gun |
| Session not ready | `smg_01` | rejected `NotReady` | unchanged | — |
| Deploy ready | `smg_01` | rejected `InMatch` | unchanged | respawn keeps confirmed |
| Rapid changes | `sr_01` token 1, then `lmg_01` token 2 | latest `lmg_01` confirmed | lmg_01 | late token 1 ack ignored |
| Two clients | A `sr_01`, B `lmg_02` | each confirmed separately | A sr_01, B lmg_02 | each spawn gets own weapon |
| Client rejection | invalid while confirmed sr_01 | state `rejected`, `NOT EQUIPPED` | confirmed stays sr_01 | equipped remains sr_01 |

`TrialArsenal.available` checks still pass for offline Studio, canonical Studio and all published/mismatch denials.

## Commands and results

```text
lune run tests/loadout.spec.luau          -> loadout checks 104 passed
lune run tests/TrialArsenal.spec.luau     -> passed
lune run tests/ProfileSchema.spec.luau    -> 58 profile schema checks passed
lune run tests/menu.spec.luau             -> 303 checks passed
selene on changed Luau files + new test   -> 0 errors, 0 warnings, 0 parse errors
stylua --check on new files and TrialArsenal/TrialInventory -> clean
rojo build default.project.json --output "$TEMP/VF_LOADOUT_CHECK.rbxl" -> built
```

`stylua --check src/client/menu/Armory.luau`, `MenuApp.luau` and `MenuService.luau` still report pre-existing formatting differences from unrelated dirty edits in those files; the new hunks were formatted and verified locally.

## Studio check

Not run. `python scripts/studio/sync_studio_mcp.py --identity-only` failed with `McpError: Canonical VANTA FRONT Edit session not uniquely verified; no sync performed.` Studio was not opened, edited, synced or played. No publish or new experience. Therefore the actual Studio UI states, physical input, and real two-client network replication are **untested** in this pass.

## Remaining manual checks

1. In canonical Studio place `85291622942077` (Edit confirmed first), open LOADOUT, change the preset, confirm `SELECTING...` becomes `EQUIPPED` with the chosen name.
2. Deploy, confirm the spawned weapon is the selected preset, then die twice and confirm both respawns keep it.
3. Change the preset rapidly several times; confirm the final selected weapon is the one equipped.
4. Attempt a change while deployment is pending/after deploy-ready; confirm `NOT EQUIPPED` appears and the previous weapon is still equipped.
5. Confirm a published/local non-Studio place still shows no picker and enters with ARC-7.
6. With two Studio clients, confirm selecting different presets gives each client its own spawn weapon and does not affect the other.

## Rollback

Revert only the LOADOUT-01 hunks in `src/shared/TrialArsenal.luau`, `src/shared/TrialSelection.luau` (delete), `src/server/MenuService.luau`, `src/server/TrialInventory.luau`, `src/client/menu/MenuApp.luau`, `src/client/menu/Armory.luau`, delete `tests/loadout.spec.luau` and this folder. Do not reset the dirty working tree.
