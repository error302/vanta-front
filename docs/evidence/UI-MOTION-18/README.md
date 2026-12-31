# UI-MOTION-18 — reference-matched loadout/score rewards and locomotion repair

Status: **READY FOR REVIEW** (not complete; hardware controller and physical touch playtests are missing).

## Canonical identity
- Place `85291622942077`, universe `10787650062`, place version `301`, branch `codex/harbor-gameplay`, HEAD `06d3b28` plus inherited dirty tree. No commit, push, publish, purchase or asset upload.
- UI Play captures and locomotion probe ran in Studio instance `481e3513-22ca-4e86-a1d5-a922282d371d` (Edit confirmed before each Play; `PLAY_STARTED`/`PLAY_STOPPED` pairs in the logs). Studio restarted during the session; final Edit/apply/dry-run ran in canonical instance `2b2601e8-c520-470d-b8a8-010b0ddfff06` on the same place/universe, version `301`, `144 mapped scripts, same=144`.
- Final smoke Play after the Armory cleanup (`lockMark` refactor, Fists silhouette) ran in `2b2601e8-c520-470d-b8a8-010b0ddfff06`; Edit returned after stop.

## A. Reference-matched UI
Changed `src/client/menu/Armory.luau` only for the interface. `Armory.loadout` now opens inside the existing LOADOUT destination (same five navigation tabs, profile, back and slot state).

- **Equipment selection** (references 1 and 2): top slot strip `01..05` and `BACK`; category tabs `PRIMARY WEAPON`, `SECONDARY WEAPON`, `MELEE`, `SCORE REWARDS`; left detail column with category, large name, role, real status, catalog stat bars and values, `GUNSMITH` and `INSPECT` where supported, plus Field Kit and Perks lines; right five-column icon grid. Tiles use the same original class silhouettes as the held KitDisplay glyph (plus original knife, baton, knuckles shapes), top-left checkbox, equipped cyan fill with dark ink, lock marker for unavailable items, viewing underline, pending mark, real descriptions and no new mechanics.
- **Score rewards** (references 6 and 7): top `EQUIPPED IN HUD` rail for the three real FieldKit slots; left name/tier/description/state; large preview stage with the original `HudArt` reward glyph and per-life score tier rail (`300 / 550 / 850`); bottom horizontal tile rail with selected bright fill and tier labels. All three rewards are actually equipped in the HUD (fixed FieldKit slots); no streak swap mechanic was invented. Live READY/ACTIVE/USED/NEEDS state is computed with `FieldKit.state` when a character is deployed; in the lobby they truthfully show EQUIPPED, or LOCKED when the Studio trial gate is closed.
- **States wired**: equipped from `ctx.trialSelection().confirmed`, pending/rejected from `TrialSelection`, locked from the catalog trial gate (factory kit only outside Studio), real catalog damage/range/fire rate/capacity/reload; `ctx.actions.trial` equips a tile; rejection keeps the confirmed tile.
- **Preserved**: inspect modal, Gunsmith (opened/returned in Play), Back, slot behavior, character stage, nav. No giant frame or nested card boxes; flat tiles, no placeholder emojis, no balance, damage or simulation changes, no animations added so reduced motion/flash paths are untouched.
- **Before / after**: `compare_before_after_desktop.jpg`, `before_loadout_desktop.jpg` (old Loadout), `after_primary_desktop.jpg` etc. Reference boards: `compare_equipment_ref1.jpg`, `compare_rewards_ref6.jpg`, `compare_rewards_ref7_phone.jpg`. All nine owner PNGs in `local-work/DESIGN-REFERENCES-03/ref-1..9` were inspected (ref-5 is the lobby/challenges composition; it remains unchanged in the lobby).
- **Actual render review**: desktop Play `1344x776` captures show matching composition (left detail, 5-column icon grid at reference scale, bright selected tile, bottom horizontal rewards rail, top equipped rail, large preview). Phone device simulation `807x429` captures show the real pages with touch navigation (`after_primary_phone.jpg`, `after_rewards_phone.jpg`). Phone tabs shorten to `PRIMARY`, `SECONDARY`, `MELEE`, `REWARDS`; detail/environment remains legible.
- **Mobile before capture gap**: the first baseline phone click missed because the simulated touch target needed device safe-inset offsets. `before_phone_click_blocked.jpg` is therefore the PLAY lobby, not the old Loadout page. After the offset (`(resX - viewportX)/2`, `GuiInset.Y`) was found, `SendTouch` opened Loadout and switched to Rewards in the phone session. No old-phone Loadout capture exists.

## B. Locomotion
No server `Motion` state or balance values changed. Changes are surgical:

- `src/client/MovementFX.luau`: replaced the strict `FuzzyEq(0.0001)` undo with a bounded undo of our own last transform (skips only large camera jumps), tracks the actual presented frame, and adds `reset()`. This stops bob/roll offsets from accumulating into a permanent tilted horizon and a lower first-person eye line. Camera bank/bob spring logic and tuning are unchanged.
- `src/client/TrainingView.luau`: calls `effects.reset()` on view apply and on fresh spawn placement; normal camera/shoulder transition code unchanged.
- `src/client/HarborDrop.luau`: `restore` accepts small native delta instead of exact equality; the 0.88 s spawn drop timing/pitch is unchanged.
- `src/client/Inputs.luau`: `crouchEdge` now records the keyboard/pad press when a slide tap latch is active. Tap-again still cancels on release, but holding the second press keeps a crouch instead of swallowing the press. No new timers; touch/keyboard ownership and all existing test sequences are preserved.
- Backups of pre-change files: `local-work/UI-MOTION-18/backup/` (ignored local work).

