# STYLE: the Biertan design system

One look for the whole game. Read this with ARCHITECTURE.md before adding or changing any art, model, light, texture or UI. Values below are taken from the code as of 2026-11-20; when you change a value in code, change it here too.

## 1. The look in one paragraph
A dark, gritty, damp Transylvanian autumn (1521). Pixel-art characters stand in a 3D world seen from a fixed top-down camera (Graveyard Keeper feel, Yaga mood). Villages are colourful Saxon plaster houses under dark tile roofs; the wilds and underground are muted and low in saturation. Story cards use Romanian folk ink art. Everything draws from Romanian folklore, never pop-culture versions.

## 2. Camera and scale
- Fixed camera, FOV 34, distance 26 m. No rotation keys (tried and rejected).
- One level pixel = 0.02 m (Fx.S), so 1 m = 50 level px.
- Hunter stands 1.25 m tall (PixelFigure.height). Houses 3-4 m to the eave, roof rise = min(width, depth) x 0.95, max 3.8 m. Towers 7 m or more. Doors about 2 m, hatches 1.2-1.7 m.
- Things the player walks behind fade (cutaways); every model registers with `level.cutaways`.

## 3. Characters (pixel art)
- Pixel art from PixelLab, 8 directions (south, south-west, west, north-west, north, north-east, east, south-east) as `sprites/Pixel/<name>/rotation_<dir>.png` plus `walk_<dir>_<n>.png`.
- Canvas sizes: humans and most creatures 64x64 (55 of 80 sprites). Small animals 48-56, large 80-128 (bear, boss, balaur). Pick the size class, do not invent new ones.
- Dark, gritty, readable at 1.25 m on screen. No realistic or painted cut-outs, no stylised low-poly, no voxels, no realistic Mixamo figures (all rejected).
- Outlines dark, 1 px, no anti-aliasing; limited palette per character (about 12-16 colours); skin and cloth colours from sections 5.
- After any edit check for transparent holes (the dog turned red from gaps) and for the sprite's foot gap (PixelFigure measures it).
- Folk costume cues for Saxons and Romanians: embroidered white shirts, red and black accents.

## 4. Models (Blender, GLB via ModelKit)
- Author in Blender axes: x long, y depth with front = -y, z up. Export glTF +Y up, no materials.
- ModelKit sorts faces into surfaces by slope: 0 roof, 1 wall, 2 timber (objects named `wood_*`). Textures are applied in metres, so never bake textures into models. Winding must be consistent; the kit emits clockwise triangles for Godot.
- Nominal texture size by name: tower 7 m, house 11 m, barn 13 m, hatch 3 m; church 26, basilica 28, chapel 12, orthodox 14, reformed 16.
- Minimum detail for a building: plinth or battered base, string course, real roof with ridge and eaves, chimney, door with frame, windows with frames or shutters, one prop (flower box, bench, woodpile). Houses must not look like boxes.
- Meshy realistic outputs look wrong next to the houses (rejected). Models are built in Blender to match the existing houses.
- Models cast no shadow themselves; a plain box casts the shadow (avoids flicker). Keep triangle counts web-safe.
- House families: house_saxon, house_big, house_ro (with prispa), barn, cellar_tower + cellar_hatch (cellar door is a separate hatch, not built into a wall), church models, gate_tower, guild_tower, clocktower.

## 5. Colour
- Saxon plaster (Mats.SAXON): ochre (0.97,0.70,0.32), blue (0.42,0.62,0.90), sage (0.52,0.74,0.42), rose (0.90,0.50,0.48), yellow (1.00,0.86,0.36), teal (0.40,0.78,0.74), lilac (0.74,0.60,0.86), cream (0.96,0.93,0.85). Each house keeps its colour by position.
- Shutters (Mats.SHUTTERS): blue (0.16,0.36,0.62), red (0.55,0.14,0.12), green (0.20,0.42,0.24), teal (0.12,0.45,0.48), brown (0.36,0.24,0.14).
- Romanian houses: mostly lime-wash white, some old blue, a few bare timber; roofs silvered shingle or red tile.
- Casa Vlad Dracul: ochre, painted as now.
- Roofs: dark red-brown tile (px_roof, px_roof2). Roofs must never go black; check lighting after any model change.
- Stone: grey (px_stone); tower and hatch stone tinted lighter (about 1.3) to match the garden walls.
- Underground and caves: desaturated grey-brown. No saturated orange or red floors or walls (it strains the eyes). Torch colour is mixed 60% toward soft warm white (0.96,0.90,0.82) in underground levels.

