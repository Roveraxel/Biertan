## Painted maps: how much of a figure is hidden by the building he stands behind. The see-through cut-out alone left him
## as bright as in the open, so he seemed to stand on the roof; PixelFigure darkens him to a shadow by this much.
class_name Behind

const DARK := Color(0.03, 0.03, 0.07)

## 0 = in the open, 1 = wholly behind. pos in map units, tall = the figure's height in metres.
static func cover(L: Object, pos: Vector2, tall: float) -> float:
	var list = L.get("_occ"); var sx = L.get("SX"); var sy = L.get("SY")
	if list == null or sx == null or sy == null: return 0.0
	var f := Vector2(pos.x / float(sx), pos.y / float(sy))
	var h := tall / Fx.S / float(sx)   # his height on the picture, in its px
	var most := 0.0
	for o in list:
		if not o.node.visible or not o.get("shade", false) or f.y >= o.base + 24.0: continue   # the dog a pace nearer is under the cut-out too
		if not o.has("img"):
			var im: Image = (o.node.material_override.albedo_texture as Texture2D).get_image()
			if im.is_compressed(): im.decompress()
			im.clear_mipmaps()
			im.resize(maxi(1, im.get_width() / 4), maxi(1, im.get_height() / 4), Image.INTERPOLATE_NEAREST)
			o["img"] = im
		var img: Image = o.img
		var r: Rect2 = o.rect
		var hit := 0; var n := 0
		for k in [0.04, 0.2, 0.36, 0.52, 0.68, 0.84]:
			for s in [-0.14, 0.0, 0.14]:
				n += 1
				var q: Vector2 = (f + Vector2(h * s, -h * k) - r.position) / r.size
				if q.x < 0.0 or q.y < 0.0 or q.x >= 1.0 or q.y >= 1.0: continue
				if img.get_pixel(int(q.x * img.get_width()), int(q.y * img.get_height())).a > 0.5: hit += 1
		most = maxf(most, hit / float(n))
	return most

## How solid the building is over him: legs passing behind a ridge vanish, a hunter wholly behind shows as a shadow.
static func alpha() -> float:
	var f = G.player.fig if is_instance_valid(G.player) else null
	return lerpf(0.93, 0.5, clampf(f._behind * 1.2, 0.0, 1.0)) if f else 0.6
