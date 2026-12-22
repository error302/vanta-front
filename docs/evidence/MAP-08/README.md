# Blackout Pier • Repair dock 09

READY FOR REVIEW on codex/harbor-gameplay from 301ea9f. Dock20 includes the LOBBY-10 changes. Local only.

[Previous Studio view](../MAP-07/Studio-BlackoutPier.jpg) · [New stern approach](Studio-Hall.jpg) · [Blender lighting study](BlackoutPier.png)

The earlier version shared a gantry and corrugated freight surfaces with Dead Harbor. The new silhouette uses a suspended fictional submersible, a seven-blade propeller and two transverse travel lifts. Coolant and auxiliary power mark opposite sides. Compact cover has pump rotors and ventilation grilles. The owner then requested an enclosed warehouse. Dock20 keeps the footprint, objectives and spawn positions and changes collision, cover and routes. ArenaLayout defines 18 partition sections, ten openings measuring ten studs wide by nine tall, four rooms and a closed roof. RangeMap skips overhead parts. HarborStorm suppresses rain indoors. The thumbnail omits the roof for visibility.

The Pier15 Studio review caught old QUAY lettering intersecting fan rotors. Pier17 removes those labels, numbers bays by sector, varies long cover and simplifies the Low detail tier. Original local geometry, zero new downloads or asset IDs.

## Reproduction

Use a new build tag when regenerating the two baked places. These are the commands used for Dock20.

~~~powershell
rojo build default.project.json -o places/Dock20.rbxl
lune run tests/BuildHarbor.luau Dock20
lune run tests/BuildMapReview.luau Dock20
lune run tests/ArenaArt.spec.luau Dock20 export
blender -b --factory-startup -t 6 --python-exit-code 1 -P scripts/art/render_arenas.py -- 1920 18 BlackoutPier
~~~

Blender 5.3 Cycles uses the exported scene with offline materials and lighting. Use Studio for actual runtime appearance. The gallery disables gameplay scripts in its copy. Open places/MapReview-Dock20.rbxl in Studio, press Play then 5, V for other views, G for quality, H for chrome. The playable build is places/DeadHarbor-Dock20.rbxl. A solo Harbor session does not rotate arenas.

ArenaArt verifies the landmark at every tier, pump details, route clearance and noninteractive parts. Preview, Low, Medium and High have 77, 577, 1337 and 1855 local parts respectively. Light counts are 0, 0, 24 and 24. These are counts, not frame rates. Physical device performance, multiplayer visibility and objective flow remain open.

## Studio review

[Aux Power](Studio-Power.jpg) · [Coolant](Studio-Coolant.jpg) · [Coolant on Low](Studio-LowRoom.jpg)

The Dock20 Studio gallery on Windows reported 18 partitions, 10 lintels, 3 roofs, 4 cladding pieces, 4 perimeter walls, 8 cover pieces and 1 deck. Verified camera views 1–3 at High and camera 3 at Low. The capture viewport was 873 × 484 logical pixels. At Low the lighting and detailing are simpler. The West Link sign and route to Machine Shop remain visible. The gallery uses a local copy of MatchArena and a free camera. This review does not establish multiplayer performance or player collision in a live match.

All 31 Lune suites passed on Dock20. Selene 0.33.0 emitted zero errors and warnings. StyLua 2.7.0 passed. The route check includes four studs of clearance along both sides of each portal. Next run three clients through the rotation and check movement, damage occlusion and minimap visibility on both flanks.
