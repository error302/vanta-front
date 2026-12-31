# MOBILE-SETTINGS-65
Owner reference: Camera - World War Z _ Interface In Game.jpg (Dec 31).
- Mobile lobby: party starts 2 px below nav; compact challenge preview at the top shows at most two actual objectives with progress and a complete-page link. Desktop rules preserved; invite hit target >=44 px on phone.
- Settings: dedicated dark screen, horizontal Game/Video/Controls/Camera/Audio/HUD tabs, existing setting IDs and callbacks, numeric value bars, arrows, selection/hover descriptions, scrolling and Back. Control reference accessible from Controls; existing actual mappings unchanged. No reset action invented.
- Canonical changes: src/client/menu/Screens.luau and MenuApp.luau; exact pre-change backups in this folder.
- Selene 0 errors/warnings; menu.spec 423 checks; menuBus passed; Rojo build passed.
- Current Studio canonical place is in Play, so scoped Edit sync refused safely. Visual captures, physical touch/controller and native rendering remain unverified. No publish.

## Follow-up mobile deploy dock
Owner asked the map switch and Deploy to sit lower and become more compact. PLAY safe content bottom reservation reduced to 8 px on phones (root is already in safe area); dock 6 px above that, map 44-52 px with two lines, Deploy 44 px. Compact map retains actual selected name, mode, live ping and CHANGE affordance, same callbacks and focus. Squad width stays independent. DestinationCard compact variant only; desktop unchanged. Added pre-dock backups. Selene clean for all three files, 423 menu tests and menuBus pass, Rojo build passes. Studio is still Play; no sync/publish or live visual confirmation.
