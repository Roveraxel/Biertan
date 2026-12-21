Rebuild of sprites/Scenes/sig_city/walk_mask.png (painting px, cell 6):
1. sig_city_walk_mask.py.txt  (Alex's painted map + ADD/LINES/NO polygons)  -> walk_mask.png
2. union with the earlier mask's north-gate lane (x>1700, y<500)
3. union with sprites/Scenes/sig_city/src/street_add.png (cobbled streets found later), bridge gaps <= 40 px, keep the one connected ground -> base_mask.png
4. sig_city_grow_under_roofs.py.txt (reads base_mask.png) -> walk_mask.png + occ/auto_*.png + occ/auto.json
Then rerun sig_city_occluders.py.txt with the 4x picture if OCCLUDERS changed, and set the occ imports lossy 0.85.

5. By hand, last, on walk_mask.png itself (2026-12-21): the mouth of the north lane was too narrow for the hunter;
   fillPoly px (1565,592),(1588,548),(1606,520),(1628,540),(1622,592). Check with tests/walk_town.gd.
