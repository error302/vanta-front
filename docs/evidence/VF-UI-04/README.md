# VF-UI-04 | READY FOR REVIEW

Local 6dd33b9 plus overlapping work on main. Keep uncommitted pending separation from concurrent changes. VisualUI04c SHA256 17AB1E2EF85690B9AEDA2B2352D503E9C4F6B3C4F34F9DBC812B2FB42760352D. Rollback place DeadHarbor-VisualUI03.rbxl. No external assets added. Existing starter rigs rendered as static portraits. Roblox built-in Roboto Condensed Bold, Oswald and locally drawn glyphs. Locked operators use collection labels. Cosmetic shell and gear, storm sky, lamp balance, container wear and staging sign moved behind deployment. No collision changes intended.

    rojo build default.project.json -o places/VisualUI04c.rbxl
    lune run tests/BuildHarbor.luau VisualUI04c
    lune run tests/HarborMap.spec.luau VisualUI04c
    lune run tests/RelayTraversal.spec.luau VisualUI04c
    Get-ChildItem tests -Filter '*.spec.luau' | ForEach-Object { lune run $_.FullName }
    selene src tests
    stylua --check src tests
    git -c core.safecrlf=false diff --check

Use fresh tags on repeat. 1293 inert details, 64 map objects, 56 traversal solids, 191 studs. All 24 suites passed including 96 controls and 20 input checks. Selene clean. Reran StyLua on Screens after bake for whitespace only.

Studio solo, chat closed for comparison. Open Operators, return to Play, deploy at Quay with ZERO and ARC-7, face north and press V. Use UI02 client score fixture 18 to 13. Clock and health vary. Compare opsAfter to operator04 and fpsClean to field04 at 873 × 484. Compare mobileOverlay to mobileSettled on S22 Ultra simulator 677 × 338 landscape TPS. Simulator restored. In the initial mobile04 frame the deck was dark before lights settled. Open chat covered radar on desktop 04b. Mouse simulation did not register a touch, so gesture evidence is deterministic input tests only.

Next run two clients and physical touch. Hold LOW, swipe down 24 px for prone, tap to rise, sprint tap to slide, tap during dive to queue or cancel landing low. Check second finger aim, default and enlarged text, opened chat, low graphics and frame time. No multiplayer, physical device, final art or performance signoff.
