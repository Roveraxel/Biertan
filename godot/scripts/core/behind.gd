## Painted maps: how much of a figure is hidden by the building he stands behind. The see-through cut-out alone left him
## as bright as in the open, so he seemed to stand on the roof; PixelFigure darkens him to a shadow by this much.
class_name Behind

const DARK := Color(0.03, 0.03, 0.07)

## The line a building stands on, at x on the picture: a slanted front has a slanted line (crisp maps), else one height.
static func foot(o: Dictionary, x: float) -> float:
	if not o.has("line"): return o.base
	var l: PackedFloat32Array = o.line
	return l[clampi(int((x - float(o.x0)) / 8.0), 0, l.size() - 1)]

## 0 = in the open, 1 = wholly behind. pos in map units, tall = the figure's height in metres.
static func cover(L: Object, pos: Vector2, tall: float) -> float:
	var list = L.get("_occ"); var sx = L.get("SX"); var sy = L.get("SY")
	if list == null or sx == null or sy == null: return 0.0
	var f := Vector2(pos.x / float(sx), pos.y / float(sy))
	var h := tall / Fx.S / float(sx)   # his height on the picture, in its px
	var most := 0.0
	for o in list:
		if not o.node.visible or not o.get("shade", false): continue
		if o.has("line"):
			if f.x < o.x0 - 20.0 or f.x > o.x1 + 20.0 or f.y - h > (o.rect as Rect2).end.y or f.y < o.top or f.y >= foot(o, f.x): continue
		elif f.y >= o.base + 24.0: continue   # the dog a pace nearer is under the cut-out too
		if not o.has("img"):
			var t: Texture2D = o.tex if o.has("tex") else o.node.material_override.albedo_texture
			var im: Image = ScenePacks.pixels(t.get_meta("path")) if t.has_meta("path") else t.get_image()   # reading back from the graphics card stops an old machine dead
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
## Where several cut-outs lie over him they share it, or together they would hide him completely.
static func alpha(L: Object = null) -> float:
	var f = G.player.fig if is_instance_valid(G.player) else null
	if f == null: return 0.6
	var a := lerpf(0.93, 0.5, clampf(f._behind * 1.2, 0.0, 1.0))
	if L == null: return a
	var list = L.get("_occ"); var sx = L.get("SX"); var sy = L.get("SY")
	if list == null or sx == null or sy == null: return a
	var at := Vector2(G.player.pos.x / float(sx), G.player.pos.y / float(sy) - 18.0)
	var n := 0
	for o in list:
		if o.node.visible and o.has("rect") and (o.rect as Rect2).has_point(at): n += 1
	return a if n < 2 else 1.0 - pow(1.0 - a, 1.0 / n)
