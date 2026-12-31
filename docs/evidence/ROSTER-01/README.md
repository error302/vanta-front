# ROSTER-01 — Legacy roster navigation (25 Dec 2026)

Status: READY FOR REVIEW. Original eight operator identities, unlock ownership and cosmetic-only policy preserved. No new models, paid SKUs, places or public publish.

Replaced arbitrary alternating Group A/B with STARTERS (ZERO, NOVA) and EARNED (PHANTOM, ECHO, RONIN, KIFARU, PROTOCOL-09, WRAITH). The active operator determines the initial tab. Tab selection is inspection-only; it never equips a different operator. All six earned entries are accessible in a scrollable roster including compact and portrait layouts. Kept existing preview paths and locked behavior. Source files: src/shared/MenuData.luau, src/client/menu/Armory.luau, tests/menu.spec.luau.

Validation:
- Baseline menu suite: 269 checks; after: 287 checks.
- Selene: 0 errors, 0 warnings, 0 parse errors in the changed production files; StyLua clean.
- Canonical identity and Rojo check passed. Scoped Studio dry-run same=2 after Rojo sync.
- Canonical Studio Edit required live MenuData and returned both correct operator lists.
- Canonical Studio Edit created/destroyed temporary unparented GUI fixtures via actual Armory.operators: 1366x768 starter group 2 cards (144px canvas); 844x390 earned group 6 cards (170px canvas); 390x844 earned group 6 cards (448px canvas). Stub profiles remained unchanged, no equip called, no runtime asset import.
- These fixtures verify live module structure, not actual rendered appearance nor touch scroll behavior. Free memory ~1.3 GiB; no Play launched. Next: at sufficient memory inspect actual Operators menu at desktop and phone sizes, test scrolling, equip ZERO/NOVA and back. Restore original source if rendering regresses. Existing legacy character art readiness remains as recorded in docs/VANTA_LEGACY_OPERATOR_AUDIT.md; separate authored rigs not assumed.

No commit: the working tree already includes unrelated changes; do not stage full modified production files indiscriminately.
