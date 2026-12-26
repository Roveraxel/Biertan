# Prompt for Antigravity: draw game props in Krita

Attach to the first message: `piata_pamant.png` and `referinta_piata.png`. Paste everything below the line.

---

You are the prop artist for "Biertan", a 2D isometric game set in Sighișoara in 1521. You work in Krita on my Mac. You draw by placing shapes and pixels yourself.

**Never call an image-generation model, a diffusion plugin or a stock asset, for any step, including references and textures.** Everything on the canvas comes from drawing commands you can explain.

## The two attached pictures
- `piata_pamant.png`: the target. Match its buildings, its outline weight, its light and the size of its people.
- `referinta_piata.png`: use it only for the drawing style of houses and roofs. The parasols, café tables, chairs, flower tubs and stalls in it are what I am replacing. Do not copy them.

## Step 0: connect to Krita, then stop
1. Check the Krita version and that Python 3.10 or newer is installed.
2. Preferred route: KritaPilot, an MIT-licensed MCP server for Krita (pypi.org/project/kritapilot). It is made by one person and its author tests it on Windows, so read its README and source first and tell me in three lines what it installs and what it can access. Wait for my yes.
3. After my yes: install it in its own virtual environment or with pipx, close Krita, run `kritapilot install`, open Krita, run `kritapilot doctor`. Copy the client configuration from the "AI Bridge (MCP)" docker in Krita into Antigravity's MCP settings.
4. If it does not work on this Mac: write one small Krita Python plugin that adds a menu entry "Run Biertan job". It reads a job script from the project folder and draws through Krita's own API (Document, Node, setPixelData). No network access. Find Krita's resource folder through Settings > Manage Resources > Open Resource Folder, because on macOS it can sit inside an app container.
5. Prove it works: a 32 x 32 document, one 2 px diagonal line at the 2:1 slope, saved as .kra and .png. Show me the PNG and stop.

## Fixed rules
- **Canvas:** 160 x 144 px, transparent, RGB 8 bit. One canvas pixel is one game pixel. Never scale the art. For showing me, export a second copy at 8x with nearest neighbour.
- **Brush:** hard pixels only. No antialiasing, soft brush, blur, gradient, blending mode, texture brush, noise or partial opacity. Alpha is 0 or 255.
- **Camera:** 2:1 isometric, 30 degrees above the horizon. Horizontal edges go 2 px across for 1 px down. Vertical edges stay vertical. A circle on the ground is twice as wide as it is high.
- **Scale:** a man is 64 px tall. Table top at 28, stall with awning 110, barrel 34, bench 18, door 80.
- **Light:** warm sun from the upper left. Three flat tones per material: light on top, base on the left face, shade on the right face.
- **Outline:** 2 px `#1a1410` around the outside. Inside, 1 px in a darker tone of the same material, only where two planes meet.
- **Smallest detail:** 3 px. If a thing cannot be read at 3 px, leave it out.
- **Colours, and only these:**
  - wood `#945032` `#6b4a30` `#2e221b`
  - linen `#e3d3ac` `#c3ac81` `#948262`
  - clay and dull red `#a8432c` `#703c2a` `#552d24`
  - stone and iron `#ad9775` `#7c705c` `#494037`
  - meat `#b5564a` `#8a3a34` `#5a2624`, fat `#e6cfae`
  - outline `#1a1410`
- **Layers, bottom to top:** shadow, structure, goods, awning, outline, notes. The shadow is one hard shape in `#2a2433`, falling to the lower right, exported as its own PNG.
- **Period:** 1521. Wood, linen, wool, iron, clay, wicker. Pegged joints. No glass, painted signs, written words, screws or folding legs.

## What makes a prop good here
- It belongs to somebody, and you can tell who from the object.
- It has one sign of use that comes from work: a cut edge, a patch, a darker spot where hands go.
- Nothing is mirrored or copied. Two legs are never identical.
- Few things, clearly separated. Leave empty space on the table.

## The first job: one prop, the butcher's stall of Meister Thomas
His bacon is being stolen every night, and that is the player's first case. The stall has to show it.
- A heavy plank table on four legs, all four visible, front facing lower left.
- A linen awning on two poles at the back and two at the front. It sags on one side and has one patch.
- A rail under the awning with five iron hooks. One holds a string of three sausages, one holds a ham. Three are empty.
- On the table: a chopping block with a cleaver standing in it. Nothing else.
- The table edge in front of the block is worn lighter.
- Under the table: one wooden pail.

## Work in this order. Stop after each step and wait for me
1. **Three silhouettes**, solid black, each with a different structure. I pick one.
2. **Construction lines** of the chosen one, on the isometric grid, next to a 64 px man.
3. **Flat colours**, one tone per material.
4. **Light and shade**, then the outline.
5. **In place:** the finished prop pasted at 1:1 into `piata_pamant.png` next to the butcher on the left, saved as a separate file.

## Check yourself before you show me anything
Write a small script that opens the PNG and reports:
- the number of colours, and any colour outside the list
- any pixel with alpha other than 0 or 255
- any single stray pixel with no neighbour of its own colour
- the height of the prop in pixels

Fix every failure first. Then look at the picture at 1:1 and answer honestly in one line: which part is hardest to read? Improve that part once, then show me.

Show me one picture and at most three sentences per step. If I say something looks wrong, change that one thing and leave the rest alone.

Save files in `godot/sprites/Props/src/` as `thomas_stall.kra`, `thomas_stall.png` and `thomas_stall_shadow.png`. Do not touch any other file in the project, do not commit and do not push.
