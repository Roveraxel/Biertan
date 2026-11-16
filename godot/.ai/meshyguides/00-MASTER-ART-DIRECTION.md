# Biertan Meshy Environment Programme — Correct Project

**Target repository:** Roveraxel/Biertan-2026-10-17_12-50-44  
**Project root:** godot/  
**Engine:** Godot 4.7.2, Compatibility renderer, 3D world with pixel-art sprites  
**Branch:** visual/meshy-environment-pack  
**Status:** Reference sheets and handoff only; no production game code or model files changed.

## Source inspection

Read PROJECT_CONTEXT.md, godot/.ai/ARCHITECTURE.md, HANDOFF.md and CODEMAP.md. Current story is four acts:
- Act I: high pasture / Stână, Sighișoara, spiriduși and butcher guild
- Act II: Criș and Mălâncrav, feast and flashbacks
- Act III: Biertan, baron's supper, tomb trapdoor, gorge, vineyards, Wolf Forest and tunnel
- Act IV: Viscri, Casa Vlad Dracul in Sighișoara, final Church on the Hill

Known locations and world areas from source: stana, sighisoara, cellar, apold, cris, crisforest, crit, critforest, richisvillage, richisforest, malancrav, malcrypt, sacristy, sapartoc, biertanfort, gorge, vineyard, forest, tunnel, viscri, crypt, draculhouse, hillchurch, ieleridge, uriasi.

The active world pipeline is a 3D scene presented top-down with pixel-art sprites:
- Level scripts record 2D map coordinates and gameplay objects.
- WorldBuilder converts ground, roads, decals, buildings, models, walls, trees and set dressing into 3D meshes.
- ModelKit reads Meshy GLB models and separates roof/wall surfaces for existing materials.
- Mats supplies region/asset materials.
- Trees, Batch, MeshBuilder and Atmosphere handle vegetation, batching, geometry and lighting.
- Props are mostly 2D pixel sprites in godot/sprites/Props/; 3D environment assets live in godot/models/*.glb.

## Core art direction

- Match the current game's 3D world + pixel-art character/prop composition.
- Meshy output should prioritise environment models: village buildings, sheds, barns, mills, church architecture, bridges, gates, towers, rocks, tree trunks, terrain dressing and large landmarks.
- Keep model silhouettes and materials legible from the actual gameplay camera.
- Existing pixel characters and Props sprites remain intact. Do not regenerate character art.
- Preserve scene geometry, level layout, collision, quest logic, trigger positions, camera, lighting setup and web performance.
- Build models with clean low-poly topology, readable forms, sensible pivots and grounded bases. Avoid fine detail invisible from gameplay camera.
- Reuse materials and meshes. Keep model count and texture memory controlled.

## Correct Meshy use

The project already has a Meshy-to-GLB pipeline. For environment models:
1. Generate one suitable Meshy reference/model per architectural or natural asset family.
2. Prefer meshy-t2 for multiple props / game scene assets; use meshy-7.1 for a unique hero building/landmark that benefits from higher detail.
3. Keep output model at origin, base at Y=0, centred footprint, front axis consistent across variants and real-world proportions.
4. Texture in a restrained physically based palette compatible with current Mats material system. Avoid baked lighting in albedo.
5. Export/download GLB into a staging folder first. Do not replace a current model until Claude validates it in Godot.
6. Integrate through ModelKit / WorldBuilder or a scene-specific path, keeping material and shadow conventions intact.

Meshy reference sheets are concept boards only, not game assets. A 2D sprite sheet image cannot be fed to ModelKit as a suitable building model. Convert the chosen concept into actual 3D Meshy models or deliberately redraw a 2D prop for Props sprite usage.

## Priority order based on current project context

1. Stână: pasture, wattle fences, sheepfold/hut, haystack, trough and hill forest edge.
2. Shared environment kit: haystacks, trees, grass/ground, wattle/stone fences, barrels, woodpiles, carts, rocks.
3. Sighișoara: guild towers, clock tower, butcher tower, medieval gabled townhouses, covered Scholars' Stairs and citadel.
4. Villages: Saschiz, Criț, Criș, Richiș, Mălâncrav, Șapartoc, Viscri and Apold with region-specific architecture.
5. Biertan: fortified church, rings, towers, gate structures, Marriage Prison, baron's house/tomb and crypt.
6. Forests: forest, Criț forest, Criș forest, Richiș forest, Iele Ridge.
7. Act III outdoor spaces: vineyard, gorge, tunnel entrances.
8. Interiors / final act: cellar, malcrypt, crypt, sacristy, Dracul house and Church on the Hill.
9. Unique landmarks/encounters: Uriași fortress, hill church, shrines, mills, stills, bridges and water systems.

## Technical constraints from architecture

- Only Claude may edit code/assets in the Godot project because it can compile and run the Web export. This handoff is documentation only.
- Do not edit *.import, *.uid or generated files by hand.
- The repo requires GDScript strict typing. This pack does not propose script changes.
- Work must be browser/web export safe. No threads or native extensions.
- Claude must read .ai/LESSONS.md and update all five sections of .ai/HANDOFF.md before finishing/pushing.
- No code or production model changes by ChatGPT. Claude imports, tests, and decides whether assets fit.

## Asset provenance
Maintain a register with generation date, Meshy task ID, generated model/file, licence/terms checked, attribution requirement, texture resolution, polycount and game locations using the asset. Check current Meshy commercial terms before release.
