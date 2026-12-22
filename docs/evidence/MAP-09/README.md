# Atlas22 • Four arenas and route review

READY FOR REVIEW on codex/harbor-gameplay from clean e90f028. [Interactive comparison](index.html) and [next agent's instructions](../../ATLAS22_AGENT_HANDOFF.md). No third-party assets, spending, upload or publication. Blackout Pier is the previous warehouse and remains unchanged.

## What changed

| Map | Gameplay change | Inspection points |
|---|---|---|
| Dead Harbor | Split the west stack, keeping a real solid cargo header overhead. The lane at z=37 connects the west fence and interior. A spreader above Quay identifies the main approach. | [Quay](Studio-DeadHarbor.jpg) · [West Cut](Studio-WestCut.jpg) |
| Gridshift | Seven rotated rack pairs, interrupted inner aisles, two outer bypasses and a suspended optical switch. | [Core](Studio-Gridshift.jpg) |
| Sector Zero | Exposed center, two dogleg bunkers with roofs and side exits, turbine skyline and orange vents. | [Field](Studio-SectorZero.jpg) · [East bunker](Studio-Bunker.jpg) |
| The Grid | Piers at x=±19, central crossing, offset kiosks and outside pavement. A stationary commuter train runs above the street. | [Meridian Station](Studio-TheGrid.jpg) |

ArenaLayout and HarborLayout own solid geometry. ArenaLandmarks is decorative and called by ArenaScenery for previews and full scenes. RangeMap skips WestCut overhead. HarborStorm checks camera location against the current roof footprints. It does not trace individual drops.

## Reproduce

Windows desktop, Rojo 7.7.1, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0, Blender 5.3 Cycles CPU. Use a fresh tag for another build. Open the baked DeadHarbor file for the game. The gallery is a separate file with gameplay disabled.

~~~powershell
rojo build default.project.json -o places/Atlas22.rbxl
lune run tests/BuildHarbor.luau Atlas22
lune run tests/BuildMapReview.luau Atlas22
lune run tests/ArenaArt.spec.luau Atlas22 export
Get-ChildItem tests -Filter '*.spec.luau' | ForEach-Object { lune run $_.FullName Atlas22 }
selene src
stylua --check src
git diff --check
blender -b --factory-startup -t 6 --python-exit-code 1 -P scripts/art/render_arenas.py -- 1600 10 DeadHarbor Gridshift
blender -b --factory-startup -t 6 --python-exit-code 1 -P scripts/art/render_arenas.py -- 1600 10 SectorZero TheGrid
~~~

All 31 suites passed via a per-file subprocess loop. No Selene warnings or errors. Formatting passed. Harbor bake produced 1,308 inert details and 66 map objects. West Cut has a 21-stud straight path from x=-89 to -68. Route probes include both bunker centers and all four entrances per bunker, server aisles, the perimeter bypass and plaza paths. The tests expand blockers for a four-stud-wide body. Part counts below exclude server solids and baked Harbor art.

| Map | Preview | Low | Medium | High | High local lights |
|---|---:|---:|---:|---:|---:|
| Dead Harbor | 50 | 191 | 603 | 629 | 8 |
| Gridshift | 83 | 620 | 1470 | 1826 | 20 |
| Sector Zero | 58 | 581 | 1395 | 1711 | 14 |
| The Grid | 61 | 579 | 1489 | 1649 | 24 |

Studio gallery Play at 873 × 484 logical pixels, High. Press H to hide controls, 1–4 for these maps, V to cycle views. The rain emitter was enabled at (60,8,63) in Harbor and (451,6,44) in Sector Zero, disabled inside the bunker at (482,5,12) and disabled in Gridshift and The Grid. The West Cut capture looks into the passage from outside. Verify from inside during gameplay.

The Blender images use matching exported geometry and offline materials, mist, lights and cameras. They are lighting studies. The first pair used the Atlas21 bake with the current art export, the second pair included the updated bunker and transit detailing. The final gallery and automated suite used Atlas22. No 6v6 play, physical device profiling or published-server checks are claimed. Start MAP-10 with the handoff above.


The comparison page loaded all ten images in isolated Edge at 1280 x 800 and 390 x 844 without horizontal overflow. The phone-sized check applies to the gallery only. For visual follow-up see the handoff on bunker detailing, turbine contrast and the small gray object near the station crossing.
