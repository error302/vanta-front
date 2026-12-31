# Gallery image delivery check — 25 December 2026, 00:05 EAT

Creator dashboard reports five successful uploads. Each underlying Image now exists in ronin_716's inventory, separate from its Decal wrapper.

| Map | Image ID | Decal ID | Canonical Studio Edit fetch |
|---|---|---|---|
| Dead Harbor | 116781062412309 | 75342621157567 | Failure |
| Gridshift | 84858732551078 | 114499243525614 | Failure |
| Sector Zero | 113045935845677 | 98523012028811 | Failure |
| The Grid | 83607953473635 | 114677093315884 | Failure |
| Blackout Pier | 122632237433175 | 123265449827204 | Failure |

Canonical place 85291622942077 / universe 10787650062; assertion passed in Studio Edit. ContentProvider.PreloadAsync returned failure for every new image and both ZERO texture images (78553299707519 and 140698771652237). Older known-good Industrial image 90498941859100 returned Success in that same call.

Dead Harbor's underlying image is Restricted, its dashboard thumbnail renders, and Permissions > Experiences explicitly shows canonical vanta front as Already added. ZERO's two image permissions were verified similarly in the preceding run. No permissions were altered. Cause of asset delivery failure is not proven; neither upload success nor dashboard thumbnail establishes runtime delivery. No duplicated uploads, new experiences, spending, or public publication. Gallery currently retains its readable text fallback and ZERO retains its working material fallback. Do not wire unverified IDs or claim the map images are visible in game. Recheck after processing has had time, retaining the same IDs.

## Follow-up 2026-12-25 11:25 EAT
Reconnected to canonical Studio Edit and retested the exact IDs above. All five new map images and both ZERO textures still return Failure; the older control still succeeds. Processing overnight did not resolve delivery. No new uploads or ID wiring; text gallery and ZERO material fallback remain intact. Delivery remains unresolved; do not repeatedly upload or re-test without new evidence.

## 25 Dec noon EAT
After reconnecting the canonical Studio place (RCC-1025 resolved by Try connecting), verified current menu scripts match and both imported ZERO and curated harbor assets exist. Rojo connection restored to localhost:34872. Direct image fetch remains Failure; rbxthumb reports Success but Roblox thumbnail endpoint returns the identical CDN image URL for all five underlying and wrapper IDs, indicating a placeholder. Dead Harbor decal wrapper was granted only to canonical experience; both image and wrapper still fail direct fetch with successful older control. No duplicate uploads or public exposure. Created restrained differentiated typographic fallback in Screens.luau for all six location cards, preserving labels, callbacks and verified image slots. Selene zero findings; 287 menu checks passed; scoped Studio dry-run same=1 after live Rojo sync. No live render claimed (free memory 1.2 GiB).

## 25 Dec corrected diagnosis - typed asset instances
Raw string PreloadAsync is not reliable for these assets: strings returned Failure, while actual MeshPart instances returned Success for all 11 ZERO mesh IDs and curated harbor mesh/texture dependencies; actual ImageLabel instances returned Success for all five approved map underlying Image IDs and both original and replacement ZERO atlas pairs. The decal wrapper still fails, so use underlying Image IDs. Exact canonical source had all 11 SurfaceAppearances on original 136574955705992/129171422842018; no asset property mutation needed. Screens now binds five verified IDs with per-card typed ImageLabel preloading and retains the typographic fallback on failure (Foundry has no verified image). HumanZeroPreview preloads typed ImageLabel probes instead of URI strings. Fresh cloned module in isolated unparented Edit fixture verified authored-atlas, 11 MeshParts, 19 Bones, 11 SurfaceAppearances; temporary fixture destroyed. Lint zero issues; 287 pure menu checks; scoped Rojo dry-run same=2. No public release or new uploads. Actual Play visual review and cloud private save pending sufficient RAM.
