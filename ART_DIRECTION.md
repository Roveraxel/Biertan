# Biertan: art direction (one style, kept across the whole game)

**Style:** hand-drawn pixel-art sprites (64 px base, 2x for hero props) lit in a 3D scene with a low top-down camera.
Dark outline, 3-4 tone shading per material, light from the upper left, soft blob shadow underneath.

**Palette & mood by time of day** (set per level in `ambient()`):
- Day villages: warm autumn afternoon, muted greens, terracotta roofs, cream plaster.
- Dusk/night: blue-violet ambient (about `Color(0.27, 0.30, 0.44)`), warm torch and window pools; Șapartoc, Apold and the Act III night scenes use it.
- Interiors: candlelight and stone, no moon (see `WorldBuilder.apply_darkness`).

**Rules for every new asset**
1. Same outline weight, same light direction, same palette family as its neighbours.
2. Props are made at 64 px (or 128 px with the `decor.gd` scale halved); never mix pixel sizes in one scene.
3. Check each asset in the running game next to the hunter, not only as an image (`tools`: `shot.js`).
4. Real places stay close to the survey: houses along streets, graveyards in orderly rows, doors facing the camera.

**Story illustrations** (recap and chapter cards) are the one place for a second style. Pick ONE and keep it:
Ligne Claire (clean even line, flat colour) for the recaps, Graphic Noir (black/white, one red accent) for Act III.
Prompt skeleton: `[SUBJECT] in the Ligne Claire style: clean uniform black outlines of even weight, flat even colour, no gradient shading, no hatching, precise and tidy.`

**Asset checklist before a deploy:** one style, one palette family, readable at game scale, no sprite larger than the hunter's
household scale (hunter = 1.0, villagers 0.86), no object hidden behind a wall or house sprite.
