# Camera recoil fix - M1-04-E / CAM1 evidence

Date: 2026-12-19. Studio: `vanta front`, place 85291622942077, universe 10787650062,
Windows Studio Play, 873x484 viewport, Dead Harbor deployed, full graphics.

## Symptom
Firing the ARC-7 tilted the view upward and kept it there, so the camera no longer
matched where the player pointed with the mouse.

## Root cause
`src/client/Pulse.luau` applied the recoil offset every frame as

```lua
cam.CFrame = cam.CFrame * CFrame.Angles(absorbPitch, absorbYaw, 0)
```

`absorbPitch` accumulated per shot and decayed slowly, but the rotation was applied
repeatedly instead of being replaced, so the view drifted up and stayed up.

## Fix
The camera is no longer rotated for recoil at all. Shot feedback is carried by the
weapon/viewmodel kick, muzzle flash, tracer and reticle bloom; `absorbPitch`/`absorbYaw`
still decay to zero for presentation state. This guarantees aim never drifts.
An intermediate attempt that removed the previous frame's applied rotation was rejected:
the native camera does not reliably retain scripted rotation, so it overcorrected.

## Measured evidence (Studio)
Pitch = X component of `workspace.CurrentCamera.CFrame:ToOrientation()`, sampled every frame.

| Build | Before burst | Peak during 5-shot burst | 2.2 s after burst |
|---|---:|---:|---:|
| Old cumulative recoil | 4.12 deg | 77.35 deg | 77.35 deg (stuck up) |
| Final fix | -2.22 deg | -2.22 deg | -2.22 deg (0.00 drift) |

The final run fired five shots at a fixed pointer position; pitch did not change at all.

## Also recorded: Dead Harbor frame pacing (preliminary)
Desktop Studio Play, full graphics, 300 frames while moving: avg 27.32 ms (~36 FPS),
p50 24.74 ms, p95 40.13 ms, p99 48.53 ms, worst 61.75 ms. This is a real measurement
of this session, not a device claim; S22/mobile and low-graphics still need profiling.

## Still open
- Owner manual check: aim, fire a full magazine while moving the mouse, confirm the view
  follows the mouse and only the weapon kicks.
- Touch and controller parity for the same check.
- Proper camera recoil that is purely visual and self-restoring remains future work.