### Locomotion Studio Play results (`motion.log`, real MCP keyboard events in Play, client frame sampler)
FPS eye line (`camRel`), stance and max roll (`asin(camera RightVector.Y)`, 0° = level):
- Start idle: `Idle camRel=1.50 roll=0.00`. C held: `Crouch camRel=0.50 offY=-1.00`; crouch + W: `Crouch walk=11.00 vel=11.00 roll=0.00`; release: `Idle camRel=1.50 offY=0.00`.
- P: `Prone camRel=-1.72 offY=-3.22`; P: `Idle camRel=1.49`; maxRoll `0.00`.
- W+Shift: `Tactical/Sprint walk=31`; X: `Dive camRel=0.45 offY=-1.04`, then hit a crate and auto-mantled (`Mantle -> Idle camRel=1.56`), so the dive sample ended through the existing mantle recovery, not a stuck state. A second dive from TPS in open space returned cleanly: `Dive -> Idle -> Prone -> Idle`.
- Slide tap (W+Shift, C tap): `Slide camRel=0.20`; pressing and holding C during the tap latch: `Crouch camRel=0.56 offY=-1.00` (previously swallowed); release: `Idle camRel=1.56`; maxRoll `0.32`.
- V: `TPS Idle camRel=1.98`; P: `TPS Prone camRel=-1.24 offY=-3.32`; V to FPS while prone: `Prone camRel=-1.66`; V back to TPS: `Prone camRel=-1.27`; P: `TPS Idle camRel=1.82`; C hold: `TPS Crouch camRel=0.82 offY=-1.10`; release: `TPS Idle camRel=1.82`; V: `FPS Idle camRel=1.56`. Roll stayed `0.00` through these samples.
- Respawn while prone: fresh character `Idle health=100 camRel=33.17` (intentional HarborDrop), 0.3 s later `camRel=8.50`, after drop `camRel=1.50 roll=0.00`; walk/stop works; no stuck stance. Post-respawn walk maxRoll `0.09` and settled idle `1.56`.
- TPS sprint and dive after respawn: `TPS Sprint -> Dive -> Idle camRel=1.93 -> Prone -> Idle`; maxRoll `1.35` during the banked dive, then `0.00`.
- Visual check: `after_fps_crouch_walk.jpg`, `after_fps_prone.jpg`, `after_fps_prone_after_view.jpg`, `after_tps_prone.jpg`, `after_tps_crouch.jpg`, `after_respawn_settled.jpg`, `after_tps_dive.jpg` all show a level horizon and correct low poses. Compare `before_fps_tilt_after_view.jpg` / `before_respawn_tilt.jpg` where the old tilt was visible.
- Player took bot damage during the probe (health dropped but did not die before the scripted respawn); `Dive` into a crate triggered Mantle (environment collision), not an input mismatch. No new script errors in `motion_client_console.txt` (only existing dev DataStore/asset warnings and two pre-existing `SelectedObject` notices).

## C. Proof and checks
- `checks.log`: Selene `0 errors, 0 warnings, 0 parse errors` on the five changed files; Rojo build succeeds; dry run `same=144`; Lune focused specs pass: `motion 67`, `inputs 91`, `controls 340`, `camera 605 + framing`, `menu 303`, `mobileLayout 1656`, `loadout 104`.
- UI probe (`ui_probe.log`): desktop Loadout opened; tabs Primary/Secondary/Melee/Rewards switched; Equipment shows ARC-7 equipped, 9 tiles; choosing ZENITH produced `VFTrialPrimary=sr_01` and an equipped-state redraw (`after_equipped_zenith_desktop.jpg`); restoring ARC-7 succeeded; Gunsmith opened (`Node1..6`) and returned; Back returned to lobby; phone touch opened Loadout and switched to Rewards. No unapproved backend selection changes: all trial selections stay in the Studio session; selection was restored to ARC-7.
- Final smoke after last Armory cleanup confirmed final build renders Melee (with the new knuckles silhouette) and Rewards and returns to Edit.

## Not tested / blockers
- Physical hardware controller and physical phone/tablet are not available. Controller bindings and touch handlers are covered by existing Lune tests (`inputs` includes gamepad mapping checks and touch/keyboard ownership; `controls` 340 checks); only keyboard (MCP synthetic) and phone-device-simulated touch (VirtualInput `SendTouch`) were exercised in Studio Play. In-game touch movement buttons/drag-look and controller movement during gameplay were not played on hardware.
- Full two-human multiplayer round, voice, publishing/save, and real-device performance were not tested. Studio remains unsaved in Edit; no save or publish was performed.
- No locomotion video was recorded; state logs and still captures are provided.
- Keyboard/mouse Ui capture used synthetic MCP input; button hit positions and live state were verified, but human hover/focus feel and controller focus order on the new detail/grid/tiles are not physically reviewed.
- `before_phone_click_blocked.jpg` is a lobby screen, not the old phone Loadout page, as explained above.

## Rollback
Restore the five source files from `local-work/UI-MOTION-18/backup/` (`Armory.before.luau`, `Inputs.before.luau`, `MovementFX.before.luau`, `TrainingView.before.luau`; HarborDrop change is small and can be reverted by restoring the `FuzzyEq` restore block in `src/client/HarborDrop.luau`). Remove `docs/evidence/UI-MOTION-18/` and the handoff/backlog entries. Local harness and backups live in ignored `local-work/UI-MOTION-18/`; delete when no longer needed. No git reset, commit or push was performed.