## 6. Light
- Village dusk (px): cold grey light, moon (0.66,0.70,0.78) energy 1.9, shadow 0.45, sky (0.50,0.53,0.60), haze density 0.026, fog (0.16,0.18,0.20).
- Night: thin blue moon (0.42,0.52,0.95), black haze (0.035,0.045,0.08), energy up so shapes still read.
- Day: low warm sun (1.0,0.9,0.72), long soft shadows, haze burnt off.
- Sacristy/hall church: candlelight (0.80,0.66,0.52), energy 0.8.
- Underground (cellar, crypt, caves): moon (0.82,0.76,0.68) energy 0.7, sky (0.36,0.33,0.30), fog density 0.035; pools of lamp light, black beyond the map; wall tops black.
- Torches: default (1,0.86,0.68), energy 0.95; fire (orange) only for open flames, kept small.

## 7. Materials and textures
- Pixel textures `px_*` (brick, cobble, flag, grass, gravel, meadow, mud, planks, plaster0-6, roof, roof2, salt, shingle, stone) with NEAREST filtering. Tile sizes in metres via Mats.mat(name, tile, tint, smooth).
- Ground in villages is meadow with grass tufts and wildflowers; roads cobble; yards fenced with stone walls capped with tile, which run on to meet the house or tower.
- Underground textures from tools/make_under_tex.py (neutral greys, light mortar).

## 8. Props and decor
- Sizes are in metres in `scripts/actors/decor.gd` SIZES (pumpkins 0.85, cabbages 0.85, wattle fence 0.95, apple tree 1.9, shed 1.45, barrel about 0.9 ...). Add the new prop to SIZES in the same change.
- Props that mark quests (notice board, guild sign, hay_eyes, jar shelf, pallet table, iron grate) keep to the same pixel-art sprite style as decor.
- Trees are 3D clumps in muted greens with a few autumn reds; more variation and branches wanted, within web budget.

## 9. UI
- Background panels near black (0.02,0.02,0.03) at 0.6-0.9 alpha; dialogue boxes (0.03,0.03,0.05); text warm amber (0.85,0.74,0.50); health bar red; hurt flash red (0.7,0.05,0.05); poison/dread purple (0.3,0.1,0.4).
- Prompts like "E  Speak to Azorel" bottom centre in amber, quest line top left, hints bottom left.
- Keep text readable at 720p.

## 10. Story art
- Romanian folk ink illustration: black, red and cream, folk costume, embroidery motifs (reference: xantipaillustration). The hunter is drawn the same way on every card. Hand-painted Meshy art is only used if it matches this.
- Narration: Lorena as the warm storyteller (voice "Romania"), fondly mocking the hunter. The hunter has short spoken reactions only, no voiced dialogue.

## 11. Audio
- Romanian folk music in the vein of Surorile Osoianu, not generic medieval. Short grunts and combat reactions for the hunter.

## 12. Before you add anything (checklist)
1. Does it fit sections 2-9 (scale, palette, texture, light)? Name the nearest existing asset and match it.
2. Does it still look right at night, in dusk and in the day lighting?
3. Does it read next to the neighbouring houses and sprites (not too realistic, not too flat)?
4. Add it to this file if it creates a new rule, and note it in HANDOFF.md.
5. Check for black or transparent faces, bad winding, floating props and doors that cannot be reached.

