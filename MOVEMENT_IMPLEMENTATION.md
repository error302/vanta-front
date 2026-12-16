# Movement implementation | READY FOR REVIEW

Baseline 4a93748 included ControlDesk, remapping and PracticeBot. Kept those systems. The three new attachments were text only. No footage was available for their specific timestamps. Earlier footage review is recorded in M1-04-C.

The incremental changes cover measured slide entry, slope and material response, an input buffer, bounded steering, retained air speed, a mantle obstruction sweep, continuous gait phase, damped camera motion, FOV settings, respawn view protection, the Studio movement lane and F6 diagnostics. See [system guide](MOVEMENT_SYSTEM.md).

## Rojo

Use PowerShell 7 in the repository. Run `./Start-VantaRojo.ps1 -Check`. If offline, run `./Start-VantaRojo.ps1` and keep that terminal running. In the existing place 85291622942077 open Plugins → Rojo → Connect to 127.0.0.1 port 34872. Check the project name VANTA_FRONT. Disconnect in the plugin before making Studio-only script edits. Copy any such changes back to source before reconnecting. The server does not start on login.

The default mapping serves src/client, src/server, src/shared and src/ui. It excludes Workspace and VF_Cyber. The ignored backup places/Vanta-4a93748-before-rojo.rbxl is a recovery file, not a second project to develop in. The script-only Rojo build lacks the Studio-only scene and art. No publishing or explicit cloud save.

## Open acceptance gates

Next test lateral reversals, ledge interruption, repeated late slide requests and respawn under latency with two clients. Compare touch and gamepad on hardware. Profile frame times before making performance claims. Verify stance clearance and stair edge contact. A dedicated vault, low-clearance collision shape, full network reconciliation, remote operator animation, authored animation clips, movement audio, extended feedback and equipment-specific presentation are still open. Camera settings are session-only. No performance certification or full overhaul signoff.
M1-05-C. Press Prone (P) once during Dive (X) to land low on ground. Press again during the dive to cancel. During a slide press P before releasing C. Motion owns the landing choice and replicates VFStayLow. ZeroMotion and Footwork drive the local mesh and camera from the action clock. Roll ignores queued prone.
