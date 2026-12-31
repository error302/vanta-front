# M7-01-A | Profile persistence foundation

- **Status:** READY FOR REVIEW (offline verified; Studio DataStore checks NOT RUN)
- **Date:** 2026-12-22
- **Branch:** `codex/harbor-gameplay`
- **Base:** HEAD `f6e344a` plus preserved owner working-tree edits and the
  VF-UI-07 pass.
- **Rollback:** `06e2f21` for the MAP-10 layer; reverse only the M7-01-A files
  for a narrow rollback.

## Why

Every profile value was session-only: settings, key remaps, rank/XP, credits,
operator and Gunsmith build reset on rejoin. This slice adds the persistence
foundation without inventing rewards or purchasing anything.

## What changed

- `src/shared/ProfileSchema.luau` (new, pure): versioned profile, truthful
  defaults, per-setting validation rules, remap validation against the eleven
  real actions, sanitize-on-read, v0 migration from the flat session shape, and
  idempotent match awards keyed by a stable match id.
- `src/server/ProfileStore.luau` (new): DataStore adapter. One session copy per
  player; load on join; save on leave, on dirty autosave (120 s) and at
  shutdown via `BindToClose`. A failed load is never saved over, so an outage
  or Studio without API access runs session-only and leaves stored data alone.
- `src/server/MenuService.luau`: sessions now wrap the persisted profile.
  Settings (`SaveSetting`), remaps (`SaveRemaps`), operator, Gunsmith build and
  shot/hit totals update the profile and mark it dirty; attributes are
  published from the sanitized profile. Level is always derived from XP.
- `src/client/Inputs.luau`: added `Inputs.apply` (silent) and the
  `Inputs.remapped` signal, fired only for user remaps/resets.
- `src/client/menu/MenuApp.luau`: setting defaults now come from the same schema
  as the server; every setting change is sent for persistence; saved
  `VFBind_<action>` attributes are applied silently on join and remap changes
  are saved back; `VFArcBuild` refreshes the menu.
- `src/client/menu/Armory.luau`: slot 1 starts from the saved `VFArcBuild`, so
  the first draw cannot overwrite a persisted build with the factory code.
- `tests/ProfileSchema.spec.luau` (new): 58 checks.

## Verified offline

```
lune run tests/ProfileSchema.spec.luau   # 58 profile schema checks passed
Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName }  # all 34 suites pass
stylua --check src tests                # exit 0
selene src                             # 0 errors, 0 warnings, 0 parse errors
rojo build default.project.json -o places/M7-01-A.rbxl  # exit 0
```

The schema checks cover bad types, NaN/infinity, clamping, unknown settings,
reserved/duplicate remap keys, hits never exceeding shots, v0 migration,
table independence and duplicate-award rejection.

## NOT RUN (requires Studio)

- Actual `GetAsync`/`UpdateAsync` round trip, save on leave, autosave and
  `BindToClose` in a Studio session with API access enabled.
- Rejoin test: change a setting, remap, operator and Gunsmith socket, stop
  Play, Play again, confirm the values return.
- API-access-off fallback: the game must run session-only and write nothing.
- Two-server (or two Studio clients in separate servers) check for the
  last-write-wins limitation.

## Known limitation

`ProfileStore` is last-write-wins across servers, not a session-locked profile
store. A player hopping servers while an old session is saving can lose the
later write. Fix before public release (M7-01 full signoff).

## Exact next steps

1. In Studio enable API Services for the place, open `places/M7-01-A.rbxl`,
   Play, change `Text size`, remap `View`, equip an attachment and an operator,
   stop, and Play again. Confirm every value returns and `selene src` stays
   clean.
2. Watch the output for `[ProfileStore]` warnings. With API access off, the
   warning must appear once and no save may be attempted.
3. Run the two-server overwrite scenario and decide whether to adopt a session
   lock before M7-01 is marked DONE.
