## POLISH-12 playfield and safe areas

Keep the damage fade against physical viewport edges. Use the core safe area for input. On short landscape screens share only free native header space. Fit the inspection pose between navigation and the bottom safe edge. Show the selected preview separately from server-confirmed equipment. Display the smoke prompt only while smoke is stocked. Returning to the match keeps the existing arena shell. Keep the score and feed on feathered backgrounds, with brief awards outside the reticle and separate touch placement. Project contests and capture progress onto the active deck ring. Inside a point show the contested state or the synchronized capture percentage. Keep the loading indicator moving only when motion is enabled.

## HUD-11 contextual combat display

These rules supersede permanent MOB-10 and HUD-09 readouts. At full ammo in default touch FPS, show two triggers, aim, stance and menu alongside the native stick, jump and available kit. Keep the control positions fixed. Reveal reload when needed, movement shortcuts during movement and shoulder swap in third person. Keep configured shortcuts and all editor targets reachable. Open camera and control settings through the match menu.

Keep the map, score, health and weapon readable over the world. Show the map footer briefly at deployment and again on scan or interference. Show equipped perks on spawn and on use. Hide exhausted equipment. After a score increase, show the next locked threshold for 1.65 seconds. Keep available streaks actionable, time active effects and acknowledge spent tokens for 1.4 seconds. Only the server grants or consumes charges.

## MOB-10 landscape controls

The mobile trigger pair shares a single firing action. Cyan and amber rings identify the two thumb zones. The upper-right view key names the destination camera. The compact HUD uses perk icons, supply counts and individual streak icons. A gray cost is locked, READY is available, cyan seconds indicate activation and USED marks consumption. At one fifth magazine capacity the near-reticle prompt clears within 0.92 s. A server with no trial gear gets a centered magazine tap for reload or rearm.

## HUD-09 combat presentation

This section supersedes Tempo07d. Pulse mounts CombatHUD, with HudArt primitives and individually anchored clusters. Desktop keeps the radar and map title on the left, activity on the right, and vitals, perks, streaks and ammunition along the bottom. Compact touch puts perks under the radar and leaves space for both thumbs. Solo Relay uses the current relay and timer. Team matches read the server clock, scores and mode objectives. Domination uses A/B/C diamonds. A cyan and amber pennant signals Crossflow for rapid eliminations or Breakwater below 31 percent health. It has no scoring effect.

FieldKit reads per-life counters. The server validates each activation, marks each slot separately and broadcasts its expiry. The visual states are LOCKED, READY, ACTIVE with seconds remaining and USED. Sweep supplies coarse radar contacts, Drone marks a resupply, and Shield mitigates damage. Studio equipment uses the existing trial gate. Flow, Relay and Capacitor are the default assigned perks. Selectable perk loadouts remain open. G and B throw, 4 through 6 activate. Gamepad uses R3, LT + R3 and LT + D-pad right for the first available streak. Tap the corresponding cards on touch, including the magazine to cycle weapons. Both perspectives share state.

See docs/evidence/HUD-09/README.md for device and server validation, remaining gates and reproduction steps.

## Tempo07d working revision

This section supersedes conflicting older measurements. FieldHUD owns the desktop 180 × 54 magazine panel. KitDisplay places the silhouette at x74 with width 47. FieldHUD owns the x125 title and restores it on resize. Compact input uses the existing folded layout. Local active TDM alone can show available streaks. Desktop has three rows, compact uses the next reward and segmented progress. Server counts downs and spent tiers. No reserve pool or perk activation event exists. Keep these off the HUD until supported. See docs/evidence/VF-UI-06/README.md for validation limits.

# VANTA_FRONT_HUD_SPEC

Permanent source of truth for the VANTA FRONT gameplay HUD. This document records the implemented interface, the design rules, and the verification status. It is the reference for future development agents.

## 0. Limitations

- The Call of Duty gameplay screenshot could not be analyzed (image input unavailable in the authoring session). All geometry, typography, colors and states below were derived from the existing VANTA FRONT design language (RobotoCondensed Bold, the existing hex palette, the existing FieldKit/FieldHUD/KitDisplay code) and from the owner requests.
- Roblox Studio is not installed in the authoring environment. No gameplay screenshot, frame-time measurement, or Studio visual check was captured. Visual verification must be run in Studio before any release claim.

## 1. Design tokens

Reuse the existing tokens; do not invent new ones:

- Text: RobotoCondensed (Bold for labels, Regular for values), `Enum.TextTruncate.AtEnd` on names.
- Palette (existing): `--` equivalents: white `F6F8FF`, muted `B9C9D4`, cyan `88DEEC`, gold `FFBE65`, amber `FFC15C`, enemy red `FF7669`, colorblind gold fallback `FFC15C`, ink `090E18`.
- Borders: thin `1px`-scale offset frames with `BorderSizePixel = 0`, no heavy gradients; background transparency 0.66-1.0; corner radius 2-7 px on synthetic icons.
- Spacing: HUD uses offset-based UDim2 layout with reserved footprints (see FieldHUD layout), not absolute pixel stretching.

