# A-02 v001 FPS-arm axis discrepancy — offline diagnosis, 18 December 2026

## Observation

| Model | Blender source size (x,y,z) | Studio world size (x,y,z) | A-01 prediction (−x,z,y) |
|---|---|---|---|
| Body | 0.998934, 0.332, 1.798 | 0.998933, 1.797978, 0.332001 | 0.998934, 1.798, 0.332 — MATCH |
| FPS arms | 0.615409, 0.557211, 0.274223 | 0.615409, 0.557204, 0.274211 | 0.615409, 0.274223, 0.557211 — NO MATCH |

The body imported with the measured axis conversion; the arms retained the source Y/Z order. Both readings come from `studio_v001_check.json` and `a02_blender.json`.

## What was checked offline

- Opened `assets/art/operators/op_zero/source/vf_op_zero_bound_v001.blend` headlessly in Blender 5.3.0 and listed every object transform. `vf_op_zero_bound`, `vf_op_zero_fps_arms`, `RIG_ZeroA02` and `VMF_ZeroA02` all have identity location, rotation and scale. The seven grip empties are parented to `VMF_ZeroA02` with identity local transforms. There is no pre-rotation in the source that could cancel the importer axis conversion.
- Diffed the FBX export property blocks of `scripts/art/build_zero_bound.py` (v001) and `scripts/art/build_zero_v002.py` (v002). They are identical: `global_scale=1.0`, `apply_scale_options=FBX_SCALE_ALL`, `axis_forward="-Z"`, `axis_up="Y"`, `use_space_transform=True`, `bake_space_transform=False`, `bake_anim=False`. The only differences in the surrounding code are atlas packing and blend save path.

## Conclusion

The discrepancy is not caused by the Blender source transforms or by differing export settings. It must originate on the Studio side: either the two assets were inserted through different import paths/import settings, or one object carries a placement rotation in the Edit scene that the measurement did not record (`studio_v001_check.json` records `modelScale` but not the objects' CFrame).

## Next agent action

With Studio reconnected to private place 125122094923832, read the CFrame/rotation of `Workspace.vf_op_zero_bound_v001` and `Workspace.vf_op_zero_fps_arms_v001` before changing anything. Reimport both from the same FBX preset through the built-in 3D Importer in an isolated scene and compare bounds, handedness, bones and whether the seven empties survive as Attachments. Keep all findings PROPOSED pending owner review; do not change gameplay collision or publish. This does not affect the v002 proposal, which already uses the measured S = 1.0 mapping.
