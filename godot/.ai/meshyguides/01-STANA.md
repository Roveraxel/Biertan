# Meshy Brief — Stână / High Pasture

## Scene identity
Act I prologue: high pasture above Sibiu on the last evening of summer. Hunter and Azorel have spent the season minding animals. The hunter wakes in hay, herds cows into the fold, closes the gate, then faces wolves emerging from spruce forest. Scene script: godot/scripts/levels/stana.gd.

## Existing geometry anchors
World bounds: 3000×2200 map units. Hill/spawn HILL=(650,620). Sheepfold FOLD=(1900,1050,640,440). Gate centre=(1900,1270), gate half-width 95. Wolf entry around (2860,420). Wattle fence is generated around fold by _fence(). Shepherd's hut is currently near fold's east edge. Existing props: haystack_plain, trough, firewood, stubs, hunter_hay, wattle_fence. Cows and Azorel gameplay objects remain unchanged.

## Meshy models to generate
1. Shepherd's hut / stână shelter: rustic high-pasture timber-and-stone shepherd hut with steep weathered shingle roof, small doorway, low foundation, simple functional shape.
2. Wattle fence modules: straight long run, perpendicular depth run, corner, gate, short section and broken section. Match fence height and post spacing; modular ends must join cleanly.
3. Haystack: several variants, flattened and grounded base with no floating underside; straw weathering and subtle shadow.
4. Trough: long carved timber feeding trough, low height, open top.
5. Pasture props: woodpile, handcart, water bucket, shepherd tools, small stone pile and straw bundles.
6. Landscape kit: pasture rocks, hill grass clumps and spruce tree variants for the outer edge.

## Form and scale
- 3D low-poly models in Meshy, not isometric images.
- Base at Y=0, centred origin, front axis consistent across variants.
- Realistic scale: wattle fence roughly waist height, trough knee height, hut human-scale.
- Clear silhouettes from camera; minimal small geometry.
- Keep surfaces compatible with current materials and avoid baked shadows.

## Gameplay protection
Maintain exact FOLD, GATE, HILL, cow locations, Azorel, trigger locations, fence opening sequence and collision. New models must not block cow navigation or player's route. Hay/hut decorations must not obscure interaction props.