## 13. Reference sheets (the target look, Nano Banana, 2026-11-20)
Pictures in `.ai/reference/`. They are the look to match; build the game's assets toward them.
- `characters.png`: vampire baron, sexton, Joimărița, Magda, Vlad Laurențiu, Radu, Meister Thomas, Old Dumitru, priests, Azorel, villagers (the Cățelul pământului and Azorel keep their current in-game designs where they already exist).
- `creatures.png`: wolf, strigoi, moroi, balaur (three heads; animate as a 2D puppet: body + neck chains + heads), vârcolac, Solomonar, iele, spiriduși, Marțolea.
- `buildings.png`: Saxon and big Saxon house (stone base, half-timber, dormers, steep tile roof), Romanian house with prispa (thatch), barn, cellar tower (round, conical roof) + separate cellar hatch, gate tower, guild tower, clock tower, fortified church, Orthodox church, chapel.
- `fortified_churches.png`: Sighișoara hill church, Viscri, Biertan, Criț, Criș, Saschiz.
- `outdoor_trees_underground.png`: cobbles, meadow, wattle fence, palisades, drystone wall, covered fort wall, trees, cellar, salt cave, crypt.
- `autumn_land_harvest.png`: plots, dry grass, apple and pear trees, orchard and harvest props.
- `props.png`: notice board, well, market stalls, barrels, crates, carts, haystacks, lanterns, torches, braziers, gravestones.
- `ui_design_system.png`: HUD frame with portrait and health bar, dialogue box, quest log book with wax seals and red ribbon, parchment scroll map.
- `story_card_folk_ink.png`: the story-card look: cream paper, black ink, red poppies, folk embroidery border in an arch, the hunter in black fur hat and embroidered shirt.
Rule: these are isometric concept images. Do not paste them into the game as sprites; recreate each asset in the game's own projection (sprites at 64 px for figures, Blender models for buildings, `decor.gd` sprites for props).

## 14. The quality bar: "super well defined" (decided 2026-11-20)
The look the owner wants is the reference sheets' look: hand-drawn pixel art, crisp and unmistakable.
- Every object has a clear silhouette that reads at a glance, a dark 1 px outline, and 3-5 tones per material (no soft gradients, no blur).
- Shapes are drawn, never noisy texture: stone is individual blocks, tiles are rows, timber is separate beams, thatch is layered bundles.
- Limited, consistent palette: dark warm browns and greys, red as the single accent (embroidery, ribbon, wax, poppies), cream for paper and plaster.
- UI is parchment, iron corners and dark wood; story cards are cream, black and red folk ink with an embroidered arch border.
- Anything smooth, blurry, over-realistic or untextured is out of style and gets redone.


## 15. World approach decision (2026-11-20)
Chosen: B, fixed isometric camera with a pixel-art sprite world drawn in the reference-sheet style. The 3D models stay as collision/footprint blueprints until each is replaced by a sprite. Pilot street: Sighișoara.

## 16. The anchor: the painted Sighișoara (decided 2026-12-24)
The owner accepts the CURRENT painted Sighișoara (`sprites/Scenes/sig_city/tiles/`, not the older `sig_city.png`). Every other place is measured against it. Viscri and the cellar as of 2026-12-22 are rejected.
Where sections 2, 4 and 7 describe 3D houses and tiled ground, painted maps replace them place by place; sections 1, 3, 5, 6, 9-14 stay in force.
- **Every surface is drawn.** Grass has blades, paths have stones and ruts, plaster has cracks. A flat colour patch wider than a door is an error.
- **Line:** thin, dark, slightly broken; about 1/25 of the hunter's height. No fat even outlines.
- **Grown, never stamped:** no repeated crate, sack, tree or house; no mirrored symmetry; things overlap and lean.
- **Colour:** muted; strong colour only on facades, cloth and fire.
- **Finish:** no mean-shift or blur on a finished picture. It took a third of the lines out of Viscri.
- **Gate:** run `tools/style_check.py.txt` on every new picture BEFORE building a level on it. Then compare a crop beside the town at the same game scale by eye.
- **UI:** parchment, iron corners, dark wood, from `reference/ui_design_system.png` (section 14 overrides the black and amber panels in section 9). Built, see section 17.
- **The gate only measures drawing.** The rejected cellar passes it (edges 15.4) and still reads as AI: four neat boxes in a row, the same crate and sack in each, mirrored ham racks. Judge the design by eye: would a mason have built this room, and who works in it?
- Pictures from the town are the style reference for prompts; never use an earlier generated level as the reference, the drift adds up.
- This file is append-and-edit only. Sections 1-14 were lost on 2026-11-20 when section 15 overwrote the file; restored 2026-12-24.

