# Sighișoara: promptul pentru hartă și cel pentru piață

La amândouă atașează, în ordinea asta:
1. `harta_sighisoara.png` pentru hartă, sau `referinta_krita.png` pentru piață
2. `personaje_biertan.png`
3. dacă ai, 2–3 poze făcute de tine în Sighișoara

Fă întâi harta. Piața se face după, cu harta nouă ca prima imagine.

---

## 1. Harta

```
Repaint picture 1, the map of a 2D game. The town is Sighișoara, a Saxon citadel in Transylvania, in the late autumn of 1521.

LAYOUT IS FIXED. Same camera, same framing. Every house, tower, wall, street, gate, stair and large tree stays in exactly the same place, with the same footprint and the same height. The game's walls and paths are built on them. You change how things are painted, never where they stand.

STYLE. Picture 2 shows the people who will walk here. Paint the town with the same hand: hard-edged pixel art, thin near-black outline, four flat tones per material, dull and dark colours, light from the upper left. When the people are placed on the map they must be the brightest and most colourful things in it.

WHAT IS WRONG WITH PICTURE 1, and what to do instead:
- All houses look like one house in different colours. Give each its own age and owner: some roofs sag, some have patches of newer tiles, one is shingle, one has moss on its north side, one chimney is bricked up. Vary windows and doors in size and spacing. Few dormers.
- The walls are painted like sweets. Use limewash as it was: off-white, grey, straw, faded ochre, bare stone, dark timber. Two houses at most may have a stronger colour, and it is weathered.
- Everything is equally sharp and equally detailed. Leave large quiet areas. Roofs are calm planes with a few marked rows of tiles near the edges. Detail belongs at doors, wells, gates and eaves.
- Every outline is equally thick. Heavy only where a building meets its own shadow, thin elsewhere, none inside roofs.
- The trees are the same green ball. It is late autumn: few leaves, visible branches, each tree a different shape.
- The town wall is a clean toy ring. It is 200 years old: uneven top, repairs in different stone, ivy, one stretch propped with beams.
- The gardens are neat rectangles. Make them used: cabbages half cut, a manure heap, a broken fence, washing on a line.

LIGHT. Low sun from the upper left. One hard shadow per building, all in the same direction, all the same cool dark tone.

GROUND. Streets are trodden earth and worn river stones, with a gutter in the middle and mud where carts turn. Grass is short, yellowish, and grows only where nobody walks.

REMOVE completely: all parasols, round café tables, chairs, flower tubs.

COLOURS to stay within: #2e1420 #623221 #845130 #b6724a (wood, tile), #494037 #7c705c #a19988 #bab39d (stone, limewash), #32313e #51585f (shadow, slate), #3f4c2c #687542 #8a7f45 (grass, leaves).

No people, no animals, no text, no new buildings, no blur, no gradient, no glow, no noise texture, no bright blue, no bright yellow.
Output 16:9 at the highest resolution.
```

---

## 2. Piața

```
Repaint the ground of the market square in picture 1. Everything above the ground stays exactly as it is: houses, well, tree, towers, camera, framing.

The ground tells who uses this place. Paint it in this order:
1. The base is packed earth, grey-brown, in two or three large calm tones. It covers most of the square.
2. One paved street crosses it, from the opening between the houses at the top to the clock tower at the bottom. River stones, rounded, in rows across the street, sunk and uneven, some missing, earth showing between them. A shallow gutter runs down its middle. The edges of the paving are broken, never a straight line.
3. A narrow strip of flat, worn doorstones along the foot of the houses, wider at the doors.
4. Paths of paler, harder earth where people really walk: from each door to the well, from the well to the street.
5. Two pairs of cart ruts, curving in from the street, with a little standing water in the deepest place.
6. Grass only in three places: round the tree, behind the clock tower, and in the corner by the blue house. Short, yellowish, ragged, thinning out into earth.

The square is quieter than anything standing on it. Low contrast, no detail smaller than a cobble, no pattern that repeats.

Remove the green triangles with straight edges completely.

STYLE. The same hand as the people in picture 2: hard-edged pixel art, flat tones, dull colours, light from the upper left, hard shadows to the lower right.
COLOURS for the ground: #494037 #6e5c43 #877255 #9d8762 (earth), #584d3f #7d725f #998c73 (stone), #52603a #687542 (grass).

The square is empty: no stalls, tables, barrels, crates, people, animals or text. No blur, no gradient, no glow, no noise texture.
Output 16:9 at the highest resolution.
```

---

## Cum alegi

Fă 4 variante din aceeași cerere. Micșorează-le pe ecran la o treime și uită-te:

- Se vede din prima unde e strada și unde sunt casele?
- Poți deosebi trei case vecine fără culoare?
- Există un loc unde ochiul se odihnește?

Dacă o variantă trece, corecteaz-o cu cereri scurte, câte una: „Change only the roofs. They are still too even.” Nu o lua de la capăt pentru un detaliu.
