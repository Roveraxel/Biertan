# Claude Handoff — Meshy Environment Asset Validation

Work on branch: visual/meshy-environment-pack

## Objective
Validate the Meshy-generated environment models against the existing Godot 4.7.2 world pipeline. Preserve the current game. This handoff is for the project agent that can run Godot and build/test the Web export.

## First asset in the queue
Stână shepherd hut:
- Geometry preview task: 01a1e571-a533-74ea-816b-d3affa925a28
- Texture refinement task: 01a1e57b-4c50-709d-8462-3e551e81268a
- Texture model: meshy-6-lite, 2K
- Texture prompt: historically plausible early 16th-century Carpathian shepherd hut, weathered dark oak, rough grey fieldstone foundation, desaturated brown shingle roof, subtle moss, natural earthy palette, PBR materials, no baked lighting.
- Current refinement status at handoff: IN_PROGRESS; do not start another refinement for this same preview until this task has a final status.

## Remaining geometry previews
- Wattle fence: 01a1e571-b789-72dc-a75c-d8a593ce4605
- Haystack: 01a1e571-d021-77a4-9155-5951d555b52e
- Clock Tower: 01a1e571-dded-761e-8e9e-b31becdc1c28
- Guild tower: 01a1e571-ee18-730a-ac48-66107770d6ee
- Saxon townhouse: 01a1e572-01f7-74df-a822-5e53bbe062cd
- Romanian farmhouse: 01a1e572-13cd-72f7-880f-c2fa21e1979b
- Village well: 01a1e572-2714-7184-868c-80f9ab77a08e
- Watermill: 01a1e572-3a88-7382-96f6-1bc66e54c8c7
- Fortified church: 01a1e572-4aa0-722c-84c4-dd5a959b744b
- Quarry rock: 01a1e572-5b18-7346-bf22-76b8417227d0
- Tunnel support: 01a1e572-6f53-75c3-abc5-f559669a61ce

## Work instructions
1. Read .ai/ARCHITECTURE.md, .ai/LESSONS.md, .ai/HANDOFF.md and CODEMAP.md.
2. Inspect the Stână preview and final textured model in Meshy Studio. If the task is still processing, wait; never duplicate the task.
3. Once refined, download GLB to a staging location outside godot/models. Do not modify production files yet.
4. Inspect the model's AABB, origin, scale, mesh surface count, material assignments, normals and polygon count. Verify the base sits at Y=0 and footprint is centred.
5. Open a disposable Godot test scene. Test ModelKit roof/wall extraction, Mats material assignment, WorldBuilder scale/fit and shadow conventions. Compare with current hut/building assets and current Stână scene screenshot.
6. Check camera readability and whether the model blocks player/cow movement or key interactables. Preserve all existing map positions, gameplay triggers, navigation and collision.
7. If the model is an improvement, integrate on this branch only and record source task, licence check, dimensions, polycount, texture size, material handling and target scene in the asset register.
8. Run headless tests, playtest Stână, build the web export, and compare screenshots at the actual gameplay camera. Roll back if there are rendering/performance regressions.
9. Continue with the next model one at a time, respecting Meshy's queue. Prioritise haystack and fence after the hut, then only architectural assets that add something beyond the current 16 GLBs.

## Important boundaries
- Do not start a new geometry generation for an existing task.
- Do not replace existing models wholesale.
- Do not alter level geometry, collision, triggers, navigation, gameplay or sprites as part of the visual pass.
- Do not manually edit .import or .uid files.
- Keep the game web-export safe.
- Update all five sections of .ai/HANDOFF.md before finishing/pushing.
