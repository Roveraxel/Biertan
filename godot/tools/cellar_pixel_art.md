The three cellar pictures are true pixel art (48 colours): PixelLab image_to_pixelart_pro on src/c{1,2,3}.png, whole picture in
one go, max_colors 48, seed 1521 ("classic 16-bit top-down RPG dungeon map, small detailed pixels, ... keep the layout exactly").
Raw results: src/pixel{1,2,3}.png. The conversion stretches the picture a little (up to 6% in height); `art` in each level is the
rectangle it covers in the old painting's px, from cv2.findTransformECC. 40 px of the background colour are added all round.
Walk masks and all positions are still in the old painting's px.
