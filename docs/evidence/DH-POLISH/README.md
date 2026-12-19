# DH-POLISH · Dead Harbor finishing pass · READY FOR REVIEW (offline)

Date 2026-12-19. Subagent pass on `main` at `2857a5a` with other agents' uncommitted work preserved.
Scope: `src/client/Harbor*`, `src/server/Harbor*`, `src/shared/DeadHarbor|HarborPatrol`,
`tests/Harbor*`, `tests/RelayTraversal.spec.luau`. No menu, movement or brand files touched.

No Roblox Studio session was available, so every visual/runtime/device check below is NOT RUN.
Nothing here is DONE; offline checks pass and the visual result needs Studio.

## Gaps found (file:line at HEAD before this pass)

| # | Gap | Location |
|---|---|---|
| 1 | `ChildAdded` plus the initial `GetChildren` scan can attach the same opponent proxy twice: two rigs, two `RenderStepped` connections, only one disconnected on destroy | `src/client/HarborOpponents.client.luau:173-176` |
| 2 | Wet-deck glints ignore reduced motion (only menu-open and Low were gated) | `src/client/HarborReflections.luau:47` |
| 3 | Glint trail is off-centre (`(j-5)/6` for 12 strips is asymmetric) | `src/client/HarborReflections.luau:77` |
| 4 | `CanvasSize` set while the SurfaceGui is still in `PixelsPerStud` sizing, so the 696x204 stencil canvas is ignored | `src/client/HarborCargo.luau:9` |
| 5 | Relay pad lookup is cast to `BasePart` with no nil guard; a missing pad errors every frame | `src/server/HarborRelay.luau:57` |
| 6 | Squall pops on/off when the menu opens; no Low-graphics fallback for rain | `src/client/HarborStorm.luau:155`, `src/client/HarborWeather.luau:154,162` |
7 | Atmosphere/Bloom snap on at deploy; clouds and glow halos always created | `src/client/HarborStorm.luau:7-38`, `src/client/HarborWeather.luau:30` |
| 8 | Edge railing only existed on the X edges; the N/S quay edge showed an invisible collision wall | `src/client/HarborStorm.luau:127-136` |
| 9 | Point lights always created (mobile cost) | `src/client/HarborWeather.luau:119-131` |
| 10 | Wet films always fully reflective | `src/client/HarborDeck.luau:53` |
| 11 | No relay signage, no bay service lamps, no readable spawn framing | `src/client/HarborFreight.luau:183-213`, `src/server/HarborLayout.luau:63-67`, `src/client/HarborApron.luau` end |
| 12 | Low preset did not thin baked detail or emitted particles | harbor client modules |

## Fixes

- **Double attach (1):** `attached` set keyed by proxy; every path marks before the first yield and clears on `Destroying`. Also guards a missing `MeshPart` and asserts `LowerTorso`.
- **Low + reduced motion:** new `src/client/HarborQuality.luau` (`preset`, `low`, `reduced`, `menuOpen`, `rate`).
  `HarborReflections` now hides glints on reduced motion as well as Low/menu. Rain rate is faded to 0 instead of
  toggling `Enabled`, and cut to 45% on Low. Low also disables bloom, clouds, lamp halos, glass channel (to
  SmoothPlastic), SurfaceGui/BillboardGui detail in `DH_Static`, and zeroes baked Reflectance, with restore when
  the preset changes back. Point lights are skipped on Low in `HarborWeather`.
- **Glint centring (3):** `spread = (j - (count + 1) / 2) / count`.
- **Stencil canvas (4):** `SizingMode = FixedSize` before `CanvasSize`.
- **Relay guard (5):** `FindFirstChild` result checked before use; pad kept in a local.
- **Weather transition (7):** Atmosphere density, Bloom intensity and ColorCorrection saturation tween over
  2.4 s (snap when reduced motion is on). Squall rate lerps each tick.
- **Quay finish (8, 10, 11):** continuous handrail/bumper around all four edges, bollards and cleats derived from
  the real `Deck` size (so the Foundry path adapts too), relay sign posts with labelled plates, under-roof bay
  lamps, spawn seal/treads/bollards and a "DEAD HARBOR / QUAY 07 / STAGING" plinth.
