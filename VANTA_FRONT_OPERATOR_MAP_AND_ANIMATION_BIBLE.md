# VANTA FRONT — Operator, Map & Animation Production Bible
**error302 Studios | Roblox Studio + Blender | Supplemental production specification v1.1 | 2026-12-17**

**Audience:** technical artists, environment artists, animation engineers, Luau developers and replacement AI agents.  
**Status:** detailed proposed art/production lock, not a finished asset collection. The original masterplan remains authoritative for product scope, gameplay, security, progression, and milestones. Use this document to establish canonical visual and source-file standards. The owner may approve or revise the proposed details; do not misrepresent them as assets already made or tested.

## 0. Agent activation prompt — paste this first

> You are the lead technical artist and animation/environment production engineer for VANTA FRONT by error302 Studios. Read VANTA_FRONT_MASTERPLAN.md, AGENTS.md, docs/PROJECT_STATE.md, docs/BACKLOG.md, docs/HANDOFF.md, docs/DECISIONS.md, tests/ACCEPTANCE.md and VANTA_FRONT_OPERATOR_MAP_AND_ANIMATION_BIBLE.md. Inspect the real Git repository, Blender source files and current Roblox Studio place. Preserve all working assets and behavior.  
> Your assignment is to implement the art and animation pipeline precisely as specified, not to create a new design on every session. FRONTLINES and FRONTLINES VERSUS are our Roblox fidelity benchmarks; Call of Duty is a benchmark for responsive game presentation. Do not recreate any existing game's maps, characters, weapons, interface, source, animations or sounds. Produce original assets with VANTA FRONT's identity.  
> A character must remain the same character after another agent takes over. A map must retain its proportions, landmarks, lighting identity and gameplay arrangement. Establish a canonical Blender template and import calibration; commit the approved meshes, materials, rigs, Actions, reference boards, export presets, maps, descriptors and asset metadata. Save procedural seeds and source-control revisions; a prompt alone does not reproduce a 3D asset. Never regenerate an approved canonical file to make a cosmetic change.  
> Start with asset audit and calibration. Complete ZERO and his dedicated FPS sleeves/gloves, and a small polished test cell in the VANTA Training Facility. Test the shared R15-compatible rig, movement poses, ARC-7 presentation and both cameras before producing NOVA and more operators. Build Dead Harbor graybox and validate it in a complete TDM loop before final art; then advance through M4–M6 according to dependency gates.  
> Use Blender and Roblox Studio directly when available; do not pretend that local code automatically appeared in Studio. If access is unavailable, save the actual source and exact import/test instructions and label runtime verification pending. No fabricated asset IDs, licenses, renders, playtest evidence or frame rates. No paid purchases or public publishing without owner approval. Keep a KSh 0 recurring infrastructure target.  
> At each increment, state the ticket, edit only its scope, validate files and import, capture real comparison renders and runtime evidence, update the asset register and handoff, commit a reversible checkpoint, and specify the next exact operation. Begin with A-00 below. For an existing build with cheap weapon presentation, audit current state then prioritize §5.8 WP-00–WP-04 before expanding the weapon roster.

### 0.1 Design intent and decision hierarchy

1. Owner-approved canonical source and explicit owner decisions.
2. Latest VANTA FRONT masterplan; its eight operators and map release order stay intact.
3. This bible, once the owner approves each art lock.
4. Existing compatible engineering conventions and official engine requirements.
5. Individual agent creative decisions only where a field is not specified. Propose and record these before changing an approved identity.

The product is a premium **original** semi-realistic arcade shooter. Operators are independent contenders, not compulsory military factions or hero classes. All wearables are cosmetic; characters use identical gameplay hit volumes, stats, abilities and weapon eligibility. Team markers are separate from outfit/collection. All environments are fictional playable arenas, not copies or scans of real-world locations, not replicas of existing shooter maps. No gore, realistic injury, offensive insignia, copied commercial logos, real conflict scenarios or unnecessary graphic imagery.

### 0.2 Reference inventory and reconciliation

Existing saved reference images are starting art references, not dimensioned mesh blueprints. Download their original bytes into the repository and calculate SHA-256 before use. Do not substitute a newly generated picture each time.

