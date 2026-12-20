# VF-UI-03 overlay comparison

Local 6dd33b9 plus concurrent uncommitted work. FieldHUD, TrainingTouch, RangeMap and ControlDesk. No new assets or binding changes. Isolated Studio VisualUI01 with updated modules. Use UI02 Quay fixture 18–13 and 236 seconds. Press V for FPS. Desktop 873 × 484 with different health, radar 125 to 101 px, streak 204 × 51 to 114 × 23. Desktop streak offset adjusted by less than one pixel here after capture to scale with warning line on larger screens. S22 Ultra simulator 677 × 338 third person. Client fixture TextFits passed for LOW AMMO at 5, RELOAD at 0 and ARC-7 at 24. Session visualization files fpsBefore.jpg, fpsClean.jpg, mobileOverlay.jpg. Simulator reset. Physical and live multiplayer checks open.

    rojo build default.project.json -o places/VisualUI03.rbxl
    lune run tests/BuildHarbor.luau VisualUI03
    lune run tests/HarborMap.spec.luau VisualUI03
    lune run tests/RelayTraversal.spec.luau VisualUI03
    Get-ChildItem tests -Filter '*.spec.luau' | ForEach-Object { lune run $_.FullName }
    stylua --check src tests
    selene src tests

24 specs passed, 64 map objects, 191 studs and 56 solids, lint clean. Baked SHA256 80AA2503EFDC7B8D0940A60FC454A8E98F5FADEE92C14A7639D66377B5AED6C9. Use a fresh tag for rebakes.
