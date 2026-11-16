# Meshy 3D Preview / Texture Refinement Status

All 12 geometry previews were generated successfully with Meshy meshy-t2, 4,000 target polygons, remeshing on. Texturing was requested in one batch but Meshy returned "Too many tasks are queued" and explicitly stated no model was created. No texture tasks exist yet. Retry texture refinement later using the existing preview task IDs and fresh unique request IDs per refinement attempt; do not regenerate the geometry previews.

| Asset | Preview ID | Geometry |
|---|---|---|
| Stână hut | 01a1e571-a533-74ea-816b-d3affa925a28 | SUCCEEDED |
| Wattle fence segment | 01a1e571-b789-72dc-a75c-d8a593ce4605 | SUCCEEDED |
| Grounded haystack | 01a1e571-d021-77a4-9155-5951d555b52e | SUCCEEDED |
| Sighișoara Clock Tower | 01a1e571-dded-761e-8e9e-b31becdc1c28 | SUCCEEDED |
| Guild tower | 01a1e571-ee18-730a-ac48-66107770d6ee | SUCCEEDED |
| Saxon townhouse | 01a1e572-01f7-74df-a822-5e53bbe062cd | SUCCEEDED |
| Romanian farmhouse | 01a1e572-13cd-72f7-880f-c2fa21e1979b | SUCCEEDED |
| Village well | 01a1e572-2714-7184-868c-80f9ab77a08e | SUCCEEDED |
| Watermill | 01a1e572-3a88-7382-96f6-1bc66e54c8c7 | SUCCEEDED |
| Fortified church | 01a1e572-4aa0-722c-84c4-dd5a959b744b | SUCCEEDED |
| Quarry rock outcrop | 01a1e572-5b18-7346-bf22-76b8417227d0 | SUCCEEDED |
| Mine tunnel support | 01a1e572-6f53-75c3-abc5-f559669a61ce | SUCCEEDED |

Preview model settings: meshy-t2, target polycount 4000, should_remesh true. Preview outputs are untextured geometry. Do not treat these as production-ready.

When queue capacity is available, Claude / operator should refine selectively. Priority: Stână hut, haystack and fence; then clocktower, Saxon house and fortified church. Use meshy-6-lite 2K to minimise cost for first-pass testing, then compare. Before any refinement, inspect previews in Meshy Studio. The source project has existing 16 GLBs, so avoid unnecessary replacements. Download only accepted final GLBs, stage outside godot/models until validated, then test via ModelKit and Godot web export.
