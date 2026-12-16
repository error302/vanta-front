# VANTA FRONT movement | M1-05-B

In Studio Play, face the range and go left past Traversal to 03 / MOTION LAB. F6 toggles a Studio readout. The first field is replicated mode. Local ground contact may change before that mode arrives. Velocity is horizontal, acceleration is the magnitude of the change in horizontal velocity per second, cap is Humanoid.WalkSpeed and bank is cosmetic degrees. The overlay samples at up to 10 Hz.

## Controls

WASD or stick controls direction. Hold a strong direction for 240 ms for automatic tactical sprint. Shift requests sprint. C or Ctrl crouches or slides, release to cancel. Space jumps. X dives, Z rolls, P toggles prone, and V switches perspectives. Approach a marked ledge facing forward for an automatic mantle. F4 or HUD opens Controls. Camera settings, key remapping and touch layout edits last for the session. FOV is the first-person base. Third person uses five degrees less. Reduce motion suppresses the dynamic camera effects.

## Ownership

- Inputs and ControlDesk manage bindings and focus. TrainingView shapes direction before camera updates and applies the view after native input. MovementFX removes the previous cosmetic transform before sampling another frame. No second camera loop or per-frame remote.
- TrainingSession samples planar speed from the character and floor normal and material on slide attempts. Motion owns speed caps, cooldowns and the buffered request. Native Humanoid collision and gravity remain active. The server does not yet reconcile arbitrary client position changes.
- CyberView blends local poses around linked pivots. Footwork lets stride phase continue during unplanted states and releases foot locks. TrainingPose layers the mantle. The native collision volume stays unchanged. Cosmetics are local.
- TrainingService creates the additional Studio lane during Play. MovementLab sits along X -47. The gold marks are five studs apart. The walls span Z -32 through -50. The ramp rises three studs over fourteen to a nine-stud-wide platform. The existing stairs and Launch/Landing blocks remain in Traversal. Mantle accepts designated 1.6–4.85 stud rises and sweeps the path again during traversal.

## Configuration

See src/shared/MovementConfig.luau. Values use studs and seconds. The briefs propose conflicting provisional speeds, so this build retains the baseline range values. They are not measurements from a video.

| Settings | Effect |
| --- | --- |
| Walk, Sprint, Tactical, Focus, Crouch, Prone | Speed caps 14, 20, 24, 10, 9 and 5 |
| SlideMin, SlideBoost, SlideCap | Require 11, add 3 to entry velocity, cap at 25 or 23 for ordinary sprint |
| SlideTime, SlideCooldown, CancelCooldown | 0.65 base, 1.25 after full slide and 0.49 after early release |
| Buffer | A held request up to 0.12 before landing or readiness may start a slide. Release clears it |
| DiveTime, RollTime, DiveSpeed, RollSpeed | 0.78 and 0.61 at 23 and 18 |
| Recovery, DodgeCooldown, MantleTime | 0.22 steer-out, 0.38 lockout and 0.63 climb |
| Turn, Brake, AirSteer, SlideTurn | Response rates per second 19, 22, 5.5 and angular limit 2.15 radians per second |
| Acceleration, Deceleration | Server exponential speed response 16 and 21 per second |
| FirstFov, SprintFov, TacticalFov | Default 80 degrees with 5 or 8 degrees of widening |

Slide duration samples surface at entry. Ice subtracts 0.16 drag and sand or grass adds 0.17. Downhill extends travel, uphill shortens it. The duration multiplier is clamped to 0.76–1.25. Airborne speed is latched once between walk and tactical limits.

## Transition contract

| From | Request | Outcome |
| --- | --- | --- |
| Sprint or tactical | C while eligible and moving fast enough | Slide, else ordinary crouch or brief buffer |
| Slide | Release, jump or focus | Cancel without granting another immediate slide |
| Dive or roll | New heading | Blend toward input in final recovery |
| Prone | Sprint press, P or crouch | Exit prone. Automatic tactical stays suppressed while prone |
| Mantle | Motion requests | Server retains traversal until finish or obstruction |

See [implementation status](MOVEMENT_IMPLEMENTATION.md) and [test record](docs/evidence/M1-05-B/README.md).
M1-05-C. Press Prone (P) once during Dive (X) to land low on ground. Press again during the dive to cancel. During a slide press P before releasing C. Motion owns the landing choice and replicates VFStayLow. ZeroMotion and Footwork drive the local mesh and camera from the action clock. Roll ignores queued prone.
M1-05-D. Tap STAY LOW during Dive to queue prone and UNDO to cancel. Prone triggers on touch-down. Observers use individual foot and rotation histories within 240 studs, release beyond 260 and reduce pose updates past 90.
M1-05-F. Touch uses a five pixel rest region and progressive travel. Near the outer edge hold 240 ms for tactical sprint. Tap the range minimap to switch orientation.