| Reference | Role | Status |
|---|---|---|
| VANTA FRONT MASTERPLAN (existing file VANTA_FRONT_MASTERPLAN.md) | Product/source-of-truth baseline §§8–10, §15 | Preserve |
| [VANTA FRONT ZERO Operator Sheet.png](https://chatgpt.com/library?file_id=libfile_355e5552a7d08191b85a819abfcef921&account_id=personal) | Primary candidate for ZERO's identity | Review and lock visual details |
| [Zero Operator 01 Concept Sheet.png](https://chatgpt.com/library?file_id=libfile_f7de41f3fa2c8191a56cfca0ac751928&account_id=personal) | Secondary reference for head/sleeves/materials | Do not merge inconsistent visual details casually |
| [VANTA FRONT: KAI and ARC-7 Reference Board.png](https://chatgpt.com/library?file_id=libfile_39a186345cb48191b2ab4f8af07e3d12&account_id=personal) | Optional later exploration and fictional prop appearance reference | KAI not part of current eight |
| [VANTA FRONT: RAE and ARC-7 Reference Sheet.png](https://chatgpt.com/library?file_id=libfile_04bd79f2dc448191b7cf7b34b3c25d17&account_id=personal) | Optional later exploration and fictional prop appearance reference | RAE not part of current eight |

ZERO's canonical concept will be selected after the artist compares both sheets to their actual meshes. The identity in this bible is the agreed Cyber District direction: graphite technical street jacket, red-accent visor, tapered trousers, modular gloves, calm precise personality. The written details here are an authored proposal for precision. Previous generated sheets may disagree in seam, face, visor or garment details; resolve and record the differences before lock. Do not mistake OCR or a stylized concept sheet for measured topology. KAI and RAE must not silently replace any of the masterplan roster.

### 0.3 Release scope

- **First art slice:** ZERO, shared rig, matching FPS arms, ARC-7 fictional exterior prop, Training Facility benchmark cell.
- **M4:** ZERO and NOVA complete, Dead Harbor polished, core animation/audio library.
- **M5:** all eight operators and compatible modular cosmetics; reuse same skeleton and approved gameplay animation library.
- **M6:** three launch maps — Dead Harbor, Sector Zero, The Grid — with validated map descriptors and lighting/audio variants. Training Facility is separate.
- **Post-release:** Sunspire Works and Frost Relay. They have designs here but do not expand launch scope until existing gates pass.

## 1. Canonical production and agent handover rules

### 1.1 Folder structure (adapt to existing repo rather than duplicate it)

```text
assets/
  art/
    _shared/
      vf_operator_template_v001.blend
      vf_environment_template_v001.blend
      palette.json
      rig_contract.json
      import_calibration.json
      export_presets/
      motion_library/
      material_library/
    operators/
      op_zero/
        spec.json
        refs/approved/
        refs/exploration/
        source/vf_op_zero_v001.blend
        textures/
        exports/v001/
        animation/
        review/v001/
        manifest.json
    maps/
      map_dead_harbor/
        spec.json
        layout.json
        refs/approved/
        source/vf_map_dead_harbor_v001.blend
        kits/
        textures/
        exports/v001/
        studio/
        review/v001/
        manifest.json
  audio/source/
  audio/exports/
docs/
  PROJECT_STATE.md
  BACKLOG.md
  HANDOFF.md
  DECISIONS.md
  CHANGELOG.md
  ASSET_REGISTER.csv
  evidence/
  art/ART_LOCKS.md
scripts/art/
  build_blockout.py
  validate_asset.py
  export_asset.py
  snapshot_manifest.py
```

Retain existing repo paths if they already serve these functions. These scripts and filenames describe deliverables, not existing programs. Build scripts incrementally when needed; test against approved Blender version. Use binary backups or Git LFS only after confirming storage quotas and retrieval; otherwise keep source in owner-approved versioned storage and commit the manifest, paths and hashes. Never overwrite unexported Studio changes. No secrets in source files.

### 1.2 Versioned specification and lock levels

Stable IDs never change when display names change. Source filenames use `vf_<category>_<id>_<purpose>_vNNN`. Use lower snake_case. Keep user-facing display names separate. Material IDs: `mat_<family>_<finish>_vNNN`; Actions: `vf_anim_<rig>_<action>_vNNN`; environment modules: `vf_env_<kit>_<module>_vNNN`. No names such as Cube.001 in exports. Object class prefixes OBJ_, MESH_, COL_, RIG_, ATT_, REF_, CAM_, LGT_; do not change imported Roblox names relied on by scripts without a migration.

States: **PROPOSED → CONCEPT_LOCK → BLOCKOUT_LOCK → SOURCE_LOCK → IMPORT_VERIFIED → RUNTIME_VERIFIED → APPROVED**. No jump from concept to Approved. Changes after SOURCE_LOCK require variant ID or new version plus targeted regression checks. A different AI does not justify redesign. Preserve previous source; do not overwrite an approved model. Cosmetic variants reuse base rig and master asset ID; change only explicitly authorized components.

### 1.3 Manifest contract

Every operator and map has one machine-readable spec and manifest. This schema example contains intentionally unfilled fields; do not publish `null` as a valid asset ID.

```json
{
  "schemaVersion": 1,
  "assetId": "op_zero",
  "revision": 1,
  "status": "PROPOSED",
  "sourcePath": "assets/art/operators/op_zero/source/vf_op_zero_v001.blend",
  "sourceSha256": null,
  "specSha256": null,
  "approvedReference": {"path": null, "sha256": null, "approvalDate": null},
  "blenderVersion": null,
  "studioBuild": null,
  "templateRevision": null,
  "rigContractRevision": null,
  "unitsPreset": null,
  "proceduralSeed": 30201,
  "exportPreset": null,
  "exportFiles": [],
  "materialIds": [],
  "animationIds": [],
  "robloxAssetIds": [],
  "creator": null,
  "license": null,
  "permissionsVerified": false,
  "budgetsMeasured": {"triangles": null, "uniqueMaterials": null, "textureBytes": null},
  "reviewEvidence": [],
  "knownIssues": [],
  "lastVerifiedCommit": null
}
```

For each source and export, record exact byte digest, software version, export preset revision, original creator/rights, dependency paths, import settings, asset ownership, moderation status, and approved reference. Include normalized coordinate basis, bounds, rig and attachments for actors; module list, placements and descriptor hash for maps. Record deterministic seed, source script and script revision for anything procedural. If AI concepts are generated, archive prompt, negative prompt, model/provider version, input references, generated output and generation identifier/seed if provided. Do not assume seed or generation ID alone guarantees same image; preserve actual pixels.

### 1.4 Reproduction, review and change control

Canonical truth = approved source bytes + spec + images + actual import recipe + verified runtime evidence. A description is not enough to reproduce a mesh bit-for-bit. A replacement agent must copy the approved source and make a narrow edit; if the file is absent, mark BLOCKED and recover from the documented backup, not create a lookalike and claim it is identical.

Render fixed orthographic front, right side, back, three-quarter, face and wrists from identical cameras; store reference overlays and a turntable. For map, store top-down plan, entrance-facing view, indoor/exterior views, day and event state, both playable camera modes. Compare same camera, resolution, lights, timeline pose and display transform to prior approved captures. Review color swatches and silhouette, UV changes, material count, bounds, rig hierarchy, named Actions, marker order, animation duration, collision and preview screenshots. Document intentional differences. Use image comparisons only as evidence of visible changes, not automatic proof of quality.

## 2. Shared Blender / Roblox coordinate, mesh, material and rig contract

### 2.1 Coordinates, calibration and reproducible export

Blender authoring: metric display, Unit Scale 1.0, +Z up; character front faces -Y in source; X is left/right in camera-facing local space (record actor left/right labels). Ground at Z=0, body centerline X=0, root at origin. Operator reference height H = 1.80 Blender scene units excluding hair, hood tips and accessories; normalize all base meshes to the same visual envelope unless approved deviation with unchanged hitbox. This is an authorship scale, NOT a claim about the Roblox stud-to-meter conversion. Template creator imports a Roblox R15 test rig, measures its floor-to-head bounds and preserves its actual rest pose and named joints. Never guess scale conversion.

Create a calibration file with a 1×1×1 Blender unit cube, axis arrows, origin marker, a known-height dummy and a simple parented animated joint. Import to private Roblox test place. Measure cube and dummy against known Studio Parts. Record actual conversion factor S = imported studs per Blender unit, axis mapping, import scale, object origin behavior, orientation and joint rest transforms. Confirm 1-stud Studio test cube and 1 Blender unit aren't confused. Export the map modules with size in authoring units = target studs / S. Reimport at documented import settings without hand rescaling individual assets. If calibration invalid, stop new exports until fixed. Keep the same Blender version and accepted settings for the entire asset family. Confirm exact settings against official docs and actual import; no blind assumptions about exporter axis options.

Use the appropriate official Roblox avatar-compatible export template for characters, general FBX export for static/skinned meshes, and a separately tested preset for FPS arms/Actions. Preserve bone transforms, no unintended leaf bones, bake constraints to deform bones for exports, avoid double transforms. Select only approved export collection objects; copy before destructive modifier apply. No camera, reference plane, hidden high-poly source or preview light in export. For static assets apply rotation/scale and recalc normals; for rigged assets do not blindly apply transforms to a weighted rig — preserve approved rest transform and follow the character template. Triangulate the export copy when necessary; keep quad-friendly editable source. Reimport FBX into a clean Blender scene, then import in Studio; compare hierarchy, orientation, measured bounds, distortion and material assignment. Keep preset JSON and exact export script invocation, not screenshots alone. Test an animated joint action before bulk export.

### 2.2 Operator body proportions and shared fitting envelope

All coordinates below are normalized design guides relative to H, not an R15 bone-replacement specification. Use template skeleton's actual joint positions as immutable technical truth. Character shape conforms to the approved reference rig; never relocate a joint just to fit clothing. Define visible head/shoulder/body extents, body fit profiles and fitting clearance in spec. Dimensions are visual targets, not gameplay hitbox sizes.

| Landmark | Visual height from floor/H | Nominal at H=1.80 |
|---|---:|---:|
| Sole | 0.00 | 0.000 |
| Ankle center | 0.045 | 0.081 |
| Knee center | 0.285 | 0.513 |
| Hip/crotch reference | 0.49 | 0.882 |
| Waist | 0.60 | 1.080 |
| Shoulder line | 0.79 | 1.422 |
| Chin | 0.875 | 1.575 |
| Eye line | 0.945 | 1.701 |
| Head crown | 1.00 | 1.800 |

Initial visible shoulder span 0.23H–0.28H; head height ~0.125H; hip width ~0.18H–0.22H; shoe length ~0.14H. These are proposed silhouette guards. Use actual imported R15-compatible rest skeleton for alignment; do not sculpt to these values if they would break rig. Permit distinct head, face, outfit and silhouette without radically changing gameplay envelope. Maintain same root, movement, hitbox bounds and character collision for each operator; assess extra garment extent in both cameras. Headgear, garment hem, hair and accessory limits defined by fit tests, not premium advantage.

Create approved reusable template for unmasked face shape variation and masked/robot actors. Do not use marketplace avatar proportions or scale overrides that alter gameplay. No real person's facial likeness. Include base mesh with neutral expression, closed lips, relaxed A-pose matching approved rig template, mirrored limbs where appropriate. The synthetic operator uses the same skeleton with rigid-looking plates and flexible joint cuffs; no special size or ability. Define fit profiles and garment compatibility; for release use tested sets and gradually unlock individual items where fit passes.

### 2.3 Topology, UVs and budgets

Internal targets from masterplan, not Roblox hard limits. Verify official per-asset constraints before import.

| Asset | Runtime triangle target | Texture sets |
|---|---:|---|
| Operator body + outfit | 6k–12k total | 1–2 shared 1024² atlases |
| Optional lobby high-detail variant | ≤18k total starting target | 1024²–2048² only after profiling |
| FPS sleeve/hands both arms | 2k–5k | 512²–1024² shared |
| FPS fictional prop exterior | 4k–9k | 1024²; reduced 512² |
| TPS prop exterior | 1k–3k | 512² shared |
| Small props | 100–800 | 128–512/shared atlas |
| Structural modules | 200–2000 | 512–1024 tile/trim |
| Hero prop or landmark | 2k–8k | 1024 where justified |
| Distance backdrop | 50–500 | shared atlas |

Count total triangles across visible meshes, not faces in high-poly source. For gameplay character + held item, target <20k visible triangles where practical. Keep low detail equivalent silhouettes and visibility. Use 2–3 deformation loops around shoulder, elbow, wrist, hip, knee, ankle and neck as starting topology; good deformation is the actual gate, not arbitrary loop count. Avoid excessive internal geometry, disconnected seam vertices, flipped normals, accidental non-manifold surfaces, unnecessarily dense meshes and unnaturally hard creases. Accessory caps must not introduce floating pieces. Use separate render and collision meshes. Use simple collision proxies/Roblox Parts where appropriate, not full detailed meshes.

UV: use UV0 atlas, no accidental overlaps, align seams to garment panels and natural breaks. Shared trim atlas for seams/stitching/hardware; bake fine detail into normal rather than model every stitch. Start with 8 px padding at 1024², scale with resolution/mip tests. Reuse UV layouts for camo/color variants. High-poly sources retained separately; low mesh baked from them; compare high/low in close view. Deliberate mirror/tiling overlaps only documented where intended.

### 2.4 Material library and exact proposed palettes

Use sRGB hex for art base colors, never as final lit pixels; Blender Principled BSDF inputs must use consistent color-space conversion. ColorMap sRGB; normal/roughness/metalness linear/non-color; use correct tangent-space normal convention validated through importer. Optional emissive mask only where supported, with controlled brightness; no baked scene shadow/highlight in albedo. Export matching resolution maps, store editable masters. Roblox SurfaceAppearance or compatible MaterialVariants for environment. Non-metal fabric/concrete metalness 0; painted metal surface appearance based on coating (paint = nonmetal, exposed metal in wear mask); exposed metal 0.8–1, glass/visor tint still legible; no forced glossy look.

| Material key | Base sRGB | Roughness (start) | Metalness (start) |
|---|---|---:|---:|
| mat_fabric_vanta | #0C1016 | .82 | 0 |
| mat_fabric_graphite | #202833 | .76 | 0 |
| mat_fabric_silver | #D9DFE7 | .72 | 0 |
| mat_fabric_crimson | #E53946 | .65 | 0 |
| mat_rubber_dark | #191B21 | .88 | 0 |
| mat_polymer_charcoal | #303640 | .53 | 0 |
| mat_clearcoat_dark | #252B35 | .32 | 0 |
| mat_brushed_steel | #87929D | .38 | .9 |
| mat_anodized_bronze | #9F7440 | .43 | .85 |
| mat_concrete_neutral | #888D8B | .88 | 0 |
| mat_painted_steel_amber | #C28A37 | .48 | 0 paint |
| mat_weathered_wood | #76614F | .84 | 0 |
| mat_signal_cyan | #40B8C8 | .45 | 0 |
| mat_signal_amber | #F1B65C | .45 | 0 |

Actual texture maps must express plausible surface behavior in light, not literal procedural sliders blindly copied. Use roughness variation based on material and original wear patterns. Texture budget: 512–1024 normal gameplay assets, 2K only justified hero closeups; lower settings verify no important signals disappear. Using a common material library and identical mesh IDs encourages batching. Brand black/crimson is not a mandate to make every level or character black/red.

### 2.5 Canonical rig and animation compatibility

Choose one supported runtime assembly: recommended starting path is R15-compatible custom character using official avatar body rig/template plus a stable body/root/joint contract. Alternate skinned rig approaches only after proving full Humanoid/camera/Animator integration and documenting retarget mapping. Use actual official template names and transforms, not a hand-written guessed Roblox skeleton. Logical joint coverage: root/pelvis, torso, neck/head, shoulders, elbows, wrists, hips, knees, ankles; real template may have specific segment and joint naming. Record the imported joint name, Blender bone name, parent, rest local transform and role in rig_contract.json. Use exact exported names. No character-specific bone renames or changed parent hierarchies. Any helper/control/IK bones live in authoring control rig and are baked to compatible deform bones, unless tested and explicitly supported in runtime.

Weights: normalized; maximum four bone influences per vertex, root not a weighted deform bone, clean non-root weighting; neutral skeleton rest position/orientation consistent. Use Blender automatic weights as starting point only; manual cleanup and posed tests mandatory. Use mirror weights when appropriate, then inspect asymmetric outfits. Rigid accessories via documented attachment transform or compatible bone binding; cloth-like garments weighted to approved body rig. Use fitting groups such as Head, Neck, UpperTorso, LowerTorso, LeftHand, RightHand, Feet, Back; preserve actual Roblox attachment names and transforms in manifest after import instead of inventing built-in names. If runtime uses layered clothing, satisfy its separate cage and attachment requirements; start with authored garment combinations rather than assume arbitrary garments fit.

Use dedicated first-person viewmodel rig with compatible hand/sleeve fit; it is visual only, non-colliding, local; avoid duplicate world arms. Keep weapon presentation anchors from masterplan (GripAnchor, ViewAnchor, EffectAnchor, AudioAnchor, CosmeticSlotA/B; all are custom game asset names). Preserve actual anchor transforms from the tested template. Keep the prop exterior fictional and nonfunctional. FPS arms should match selected operator's gloves, sleeve cuff and visible skin; not share generic hands regardless of selected outfit. TPS outfit and FPS materials derive from the same palette/texture source. On switching, hide only locally occluding meshes and restore them on respawn or switch. Neither viewmodel nor outfit changes canonical server gameplay hit volumes.

## 3. Locked operator roster and modeling specifications

The design values, swatches, placements and accessory motifs in this section are **initial art lock proposals**. User/lead artist confirms exact reference before source lock. Palette hex values are base colors. Color shares refer to visible outfit area, not a literal texture pixel count. Placement coordinates expressed relative to the body (actor-left/right). Keep distinctive silhouettes within shared gameplay rig. No real-world clan, franchise, military or other trademarked insignia.

### 3.1 ZERO — op_zero | Cyber District | free starter | seed 30201

**Identity:** masked technical streetwear, calm precision. Graphite bomber/technical jacket with high collar, charcoal tapered trousers, compact dark sneakers, black modular gloves. Original narrow angular visor with crimson accent, not an existing franchise's mask. Mature adult silhouette, normal anatomy.

- Primary palette: 52% #202833 jacket and trouser panels, 30% #0C1016 base/hood/gloves, 10% #3B4652 seams and polymer accents, 5% #E53946 visor and asymmetric sleeve line, 3% #D9DFE7 small badge/zip hardware. Tiny #F1B65C optional wrist UI dot only. Do not turn entire mask or clothes neon.
- Shape: high collar around neck, squared but not armored shoulders, jacket hem around pelvis, left front seam/fastening stripe, right chest small original V mark. Vertical utility seam on outer thigh, narrow lower trouser cuff; sneaker sole contrasting graphite. Mask panel angles match approved concept, not improvised skull.
- Modeling order: base rig → head/visor silhouette → jacket shell and collar → trousers → footwear → gloves/cuffs → trim hardware → UV/bake. Visor is solid geometry with color/roughness treatment, avoid costly overlapping transparency. Sleeves taper naturally to wrists. No oversize backpack.
- FPS: graphite sleeve with one thin crimson accent near cuff, black segmented gloves, silver stitch/fastener detail; identical between source references and runtime.
- Personality: neutral, short calm voice, measured lobby stance with subtle head turn. Victory: quiet nod and brief open-palm salute unique to VANTA FRONT, no real insignia.
- Required quality proof: face/visor close-up, full body, hand/wrist close-up, four shared movement poses, both camera modes. ZERO is the anchor asset for all others.

### 3.2 NOVA — op_nova | Street Circuit | free starter | seed 30202

**Identity:** athletic street-racing fashion; energetic but grounded adult woman with short swept dark hair, visible face and teal hair streak, cropped-at-pelvis bomber (not revealing), sports trousers, sneakers, lightweight gloves.
- Palette: 45% #292438 violet-black, 25% #57428F violet, 15% #25AFA9 teal panels, 10% #D4D8E1 light gray, 5% #F1B65C small patch accents. Rough textile sleeves; reflective strips restrained and non-flashing.
- Silhouette: rounded bomber sleeve, collar lower than ZERO, fitted straight body, articulated trouser knees, distinct sneakers with teal sole accent. Small fictional Street Circuit patch at actor-right shoulder, diagonal teal rear yoke. No real racing sponsor logos.
- FPS: violet sleeve, teal seam along outer wrist, charcoal half/full finger-looking gloves (geometry consistent with actual hand rig); match skin/hand choice.
- Personality: upbeat and confident; lobby relaxed weight shift, victory short fist pump. Core gameplay clips shared with ZERO, only lobby/voice cosmetic variations.
- Test hair/neck seams, sleeve silhouettes and identical movement hitboxes. Distinct from ZERO even in gray silhouette.

### 3.3 PHANTOM — op_phantom | Outlanders | early earned | seed 30203

**Identity:** hooded urban explorer; adult androgynous masculine presentation, original geometric cloth mask, layered street jacket and weathered trousers. No skull-mask imitation.
- Palette: 55% #20242D charcoal, 22% #303944 slate, 15% #576977 subdued blue, 5% #A6B4C3 gray stitching, 3% #183747 cold-blue accent.
- Shape: hood attached to jacket, shoulder yoke with narrow seam; mask uses three offset fabric panels, not teeth/skull graphics. Slightly longer jacket tail but capped before knee; compact crossbody utility pouch kept inside fitting envelope, matte high-top shoes.
- FPS: slate sleeve cuff, padded dark gloves, blue seam, small matte fabric patch.
- Voice: dry humor, understated. Lobby look to the side, jacket tug; victory quiet arms-cross transition. Hood cannot clip head during movement or occlude first person.

### 3.4 ECHO — op_echo | Elite Society | earned | seed 30204

**Identity:** stylish futuristic tailored clothing; adult feminine androgynous presentation with asymmetric bob, geometric cream visor band and fitted high-collar technical blazer. Luxury visual finish without extra power.
- Palette: 48% #D7D2C4 warm ivory, 27% #161A23 black, 15% #726C6B warm gray, 7% #A69262 muted metallic trim, 3% #7EC2C6 pale cyan indicator.
- Shape: clean shoulder line, one asymmetric lapel, split seam on jacket rather than long coat, matching structured trousers and dark footwear. Minimal geometric jewelry-like fastener; avoid bulky object silhouettes.
- FPS: ivory cuffs, black gloves, muted metallic wrist detail, low-reflectivity face accessory treatment.
- Voice: poised and assertive; lobby adjusts cuff, victory restrained theatrical bow. Bright outfit remains readable against indoor white walls and outdoor environments.

### 3.5 RONIN — op_ronin | Heritage | earned | seed 30205

**Identity:** modern Japanese-inspired technical fashion rather than historical armor; adult masculine-presenting wanderer, short practical hair with visible face, asymmetric jacket with original geometric stitching. No flag, samurai costume copying, religious symbols or stereotype.
- Palette: 45% #263143 deep indigo, 27% #17242B charcoal blue, 13% #C9B89A warm fabric, 10% #8E524A rust, 5% #D7D9D0 light thread.
- Shape: offset front closure, short layered side panels ending at upper thigh, angular collar, tailored dark pants, cloth wrapped-looking seam on wrists but no dangling mesh. Original diagonal grid textile motif (non-sacred, bespoke; archive tile source).
- FPS: indigo sleeve with cream/rust stitching at cuff; dark gloves. Keep asymmetrical surfaces distinct.
- Voice: reflective and confident; lobby subtle jacket straighten, victory open-hand acknowledgment. Avoid orientalist audio clichés or costumes.

### 3.6 KIFARU — op_kifaru | Heritage | earned | seed 30206

**Identity:** strong, contemporary East African-inspired Afrofuturist fashion; adult Black male-presenting design with short textured hair, natural facial features, tailored graphite outfit, original bronze/teal geometric woven details. No specific sacred motif copied; research/permission if real textile patterns used. No exaggerated anatomy for ethnicity.
- Palette: 46% #202833 charcoal, 22% #4D443D warm graphite, 15% #9F7440 bronze trim, 12% #287578 deep teal, 5% #D7C39C warm thread.
- Shape: structured short technical jacket, actor-left diagonal woven panel, actor-right clean carbon-textured shoulder, fitted cargo trousers, neat dark footwear; small original graphic patch motif repeated once on back. Bronze treated as secondary highlight, not gold armor.
- FPS: graphite gloves, woven teal/bronze cuff detail, matching skin tone where exposed.
- Voice: warm and composed; consider original Kenyan English/Swahili voice lines with native review and text captions; lobby easy upright stance; victory measured nod. Use original textile artwork, record artwork source and exact repeat.

### 3.7 PROTOCOL-09 — op_protocol09 | Synthetic | earned | seed 30207

**Identity:** humanoid synthetic competitor, distinctive segmented ivory/charcoal robot-like outer shell. Same R15-compatible rig, speed, collision and animations, not a larger boss character.
- Palette: 48% #D2D8DB ivory composite, 29% #202833 graphite joint sleeves, 14% #626E78 metallic panels, 7% #353D47 polymer, 2% #E53946 status strip. No bright full-body glow or flashing.
- Shape: geometric head with two inset dark facets and restrained linear face display, original chest panels, flexible visible joint cuffs at elbows/knees. Use rigid shell segments skinned/bound to correct bone; flexible surface at bending junctions. Avoid exposing hidden holes or floating panels.
- FPS: ivory/graphite synthetic hand plate shapes attached to shared hand rig, graphite flexible fingers, tiny red status accent.
- Voice: original synthetic tone (licensed source or original synthesis), neutral captions. Lobby diagnostic glance with a small hand rotation; victory controlled head tilt. Test all shared joints for plate intersections and identical gameplay bounds.

### 3.8 WRAITH — op_wraith | Black Division | earned | seed 30208

**Identity:** traditional tactical-inspired alternate operator, adult masculine silhouette, charcoal jacket and low-profile vest shapes, original fabric face cover and helmet; no real unit marking, recognizable skull mask, or actual equipment blueprint.
- Palette: 55% #171B22 charcoal, 24% #303740 graphite, 12% #5D6468 dark neutral gray, 6% #B0B7BC hardware, 3% #B93642 crimson trim.
- Shape: distinct matte helmet profile with original narrow side panels, simple nonfunctional vest geometry, asymmetrical chest trim patch, fitted utility trousers and boots. No external equipment that radically enlarges silhouette. Distinct from ZERO via helmet and vest rather than red visor.
- FPS: dark fabric sleeve and matte charcoal glove, gray cuff hardware, one restrained crimson seam.
- Voice: quiet and terse. Lobby checks wrist device; victory brief standing acknowledgment. Dark outfit must remain readable on all graphics settings and maps.

### 3.9 Operator aesthetic prompt bank (use locked source when editing)

**Shared prefix (prepend to every operator request):**

```text
Original VANTA FRONT character production sheet, error302 Studios. Semi-realistic high-quality game-ready character concept, adult human-proportioned silhouette or humanoid synthetic as specified, shared R15-compatible rest pose, neutral gray background, evenly lit orthographic front/right-side/back full-body views at identical height and baseline, separate face/helmet and first-person wrist/glove details, small palette swatches, material labels, consistent clothing seams and accessory positions across views. Neutral facial expression; pose must not obscure garment geometry. No weapons in character reference. Show distinct visual identity and practical original shapes.
```

**Append the corresponding operator identity exactly (full card above overrides short suffix):**

| Prompt ID | Unique suffix |
|---|---|
| P-OP-01 ZERO | Graphite cyber-street technical jacket, angular red-accent visor, black tapered trousers, compact sneakers, graphite/black gloves, narrow red cuff stripe; reference both saved ZERO sheets and preserve approved seam and mask geometry. |
| P-OP-02 NOVA | Violet/teal athletic bomber, short swept dark hair with teal streak, structured sports pants, color-block sneakers, dark gloves, energetic adult female presentation. |
| P-OP-03 PHANTOM | Hooded weathered charcoal/slate streetwear, geometric cloth mask, compact crossbody pouch, dark high-tops, subtle cold-blue seams. |
| P-OP-04 ECHO | Ivory/black tailored futuristic blazer, asymmetrical bob, geometric visor band, understated muted metallic detail, dark gloves, poised adult presentation. |
| P-OP-05 RONIN | Indigo modern asymmetric technical jacket, original offset geometric stitching, cream/rust accents, contemporary textiles and practical footwear, no caricature. |
| P-OP-06 KIFARU | Contemporary East African-inspired graphite clothing, original bronze/teal woven geometry, adult Black male with short textured hair, dignified modern design. |
| P-OP-07 PROTOCOL-09 | Human-scale ivory/graphite synthetic operator, segmented outer composite panels, same humanoid proportions with flexible dark joints, tiny red status accents, mechanical-looking gloves. |
| P-OP-08 WRAITH | Charcoal original tactical-inspired jacket, low-profile vest, matte helmet and original fabric face covering, compact boots, restrained crimson trim. |

**Shared negative prompt:** no cloned game characters, commercial emblems, real military unit patches, copied skull masks, extremist imagery, cultural caricatures, gore, extra limbs, distorted anatomy, floating straps, changing seam placement between views, pose foreshortening, fisheye, cinematic shadows that hide geometry, nonsensical labels, heavy text, random outfit alternatives in a single turnaround. Do not add accessories absent from card. No generated model is approved until consistency is checked against source; orthographic-style generated imagery is not a calibrated orthographic drawing. If editing an approved look, use exact existing source mesh and reference rather than requesting a new full image.

### 3.10 Numerical garment blockout and face fitting targets

All measurements are normalized to shared visual H=1.80 and serve as authoring constraints before source lock. They describe visible outer garment position, not joint or hitbox change. Hem/crown height from floor; shoulder span measured horizontally across outer garment. Primary cuff band is measured from wrist toward elbow. Face expressions remain neutral on canonical turnaround; create distinct original faces by applying approved sculpt variations to compatible common topology.

| Operator | Jacket/outer hem height (H) | Max shoulder span (H) | Cuff band length (H) | Head signature and modeled dimensions |
|---|---:|---:|---:|---|
| ZERO | .51 | .265 | .022 | Visor face band height .035H; collar top .85H; narrow crimson seam .004H |
| NOVA | .54 | .25 | .025 | Swept hair crown max 1.025H; teal rear yoke height .07H; teal cuff seam .004H |
| PHANTOM | .43 | .265 | .025 | Hood crown max 1.035H; face-mask cloth band .065H; crossbody pouch .11H×.07H×.035H |
| ECHO | .50 | .245 | .030 | Asymmetric bob below chin at .86H on longer side; geometric visor band .019H; restrained lapel width .028H |
| RONIN | .45 | .26 | .028 | Hair crown max 1.020H; asymmetric closure stripe .012H; textile diagonal repeat .035H |
| KIFARU | .51 | .265 | .026 | Hair crown max 1.025H; woven diagonal panel width .065H; geometric repeat .025H |
| PROTOCOL-09 | .50 (torso shell base) | .265 | .035 | Face display band .025H; flexible dark joint gap target .012H; visible plates edge bevel .002H |
| WRAITH | .50 | .275 | .026 | Helmet crown max 1.035H; low-profile vest depth added above body surface ≤.018H; crimson seam .004H |

Default sneaker/boot sole thickness .013H–.023H including visual sole treatment, fit same ground plane. For all body fits: wrap garment around actual neutral mesh with approx .005H–.012H starting clearance depending on material and deformation; smooth intersections rather than widening gameplay envelope. Fit FPS cuffs from locked full-body mesh UV/color sources. After review, record exact measured XYZ bounds, seam coordinates, accessory pivots, face mesh revision, topology hash, hand fitting and all final source geometry: the locked mesh supersedes the numerical proposal. Make four orthographic cameras at fixed focal setup covering full height with 10% padding; record transforms, render 2048×2048 PNG for each, and a 512² color swatch/thumbnail at identical color management. A two-sheet concept disagreement is resolved by owner selection before source lock, not by averaging.

## 4. Environment art and map production

### 4.1 Common spatial contract

Each arena is a fictional competitive play space, not a model of a real place. The exact coordinates below are proposed blockout locks; implement and test them, then freeze the evidence-backed revision. A reference image is never an authoritative floor plan.

- Map local origin is (0,0,0) at common ground elevation. Roblox X east, Z south, Y up; north is negative Z. Parent transforms may place the map in the world, but source records remain map-local. All dimensions below are Roblox studs, not meters. Convert with the measured shared Blender/Studio import calibration, including axis signs, units and transforms. Verify via a labeled asymmetric axis marker, 4×4×4 cube and operator rig.
- Blockout snap 2 studs for structural pieces, 0.5 for dressing, 0.05 only for detail fitting. Ground Y=0. Common wall height 8–12 studs; main doorway clear opening 6×8 or 10×8 studs. Main corridors target 8–12 studs wide, wider connectors 12–20. Maintain headroom and test real avatar envelope, both cameras and controller. Width targets are preliminary and must be playtested.
- Zone rows below specify center (X,Z), footprint width × depth and purpose. They are allocations, **not solid blocks of collision**. Open doorways, walkways and open gaps between regions must remain usable. Reserve 8-stud circulation where feasible. Establish connected graybox, check clearances and spawn balance, then freeze geometry. Use obvious boundary signage and collision, never invisible walls in otherwise plausible walkways. All elevations start at Y=0 unless explicitly stated.
- Stylized-realistic materials, restrained bevels, no toy-scale doors, no crushed-black interiors. Palette hierarchy: roughly 80% calm surfaces, 15% secondary, 5% accents. Use environmental silhouettes and lighting to aid wayfinding, without impersonating team markers.
- Collections: Structural, Traversal, Collision, Landmarks, Dressing, FX, Lighting, Audio, GameplayMarkers, Debug (not exported). Use modular meshes, not a single full-map mesh. Streaming and occlusion boundaries follow zones. Visible collision and simple dedicated collision proxies; no automatic complex visual mesh collision or climbable dressing unless intended.
- Static props are anchored. Cosmetic motion stays local where possible, no collision changes from decorative animation. Environmental lights are independent of emissive materials. Actual interactive state is server-authoritative.

### 4.2 Blender environment kit

Use documented shared module axes and pivots (freestanding base center, wall/door lower-edge anchor). Do not change approved pivots. Use 1K shared tiling textures/atlases and measured exceptions for unique hero assets. Small props ~50–500 tris, medium 500–2,500; landmarks 3,000–12,000 as starting targets. Measure actual render/texture costs, not just triangles.

| Module ID | Dimensions in studs | Construction |
|---|---|---|
| KIT-FLOOR-08/16 | 8×8 or 16×16, thickness .25 | Shared surface atlas, snapped edge |
| KIT-WALL-04/08/16 | length 4/8/16 × height 8 × thickness .75 | Reusable wall and separate trim |
| KIT-OPEN-06/10 | clear opening 6×8 or 10×8 | Frame outside clear opening |
| KIT-COLUMN-02 | 2×2×8 or 12 high | Base-centered bevel cuboid |
| KIT-RAMP-04 | 8 or 12 run × 4 rise × 8 width | Simple ramp collision |
| KIT-STAIR-04 | rise 4 × run 8 × clear width 8 | Visual steps, validated ramp collision where suitable |
| KIT-RAIL-04/08 | 4 or 8 long × 3.5 high | Collision only when intended |
| KIT-PANEL-04 | 4×4×.15 | Shared trim UV/optional emissive |
| KIT-CRATE-S/M | 3×3×3 or 6×4×3 | Simple closed mesh, collision proxy |
| KIT-BENCH-06 | 6×2×2.5 | Reusable low-poly form |
| KIT-LAMP-01 | .5×.5×1.5 | Separate light + emissive panel |
| KIT-DECAL-01 | 1×1 or 2×1 | Original signage/scuffs |
| KIT-CABLE-04 | 4 length | Strip/curve, nonblocking |

Create each module in Blender at calibrated scale. Use a bevel modifier with modest segments (1–2 on small objects, 2–3 on hero edges), weighted normals or appropriate smoothing, consistent hard-edge/UV seams. Bake material details into approved texture outputs; avoid huge transparency layers or countless lights. Preserve master editable modifiers; apply only to export duplicates. Reuse modules/materials across maps via linked/instanced sources. Save mesh LODs and collision assets separately.

Every map's layout.json explicitly stores all deterministic final placements, stable ordered instance IDs, module ID/revision, local coordinates, rotation Y in degrees, scale, material ID, collision class, tags, and variant. Seed may govern initially generated dressing; final transforms are saved, with navigation/clearance exclusion volumes. **The seed alone cannot reproduce a locked map.**

Example record (bounds in map-local X,Y,Z; provisional, verify vertical limits and playable boundary):

```json
{
  "schemaVersion": 1,
  "mapId": "map_dead_harbor",
  "revision": 1,
  "coordinates": "Roblox local studs: x east, y up, z south",
  "bounds": {"min": [-100,-12,-85], "max": [100,40,85]},
  "seed": 302101,
  "instances": [
    {"id":"DH_DOCK_FLOOR_001","module":"KIT-FLOOR-16",
     "moduleRevision":1,"position":[-64,0,-56],
     "rotationYDegrees":0,"scale":[1,1,1],
     "material":"mat_dh_concrete_v001","collision":"floor",
     "tags":[],"variant":0}
  ]
}
```

### 4.3 Training Facility — TRN (prototype and training)

Premium competition test center, neutral concrete and dark steel, cyan/amber accents. Size 96×80; X [-48,48], Z [-40,40], ground 0, silhouette height 18; seed 302100.

| Zone ID | Center X,Z | Width × depth | Identity |
|---|---:|---:|---|
| TRN_LOBBY | (0,30) | 40×16 | Glass-facing entry and loadout displays |
| TRN_MOVEMENT | (-27,0) | 32×36 | Measured ramps, ledges, marked test modules |
| TRN_TARGETS | (27,-2) | 32×40 | Abstract holographic dummy target test space |
| TRN_CENTER | (0,0) | 16×32 | Open connection and camera diagnostic marks |
| TRN_CALIBRATION | (0,-29) | 28×12 | Ruler, pose markers, skeleton/material validation |
| TRN_SERVICE | (35,29) | 14×14 | Lighting and audio test cell |

Landmark: suspended circular light above center. Dark blue floor grid calibrated in studs. Separate controlled dummy target space from entry; no persistent reward farming. Build the first 16×16 benchmark cell before full production: floor, wall opening, operator, original prop, neutral light, material swatches, pose markers.
Palette: concrete #9A9D9C, steel #283239, rubber #181F25, teal #30B7C5, amber #E5A94C. Light baseline ClockTime 12; neutral white and clear indoor visibility. Audio: electronics hum, rubber/concrete/metal footsteps, reset sound. Cosmetic movement: rotating display and gently pulsing status lights.

### 4.4 Dead Harbor — DH (launch 1)

Original coastal freight exchange, teal water, salt-faded concrete, amber crane and corrugated cargo shed. 200×170 studs; X [-100,100], Z [-85,85], ground 0, optional service deck 4, distant silhouette max 32. Seed 302101.

| Zone ID | Center X,Z | Width × depth | Identity |
|---|---:|---:|---|
| DH_WEST_ARRIVAL | (-77,0) | 34×42 | Covered warehouse apron |
| DH_EAST_ARRIVAL | (77,0) | 34×42 | Covered container office |
| DH_NORTH_SHED | (0,-55) | 76×40 | Open-sided cargo canopy |
| DH_CENTER_EXCHANGE | (0,0) | 58×46 | Original canopy and signage tower |
| DH_SOUTH_GANTRY | (0,55) | 78×38 | Service platform and crane base |
| DH_NW_YARD | (-65,-55) | 32×38 | Pallets and weathered wall |
| DH_NE_YARD | (65,-55) | 32×38 | Office/service texture variation |
| DH_SW_YARD | (-65,55) | 32×36 | Workshop canopy |
| DH_SE_YARD | (65,55) | 32×36 | Dock equipment silhouette |

Landmark: folded steel canopy 20×12×12 high; amber vertical legs and exterior crane silhouette up to 32 high. Open zone connections; comparable arrival access on both sides. Optional short deck Y=4 only after playtest, with ramps/rails. Water is exterior scenery with legible boundary, never an unintended route. Kits: dh_container_half 8×4×4, dh_container_full 16×5×5, dh_crane_base 8×8×12, dh_canopy_bay 16×12×12, dh_dock_edge 8×2×1, dh_rope_bundle 2×2×1 (noncollision), dh_office_panel, dh_corrugated_gate, dh_buoy, dh_water_plane. Model large silhouette ribs only; bake small corrugation. Fictional markings only.
Palette: concrete #9B9E94, metal #364F56, rust paint #B46E43, crane amber #D89138, water #215963, cream #D7CBB2. Light baseline ClockTime 16.5, warm key, cool fill, mild haze, readable warehouses. Audio: distant original/licensed marine ambience, wind, machinery, warehouse transitions, concrete/metal footsteps. Animation: gentle water, flag motion, indicator rotation (static collision).

### 4.5 Sector Zero — SZ (launch 2)

Urban energy exchange and market/transit plaza, contemporary fictional street architecture. 210×200; X [-105,105], Z [-100,100], ground 0, optional platform 4, silhouette height 30. Seed 302102.

| Zone ID | Center X,Z | Width × depth | Identity |
|---|---:|---:|---|
| SZ_WEST_ARRIVAL | (-83,0) | 32×44 | Geometric covered station |
| SZ_EAST_ARRIVAL | (83,0) | 32×44 | Same-scale covered station |
| SZ_CENTRAL_PLAZA | (0,0) | 64×54 | Signature energy sculpture |
| SZ_NORTH_MARKET | (0,-65) | 72×44 | Original stall awnings and breezeways |
| SZ_SOUTH_SERVICE | (0,65) | 72×44 | Service arcade and maintenance façade |
| SZ_NW_POCKET | (-72,-65) | 36×42 | White tile, indigo frontage |
| SZ_NE_POCKET | (72,-65) | 36×42 | Amber storefront |
| SZ_SW_POCKET | (-72,65) | 36×42 | Neutral electrical housing façade |
| SZ_SE_POCKET | (72,65) | 36×42 | Office frontage |

Landmark: tapered original energy sculpture 12×12×18 with detachable geometric ring. Clear walkways around sculpture, neutral pavement, no inaccessible glass maze. Optional short Y=4 balcony after tests. Façades above play space are background. Kits: sz_shop_front 8×1×8, sz_awning 8×4×1, sz_pillar 2×2×8, sz_plaza_tile 8×8, sz_transit_gate 10×3×8, sz_light_column 2×2×9, sz_transformer_shell 6×4×4, sz_energy_ring, sz_bench. Invented signage only.
Palette: slate #343940, plaster #CBC7BE, indigo #494E78, amber #CC884D, blue #569DBE, teal #2FABB3. Light baseline ClockTime 19, broad neutral lit routes, limited emissives, no crushed-black streets. Audio: fictional transit wash, HVAC, arcade ambience, pavement footsteps. Animation: rotating ring (24-second loop) and dual color/shape circuit status, not moving collision.

### 4.6 The Grid — GD (launch 3)

Fictional hydroelectric research complex, white concrete, blue machine shells, green diagnostic signs. 230×180; X [-115,115], Z [-90,90], ground 0, optional observation platform 4, ceiling silhouette 32. Seed 302103.

| Zone ID | Center X,Z | Width × depth | Identity |
|---|---:|---:|---|
| GD_WEST_ARRIVAL | (-91,0) | 34×44 | Acoustic entry chamber |
| GD_EAST_ARRIVAL | (91,0) | 34×44 | Equivalent entry chamber |
| GD_TURBINE_HALL | (0,0) | 82×50 | Blue-white cylindrical landmark machinery |
| GD_NORTH_GALLERY | (0,-61) | 88×42 | Observation glass and panels |
| GD_SOUTH_MAINT | (0,61) | 88×42 | Cable trays and service frames |
| GD_NW_CONTROL | (-83,-61) | 38×40 | Neutral console cluster |
| GD_NE_CONTROL | (83,-61) | 38×40 | Neutral console cluster |
| GD_SW_COOLING | (-83,61) | 38×40 | Blue vent panels |
| GD_SE_COOLING | (83,61) | 38×40 | Gray vent panels |

Landmark: twin abstract turbine housings Ø10×12 high; decorative exterior, not functional infrastructure plans. Keep open ground circulation; optional Y=4 viewing platform after playtest; water beyond protected windows only. Kits: gd_turbine_shell, gd_pipe_elbow (abstract trim), gd_gallery_glass 8×.25×8, gd_control_bank 6×2×3, gd_grate_floor 8×8, gd_service_panel, gd_warning_strip, gd_observation_rail, gd_vent_mesh. Decorative ring turns behind static guard.
Palette: concrete #D0D5D4, gray #A6AFB2, turbine blue #386C94, gunmetal #29363C, green #77BA91, gold #DAB568. Light baseline ClockTime 13, cool neutral fill, emergency light always on. Audio: machinery hum, muffled water, transitions across glass/enclosed spaces, grate steps. Animation: status indicators and decorative ring (10-second loop).

### 4.7 Sunspire Works — SW (post-launch)

Sunlit desert solar research workshop. Ochre stone, insulated blue panels, shaded fabric canopies, gold distant dunes. 220×180; X [-110,110], Z [-90,90], ground 0, optional mezzanine 4, silhouette height 24. Seed 302104.

| Zone ID | Center X,Z | Width × depth | Identity |
|---|---:|---:|---|
| SW_WEST_ARRIVAL | (-86,0) | 36×42 | Sandstone shade court |
| SW_EAST_ARRIVAL | (86,0) | 36×42 | Equivalent shade court |
| SW_CENTRAL_FOUNDRY | (0,0) | 76×44 | Unique solar collector sculpture |
| SW_NORTH_ARRAY | (0,-59) | 84×44 | Low abstract panel frames outside walkways |
| SW_SOUTH_WORKSHOP | (0,59) | 84×44 | Cooling bays and open workshop |
| SW_NW_SHADE | (-80,-60) | 38×38 | Fabric canopy |
| SW_NE_SHADE | (80,-60) | 38×38 | Panel canopy |
| SW_SW_SERVICE | (-80,60) | 38×38 | Spare structure |
| SW_SE_SERVICE | (80,60) | 38×38 | Spare structure |

Landmark: fictional petal-shaped reflector Ø14×16 high, noninteractive, no real engineering. Preserve clear walkways outside panels, mark desert boundary with architectural silhouettes. Kits: sw_panel_08 8×6, sw_sandstone_wall, sw_cloth_canopy 8×8, sw_reflector_petal, sw_vent, sw_toolbench, sw_sand_drift (outside playable area). Palette: sand #CEB48D, ochre #B38550, limestone #E3DAC8, indigo #364D69, panel blue #435A78, shade cyan #679C9D. Light baseline ClockTime 14.5, warm sun and cool shade. Audio: dry wind, workshop circulation, canopy rustle, dust/concrete footsteps. Animation: subtle canopy wave, limited distant dust; reflector stationary during rounds.

### 4.8 Frost Relay — FR (post-launch)

Fictional mountain communications relay. Blue-white snow, black basalt, amber insulated interiors. 210×190; X [-105,105], Z [-95,95], ground 0, thresholds ≤.25 unless ramped, optional walkway 4, background mast height 34. Seed 302105.

| Zone ID | Center X,Z | Width × depth | Identity |
|---|---:|---:|---|
| FR_WEST_ARRIVAL | (-83,0) | 34×44 | Insulated entry |
| FR_EAST_ARRIVAL | (83,0) | 34×44 | Equivalent entry |
| FR_CENTRAL_RELAY | (0,0) | 66×48 | Abstract dish sculpture |
| FR_NORTH_COURT | (0,-62) | 78×44 | Snowy observation courtyard |
| FR_SOUTH_LOUNGE | (0,62) | 78×44 | Warm interior workshop |
| FR_NW_MODULE | (-72,-62) | 38×40 | Insulated test room |
| FR_NE_MODULE | (72,-62) | 38×40 | Insulated test room |
| FR_SW_MODULE | (-72,62) | 38×40 | Maintenance room |
| FR_SE_MODULE | (72,62) | 38×40 | Maintenance room |

Landmark: stylized oval abstract dish Ø14 on 12-high support, background mast silhouette. Snow/ice are visual materials; no hidden slippery gameplay changes. Terrain boundaries legible with architectural markers. Kits: fr_insulated_panel, fr_window_frame, fr_dish, fr_snow_bank, fr_warm_lamp, fr_grate, fr_basalt_rock, fr_heat_vent. Palette: snow #DCE7EC, slate #50616E, basalt #313945, ice blue #76A7C0, timber-polymer #9D7861, warm amber #DBA16A. Light baseline ClockTime 9.5, cool overcast daylight and warm inside; fog only for distant silhouettes. Audio: muffled wind, indoor ventilation, distinct snow/rubber/grate footsteps. Motion: sparse snow outside travel zones, flag movement, dish indicator; low quality disables extra particles.

### 4.9 Environment image prompt (use per map)

> Create an original premium semi-realistic VANTA FRONT game-environment production reference, error302 Studios. Use the named map's supplied zone coordinates, map dimensions, silhouette, architecture, landmark and exact color palette. Produce separate views: (A) top-down schematic with north arrow, simple readable zone footprints, no fabricated dimensions; (B) player eye-height image of principal landmark with believable scale, neutral object visibility and distinct materials; (C) unlit modular environment kit, front/side/three-quarter perspectives, clean background and palette swatches. Preserve intended fictional layout and visual hierarchy. Do not copy any existing game map or real facility. No logos of real companies, no invented signage text, no haze obscuring playable space, no excessive neon, no military insignia, no gratuitous damage, no clutter-filled routes. Only the supplied map design.

Suffixes: TRN calibrated private competition test center; DH coastal freight exchange/warm crane/teal water; SZ contemporary urban energy plaza/neutral pavement/indigo amber; GD white research hall/blue machinery/green diagnostics; SW desert solar workshop/ochre stone/panel blue; FR snowy relay/basalt/blue-white exterior/amber indoors. Set images to consistent aspect ratios (overview 1:1 or map aspect, landmark 16:9, kit 4:3). Save actual reference bytes and generation prompt/seed/model/settings; image models may change even with same seed. Lock approved outputs. Never infer accurate dimensions from perspective art.

### 4.10 Studio assembly and environment state

1. Import the calibrated graybox, use primitive collision for early tests. Include local bounds and camera limits. Complete a full match loop in Dead Harbor before detailed art. Verify mode-specific layout, equivalent arrival-to-shared-zone time, all locomotion modes, camera clearance, no out-of-bounds gaps or unintended walkable roofs. Each launch map must meet the same benchmark.
2. Use existing map loader and official masterplan tags: SpawnTeamA, SpawnTeamB, Objective, Vaultable, GridLight, GridRoute, AudioZone, OutOfBounds. Preserve team's Lumen amber and Vanta cyan markers independent of clothing. Add documented attributes and collision groups without duplicating existing services.
3. Map descriptor fields: mapId, version, displayNameKey, supportedModes, bounds, spawnGroups, objectiveNodes, gridCircuits, navigationTags, cameraBounds, audioZones, lightingPreset, thumbnailId, budgetReport, assetManifest. Include only real supported modes and verified marker lists. Place provisional spawn regions within named arrival zones; validate with actual player counts and game mode rules; no fabricated asset IDs.
4. Assemble final source via linked kit objects plus locked layout transforms. In Studio explicitly assign collision, anchoring, material/surface behavior, LOD and tags. Record actual serialized settings. Back up Studio-authored changes before import; verify all transforms and scale.
5. Lighting starts with realistic style where supported, shadows enabled, environment diffuse/specular scales around .65/.5, exposure near 0, neutral correction; values are proposed tuning starting points. Test actual quality levels. Use each map's ClockTime and mood; no forced expensive effects. Compare low/high/device captures and preserve operator visibility.
6. Gridshift inherited from masterplan: Normal → Warning 8 s → Brownout 20 s → Recovery 5 s → Normal. Warning uses original audio and recognizable icon/shape cues, not color alone. Brownout changes tagged decorative circuits and only explicitly approved optional route variants; keep essential connectivity/emergency illumination. No rapid flashing or despawn of occupied collision. Server owns schedule/route state, clients render visual and audio changes; late join restores current state. Test all states on both cameras and device tiers.
7. Audio zones are explicit bounded volumes; starting crossfades .5–1.5 s. Surface variants match materials; ambient sound remains under game information. Distant scenery and FX have cheaper LOD/quality options. No needless per-prop scripts.
8. Evidence: annotated top-down actual map, player eye-height screenshots at every named zone, traversal recording in FPS/TPS, collision/camera QA, low-high captures, audio preview, Gridshift transition evidence. Capture thumbnail from the approved actual map, not concept art.

## 5. Animation bible: one gameplay library, eight personalities

### 5.1 Fixed animation production contract

- Blender timeline 30 fps. Frame 0 is reference/initial pose; frame N means N/30 seconds after it. Blender may start at 1 if pipeline requires; record offset and convert all event frames consistently. Ranges are inclusive. A loop's last pose equals the first, with continuous velocity/tangents; Studio loop only when listed. Author FPS and TPS separately, aligned to shared logical action events.
- Use canonical rig hierarchy/rest matrices and mesh binding from §2. Preserve the exact shared skeleton across all eight cosmetics. Do not add operator-specific gameplay joints or change hitbox. Optional cosmetic secondary bones may animate independently only after import verification, without affecting gameplay.
- Shared locomotion is in place, root remains neutral; server/gameplay controller moves the character, never root-motion displacement. Add foot lock with IK during authoring; bake deform bones and exclude control bones. Confirm limbs follow the imported rig and no deform pops, foot penetration, mesh flips or attachment drift. Avoid forcing every pose into fully keyed upper/lower channels where blending needs a subset.
- Establish common reference poses: neutral A-pose for bind; relaxed standing, locomotion stance, crouch, airborne/landing, fictional-prop low ready, aiming, inspect. Save pose library named by stable IDs and with grip transforms. The approved shared fictional prop ARC-7 placeholder/reference is visually attached via existing socket definitions; use exact attachment contract from source and keep muzzle/aim alignment virtual, without building functional weapon internals.
- Studio testing uses supported animation priority and state blending. Idle for idle, Movement for locomotion, Action for intentional upper body overlays, higher Action tiers only when specifically arbitration-tested. Overlays key eligible upper-body joints only to allow lower-body locomotion. Never rely on priority alone to fix incompatible full-body clips.
- Gameplay state transitions, damage, ammunition, rewards and movement authority remain in appropriate server systems. Animation markers produce synchronized visual/audio events and presentation feedback, **not authoritative gameplay transactions**. No clip is a security control. FPS render camera and viewmodel update locally; TPS character uses replicated animation state. Retain spectator and accessibility settings.

### 5.2 Shared motion catalogue (baseline timings)

These are authored visual targets, not modifications to existing validated gameplay timings. If gameplay state durations differ, document a revised animation contract and align speed or clip variants without changing authoritative mechanics accidentally. Each row is an action ID suffix, elapsed duration based on 30 fps, and expected priority. For symmetrical cycles left/right contacts must alternate evenly. Frames listed here refer to elapsed frames after initial pose.

| Clip ID suffix | End frame / sec | Loop | Priority | Authoring requirement / markers |
|---|---:|---|---|---|
| idle_neutral | 120 / 4.0 | yes | Idle | Relaxed breath, low amplitude, matched loop |
| idle_ready | 90 / 3.0 | yes | Idle | Stable visual grip and shoulder pose |
| walk_fwd | 36 / 1.2 | yes | Movement | L contact 0, R 18, L 36; events 0/18 only |
| walk_back | 42 / 1.4 | yes | Movement | Reverse gait authored, not reverse-video |
| walk_left/right | 36 / 1.2 | yes | Movement | Independent side steps, matched left/right cycle |
| run_fwd | 24 / .8 | yes | Movement | L 0, R 12, L 24; events 0/12 only |
| run_left/right/back | 24 / .8 | yes | Movement | Directional cycles, coherent hips and feet |
| sprint_fwd | 20 / .667 | yes | Movement | L 0, R 10, L 20; upper-body posture consistent |
| sprint_start | 8 / .267 | no | Movement | Shift from neutral locomotion to sprint posture |
| sprint_stop | 10 / .333 | no | Movement | Recover smoothly to current locomotion |
| crouch_enter/exit | 10 / .333 | no | Movement | Transition hips/knees, same gameplay rig |
| crouch_idle | 90 / 3.0 | yes | Idle | No foot drift, compact pose |
| crouch_walk_fwd/back/left/right | 42 / 1.4 | yes | Movement | Stable crouch silhouette, L/R 0/21 |
| jump_start | 9 / .3 | no | Action | Visual anticipation aligned to authoritative jump |
| air_loop | 24 / .8 | yes | Movement | Subtle balance pose; neutral loop |
| land_soft | 12 / .4 | no | Action | Absorb impact and return; land_fx frame 0 |
| land_hard | 18 / .6 | no | Action | Stronger visual compression; optional reduced camera motion |
| slide_enter | 8 / .267 | no | Action | Grounded lower stance, preserve clearance |
| slide_loop | 12 / .4 | yes | Action | In-place slide pose, game movement owns distance |
| slide_exit | 10 / .333 | no | Action | Recover to locomotion; interrupt per state policy |
| vault_visual | 24 / .8 | no | Action | Hands visually align to validated target marker |
| mantle_visual | 36 / 1.2 | no | Action | Visual movement through validated poses; world controller owns movement |
| aim_enter/exit | 8 / .267 | no | Action | Smooth aim overlay; align render aim reference to camera |
| aim_idle | 90 / 3.0 | yes | Action | Minimal breath, steady sight presentation |
| equip_visual | 18 / .6 | no | Action | Prop presentation transition; equip_fx at 8 |
| unequip_visual | 12 / .4 | no | Action | Return to neutral transition |
| recoil_visual | 6 / .2 | no | Action | Cosmetic kick/recovery; local additive presentation |
| reload_visual | 66 / 2.2 | no | Action | Stylized fictional prop service animation; audio markers 12/36/56 |
| inspect_visual | 105 / 3.5 | no | Action | Nonfunctional original prop showcase, cancelable |
| interact_visual | 30 / 1.0 | no | Action | Generic touch/control pose, interact_fx 15 |
| eliminated_visual | 24 / .8 | no | Action | Non-graphic defeat transition, no gore |
| lobby_idle | 150 / 5.0 | yes | Idle | Unique operator character acting |
| lobby_intro | 75 / 2.5 | no | Action | Unique original introduction silhouette |
| victory_pose | 90 / 3.0 | no | Action | Unique celebratory finish |
| emote_wave | 60 / 2.0 | no | Action | Neutral friendly noncombat gesture |

For dual-name or directional clips, make actual separate Actions with exact suffix, not slash in filename. If the masterplan does not enable a movement feature yet, author only approved scope and keep the optional clip pending. Durations are proposal; authoritative state machine dictates interruption, motion-speed scaling and action eligibility. Do not create unsynced duplicate animation controllers.

### 5.3 Keyframe recipe: deterministic starting curves

This is a reproducible **pose authoring procedure**, not a claim that hand-drawn poses are identical across artists. Once first pass is accepted, store the actual Actions and all rest transforms; subsequent agents duplicate and retarget those approved curves rather than estimating them again.

1. Walk at frames 0/9/18/27/36: contact L, passing L-to-R, contact R, passing R-to-L, contact L. Use inverse foot constraints while the contact foot is planted, pelvis centered with slight vertical movement, torso counters hip rotation. Maintain physical IK pole consistency. Run/sprint analogous quarters (0/6/12/18/24 and 0/5/10/15/20), increase bend and forward lean modestly without exaggerated limb swings. For directional cycles, verify foot motion corresponds to actual movement direction. Animate hips relative to root; root transform is stationary.
2. Crouch entry 0/5/10: standing, middle compression, final crouch; lock feet and adjust pelvis, avoid mesh overlap. Reverse is a separately validated exit. Crouched gait 0/10/21/31/42 with reduced stride. Movement speed and blend weights come from controller, not baked physical world travel.
3. Jump 0/4/9: neutral/contact departure, rising body pose, airborne pose. Land 0/4/12 or 0/6/18: contact, compression, recovered. Keep continuous pose boundaries between animation states. Slide 0/4/8 entry, 0/6/12 loop, 0/5/10 exit. Test every transition using recorded state events at actual runtime.
4. Aim overlay 0/4/8: low-ready, intermediate, aligned visual sight reference. Hands remain attached to shared prop grip; FPS visual arms use a separate camera-space rig. Additive recoil cosmetic curves recover to neutral between accepted events; never accumulate uncontrolled camera roll or force motion sickness.
5. Reload/inspect/equip are original, nonfunctional exterior prop acting; pose the whole visual object and hands against the canonical grip and visual attachment points. Match the existing game animation event contract, not real-world mechanical handling. The second hand must not drift between FPS and TPS. No copied motion clips from other games. All class-specific actions use the same interface and their own approved durations where gameplay config differs.
6. Curves interpolated smoothly for body weight and transition; use constant interpolation for discrete visibility/marker state only when exported/runtime-supported. Bake evaluated deform transform per frame on a copy, preserve editable Actions. Evaluate IK, joint-limit extremes, deformed clothing, silhouette, hands, camera, foot contacts and first/last loop equality before export.

### 5.4 Operator acting recipes (cosmetic only)

All eight operators share locomotion, combat timings and hit volumes; personality shows in posture detail, noncompetitive lobby, inspection and victory acting. Use the same 75-frame intro and 90-frame victory template (beats at 0, 18, 40, end) with unique acting. Store individual Actions and approved stills at beats.

| Operator | Lobby idle / intro | Victory pose |
|---|---|---|
| ZERO | Controlled weight shift, subtle head turn, adjusts cuff once; finishes level gaze | Quiet nod and brief open-palm acknowledgment |
| NOVA | Lively shoulder shift, brief glance aside, settles balanced | Short upbeat fist gesture |
| PHANTOM | Quiet, hands low, slight hood-aware head turn | Quiet arms-cross transition |
| ECHO | Upright poised posture, one sleeve adjustment, controlled turn | Restrained theatrical bow |
| RONIN | Centered upright relaxed stance, smooth deliberate turn | Composed open-hand acknowledgment |
| KIFARU | Grounded confident stance and broad relaxed shoulder gesture | Measured celebratory nod |
| PROTOCOL-09 | Smooth controlled head scan, mechanical-looking pause, no rig proportion change | Controlled head tilt with brief status-light pulse |
| WRAITH | Restrained posture, glance at cuff, neutral recovery | Brief standing acknowledgment |

No exaggerated ethnic gestures, no cultural stereotypes or copied character catchphrases. Do not let these personality Actions affect combat availability, speed, visibility, team colors or collider.

### 5.5 First-person, third-person and camera presentation

The goal is smooth, readable premium shooter presentation, with an original visual language. Do not import other games' animation assets or match a commercial HUD exactly. Separate gameplay camera logic from cosmetic motion; support keyboard/mouse, touch and controller inputs via the existing controller abstraction.

| Presentation layer | Fixed contract |
|---|---|
| FPS arms | Dedicated operator sleeve/glove model on shared local arms rig, near-plane safe. Match corresponding body color/material and approved accessory treatment; no third-person body clipping into first-person camera. |
| TPS body | Full operator skinned mesh, in-place movement cycles, same logical state transitions. Correct shared prop sockets. Camera obstruction solution and shoulder switching only if existing design permits. |
| Aim presentation | Calibrated aim attachment and camera-space alignment; per fictional prop and optic visual offset, smooth 0.267-second baseline transition; tune to gameplay config. Not merely FOV zoom; stable hand and prop pose. |
| Recoil presentation | Short authored visual offset with damped recovery and optional accessibility camera-motion reduction; no cosmetic animation owns the actual gameplay outcome. |
| Sprint, slide, vault | Blend upper-body and viewmodel states from shared state events; movement displacement belongs to validated controller, not animation root. Clear camera geometry and neutral reset. |
| Weapon class variation | Distinct fictional prop silhouette/weight visual acting for AR, SMG, LMG, shotgun and sniper; same interface, custom approved poses, animations and game-config duration. No real functional parts manual or copied assets. |
| Camera swap | Same pose/health/score/equipment state; local FPS arms show only in appropriate camera, TPS body visibility via existing policy. No extra shots or actions when toggled. |

Camera motion starting targets: idle positional amplitude ≤0.015 stud; idle rotation ≤0.20°; walk positional amplitude ≤0.045 stud and roll ≤0.5°; sprint amplitude ≤0.075 stud and roll ≤0.8°. Apply easing and frame-rate independent interpolation. Scale by user comfort option, disable cosmetic movement when reduced-motion is enabled, preserve aim and authoritative camera logic. Camera changes do not alter server validation. These numbers are presentation suggestions; validate with actual hardware and input.

### 5.6 Blender Action and export procedure

1. Load canonical template and locked source revision. Confirm Blender version, scene scale, unit/axis calibration, skeletal names, rest matrices, mesh bindings and attachments. Duplicate character for test if needed, do not modify shared bind pose.
2. Create each named Action on the shared control rig; save rest/key pose images and original editable curves in the .blend. For export create duplicate, evaluate constraints and bake deform bones 1 sample/frame over action range, preserve root orientation. Export only relevant action/rig/mesh according to tested exporter preset; no cameras, lights, IK controls, unsupported constraints or unnecessary animations.
3. Use the official Blender-to-Studio-supported FBX workflow for the tested versions, not assumptions from a different export tool. Calibrate a single rig plus action before batch export. Save exact exporter property dictionary/preset, including axis conversion, unit scale, leaf-bone handling, selected objects, modifier treatment, sampling and animation flags. Do not universally apply transforms to bound rigs after skinning. If engine importer expects a particular hierarchy, conform to verified shared rig and record changes.
4. Inspect FBX import in Studio / Avatar Setup or applicable existing character path. Check rig attachments, bone/channel names, default pose, mesh deformation and animation playback. Test one shortest and one looping clip in the actual controller. If animation markers are not preserved by export, recreate them in Studio Animation Editor or existing animation publication flow and compare with event table.
5. Use AnimationTrack:GetMarkerReachedSignal for cosmetic synchronization from approved marker naming. Publish only to authorized owner/group after permission is verified; record actual IDs and asset ownership. Do not mark published unless observed. Save animation metadata including loop, priority, event list, FPS, source SHA and track ID. No unauthorized public assets; no source files lost if Studio asset changes.
6. Confirm identical rig bone version and rest matrices for each operator plus visual fit. Retarget from canonical editable Actions only. Bake any operator-specific cosmetic acting separately. Record runtime screenshots/video of all eight silhouettes in neutral and crouch pose and representative FPS arms. Test all shared critical actions for each operator, rather than assuming a common rig guarantees no garment clipping.

Animation manifest example (placeholder values intentional):

```json
{
  "clipId":"vf_anim_r15_walk_fwd_v001",
  "rigRevision":1,
  "sourceAction":"vf_anim_r15_walk_fwd_v001",
  "frameStart":0,
  "frameEnd":36,
  "fps":30,
  "durationSec":1.2,
  "loop":true,
  "priority":"Movement",
  "channels":"shared locomotion deform bones",
  "rootMotion":"in_place",
  "events":[{"name":"foot_l","frame":0},{"name":"foot_r","frame":18}],
  "sourceSha256":null,
  "robloxAnimationId":null,
  "runtimeVerified":false
}
```

For loop events at frame 0, test Studio's behavior on initial playback and subsequent loops. If necessary move marker a single frame after loop start or use a documented state-derived contact schedule; avoid duplicate markers at both first and final pose. The published manifest must reflect actual runtime marker timing. Clips that cannot yet import remain source-only, not passed.

### 5.7 Sound and cosmetic effects

Use original, commissioned or verified permissively licensed recordings, synthesized UI and ambience (KSh 0 preference). A free download is not a license. Never rip audio from games/films or impersonate identifiable voice actors. Keep provenance and written permissions for every source; process audio offline and preserve clean original plus exports. Recommended authoring 48 kHz master WAV; verify Studio import constraints and final encoding/asset permissions, downmix positional mono where suitable, retain stereo for ambient/music when appropriate. Normalization, peak and volume are tuned together and verified on headphones and phone speakers; avoid clipping and overly loud peaks. Separate sliders/master categories and subtitles where relevant.

| Event / source | Variants / treatment | Timing |
|---|---|---|
| foot_l, foot_r | at least 4 alternates per concrete, steel/grate, rubber, dirt/sand, snow, shallow wet surface if used | contact marker, current actual ground material |
| land_fx | soft/hard visual and sound variants, non-graphic | verified landing state |
| slide_loop | restrained material texture loop, fade in/out | slide enter/exit state |
| sprint_cloth / crouch_cloth | 3+ light garment swishes, quiet, shared with variants | optional authored cosmetic marker |
| equip_fx, reload_foley, inspect_foley | original fictional prop exterior foley, cloth/mechanical abstract sound; different by class | canonical event frames; per-camera no duplicate |
| fire_fx | original abstract game weapon report and tail; class-specific variants, distant presentation | authoritative accepted event with predicted local cosmetic feedback reconciled |
| UI hit/score/objective | short readable original nonverbal sound; no copied franchise chime | server-validated game event; queue/coalesce repetitions |
| grid_warning/recovery | distinct original audible cue and accessible caption | authoritative phase transition |
| ambient_zone | 20–60 second seamless loop appropriate to map; low priority and modest volume | zone enter/exit crossfade |
| operator_voice | original short neutral acknowledgments/ready lines, culturally respectful and optional | approved context with cooldown |

Each map stores surface material → footstep set mapping and audio zone definitions. Keep audio pools, per-player cooldowns and concurrency limits; no duplicating events from animation markers and gameplay event buses. Never let cosmetic FX obstruct visibility. Low settings disable decorative particles, not core state visibility. Record source URL/license/creator, edit chain, raw hash, export hash, duration, categories, importer settings, actual Roblox asset ID and ownership. If no licensed clip, use a verified original placeholder and mark pending; don't claim final audio.

### 5.8 Mandatory weapon presentation quality upgrade (v1.1)

**Priority: P0 presentation work for the current build.** The owner reports that the current gun sounds and animations look/sound cheap. Treat this as a quality defect, not a request to increase the number of weapons. No existing gameplay recording or project has been inspected for this revision, so the failure list below is a diagnostic checklist rather than observed defects. Preserve the current weapon balance, damage, aim validation, input and network contracts. The target is the responsiveness, animation craft, density of sound, and readability of premium arcade shooters, not a copy of FRONTLINES, Call of Duty, their assets, or real firearm construction/operation. Everything here concerns original fictional game audiovisual presentation.

#### 5.8.1 Activation prompt for the presentation agent

> Your immediate priority is to remove the cheap placeholder feeling of VANTA FRONT weapons. Audit the actual current weapon pipeline, viewmodel skeleton, published Actions, audio assets and replication. Capture baseline footage with audio before modifying it. Use ARC-7 as the vertical-slice benchmark, on ZERO's FPS arms and shared third-person world rig, in the Training Facility and Dead Harbor. Create an original, expressive and cohesive layered game audio library, procedural or authored foley variations, authored sight alignment and high-quality additive motion. Animate the entire visual state machine, not just a floating gun mesh. Record the exact poses/curves, event markers, class-specific audio banks, sample hashes, effects, gain/edit settings, source exports and Studio asset references. No random marketplace sound pack as a substitute for design. Do not publish stolen game audio/animation or fabricate asset IDs. Do not expand the arsenal until the ARC-7 baseline passes the WP gate. Preserve all authoritative mechanics; animation and audio feedback must not trigger damage or alter weapon balance. Test both cameras, rapid repeated events, interruptions, switching/respawn, input devices, performance, low/high settings and multiplayer. Deliver before/after videos with sound, the actual editable source and a handoff with the exact next ticket.

#### 5.8.2 Diagnose first, not by guessing

Record 10–20 seconds of existing gameplay per case, at known frame rate and audio capture settings: single accepted shot from idle; short burst; aim entry/exit; movement while aimed; virtual reload and equip; sprint/slide/landing while holding the prop; third-person observer; indoor/outdoor audio; multiple players. Capture no UI overlays in an art comparison except necessary gameplay HUD. Record device, graphics settings, active camera, configured weapon class/timings, audio routing, exact commit and source IDs. Mark each defect against evidence:

- Sound: electronic pop, compressed/overprocessed hiss, weak onset, missing body/tail, generic identical samples, copy-paste pitch, clipping/crackling, audio starting late, cutoff on rapid fire, double sound from client and server, missing spatial rolloff, identical room/outdoor acoustics, overly loud effects hiding footsteps/UI.
- Motion: stiff or floating rig, gun alone moving while fingers float, fixed elbow pose, identical canned motion across classes, aim reference off screen center, snapping upon aim/sprint, camera shake replacing hand/prop animation, abrupt loop seam, reload sounds out of sync, impossible clipping during transitions, delayed response on network acknowledgment, missing visible movement from third person.
- Art: flat shading, no bevel/texture breakup, low-detail muzzle/prop silhouette, inaccurate sleeve to glove fit, oversized flash, particles hiding aim, badly lit viewmodel, generic duplicate operator hands.
- Record a specific asset or system responsible for each demonstrated issue. Do not replace healthy systems blindly. Assign defect IDs with reproduction, expected result, actual result and fix owner.

#### 5.8.3 Sound identity: original layered audio design

A convincing **fictional** shot is a short, expressive composite: transient (clarity), body (perceived weight), a brief texture/handling detail (identity), and a tail (space). The feel comes from the relationship between layers, not extreme volume or copied real-world recordings. Design audio by arranging game-safe abstract percussion, air/noise bursts, recorded non-weapon foley with permission, and filtered texture. Do not obtain or demonstrate real firearms for reference recording. Do not rip other games or rely on AI-generated audio without checking allowed use and provenance. Preserve different mixes for local player, remote players, and environmental tail.

| Layer | Function | Example authoring envelope (ms; starting points) |
|---|---|---|
| Attack | Clean immediate audio onset with distinct per-class shape | 0–25, trim dead air before initial attack |
| Weight/body | Mid/low-mid presence audible on small speakers, controlled bass | 6–150 then decay; no excessive sub-bass |
| Texture | Subtle abstract mechanical/cloth detail and character | 15–120, subordinate to attack |
| Space | Map-dependent sense of room or open air | begins with onset/early tail; fades ~120–850, class/map dependent |
| Distance | Dedicated simplified distant sample, audible but not identical to local | softer onset, reduced high-frequency sharpness; tuned in Studio |
| Foley | Original prop handling, equip, cloth, inspect and virtual reload | individual cue files with animation markers, never baked into a long uninterruptible reload audio clip |

Author composite variations **offline** as a full coherent shot core, then optionally play a single map tail at runtime. Do not stack four full-span loud sounds per shot. The offline layer stems are editable; final runtime cues may consolidate layers to reduce voices and loading. Separate direct player cue from spatial world cue. Local viewmodel is cosmetic only: never emit both local and replicated world shot for the same event to that same player.

Per class starting audio character (not real firearm acoustic/physical data; intentionally distinct game sounds):

| Class | Core character | Local core variants | Remote core variants | Tails/foley and animation character |
|---|---|---:|---:|---|
| AR / ARC-7 | crisp broad punch, balanced texture, controlled release | 6 | 4 | medium tail, nimble two-handed prop movement |
| SMG | light tight attack, compact short body, restrained top end | 6 | 4 | short tail, snappy presentation |
| LMG | dense rounded body, heavier texture, no muddy rumble | 6 | 4 | broader decaying tail, deliberate visual inertia |
| Shotgun | wide stylized percussion-like accent with short textured body | 5 | 4 | expressive tail and decisive visual accent |
| Sniper | focused distinctive onset and longer perceived space, no painfully sharp peak | 5 | 4 | longer environmental tail, composed steady presentation |

For each class prepare at least 2 indoor, 2 outdoor and 2 distant tail variants or equivalent tested mixes; reuse appropriate clean stems across compatible props but do not make every class the same clip with pitch changed. Build per-action foley: equip, aim cloth movement, handling transition, virtual reload three deliberately timed beats, inspect, lower/raise, optional empty state and interrupted action. Six sample alternatives per primary class core is a starting target, not a reason to waste bandwidth; measure and choose. For variant selection use deterministic non-repeat rotation or seeded shuffle. Start playback-speed variation at ±2% and randomized gain ±0.7 dB only after level matching variants; disable if signature changes or release tails overlap badly. Do not simulate real-world muzzle energy, exact physical acoustics, or actual operating mechanics: these are authored arcade cues.

#### 5.8.4 Audio source and repeatable offline production pipeline

- Begin with free-to-use Roblox Creator Store audio that has clear experience permissions, your own synthesized/recorded abstract effects or permissively licensed libraries from reputable creators. Audition actual files rather than trusting titles. If external audio license is ambiguous, do not use it. Retain license evidence and original source URL, creator/asset provenance, moderation and experience permissions. Any paid pack requires explicit owner approval. Keep KSh 0 recurring budget.
- Use Audacity or another available editor for inspection/cleanup/EQ/fades and Blender timeline/Studio recording for timing review; use lossless master WAV 48 kHz, channel layout mono for 3D positional cues, stereo where necessary for local presentation/ambience. Studio upload target WAV/OGG per supported requirements. Keep unprocessed originals, stems, edit session/recipe, finished masters, approved platform exports and per-clip SHA-256. Never re-encode lossy clips through repeated agent edits. Trim silent lead-ins; preserve natural initial attack; use short fade at tail to avoid clicks, not arbitrary fades that dull onset.
- Offline mix starting targets: master per one-shot file peak ≤ -3 dBFS, no sample clipping; leave headroom for multiple concurrent voices. Do not normalize every event to equal peak loudness. Loudness-match alternatives by ear with meters, compare at fixed playback level. Use gentle EQ/compression, avoid hard limiting/distortion unless a deliberately approved stylized texture. A good sound on headphones should also remain distinct on phone speakers. This is audio engineering headroom, not a hearing-safety guarantee.
- Proposed folders: assets/audio/weapons/<class>/<weapon_id>/source/, stems/, session/, masters/, exports/, manifest.json; separate shared tails and foley in assets/audio/weapons/_shared/. Names vf_sfx_<class>_<weaponid>_<event>_<perspective>_vNNN_<variant>.wav, e.g. vf_sfx_ar_arc7_fire_local_v001_01.wav. Normalize IDs, not artistic waveform content. Use lossless originals as canonical. Record original/master/export hashes, gain, preprocessing, pitch policy, duration, channels, sample rate, license, version, Roblox ID, permission and real approved audition evidence. No fake rbxassetid values.
- Prefer Roblox current modular Audio objects and routing for new work where supported and verified: AudioPlayer/AudioEmitter/AudioListener/AudioDeviceOutput with appropriate wires, effect processing and routing. If existing build uses Sound instances and SoundGroups, first fix it incrementally and verify spatial placement and mixer behavior; do not rewrite functional architecture just to change APIs. Save one tested audio routing standard and reuse it. Roblox Sound objects parented to a world part/Attachment are spatial; local/nonspatial routing must be explicit. Verify moderation and experience playback permissions, load fallback and timeouts. See official links at end.
- Create buses or equivalent controls: MASTER, WEAPON_LOCAL, WEAPON_WORLD, FOLEY, FOOTSTEPS, ENVIRONMENT, UI, VOICE, MUSIC. Starting relative mix gains (linear, not absolute loudness): local core .7, world core .55, foley .35, tail .25, footsteps .4, ambient .18, UI .45, music .15. Tune by A/B listening and peak meter in actual scenes; do not raise everything. Offer volume sliders, master mute and reduced-motion preference as separate settings. Use a restrained mix to preserve objective cues without overpowering everything.
- Render the accepted local shot at the next plausible render/audio scheduling opportunity rather than waiting on round trip for responsiveness, with safe predicted cosmetic feedback based on validated local state and server reconciliation. Server owns accepted event ID and outcomes; remote presentation only for accepted events. Dedupe by shooter/event sequence and perspective, never play local echo from server acknowledgment. Rate limit presentation from authoritative events; do not create unlimited instances. Preload a bounded current-loadout bank with timeout and logged fallback; no silence masked by reporting success. Use a measured voice pool and recycle completed quiet/distant tails before core events; starting global cap ~24 active weapon/foley voices client-side (tune via profiling), with local response and relevant UI protected. Stop loops and disconnect listeners on camera change, weapon switch, player despawn, round end.
- Remote sound spatial shape in *game units* starts with near zone within ~20 studs, smoothly attenuated mid zone through ~80, quieter far zone beyond; pick tested maximum audible range consistent with actual map scale, privacy/competitive design, existing config and device. Do not treat these cues as physical firearm acoustic data. Crossfade smoothly; cap tails and effects, avoid abrupt distance switching. Indoor/outdoor/reverb profiles use named map AudioZones, optional modest EQ/reverb effect and interpolation; never add audible walls or radically different information without gameplay review. Test camera swaps and occluded spaces with multiple listeners. No hidden gameplay advantage from audio quality settings.

#### 5.8.5 Animation standard: polished hands, prop and visual transitions

Do not use a single floating mesh or animate the camera alone. The canonical visual rig must include upper/lower arms, wrists, hands, optional supported finger controls, props, and attachment references. Preserve rest matrices. Build one clean ZERO/ARC-7 pose library and FPS rig; world rig uses shared body poses and matching logical action beat. The visual prop is fictional exterior art; animation is original game acting, not an instruction for operating a real weapon. Author and review consistent grips, natural wrist/elbow articulation, no mesh intersection and motion readability in both perspectives.

Keep 30 fps authoring timeline from §5.1, bake at 30 fps minimum, runtime interpolation independent of render frame rate. For testing on capable systems capture 60 fps if available. One complete shot response is represented by an additive in-place visual offset on a calibrated viewmodel parent, not moving the world ray or gameplay camera orientation. Normalized response curve below is an initial **art curve** of the relative offset envelope; absolute scale is weapon-profile visual tuning, not real recoil or gameplay accuracy.

| Elapsed frame | Time | Normalized visual kick | Normalized settle | Intent |
|---:|---:|---:|---:|---|
| 0 | 0 ms | 0 | 0 | authorized or predicted cosmetic event |
| 1 | 33 ms | 1.0 | 0 | quick visible response peak |
| 2 | 67 ms | .65 | 0 | visible recovery |
| 3 | 100 ms | .35 | .08 | subtle secondary motion |
| 4 | 133 ms | .12 | .04 | return |
| 6 | 200 ms | 0 | 0 | neutral reference |

Use smooth tangents (fast rise, cushioned recovery) and bounded blending for repeated accepted shot events so offsets do not reset/snap or accumulate uncontrollably. Tune the local transform in the viewmodel's calibrated coordinate system. When ADS applies, limit visual motion to preserve the actual sight reference's readability; don't artificially modify aim validation, damage, spread or balance. Aim transition baseline 8 frames per §5.2, animated translation and rotation to saved sight attachment with ease in/out; verify actual sight projection alignment, not only FOV. Camera cosmetic motion separate, small, optional, scales down with reduced-motion; avoid excessive roll, screen shake or visual flashes. Do not tie movement updates to render FPS.

Create the following named Actions for ARC-7 and equivalents for other weapon-class profiles when approved. Durations are authored targets inherited or aligned to §5.2; gameplay durations and cancel policy remain authoritative.

| Action / visual state | Frames at 30 fps | Required authored beats and test |
|---|---|---|
| vm_idle_ready | 0–90 loop | small deliberate breathing, locked hand contact, closed loop |
| vm_aim_in/out | 0–8 | reference pose 0, transitional pose 4, target alignment 8; smoothly reversible |
| vm_aim_idle | 0–90 loop | controlled minimal motion, stable sight appearance |
| vm_fire_response | 0–6 | additive envelope above, rapid-event blending, no discontinuity |
| vm_equip | 0–18 | ease into ready, marker at 8 for original equip foley |
| vm_unequip | 0–12 | controlled departure, switch interruption continuity |
| vm_reload_visual | 0–66 | authored start 0, three abstract visual/foley beats 12/36/56, recovered ready 66; never drives ammo authority |
| vm_inspect | 0–105 | readable product showcase poses, scripted cancellation to ready; no functional handling tutorial |
| vm_sprint_start/loop/stop | 0–8/20/10 | hands and prop move together, not entire screen; smooth loops and transitions |
| vm_crouch/slide_visual | align shared body timing | grounded posture, no clipping or sudden FOV jumps |
| vm_jump/land | align shared timing | subtler response than full body; no character position from clip |
| vm_interrupt_recover | 0–6 | blend from current evaluated pose to newly valid state; no pop |
| tp_<matching state> | class/shared duration | world observer sees coherent pose and hand alignment; correct simultaneous movement |

Add optional foley markers only after judging actual clip beats. Event metadata: clip/action ID, elapsed frame/time, validated marker name, cue ID/category, perspective, duplicate policy, playback/fade behavior, version and test evidence. Roblox animation events can trigger cosmetic cues by marker signals; if export doesn't preserve them, add in Studio and verify actual track marker behavior. Never transfer actual action/ammo updates into markers. Long animations shouldn't continue inappropriate foley when interrupted. Track blend weights, priorities, and cancellation logic explicitly, use current approved state as target instead of playing from rest every time. Secondary wrist/cloth pose response can be small and authored; do not turn hands into rigid blocks. Ensure actual material/lighting and texture details remain consistent with operator's FPS sleeves/gloves.

Class-specific feel: SMG compact and responsive with smaller visual inertia; AR balanced tight response and readable aim; LMG deliberate weight and smooth settling; shotgun more expressive distinct additive accent; sniper composed narrow steady presentation with distinct inspect/equip silhouette. Absolute timings for future class-specific clips are reviewed against gameplay config rather than copied from a real weapon. All retain fast readable feedback and consistent state handling. Never impose combat advantages based on operator animation variations.

#### 5.8.6 Complementary effects and audiovisual timing

- Origin EffectAnchor from existing prop schema. Original short stylized flash/glow, small particle puff if appropriate, subtle light pulse only where safe and performant. Disable extras at low settings, no intense or repeated screen-wide flashes, no bloom hiding sight or targets. Keep flash lifetime a few rendered frames in the actual game; test higher/lower frame rates. Avoid graphic injury effects. Optional original impact feedback on authorized game events by surface; pool effects and clear after lifetime.
- Every accepted event has exactly one local cosmetic response and one appropriate observer response. Match sound onset, animation motion and effect within one rendered frame of the intended presentation event on benchmark device where practical; measure from screen recording/frame timestamps and mixer capture rather than claiming exact milliseconds absent instrumentation. Separate score/hit confirmation from predicted shot; only server-confirmed score appears. No extra hitmarker or score sound from repeated replication.
- Create reusable data-driven weapon presentation profiles with fields: weaponId, version, rigRevision, fpsActionIds, tpsActionIds, poseAsset, aimAttachmentTransform, animationBlendProfile, visualKickCurveId, sfxBankId, localMixId, worldMixId, tailProfileIds, eventMarkerTable, effectProfileId, accessibilityProfile, sourceHashes, testedDevices, approvalState. Store config with source and asset manifests. Save exact curve coordinates, transforms, clip IDs and exported audio; new agents reuse them rather than regenerate. Record actual asset IDs only after testing permissions and in-game playback. Profile parameters never override gameplay config.

#### 5.8.7 WP gate: audio/animation quality and agent checkpoints

Add subtickets under A-04; for existing project, audit current status first and prioritize these before additional weapons, cosmetics, or premature map art. Preserve accepted work and use the existing Git branch/Studio place.

| Ticket | Deliverable | Required proof |
|---|---|---|
| WP-00 | Baseline audio/video audit; issue list and actual source/asset ownership | Before clips for §5.8.2, exact known failure/repro and commit |
| WP-01 | ARC-7 source audio stems, local/remote variation library, map tails and original foley | Waveform/peak review, license manifests, standalone A/B audio, approved originals and exports |
| WP-02 | ARC-7 FPS and TPS authored pose/action library and hand/socket alignment | Blender frame review and Studio capture of all covered states, verified markers |
| WP-03 | Integrate mixer, animation states, effects and server/client dedupe | Repeat events, aim/sprint/slide/reload cancel, switch/respawn, refusal/reconciliation, multi-client observer, indoor/outdoor |
| WP-04 | Lock ARC-7 vertical slice | Before-and-after matched gameplay videos with sound, actual profile, asset IDs, no open P0 quality defect, owner approval |
| WP-05 | Extend to SMG, LMG, shotgun, sniper one class per increment | Independent distinct profiles/approved clips/audio and same quality gate, regression on ARC-7 |

Mandatory acceptance before calling a weapon PREMIUM or APPROVED:

1. Review complete mixed audio in Training Facility and Dead Harbor, local and observer. Compare at matched volume, no silence, crackles/clipping, intrusive loop tails or repeated exact variant without intent. Core response clear without excess loudness, able to distinguish classes blind by original game sound. Primary action foley follows visible beats; indoor/outdoor and remote transitions smooth. Real gameplay with at least two clients demonstrates no doubled local audio.
2. Capture fixed FPS/ADS and TPS side-by-side footage; hands stay in contact with visual prop, no floating, abrupt pose/FOV jump, clipping through arm/chest, sight misalignment, action reset flicker or snapping. Include fast repeated events, aim while moving, cancellation, weapon change, camera switch, respawn, high ping simulation where available. Every supported action gives distinct responsive visual feedback.
3. Use actual device profiling and performance captures. Measure before/after frame time, active voices, reused instances and memory/loading behavior; match §6 device targets. No claim of 60 FPS unless measured. No runaway audio instance count under sustained multi-client events, no listener leaks on respawn. Low settings preserve core feedback; reduced-motion option genuinely reduces visual shake.
4. Have owner judge before/after at fixed playback volume across five dimensions: audio impact/variation, spatial/foley quality, animation naturalness, responsiveness/timing, visual cohesion. Use 1–5 scores (1 placeholder, 3 usable, 5 release-quality). Require at least 4/5 in every category and no P0 quality defect; target 5/5 iteratively, no numerical review claim without actual review. Do not substitute an agent's subjective score for owner approval. Fix blockers, re-capture, then lock actual files.
5. Commit each approved milestone, report exact files and assets replaced, present both original and new recorded evidence, update ASSET_REGISTER, ART_LOCKS, HANDOFF, PROJECT_STATE and test matrix with pass/fail/not-run. Existing assets remain rollback-capable. If access to files or Roblox runtime is missing, mark explicitly pending rather than telling the owner the weapon looks premium.

**Production rule:** polishing one exceptional, cohesive weapon is worth more than shipping twenty with generic sounds and stiff animation. Finish ARC-7, lock its production standard, and only then scale to the remaining classes.


## 6. Agent execution, quality gates and continuation

### 6.1 Increment sequence (maps to existing masterplan, not a parallel rewrite)

| Ticket | Scope | Exit evidence | Dependencies |
|---|---|---|---|
| A-00 | Audit repo, existing Studio place, masterplan, refs, source/IDs and access. Resolve ZERO sheet and current rig naming. | Actual inventory, baseline captures, blockers and ART_LOCKS record | none |
| A-01 | Freeze Blender/Studio scale and axis calibration, export one cube and skeleton, rig contract and template | Imported measured cube/operator, rig hierarchy, export preset, source SHA | A-00 |
| A-02 | ZERO concept/blockout/high-low source/textures, bound body & FPS arms, original ARC-7 presentation | locked source, palette, orthographic views, triangles, deformed poses, import evidence | A-01 |
| A-03 | Training Facility 16×16 cell, lighting/material benchmark, FPS/TPS proof | actual render/capture, input and camera test in Studio | A-01,A-02 |
| A-04 | Shared idle/walk/run/crouch/aim/jump/equip/reload and original sounds; ARC-7 weapon polish WP-00–WP-04 (§5.8), state integration | Action sources, audio stems, baseline and approved before/after captures, runtime events; no audiovisual/game state desync | A-02,A-03 |
| A-05 | DH full graybox, game mode, navigation markers and layout lock | actual complete test match, movement/camera/arrival tests | A-03,A-04 |
| A-06 | DH art, modular kit, lighting, audio, Gridshift | measured performance and all runtime map states | A-05 |
| A-07 | NOVA and shared cosmetic variants, voice and acting; M4 gate | two approved operator manifests and shared animation verification | A-04,A-06 |
| A-08 | PHANTOM, ECHO, RONIN, KIFARU, PROTOCOL-09, WRAITH one ticket/revision each, all class sleeves | 8 approved operator identities, source and import tests; M5 gate | A-07 |
| A-09 | SZ graybox → lock → art/audio/runtime, same gates as DH | complete map evidence and stable descriptor | A-06 |
| A-10 | GD graybox → lock → art/audio/runtime | complete map evidence and M6 regression | A-06,A-09 |
| A-11 | Full roster and map regression, release quality profiles, accessibility, performance | real device/multiplayer evidence, manifest and unresolved risk list | A-08,A-09,A-10 |
| A-12 | SW and FR, one at a time, only after release acceptance | same gates and owner approval | launch gate |

Implement one scoped increment per session or commit. If a ticket already passed, verify its evidence and proceed to the next incomplete dependency; never restart from scratch just because the agent changed. A failed ticket remains OPEN/BLOCKED with concrete reason and next reproducible action. If Studio access, Blender runtime, asset publication permission or real device testing is absent, record exact pending step and do not mark runtime tests passed. Do not skip regression for current working gameplay.

### 6.2 Acceptance matrix — checks required before APPROVED

| Category | Measured check / evidence |
|---|---|
| Identity | front/back/left/right/3⁄4 reference and Blender captures at same scale, saved color hexes, unique seams/accessories and correct collection; owner approves differences |
| Geometry | measured calibrated envelope, tri count and material/texture budgets; correct normals/UV/no unintended holes/overlap; clean object naming and transform checks |
| Skinning | shared hierarchy/rest matrix comparison, valid binding/normalized weights and influence limits, preserved grip sockets, no visible mesh tear in reference poses |
| Animation | exact Action/frame/loop/priority/event manifests; frame-by-frame loop seam, transition and foot contacts; no root displacement by cosmetic clip; playback in Studio |
| FPS/TPS | stable grip and visual aim alignment; all required camera swaps, motion/crouch/slide/aim and interaction tests; no body clipping or duplicated props/sound |
| Cosmetic equality | all operator cosmetics use identical gameplay key stats/hit volumes, no special advantage from hidden avatar geometry or excessive silhouette; verify actual server config |
| Map | map-local bounds, matched layout.json transforms, collision/door/ramp checks, playable route tests in both cameras, balanced live game-mode start/end, no out-of-bounds access |
| Rendering | actual screenshots at low/high settings, visible navigation and characters, no transparent clutter, visual difference between maps, quality toggles |
| Audio | verified rights, original layered banks, measured in-game events and volume balance, no repeated/stacked sound or marker desync, quiet mode and subtitles where needed; all WP gates in §5.8 for weapons |
| Multiplayer | minimum real multi-client test via Studio server + clients; respawn/spectate, late join, Gridshift timeline, score, cosmetic replication, error logs; game authority stays server-side |
| Performance | profile actual device/session, report frame-time distribution, memory, scene/instance counts, texture footprint, network and script performance; target stable 60 FPS on capable desktop, 30 FPS or better on target mobile quality. No claimed target achievement without measurements |
| Source integrity | all Blender sources/Actions/texture bytes/presets/manifests and license receipts recoverable, SHA-256s correct, actual assets associated with correct owners, git commit saved |
| Documentation | changed files, actual pass/fail vs not-run, known issues, next ticket and exact continuation steps, screenshot/recording paths |

Use the user's HP Pavilion Aero (Ryzen 7 5800U, integrated Radeon graphics, ~16 GB RAM) as a practical local desktop budget and Samsung Galaxy S22 as a mobile test candidate when available. This is a suggested device matrix, not a claim any tests have been run. Start lightweight: use modular kits, one operator at a time, local render previews before high-res renders, no expensive cloud requirement. Authoring should remain feasible on limited RAM; actual Roblox runtime budgets must be tuned with device evidence.

### 6.3 Exact handoff template (append for each ticket)

```markdown
# VANTA FRONT — handoff
Updated UTC:
Agent:
Current git branch and commit:
Studio place / owner (no secrets):
Blender version / Studio build:
Current ticket:
State: NOT_STARTED | IN_PROGRESS | BLOCKED | SOURCE_LOCKED | IMPORT_VERIFIED | RUNTIME_VERIFIED | APPROVED
Scope completed:
Canonical sources and SHA-256:
Changed files:
Source/texture/rig/action/export revisions:
Actual Roblox asset IDs and owner (or PENDING):
Approved reference paths:
Exact commands or Studio steps actually performed:
Evidence paths:
Tests: PASS / FAIL / NOT_RUN + evidence and device
Measured budgets (no guesses):
Known bugs and blockers:
Uncommitted file or unsaved Studio state:
Last stable checkpoint and rollback path:
Next ticket:
Next action, exact file/object/path and expected result:
Owner decisions required:
```

Example commands, use repo root and installed tooling (not claims these scripts already exist):

```powershell
git status --short
git diff --stat
git log -1 --oneline
blender --version
Get-FileHash -Algorithm SHA256 .\assets\art\operators\op_zero\source\vf_op_zero_v001.blend
```

Equivalent Linux/bash: git status --short; git diff --stat; git log -1 --oneline; blender --version; sha256sum path/to/actual/source.blend. Do not commit large unreviewed binary files without checking source storage; record owner-approved durable backup path. Never modify or delete earlier locked file as a cleanup shortcut.

### 6.4 Continuation prompt for any replacement agent

> Continue VANTA FRONT at the next unfinished art ticket, not a new project. Read the masterplan, this bible, AGENTS.md, PROJECT_STATE, BACKLOG, HANDOFF, DECISIONS, ART_LOCKS and ASSET_REGISTER. Inspect git status and latest commit; verify actual Blender source, manifest and Studio state match the handoff. If hashes or source are missing, recover approved version before creative work. Respect canonical operator details, map origins, layout transforms, rig rest matrices, Action names/timings and color/material IDs. Do not regenerate a finished operator or map merely because you are a different model. Work on one ticket, produce the actual source/exports, verify measurable deliverables and Studio runtime if available, capture truthful evidence, update all status files, and commit the smallest reversible increment. At the end, leave the next agent exact commands and object/file names. Ask owner approval only when changing an approved identity, purchasing assets, publishing publicly, or an unresolved decision blocks work. Do not fabricate progress.

### 6.5 Owner lock decisions

- Confirm primary ZERO image and any conflict with secondary board; retain the written operator roster. Existing KAI/RAE references remain optional, not replacements.
- Approve the proposed art palette and exact body garment recipes, first-pass map spatial allocations, proposed animation timings and graphics/audio baselines after the first benchmark assets. These are new production choices, not previously approved measured meshes.
- Preserve existing gameplay and architecture; if a proposed dimension conflicts with actual calibrated controller or source, document a justified change and repeat checks before lock.
- Approve permissions/ownership before public asset publication. No additional scope until launch gates pass.

## 7. Official technical references

Consult these official Roblox Creator Hub pages for version-sensitive import and animation details. The written production targets and proposed timings above are authored design requirements, not official Roblox limits except where explicitly identified.

- Modeling specifications: https://create.roblox.com/docs/art/modeling/specifications
- Export requirements: https://create.roblox.com/docs/art/modeling/export-requirements
- Rigging guidance: https://create.roblox.com/docs/art/modeling/rigging
- Character export: https://create.roblox.com/docs/art/characters/creating/export-character
- Avatar Setup: https://create.roblox.com/docs/avatar-setup
- SurfaceAppearance materials: https://create.roblox.com/docs/art/modeling/surface-appearance
- Animation priority: https://create.roblox.com/docs/reference/engine/enums/AnimationPriority
- Animation events: https://create.roblox.com/docs/animation/events
- Audio assets, import and permissions: https://create.roblox.com/docs/audio/assets
- Audio effects: https://create.roblox.com/docs/audio/effects
- Sound and positional audio: https://create.roblox.com/docs/sound
- Sound groups / current audio routing considerations: https://create.roblox.com/docs/sound/groups
- AnimationTrack: https://create.roblox.com/docs/reference/engine/classes/AnimationTrack
- Blender manual (select the exact installed version): https://docs.blender.org/manual/

**Definition of success:** An agent unfamiliar with prior conversations can reconstruct the agreed scene using locked source files, transforms, material and rig contracts, import presets and saved Actions, test the result, and hand it off without silently redesigning or inventing progress. This manual describes the production target and verification procedure; it does not contain finished meshes, maps, sound files, animations or playtest results. 
