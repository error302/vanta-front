# VF-UI-02 visual comparison

Working tree at 6dd33b9, including existing VF-UI-01 and concurrent WP-01 edits. No shared files staged. Visual changes in client/menu LobbyStage, MenuApp, Screens, DeployScreen and client FieldHUD and TrainingTouch. Existing meshes and DeadHarbor cargo data only. No new game assets. Owner photos stay outside the game and Git.

Studio local DeadHarbor-VisualUI01 with updated modules in Edit. Stop and start Play between iterations. At 873 × 484 select Operators, choose NOVA then ZERO, return to Play and open Loadout. First close-up clipped the helmet. Revised view cleared both heads. NOVA still has hot highlights. Text roster and wide navigation remain. Play uses an angled close-up. Loadout leaves the right side open from 790 safe pixels. Below 560 safe pixels the close-up is disabled.

For deployment call DeployScreen.Show with MenuData.Map("DeadHarbor"), MenuTheme.Layout(873,484,nil) and inert callbacks in a local client. Set CHECKING SERVER READINESS at 0.12. The title grew from roughly 22% to 60% of screen width. Reduced the compact badge after inspecting overlap.

At Quay, client-only fixture with VFPvP true, VFMatchPhase Active, VFMatchClock 236, VFScoreLumen 18 and VFScoreVanta 13. Camera position 56.72, 5.17, 75.65. Score moved from 26% wide top center to under the map. Different avatar and health states in captures. S22 Ultra simulator landscape 677 × 338, Touch preferred, scripted deployment, Run clear of score. Reset simulator. No real two-client match, physical touch or first-person comparison. Review local review.html in the session visualization directory. Captures come from isolated Studio iterations, not a reopened final bake.

Rojo 7.7.1 and Lune 0.11.2

    rojo build default.project.json -o places/VisualUI02b.rbxl
    lune run tests/BuildHarbor.luau VisualUI02b
    lune run tests/HarborMap.spec.luau VisualUI02b
    lune run tests/RelayTraversal.spec.luau VisualUI02b
    stylua --check src tests
    selene src tests
    Get-ChildItem tests -Filter '*.spec.luau' | ForEach-Object { lune run $_.FullName }

Use a fresh tag for rebakes. SHA256 13D478FE41B46C75CC1C92B4A35780769D3CFA21EFC1F60C454E6A2D11E17D33. Map 64 objects, traversal 191 studs and 56 solids. Selene clean. Final suite 23/24 during concurrent audio edits, audio.spec failed on fs.fileExists. Recheck separately. First open gate remains two-client and physical input validation from VF-UI-01.

Subsequent rerun after concurrent audio test changes passed all 24 specs, including 265 audio checks. StyLua and git diff --check clean.
