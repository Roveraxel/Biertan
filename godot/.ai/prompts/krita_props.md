Draw one object in Krita: the market stall of a butcher in Sighișoara, year 1521. Draw it yourself with shapes and pixels. Use no image generator.

Three pictures are attached:
- `referinta_krita.png` is the style reference and the square where the stall will stand. Take from it: the flat colour areas with a hard edge between light and shade, the warm sun from the left, the shadow falling to the right like the one under the tree. The well at the upper left is the closest model for wood and stone at this size.
- `personaje_biertan.png` shows the people of the game, enlarged 5 times. The stall must look drawn by the same hand: same pixel size, same black outline, same dark reds and browns. Meister Thomas, the owner of the stall, is the second from the left.
- `schita_taraba.png` is the construction of the stall, with the coordinates on it. It fixes size, angle and position. It already uses the colours of the characters. The shading and the signs of use are your work.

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

## Match the characters
Where the square and the characters differ, follow the characters. How they are drawn:
- One pixel of the sprite is one pixel of the game. A grown man is 60 to 62 px tall.
- The outline is 1 px, nearly black, closed all the way round. Black also fills the deepest gaps, such as under an arm or behind a belt.
- Each material has four tones with clear steps between them. The tones sit in small solid groups of 2 to 6 px, laid along the form. No dithering.
- The darkest brown leans towards purple. Cloth is grey and dull. Red is dark, and there is little of it.
- Light is warm and comes from above, slightly from the left. The brightest tone is a thin edge on top, never a white spot.
- Signs of wear are small and have a cause: blood on the butcher's apron, a patch on the boy's knee, dirt at a hem.

The stall is larger than a man, so give it larger plain areas than a costume has. It must stay quieter than Thomas when he stands beside it.

## Canvas and pen
- 160 x 176 px, transparent. Draw at real size, view at 600 %. Never scale the drawing.
- Pixel brush, 1 px, hard. Every pixel is fully opaque or fully empty.
- Slanted edges climb 1 px for every 2 px across. Posts are vertical.

## Colours, taken from the characters
From dark to light. Use only these:
- wood and leather: `#2e1420` `#623221` `#845130` `#b6724a`
- linen: `#7c7870` `#a19988` `#bab39d` `#e6e3d2`
- iron: `#32313e` `#51585f` `#787c7b` `#8d9997`
- meat: `#51191f` `#7f1f22` `#9c5532`, fat `#e7ac84`
- outline and deepest gaps: `#000002`
- shadow on the ground: `#2a2433`

The darkest tone goes on the sides facing right, the second on the sides facing left, the third on top. The lightest is only for upper edges and worn places.

## Draw from back to front, one layer each

1. **Shadow.** One shape with a hard edge: 24,118 / 96,154 / 124,160 / 156,144 / 84,108 / 56,102.

2. **Back posts.** 5 px wide. Left one from 54,14 down to 54,102. Right one from 126,50 down to 126,138. The right-hand 2 px are the darkest brown. Make one post slightly crooked in the middle, by 1 px.

3. **Pail under the table.** Opening is an oval 14 x 6 centred at 62,109, dark inside. Sides narrow to 10 px at 62,121. One iron hoop, 1 px, at two thirds of its height.

4. **Table.** Top face: 24,90 / 96,126 / 128,110 / 56,74, third tone of wood. Front edge 5 px high below 24,90 to 96,126, second tone. Right edge 5 px high below 96,126 to 128,110, dark.
   - Three planks run along the long side. Separate them with two 1 px lines in the second tone, at unequal widths.
   - One plank is 3 px shorter at the right end.
   - The front edge is worn to the lightest wood tone from 58,108 to 80,119. Break this pale strip in two places.

5. **Chopping block.** A round log standing on the table. Top is an oval 20 x 10 centred at 78,92, second tone of linen. Sides go down 9 px. The right quarter is dark. Three short cuts, 3 to 5 px, on the top.

6. **No cleaver.** Thomas carries it at his belt. On the block there is one old dark stain, `#51191f`, 5 x 2 px.

7. **Front posts.** 5 px wide. Left one from 24,38 to 24,118. Right one from 94,74 to 94,154. The right-hand 2 px are dark. On the right post, a darker patch 8 px high at hand height, around y 105.

8. **Rail and hooks.** Iron rail 2 px thick from 26,57 to 94,91. Five hooks, 5 px long, at x 34, 46, 58, 70 and 84. Bend the hook at x 70 the other way.
   - Hook 1: three sausages in a string, each about 7 x 6 px, not in a straight line.
   - Hook 2: one ham, 12 x 14 px, narrow at the top, with a pale spot of fat on its left side.
   - Hooks 3, 4 and 5 stay empty. His bacon was stolen. Leave clear space around them. Draw them in the lightest iron with 1 px of `#000002` on the right, so that they stand out against the wood behind.

9. **Awning.** Top face: 56,12 / 128,48 / 88,76 / 16,40, third tone of linen, with a 1 px edge in the lightest tone along the two back sides.
   - The long front border hangs 8 px, second tone. Its lower edge sags 2 px in the middle and has one small tear, 3 px wide.
   - The right border hangs 5 to 8 px, darkest tone.
   - One square patch at 76,54, second tone, with four single stitches in the darkest tone.
   - One long fold across the cloth, a 2 px band in the second tone, from the back left post towards the front border.

10. **Outline.** 1 px `#000002` around the whole stall, as on the characters. Add a second pixel only along the bottom and the right side, so that it also holds against the heavier lines of the houses. Where two parts of the same material meet inside, use a 1 px line in that material's dark tone. No black lines inside the cloth.

## While drawing
- No group of pixels smaller than 2 x 2, except hooks, cuts and stitches.
- No two posts, planks or sausages are the same.
- No gradients, blur, noise, dithering, glow, highlights in white, or wood grain drawn as many thin lines.
- Add nothing that is not listed: no baskets, signs, flowers, cloth on the table or extra goods.
- After step 4 and again after step 9, look at it at 100 %. Table, legs, block, ham and the three empty hooks must be recognisable at a glance. If one is not, make it simpler and larger, and take something away next to it.

## Before you show it
Go through the list of slop signs once more, part by part. Name the weakest part of the drawing in one sentence, redraw it, and only then show me.

Show me the stall after step 4, after step 9 and after step 10. The last time, put Thomas next to it at the same pixel size, feet at the same height as the front post, and look at both together: if the stall catches the eye before he does, make it plainer.
