# Art decisions and provenance · A-00 · IN PROGRESS

Read [production bible v1.1](../VANTA_FRONT_OPERATOR_MAP_AND_ANIMATION_BIBLE.md) before art, animation, environment or weapon work. Preserve the owner file verbatim. Masterplan §5.2, §9.5 and milestone gates control product scope. See [asset register](ASSET_REGISTER.csv) for registered asset IDs. This inventory does not certify licensing or moderation.

| Local source | SHA-256 | Status |
|---|---|---|
| assets/blender/CyberDistrict.blend | E980CA7AA585AB5ECB9636C8CC9295B962294D358441F69ACF0BF82C7320F34B | Preserved study. Matches register. Generator in assets/blender/cyber.py. |
| assets/exports/CyberZero.glb | 66D5251EE39545E1241D3717056A961106EE4C301722ED107C5B33A33627DDBE | Existing segmented preview, op_zero_cyber |
| assets/exports/ARC7.glb | 3FC2B92BF11FB22F02EDC374DC16F6DFAD31043246534C7486BBCBB9640AE00C | Existing arc7_cyber preview. The DEV_ONLY arch and cuff are runtime parts in Pulse. |
| assets/concepts/OperatorStudies01.png | FC06C68856E6771A6C6D974F03F74FBC2D023E6EBB19FF6DAE809ADE98A6D35C | Synthetic street athlete direction per ADR-038. Final sheet and masked ZERO treatment remain open. |

Do not overwrite the current shell, rig or source. Reconcile the synthetic direction and the proposed graphite masked ZERO in §3.1 with the owner before final identity approval. Keep R15 hit volumes and the CyberView / CyberRig / ZeroShell presentation boundary. Record actual Blender bone names, hierarchy, bind transforms, scale, axes and export preset against the Studio import before A-01 closes. Never infer these from the file names. A-03 starts with a 16×16 cell within the proposed TRN envelope, seed 302100. Existing Foundry coordinates have not been certified against §4.3. No new palette, clip timing, geometry, recording or logo is approved here.

## A-01 Calibration · READY FOR REVIEW (Studio measurement done)

Built with Blender 5.3.0 headless by `scripts/art/build_calibration.py`. Copyright: error302 Studios original geometry. Not published to Roblox.

| File | SHA-256 | Status |
|---|---|---|
| assets/art/_shared/calibration/vf_calibration_v001.blend | 7cf8abaf3ccfea023a83a2f87e792d34a97734dad6a5cb1de80ca912004f5bab | Editable source, CAL_Export collection, action vf_anim_cal_probe_v001 |
| assets/art/_shared/calibration/vf_calibration_v001.fbx | 1a8de13cd7ff4b8de875160743a577bfd779ef810b4909122ebf8056c159c1c9 | Export copy for Studio measurement |
| assets/art/_shared/export_presets/vf_fbx_calibration_v001.json | recorded in docs/evidence/A-01/calibration_blender.json | Exact exporter properties |

Blender measurements: cube 1.0×1.0×1.0, dummy height 1.80 from ground 0, FBX reimport in Blender keeps scale 1.0 and +X/+Y/+Z axes. Studio measurements in private test place 125122094923832 (Studio 0.751.0.7511587, Edit, unsaved, not published): model asset 86247066234035 inserted in `Workspace.A01_Calibration_Test`; 1 Blender unit = 1.0 stud; cube 1×1×1 matches a 1×1×1 Studio Part; dummy 1.8 studs; axis map Blender +X → Studio −X, +Y → +Z, +Z → +Y up, front −Y → −Z, not mirrored; pivot at Blender world origin with transparent RootPart and PackageLink; bones CalRoot → CalJoint1 → CalJoint2 keep rest offsets. Model upload path limit: the Blender Action did not import (no Animator/KeyframeSequence) and plain base colors came in default grey. Studio built-in 3D Importer test (2026-12-18, same private unsaved place): the Action imports as a 31-keyframe `KeyframeSequence` named `Scene` in `ServerStorage.RBX_ANIMSAVES` (Loop true, Priority Action; CalJoint2 90° at 0.5 s), and scale/axes/bone rest offsets match the Model-upload values. Plain DiffuseColor still imports grey. A textured test variant (`docs/evidence/A-01/vf_calibration_v001_textured_test.fbx`, solid PNGs + UVs) assigns six Approved image IDs as `TextureID` on all MeshParts, but rendered color is not visually confirmed yet. Material color stays OPEN. `assets/art/_shared/import_calibration.json` holds the filled Studio values; details in `docs/evidence/A-01/studio_3d_importer_test.json`. Palette, animation catalogue and rig contract are PROPOSED text extractions from bible §§2.4, 5.2, 2.5; no identity or timing is approved by them. See docs/evidence/A-01.

## A-02-B · PROPOSED · 2026-12-18

See assets/art/operators/op_zero/manifest_v002.json and docs/evidence/A-02/v002. Preserve the earlier study and v001. The 1.8-stud body is an authoring candidate pending controller fit. The Blender preview rig has a separate non-deforming root. No runtime rig or identity lock. The earlier A-00-B Blender inventory found 15 fitting bones and no Actions in CyberDistrict.blend. All 16 legacy GLB sizes matched the packaged F Studio artifact within 0.001 studs. Runtime pivot offsets reached 0.167 studs at LowerTorso. Do not retarget by name alone.

DH01g PROPOSED | Grounded armor on original ZERO. NOVA, KIFARU and ECHO share the test skeleton and kit with different colors. Concept 02 is the existing replaceable mark. Final art review and A-01 color verification remain open. The packaged CyberZero rig does not establish A-02 FBX acceptance.