## 17. How people talk (decided 2026-12-24, reference: Gothic)
- The hunter speaks. A line that starts with `"> "` is his; a line in brackets is what happens. He is tired, dry and brief; nobody is impressed by him.
- Where somebody has something to explain, the player asks: `Talk.open` (scripts/quests/talk.gd). Everybody with a name gets 3-6 questions; about one talk per place has a choice that changes something later (pay, a gift, what somebody says); answers open new questions.
- One thought per line, usually under 15 words. People answer the question, dodge it, or ask one back. They do not explain what both already know.
- Everybody wants something and talks about that. Thomas: money. Gertrud: clean floors. Mihai: to be believed. The captain: food. Vlad: company.
- Out: lists of three, a clever closing line on every page, proverbs, comparisons in stage directions, everybody being equally witty, quest summaries spoken aloud. A joke comes from what somebody does.
- Read it aloud. If it could be printed on a mug, cut it.
- Done: Sighișoara act I. Every other place still has the old voice.
- UI (section 14) is built: `game_hud.gd` (`parchment`, `slip`, `_draw_dialogue`, `_draw_prompt`), pieces in `sprites/UI/`, fonts Grenze and Grenze Gotisch (OFL).

## 18. The printed interface and the owner's brief (2026-12-25). Overrides every older note on UI
- Scope, in the owner's words: "nu trebuie sa faci tot jocul asa". The woodcut look is for the INTERFACE only: title, menus, dialogue, HUD, maps, journal, bestiary, story cards. The painted towns and pixel characters stay in colour.
- Three inks: paper #ede2cc, ink #1a1618, crimson #961c1e. No gradients, no glow, no stipple. Hatching is parallel.
- Everything is drawn through `scripts/ui/print_page.gd` (sheet, rules, lozenge, rubric, paragraph, block, measure). Engravings come from `tools/print_assets.py.txt` + `tools/engrave.py.txt`, output `sprites/UI/print/`.
- Type: Biertan Textura (from Manufacturing Consent) for the title and for names, capitals in red. Biertan Text (from Almendra) for everything one reads. Both OFL, both with ș ț added.
- Code: Godot 4 only, static typing, signal up / call down, data as `Resource` .tres (bestiary: `data/bestiary/*.tres`, class BestiaryEntry). No stubs. The old `G` autoload is to be taken apart step by step, not grown.
- Writing: real Transylvanian and Saxon folklore, terse voices, subtext. No invented fantasy names, no stock phrases, no "not X but Y".
- Quests: tracking, preparation, clues, knowledge from the bestiary. When a creative choice is the owner's, ask one short question.

## 19. Rebuilding the square of Sighișoara (2026-12-25)
- The owner finds the props, people and ground of the square unpolished. Buildings, walls, towers and trees stay.
- Parasols and cafe tables go (the game is set in 1521). Rules: 2:1 isometric at 30 deg, man 64 px, 2 px outline #1a1410, three tones, sun from upper left, hard shadow to lower right, ground between 35 and 55 % lightness.
- Full plan and prompts: `.ai/prompts/sighisoara_square.md`.

## 20. What Sighișoara looks like (2026-12-26, from the owner's photos in reference_streets/sighisoara)
- The owner: none of the itch.io packs fit Sighișoara. Neither does German half-timbering.
- Long two-storey plastered masonry houses, EAVES to the square, joined in one bent row; huge steep tiled roofs, taller than the wall, with one or two tiny dormers; wide low arched carriage gates; few, unequal windows; thick battered foot. Limewash in faded green, rose, ochre, some blue. Paving: small river stones in shallow curved rows.
- Before any prompt or model of a village, look at its folder in reference_streets first.
- A few roofs have "eyes": low lidded dormers with a dark slit or an oval hole (the green house in 01_piata_cetatii.png has one). Three or four in the whole town, never on every house: the town of eyes is Sibiu. They date from about 1700, a liberty we take for 1521.
