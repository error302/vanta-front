# M1-04-H | Harbor training study | READY FOR REVIEW

2026-12-18. Baseline and rollback 72a5d0e. PROPOSED art. Windows Studio 0.751.0.7511587 solo Play. Only local PlaceId 0. No save over a shared place, upload or publish.

## Look at the build

[Before](before.jpg) · [Third person](finaltps.jpg) · [First person](firstperson.jpg) · [Landscape touch simulation](touch.jpg)

The earlier [touch sight](mobile.jpg) and [pack study](mobiletps.jpg) are r3, before the final half-pixel fix and gear material changes. The baseline and final windows have different heights. The DEV timing widget was hidden for the review captures.

This is Foundry with the same training lanes and server targets. The cargo gates, ship, crane, simulated puddle highlights and rain are local decoration. The deck has no real reflection of the player. The old walls and raised headers still limit the harbor view. The left lane label can sit behind the radar. ZERO uses the existing runtime rig with a local headset and pack. This does not test the A-02 FBX files. No match score or new mode.

## Rebuild

Use a fresh output tag when the file already exists.

    Get-ChildItem tests/*.spec.luau | ForEach-Object { lune run $_.FullName }
    rojo build default.project.json -o places/M1-04-H-r4.rbxl
    lune run tests/BuildDeviceCandidate.luau M1-04-H-r4 studio
    lune run tests/AuditHarbor.luau M1-04-H-r4

Rojo 7.7.1 and Lune 0.11.2. 220 checks passed across eight specs. The audit matched all 12 modules to checkout and confirmed no review script in the package. It checked 231 backdrop parts for anchoring, positive dimensions, disabled shadows, collision, touches and queries. The audit uses an empty workspace and a stub Destroying signal. It does not run rendering. StyLua and Selene passed on the 12 modules.

Vanta-Studio-M1-04-H-r4.rbxl SHA256 55CDBCBA2892C7A96CEEE704EA42F0D0701395E97DFCD9190167B3CEBEF16110. Studio ran the local M1-04-H-72a5d0e fixture with updated client modules copied into Edit in memory and the same PracticeBot. The packaged r4 file was audited offline.

## Reproduce the live checks

In an isolated local copy only, add probe.client.luau as a LocalScript named VF_ReviewH in StarterPlayerScripts. Play without touching controls. Read the Result attribute of PlayerScripts.VF_ReviewH after the probe finishes. Repeat with iPhone 17 Pro landscape right selected before Play. Remove the script after stopping.

The probe substitutes the held Aim flag, sends real Aim and Stow requests and waits for server attributes. Released Aim stayed Idle for one second after equip. Held Aim returned to Focus on both clients tested separately. The probe forces first-person rendering at three fields of view. It projects the sight and a ray through the visible dot. This does not measure bullet impacts from physical input.

The simulated camera viewport was 750 × 381 inside an 874 × 401 aim layer. Its optical center was (375, 180.5). The old midpoint missed by 10 px vertically. Comparing the full layer with the safe viewport also introduced a spurious horizontal error. Use the device-safe GUI origin for measurements. Use the forward camera projection for centered shots and a scale coordinate to avoid rounding half-pixels.

| Final Play case | FOV | Dot error px | Max sight error px | Max projected ray error px |
| --- | --- | --- | --- | --- |
| Desktop 873 × 484 | 45, 55, 65 | 0 | 0.000123 | 0 |
| Simulated phone landscape | 45, 55, 65 | 0 | 0.000124 | 0.000016 |

Run feedback.client.luau once on the simulated Play client with a clear line to Marker. The server confirmed two hits. Both showed the hit marker. Rain and trail were visible only with reduced motion off. The test restored the original setting.

On desktop, sent VF_Request Pulse to the moving bot Core every 0.155 s while its absolute X was under six studs. Five requests produced five confirmed hits, health 0, one credited down and health 100 after 3.25 s. This bypassed manual aim. MCP V switched to first person and removed the local suit. One short repeat failed to switch back. A 250 ms V hold returned to Classic with the suit visible. W with LeftShift for 780 ms then C for 750 ms before releasing all produced Tactical → Slide → Crouch → Walk → Idle.

Single five-second Studio samples were 39 fps desktop (p50 25.2, p95 33.6 ms) and 58 fps simulated phone (p50 16.7, p95 21.3 ms). Earlier samples varied substantially. These are host timings. No device performance gate passed.

## Remaining gates

M1-02-C needs physical Shift focus loss and a touch slide followed by held C within 0.62 s. Check release before and after finger lift. Verify mantle recovery, shoulder clearance, low graphics, controller and multiplayer separately. S22 thermal clearance and real device results remain open. The private A-02 session was absent. ZERO remains PROPOSED pending the owner's reference selection.
