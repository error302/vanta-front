# M1-03-A | Mobile coordination and traversal | READY FOR REVIEW

Base 20c1635. Windows Studio solo, existing 85291622942077, iPhone 17 Pro landscape simulation. See Layout.jpg, DiveLeft.jpg, RollRight.jpg. Same Studio scripts compared before replacing. No asset change.

- After spawn, set test HRP at (0,3.9,-20) facing -Z and camera behind. Listen to VFMode changes in Play. W 520 ms, LeftControl down 203 ms then release, 130 ms later A and release W, after 70 ms X. Observed Walk Tactical Slide Tactical Dive Walk Airborne Idle. D 300 ms then X produced Walk Roll Walk Idle. Earlier C to D dive and A roll also worked.
- From (0,3.9,-16) hold W 410 ms, simulator touch via two left clicks at (663,268) 200 ms apart then release W. Observed Tactical Slide Tactical Walk Idle. Earlier held touch while stationary produced Crouch Idle. Tests use injected inputs. No physical multitouch or controller, alternate viewport, multiplayer or FPS acceptance. Roll is a visual tuck with unchanged hit volume. Floor clearance and hand contact need further tuning on slopes.
- lune run tests/motion.spec.luau passed 29 checks. Bootstrap and config passed 22 and 32. Selene and StyLua --check clean on six edited modules. Returned to Edit. No publish or push.
