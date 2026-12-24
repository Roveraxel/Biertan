Rebuild of sprites/Scenes/sig_city/walk_mask.png (painting px, cell 6):
1. sig_city_walk_mask.py.txt  (Alex's painted map + ADD/LINES/NO polygons)  -> walk_mask.png
2. union with the earlier mask's north-gate lane (x>1700, y<500)
3. union with sprites/Scenes/sig_city/src/street_add.png (cobbled streets found later), bridge gaps <= 40 px, keep the one connected ground -> base_mask.png
4. sig_city_grow_under_roofs.py.txt (reads base_mask.png) -> walk_mask.png + occ/auto_*.png + occ/auto.json
Then rerun sig_city_occluders.py.txt with the 4x picture if OCCLUDERS changed, and set the occ imports lossy 0.85.

5. By hand, last, on walk_mask.png itself (2026-12-21): the mouth of the north lane was too narrow for the hunter;
   fillPoly px (1565,592),(1588,548),(1606,520),(1628,540),(1622,592). Check with tests/walk_town.gd.
6. 2026-12-22, also by hand on walk_mask.png: the south street and the lane round the Monastery Church opened (street between its
   spire and the orange house, behind the chancel, along the town wall), its roof closed, the north-east lane, the cemetery and the
   umbrella tables joined up. The PNG is the source of truth now: do not rebuild it from steps 1-4, edit it.
   tests/walk_town.gd prints ground that is CUT OFF from the square (about 1% is left: specks behind props and on roofs).
7. 2026-12-24: sig_city_mask_fix_2026-12-24.py.txt, written against the mask of step 6: every solid sits on the FOOT of its object
   (tables, stalls, trees, graves), no posts behind roofs, sheds, wall tops and closed yards solid. The PNG stays the source of truth;
   do not run the script again on its own result. Walk test: 143 places, 0 not reached.
