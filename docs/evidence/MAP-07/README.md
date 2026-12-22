# MAP-07 • Environment review

READY FOR REVIEW on codex/harbor-gameplay. Baseline 9c322f8, clean at start. Previous live multiplayer and physical-device gates remain open. No public release, uploads, spending or new external art.

Open [the local comparison](index.html) with the five PNGs and five Studio JPEGs in this folder. Select any map and press B to switch renderers. For the interactive walkthrough open places/MapReview-Map08.rbxl in Studio and press Play. This isolated build disables normal gameplay scripts in the generated copy. Use 1–5 to change maps, V for three camera positions, G for quality, H to hide or restore controls. Hold the right mouse button to look around. WASD moves, Q/E descend and ascend, Shift moves faster. For normal gameplay use places/DeadHarbor-Map08.rbxl.

## Art direction

| Map | Landmark and route detail | Low | Medium | High |
| --- | --- | ---: | ---: | ---: |
| Dead Harbor | Loading bridges, breakwater lighthouse, bay signs, container manifests and crate bands | 112 | 482 | 508 |
| Gridshift | Cooling spine, server blades, illuminated guide lanes and service shutters | 553 | 1,433 | 2,123 |
| Sector Zero | Radar dish, lookout towers, aerials, catwalks, concrete bunkers and rain | 485 | 1,183 | 1,499 |
| The Grid | Split tower, skyline, transit gallery, street crossings and barricades | 626 | 1,407 | 1,559 |
| Blackout Pier | Suspended spreader, dock sheds, truss roofs, freight rails and rain | 406 | 1,149 | 1,345 |

Counts are the additional ArenaScenery BaseParts only. They exclude collision, existing Harbor art and the reflection pool. The three wet satellite arenas add up to 48 pooled strips on desktop and 24 on touch above Low. The Harbor scene has its original light and reflection system. Decorative parts are anchored and have touch, ray queries and collisions disabled. The server uses ArenaLayout.solids for the four satellite maps. The original Harbor layout remains authoritative at the origin. Play uses simplified 3D dioramas. Lobby previews do not load the Blender files.

## Evidence

- Windows desktop. Baseline Modes and HarborMap suites passed on Response23. Rojo 7.7.1, Lune 0.11.2, Selene 0.33.0, StyLua 2.7.0. All 31 specs passed against Map08. Selene reported zero errors, warnings or parse errors. StyLua and git diff --check returned 0. ArenaArt checks every tier and a four-stud footprint flood from the center to both end objectives and all twelve spawn locations on each new layout. HarborMap and RelayTraversal cover the original map.
- Roblox Studio Map07 Play at 873×484. Deployed from Play, observed one 482-part shell on Medium. Called the server arena builder in a local solo test and staged the camera at each arena. This is a geometry and lighting test only. The recording HUD retained solo labels in that test. Adjusted city street fill, reduced window intensity, moved overlapping cargo lettering, toned down pier roof material, added rafters and adapted pooled deck glints to arena coordinates. The Studio console repeated the pre-existing asset type mismatch for 203785492. No reference in the new source or matching mesh texture was found.
- Studio MapReview-Map08 Play. Captured the five 1746×968 JPEGs at High with gallery and chat hidden. Verified number keys, H, V, G, three Harbor camera positions and all five Low settings. After switching, a single VF_Environment remained. Map08 regular gameplay passed offline checks. Its final full multiplayer rotation has not been exercised with live teams. No hardware FPS claim. Check one 6v6 rotation, physical touch and controller, frame time on Low and effects after return to Play before approval.
- Blender 5.3.0 Cycles CPU, 20 samples denoised, five 1920×1080 PNGs, about eight minutes total. These are Map07 geometry studies from the first pass. Cycles uses its own lighting, bevels, materials, weathering, haze and lettering. Wedges are approximated and runtime UI, characters and particle effects are excluded. Studio JPEGs show the subsequent Map08 art and actual Roblox lighting. The desktop and 375px wide HTML layouts were checked in headless Chrome. All 10 images decoded, renderer switching and keyboard comparison passed.
- Local hashes SHA256. Map08 raw C2EAB922811930D35B36E5701D89D1815B3D3C9C6EF468B48F6FB627621A6792. DeadHarbor-Map08 5D878A135C14C2CA2796D597AA9B8CA0AD7A7CB1AFB1F6BFBC08AEA027B439CB. MapReview-Map08 CFFA511DE4CD61CAEBFC842BBE8009813AC522AEB50EC217234F3B39CA33ECF1.

## Rebuild with a fresh tag

    rojo build default.project.json -o places/Map09.rbxl
    lune run tests/BuildHarbor.luau Map09
    lune run tests/BuildMapReview.luau Map09
    Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName Map09 }
    selene src
    stylua --check src
    git diff --check

For a new offline study, export the current kit and render the new revision. Widths below 1000 write drafts under places/map-art-work. Higher resolutions replace evidence PNGs, so archive prior evidence before regenerating.

    lune run tests/ArenaArt.spec.luau Map09 export
    $env:BLENDER_USER_RESOURCES = Join-Path $PWD 'places/blender-local'
    & 'C:/Program Files/Blender Foundation/Blender 5.3/blender.exe' -b --factory-startup -t 6 --python-exit-code 1 -P scripts/art/render_arenas.py -- 640 4

Next check the two-client match exit and second deployment in a single fresh DeadHarbor-Map08 Studio session. Confirm ArenaOrigin is 450,0,0 on a satellite map and no extra environment survives the return to Play. Keep the earlier graphics-memory limitation in mind before running multiple editors.
