# A-02 v001 axis measurement correction · PROPOSED

The 2026-12-18 connected Studio MCP session measured `Workspace.vf_op_zero_bound_v001` and `Workspace.vf_op_zero_fps_arms_v001` in private place 125122094923832. The session later disconnected. These are the recorded Edit-mode readings from that session; no fresh Studio session was available for this correction.

| Model | Blender mesh bounds X/Y/Z | Studio MeshPart.Size X/Y/Z | Studio Model:GetBoundingBox size X/Y/Z |
| --- | --- | --- | --- |
| ZERO body | 0.998934 / 0.332 / 1.798 | 0.998933 / 1.798000 / 0.332000 | 0.998933 / 0.332001 / 1.797978 |
| FPS arms | 0.615409 / 0.557211 / 0.274223 | 0.615409 / 0.274223 / 0.557211 | 0.615409 / 0.557204 / 0.274211 |

Both MeshPart CFrames reported `RightVector=(1,0,0)`, `UpVector=(0,1,0)`, and `LookVector=(0,0,-1)`. Thus their sizes are aligned with Studio world X/Y/Z. At S = 1.0, the A-01 Blender-to-Studio mapping predicts unsigned bounds `(Blender X, Blender Z, Blender Y)`. Both MeshPart sizes match that prediction within about 0.00002 studs.

`Model:GetBoundingBox()` returns its size in the model pivot's frame. Those sizes swapped the apparent Y/Z extents here. The previous FPS-axis warning compared that pivot-frame size with the expected world-axis size. That comparison was wrong; it does not show an importer rotation error.

This check proves scale and **unsigned extents** only. Bounds do not prove Blender +X maps to Studio -X, front -Y maps to Studio -Z, or that the model is not mirrored. Use asymmetric named landmarks to check signed axes in a connected Studio session. Grip empties did not become Studio Attachments; bone deformation, camera fit, and any exported animation remain unverified. The source FBX was static (`bake_anim=false`).

Source records: [A-01 calibration](../A-01/studio_measurements.json), [A-02 Blender v001](a02_blender.json), and [Studio v001 check](studio_v001_check.json). No place save or publish was made during the correction.
