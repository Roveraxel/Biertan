# Meshy Asset Register and Integration Rules

## Existing model inventory
Current GLB files under godot/models/:
barn.glb, basilica.glb, biertan_church.glb, chapel.glb, clocktower.glb, gate_tower.glb, guild_tower.glb, hill_church.glb, house_big.glb, house_ro.glb, house_saxon.glb, orthodox.glb, reformed.glb, saschiz_church.glb, village_church.glb, viscri_church.glb.

Before generating duplicates, compare existing models and inspect godot/scripts/world/model_kit.gd. New models should fill gaps or provide improved variants.

## ModelKit expectations
The current importer:
- Loads GLB, extracts mesh instances and triangles.
- Uses model AABB, cuts a small base region, derives model size and a tallest-point tip vector.
- Separates surfaces into roof (surface 0) and wall (surface 1) for project materials.
- Expects centred footprint, base at y=0 and documented tower direction.
- Places models to match a block footprint using fit modes and height caps.
- Uses a separate shadow-casting box; source mesh itself does not cast shadows.

Meshy models with overlapping/unjoined surfaces, internal faces, inconsistent winding, non-centred origin, under-ground geometry or confusing material assignments may produce poor output. Validate through a test scene before using in a village.

## Before accepting a generated model
Record Meshy task ID and generation date, intended asset name and locations, GLB source and textures, face count and texture resolution, footprint dimensions / height and front direction, material assignment, licence/terms checked, Godot validation and web export result.

## Do not
- Replace current models wholesale without A/B comparison.
- Rebuild models that already exist unless they materially improve results.
- Regenerate character sprites, enemy sprites or animated pixel characters.
- Commit raw concept sheets as production assets.
- Edit scripts or generated .import / .uid files manually.
