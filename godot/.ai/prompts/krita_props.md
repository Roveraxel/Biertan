Draw one object in Krita: the market stall of a butcher in Sighișoara, year 1521. Draw it yourself with shapes and pixels. Use no image generator.

Two pictures are attached:
- `referinta_krita.png` is the style reference and the square where the stall will stand. Take from it: the heavy dark outline of the houses and the well, the flat colour areas with a hard edge between light and shade, the warm sun from the left, the shadow falling to the right like the one under the tree. The well at the upper left is the closest model for wood and stone at this size.
- `schita_taraba.png` is the construction of the stall, with the coordinates on it. It fixes size, angle and position. Its colours are plain on purpose; the finish comes from the reference.

Coordinates below are x,y in pixels, from the top left corner.

## Most important: it must not look like AI slop
It has to look like one person drew it slowly and knew what each part is for. These are the signs of slop. If you see one, redraw that part:
- **Melted parts.** Legs, hooks or sausages that run into each other or into the shadow. Every part has its own closed shape and a clear gap or line next to it.
- **Things that do not hold.** A hook that touches no rail, cloth that rests on nothing, a leg that misses the ground. Follow each part with your eye: it must be carried by another part.
- **Detail as noise.** Specks, scratches, grain and random dots that fill space. Every mark has a cause you can name: knife, hand, rain, weight.
- **Everything equally loud.** The three empty hooks and the ham are what the eye should find first. The awning and the legs stay quiet, with large plain areas.
- **Too even.** Equal spacing, mirrored halves, identical planks, perfectly straight cloth. Vary widths and gaps by 1 to 3 px, on purpose.
- **Too shiny.** White highlights, glow, soft shading, saturated red. Wood is dull, linen is dirty, iron is dark.
- **Decoration.** Extra ropes, flowers, baskets, carved ornaments, cute patches. If the butcher does not need it for work, it is not there.

When in doubt, draw fewer things and draw them larger.

## Canvas and pen
- 160 x 176 px, transparent. Draw at real size, view at 600 %. Never scale the drawing.
- Pixel brush, 1 px, hard. Every pixel is fully opaque or fully empty.
- Slanted edges climb 1 px for every 2 px across. Posts are perfectly vertical.
- Flat areas of colour, three tones per material: light on top, middle on the side facing left, dark on the side facing right. The sun is at the upper left.

## Colours
- wood: `#945032` light, `#6b4a30` middle, `#2e221b` dark
- linen: `#e3d3ac` light, `#c3ac81` middle, `#948262` dark
- iron: `#ad9775` light, `#7c705c` middle, `#494037` dark
- meat: `#b5564a` light, `#8a3a34` middle, `#5a2624` dark, fat `#e6cfae`
- outline: `#1a1410`
- shadow on the ground: `#2a2433`

## Draw from back to front, one layer each

1. **Shadow.** One shape with a hard edge: 24,118 / 96,154 / 124,160 / 156,144 / 84,108 / 56,102.

2. **Back posts.** 5 px wide. Left one from 54,14 down to 54,102. Right one from 126,50 down to 126,138. The right-hand 2 px are dark. Make one post slightly crooked in the middle, by 1 px.

3. **Pail under the table.** Opening is an oval 14 x 6 centred at 62,109, dark inside. Sides narrow to 10 px at 62,121. One iron hoop, 1 px, at two thirds of its height.

4. **Table.** Top face: 24,90 / 96,126 / 128,110 / 56,74, light wood. Front edge 5 px high below 24,90 to 96,126, middle tone. Right edge 5 px high below 96,126 to 128,110, dark.
   - Three planks run along the long side. Separate them with two 1 px lines in the middle tone, at unequal widths.
   - One plank is 3 px shorter at the right end.
   - The front edge is worn pale from 58,108 to 80,119. Break this pale strip in two places.

5. **Chopping block.** A round log standing on the table. Top is an oval 20 x 10 centred at 78,92, linen middle tone. Sides go down 9 px. The right quarter is dark. Three short cuts, 3 to 5 px, on the top.

6. **Cleaver.** Stuck in the block. Blade is a leaning rectangle: 76,82 / 86,87 / 86,94 / 76,89, light iron, with a 1 px dark lower edge. Handle 6 px long to the upper left, dark wood.

7. **Front posts.** 5 px wide. Left one from 24,38 to 24,118. Right one from 94,74 to 94,154. The right-hand 2 px are dark. On the right post, a darker patch 8 px high at hand height, around y 105.

8. **Rail and hooks.** Iron rail 2 px thick from 26,57 to 94,91. Five hooks, 5 px long, at x 34, 46, 58, 70 and 84. Bend the hook at x 70 the other way.
   - Hook 1: three sausages in a string, each about 7 x 6 px, not in a straight line.
   - Hook 2: one ham, 12 x 14 px, narrow at the top, with a pale spot of fat on its left side.
   - Hooks 3, 4 and 5 stay empty. His bacon was stolen. Leave clear space around them.

9. **Awning.** Top face: 56,12 / 128,48 / 88,76 / 16,40, light linen.
   - The long front border hangs 8 px, middle tone. Its lower edge sags 2 px in the middle and has one small tear, 3 px wide.
   - The right border hangs 5 to 8 px, dark tone.
   - One square patch at 76,54, middle tone, with four single stitches in the dark tone.
   - One long fold across the cloth, a 2 px band in the middle tone, from the back left post towards the front border.

10. **Outline.** 2 px `#1a1410` around the whole stall. Where two parts of the same material meet inside, use a 1 px line in that material's dark tone. No black lines inside the cloth.

## While drawing
- Nothing smaller than 3 px, except hooks, cuts and stitches.
- No two posts, planks or sausages are the same.
- No gradients, blur, noise, dithering, glow, highlights in white, or wood grain drawn as many thin lines.
- Add nothing that is not listed: no baskets, signs, flowers, cloth on the table or extra goods.
- After step 4 and again after step 9, look at it at 100 %. Table, legs, block, ham and the three empty hooks must be recognisable at a glance. If one is not, make it simpler and larger, and take something away next to it.

## Before you show it
Go through the list of slop signs once more, part by part. Name the weakest part of the drawing in one sentence, redraw it, and only then show me.

Show me the stall after step 4, after step 9 and after step 10.