- Sign text is built client-side in `HarborStorm` from `Label`/`Detail` attributes on the baked plates, because
  the Lune place serializer rejects TextLabel `FontFace` outside the map model. Plates are blank in Edit.

## Verification (run from repo root, this working tree)

```
lune run tests/HarborMath.spec.luau
  Harbor math: 369 checks across swing, two-bone leg, 320 stride samples and mirror      exit 0
lune run tests/HarborOpponents.spec.luau
  Harbor roster and 3 x 901 patrol samples clear of cargo and crates                     exit 0
lune run tests/HarborMap.spec.luau
  source QUAY studs from spawn 54 leg 54
  source EXCHANGE studs from spawn 126 leg 82
  source NORTH SHED studs from spawn 181 leg 55                                          exit 0
lune run tests/HarborRelay.spec.luau
  Harbor relay passed deployment, spectator isolation, lobby reset, order, interrupted
  hold, death, completion, timeout and both resets                                       exit 0
lune run tests/RelayTraversal.spec.luau
  Offline 12 stud/s relay walk 191 studs 21.92 s 0 solids checked                         exit 0
selene <harbor files>      0 errors, 0 warnings, 0 parse errors                          exit 0
stylua --check <harbor files>                                                             exit 0
rojo build default.project.json -o places/Pol01.rbxl                                     exit 0
lune run tests/BuildHarbor.luau Pol01
  Baked inert details 1293
  Studio only places/DeadHarbor-Pol01.rbxl 64 map objects                                exit 0
lune run tests/HarborMap.spec.luau Pol01      (same three route lines, tag Pol01)          exit 0
lune run tests/RelayTraversal.spec.luau Pol01
  Offline 12 stud/s relay walk 191 studs 21.92 s 56 solids checked                        exit 0
```

`luau-lsp analyze` has no Roblox definitions file in this repo, so on harbor client modules it only reports
unknown globals; not a meaningful gate here (pre-existing limitation).

## Studio checks remaining (exact)

Open `places/DeadHarbor-Pol01.rbxl` (or rebuild: `rojo build default.project.json -o places/TAG.rbxl` then
`lune run tests/BuildHarbor.luau TAG`), Play, Deploy DeadHarbor.

1. Spawn: seal ring flush to the deck, treads aligned, plinth sign readable from both faces, no bollard floating.
2. Relay 1 QUAY, 2 EXCHANGE, 3 NORTH SHED: sign plate reads the relay name + "RELAY / HOLD ZONE"; posts clear the
   hold radius and do not block walking.
3. Each shelter: bay lamp hangs under the roof, lit, no clipping; roof/column seams unchanged.
4. All four quay edges: continuous handrail, no gap at corners, no invisible wall without a visual barrier;
   bollards/cleats sit on the deck.
5. Deploy: fog/bloom settle in ~2.4 s instead of snapping; F2 open fades the squall out, close fades it in.
6. Reduced motion ON (F4): rain and wet-deck glints stay off; lighting still appears.
7. Settings → Low graphics: thinner/no rain, no bloom/clouds/halos, flat channel, sign text and cargo SurfaceGuis
   hidden, no point-light hotspots; switch back to Medium restores them.
8. Wet deck at dusk facing the lamps: glints centred under each lamp and fading when the menu opens.
9. NOVA/KIFARU/ECHO patrol: exactly one visual rig per bot (the double-attach fix), planted feet, no stretched legs.
10. Two-client run and compact 480x270 HUD: relay signs identical, relay order/hold, minimap objective marker.
11. Record frame behaviour on the S22/mobile before claiming any performance result.

## Artifacts / rollback

- Local, gitignored: `places/Pol01.rbxl`, `places/DeadHarbor-Pol01.rbxl` (tag `Pol01`).
- Rollback: discard this pass's harbor file changes; other agents' working-tree changes were never touched.
- No Roblox save, publish, upload or push.
