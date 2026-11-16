# Meshy Models — Current Project Pack

Repository: Roveraxel/Biertan-2026-10-17_12-50-44
Branch: visual/meshy-environment-pack
Project root: godot/
These are actual Meshy 3D preview jobs generated with meshy-t2, target 4,000 polygons, remeshing enabled. Preview stage succeeded for all 12 models. They are currently geometry previews and require texture refinement before downloading as production GLBs. This repository has an explicit rule that only Claude may integrate/modify project assets because Claude runs the Godot Web export.

| Model | Meshy preview task | Preview |
|---|---|---|
| Stână shepherd hut | 01a1e571-a533-74ea-816b-d3affa925a28 | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e571-a533-74ea-816b-d3affa925a28/output/preview.png |
| Modular wattle fence | 01a1e571-b789-72dc-a75c-d8a593ce4605 | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e571-b789-72dc-a75c-d8a593ce4605/output/preview.png |
| Grounded haystack | 01a1e571-d021-77a4-9155-5951d555b52e | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e571-d021-77a4-9155-5951d555b52e/output/preview.png |
| Sighișoara Clock Tower | 01a1e571-dded-761e-8e9e-b31becdc1c28 | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e571-dded-761e-8e9e-b31becdc1c28/output/preview.png |
| Guild tower family | 01a1e571-ee18-730a-ac48-66107770d6ee | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e571-ee18-730a-ac48-66107770d6ee/output/preview.png |
| Saxon townhouse | 01a1e572-01f7-74df-a822-5e53bbe062cd | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e572-01f7-74df-a822-5e53bbe062cd/output/preview.png |
| Romanian farmhouse | 01a1e572-13cd-72f7-880f-c2fa21e1979b | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e572-13cd-72f7-880f-c2fa21e1979b/output/preview.png |
| Stone village well | 01a1e572-2714-7184-868c-80f9ab77a08e | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e572-2714-7184-868c-80f9ab77a08e/output/preview.png |
| Rural watermill | 01a1e572-3a88-7382-96f6-1bc66e54c8c7 | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e572-3a88-7382-96f6-1bc66e54c8c7/output/preview.png |
| Fortified Saxon church | 01a1e572-4aa0-722c-84c4-dd5a959b744b | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e572-4aa0-722c-84c4-dd5a959b744b/output/preview.png |
| Drowned quarry rock outcrop | 01a1e572-5b18-7346-bf22-76b8417227d0 | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e572-5b18-7346-bf22-76b8417227d0/output/preview.png |
| Mine tunnel timber support | 01a1e572-6f53-75c3-abc5-f559669a61ce | https://api.meshy.ai/misc/cdn-images/d90a0c39-1d00-445e-aac4-0a37ad759527/tasks/01a1e572-6f53-75c3-abc5-f559669a61ce/output/preview.png |

## Required next stage for Claude
1. Read godot/.ai/ARCHITECTURE.md, HANDOFF.md and LESSONS.md.
2. Review each Meshy preview visually before texturing; reject distorted silhouettes or geometry inconsistent with target camera.
3. Texture successful previews using a restrained PBR prompt, avoid baked lighting, then download GLB into a staging folder outside the current model inventory.
4. Compare existing models in godot/models/ to avoid duplicates. The current inventory already includes barn, basilica, Biertan/Saschiz/Viscri churches, chapel, clocktower, gate tower, guild tower, hill church and house variants.
5. Test GLBs in a disposable Godot scene using ModelKit. Ensure AABB base is at Y=0, footprint centred, tallest landmark direction documented, mesh faces correctly wound, and surfaces parse into roof/wall slots.
6. Only after visual validation, decide whether model is worth keeping. Add to production assets with provenance register and update HANDOFF.md.
7. Run Godot headless web export and relevant playtests. Do not replace existing models without A/B screenshots and rollback.

## Note on reference sheets
The earlier concept sheets created in the previous incorrect repository are retained as visual ideation only. This correct-project pack supersedes their implementation assumptions. The actual current game is a 3D environment with pixel-art characters/props, not the simpler 2D-only build.