## 2. Component inventory (existing, wired to real state)

### 2.1 Status strip (FieldStatus / FieldHUD "Vitals")
- Player name (operator `DisplayName`) while Idle; otherwise the mode label (upper-cased).
- Health bar with damage flash and low-health vignette (red edges, below 32% health).
- Magazine block: weapon name, magazine count, capacity ("AUTO"/"RELOAD"), low ammo warning.

### 2.2 Kit / weapon display (KitDisplay, inside the Magazine overlay)
- Slot indicators: Gun (rounds cluster), Knife, Fists; exactly one visible per current slot.
- Cycle button cycles slots Gun -> Knife -> Fists (server `Cycle` remote; `Kit.nextSlot`).
- Frag / Smoke buttons with live counts (`VFFrag`, `VFSmoke`).
- Streak button requests a scorestreak evaluation (`Streak` remote) and shows next tier name, score / threshold (e.g. "SWEEP  0 / 300").
- Weapon name label shows the actual slot name: Gun -> "ARC-7", Knife -> "Knife", Fists -> "Fists".
- Current weapon (Gun) has the subtle highlighted background (ARC glyph visible); Knife/Fists show their silhouette blocks.

### 2.3 Scorestreak interface (ScorestreakProgress overlay, top-right)
- Vertically stacked tier tracks (3 tiers: 300, 550, 850) with progress fill per earned score (`downs * 100`).
- Points label: next tier name + "score / threshold", or the reached tier name; "COMPLETE" at 3 used.
- Server-authoritative triggers: on `Streak` request, `FieldEquipment.gear.streak` advances tiers 300/550/850: tier 1 grants team sweep (VFSweep, 12 s), tier 2 grants enemy blackout (VFBlackout, 12 s), tier 3 grants squad resupply (ammo reset, VFFrag/VFSmoke re-armed).

### 2.4 Match overlay
- Lumen vs Vanta labels; the enemy team side is red (colorblind: gold), own side cyan; scores vs limit; timer; phase label (READY / TDM / VICTORY / DEFEAT / DRAW).

### 2.5 World-space indicators (existing)
- Peer tags via BillboardGui (`ZeroObservers`): team-specific colors (own: blue `75DDFF`, enemy: red `FF7669`, colorblind fallback gold), name text, occlusion via `FieldKit.blocked`, distance limits (own 105, enemy 68), cleanup on respawn/death/team change.

## 3. Requested but not yet implemented (blocked on reference + Studio)

The following require the reference image (not analyzable in this session) and Studio verification; do not implement further without owner confirmation:

- Perk notification stack (upper-right, monochrome icons, uppercase condensed typography, right-aligned, subtle glow, smooth TweenService entrance/exit, configurable duration, multiple simultaneous notifications).
- Weapon HUD refinements (reserve count, secondary weapon info, fire-mode indicator, equipment counts beyond Frag/Smoke, input hints) beyond the current KitDisplay behavior.
- World-space indicators for dog tags, objectives, and equipment pickups (none exist in the project data model).
- Environmental presentation pass (materials, vegetation, debris, lighting, color grading).

## 4. Quality gates (offline, run from repo root)

- `stylua --check src tests` -> clean.
- `selene src tests` -> 0 errors / 0 warnings / 0 parse errors.
- Lune specs: audio 265, bootstrap 22, config 32, controls 96, fieldKit (cycle/damage/tiers/touchRadar locks), Duel, HarborMath 369, Harbor roster/quality, Harbor relay, inputs 20, MainMap 12, maps 52, match 42, menu 171, momentum, motion 67, movement_reconcile 44, practice 10, rank 228, weapon 692, ZERO 20 -> all pass.
- `tests/BuildHarbor.luau <tag>` now sets `VFTestGear = true` so the local test build includes Frag/Smoke and the scorestreak triggers.
- `tests/fieldKit.spec.luau` locks: touchRadar(338,677,58)==104, touchRadar(270,530,58)<=60, touchRadar(900,1600,58)==142; slot cycle Gun->Knife->Fists (enabled) / Gun->Fists (disabled); damage Knife 55 @<=6, Fists 30 @<=5, Frag falloff 105->0 over 0..14.

## PLAY-02 validation

The local ARC-7 cue follows the trigger. Tracers and confirmed hits follow accepted server responses. Reduced motion keeps a stationary confirmation marker. Active TDM has verified Sweep READY and USED states in the local two-client harness. See docs/evidence/PLAY-02/README.md for the test boundaries.
