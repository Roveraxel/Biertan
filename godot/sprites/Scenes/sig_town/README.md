# sig_town: Sighisoara citadel map

Source: Astra render (src/astra_full_1672x941.png), converted to pixel art by PixelLab create_image_pro,
one call per quarter (688x384 each), reference = the Astra quarter in src/astra_<q>.png,
style image = painted square (sig_square.png).

Segments (edit or regenerate one without touching the others):
- sig_town_tl.png  top-left,     placed at (0,0)
- sig_town_tr.png  top-right,    placed at (688,0)
- sig_town_bl.png  bottom-left,  placed at (0,384)
- sig_town_br.png  bottom-right, placed at (688,384)
- sig_town_full.png  all four joined, 1376x768

Regenerate one segment: create_image_pro 688x384, reference_images = src/astra_<q>.png, same style image, same prompt
("<quarter> of a medieval Saxon walled town ... follow the reference exactly").
Rejoin: paste the four PNGs at the offsets above.

Seam repair (2026-12-18): the joins at x=688 and y=384 were repaired with PixelLab inpaint (bands 80 px wide), so the four
segment PNGs already contain the repaired seams. If you regenerate one quarter, repair the joins on its edges the same way.
