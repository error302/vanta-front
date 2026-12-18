# A-02 Studio check · PROPOSED

On 2026-12-18, the connected private Studio Edit session for place 125122094923832 already contained the v001 ZERO body and FPS arms. I inspected those existing instances with the Studio MCP bridge. I did not upload a duplicate, save the place, or publish it. The bridge disconnected before I could save an isolated screenshot.

The [measurement record](studio_v001_check.json) identifies the checked FBX hashes, Studio paths, mesh asset IDs, dimensions, bones, and open items. The [Blender record](a02_blender.json) reports 6,106 body triangles and 2,504 arm triangles. Studio triangle counts were not read.

The body has one textured MeshPart and 16 Bones. Its world bounds are 0.999 × 1.798 × 0.332 studs. That fits the A-01 scale S = 1.0 and maps Blender Z to Studio Y. A live Studio viewport capture showed the standing atlas-textured model.

The FPS arms have one textured MeshPart and seven Bones. Their world bounds are 0.615 × 0.557 × 0.274 studs. The A-01 axis map predicts 0.615 × 0.274 × 0.557 for the recorded Blender bounds. This is OPEN until the source transforms and importer orientation are checked. The seven Blender empty anchors did not appear as Studio Attachments, so Studio grip alignment is also OPEN.

Both models have an AnimationController but no animation clip or AnimSaves link. That matches the static FBX export setting `bake_anim=false`; bone deformation and movement in Play remain untested. Both MeshParts are unanchored with collision enabled in the Edit scene. Keep these as test models only.

The separate [v002 Blender review](v002/README.md) is a later proposal. It has not been verified in Studio by this check. A-02 remains **IN PROGRESS, PROPOSED** until orientation, anchors, skinning, visual captures, and owner review are resolved.

Next: reconnect the private place, verify its current save state, capture isolated images, fix and recheck FPS arms orientation, test deformation and anchor binding, then review v001 against the later v002 proposal. Do not replace the live controller or publish.
