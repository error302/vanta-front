# M4-01-A | Cyber District fitting | 2026-12-15

Base c30e431 on main. Windows, Blender 5.3.0, Studio v7 place 85291622942077 in Edit, iPhone 17 Pro landscape emulation. Worktree identified by the GLB hashes below. Owner rejected the initial helmet and Pulse study. Revised after comparing the two ZERO turnaround sheets and fictional ARC-7 artwork on the KAI and RAE boards.

## Evidence

- [Full pair](CyberStudio.jpg), [face](Face.jpg), [two-hand pose](Carry.jpg), [running pose](Sprint.jpg). Studio Edit captures with temporary fill light and vertex colors. The Blender renders in assets/exports use procedural shading. GLBs have a packed base color atlas only.
- Corrected offsets across elbows, visor winding, flat collar cap, fade intersection, shoe layering, sleeve stripe clipping and export gamma. Two-hand pose and diagonal back carry are synthetic fits. Rigid fingers, simplified fabric, disconnected cloth islands and possible clipping under animation remain. This is a stylized study.
- ZERO 15 meshes, 14266 triangles, 2.382 × 5.849 × 1.117 studs. Chest badge on wearer left. ARC7 one mesh, 4776 triangles, 0.336 × 1.142 × 2.828 studs. Small forward red accent toward -Z. Total 19042. Body and TPS exceed separate 12k and 3k goals. Needs LOD pass and profiling. No approval of final art or IP clearance.
- CyberZero.glb SHA256 66d5251ee39545e1241d3717056a961106ee4c301722ed107c5b33a33627ddbe
- ARC7.glb SHA256 3fc2b92bf11fb22f02edc374dc16f6dfad31043246534c7486bbcbb9640ae00c

## Reproduce

1. Run Blender 5.3 with `--background --factory-startup --threads 5 --python-exit-code 1 --python assets/blender/cyber.py`. Add `-- --export-only` to skip renders. This writes the blend, exports and BlenderData.luau. Studio-only preview data is generated and excluded from Git. Windows thumbnail cache warning occurred while saving, source and GLBs were written.
2. `python assets/blender/check_glb.py` with Pillow passed both files including per-mesh counts and 18 atlas samples each. `python assets/blender/stage_preview.py` writes assets/blender/stage.tmp. If VF_CyberInspection is absent, run that file as a single Edit execute_luau command in the original place only. It guards IDs and splits the data below the Studio source size limit.
3. `require(game.ServerStorage.VF_CyberInspection.Preview)("check")` returned 15. Two synthetic driver poses × 21 blends, each checking 14 joint seams under 0.0001 stud. Use "carry" and "run" for the two previews. Always use "clear" before Play or saving. Verified clear removed the review model and restored camera position (0,13,17) and focus (0,5,-34). Six inert ModuleScripts retained in ServerStorage. No gameplay hooks.
4. `selene src/client/CyberRig.luau assets/blender/Inspect.luau assets/blender/Preview.luau` zero warnings/errors and StyLua --check on those paths clean. `lune run tests/bootstrap.spec.luau`, `lune run tests/config.spec.luau`, `lune run tests/motion.spec.luau` passed 22, 32, 16 checks respectively.
5. BLOCKED for upload. Owner approved these two revised models for the owning personal account. Read/write scope probe HTTP 200. Studio returned directory not approved for CyberZero.glb and showed No directories allowed under Open Cloud upload directories. No asset IDs or moderation submissions. ARC7 was held back as it uses the same directory. No Play verification for revised models, multiplayer, real devices, performance, upload, publish or explicit cloud save.
