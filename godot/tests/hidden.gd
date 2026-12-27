## godot --headless -s tests/hidden.gd [-- level flags,]   — everybody one can talk to who stands behind (or in) something of the painted picture
extends "res://tests/fight.gd"
const ALL := ["sighisoara", "viscri", "crit", "saschiz", "sapartoc", "apold", "cris", "malancrav", "richisvillage", "biertanfort", "stana", "road_stretch", "uriasi", "ieleridge", "crisforest", "critforest", "richisforest", "forest", "vineyard", "gorge", "cellar3", "hillchurch"]
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader")
	G.instant = true
	await process_frame
	G.state = G.State.PLAY
	var a := OS.get_cmdline_user_args()
	if a.size() > 1: for f in a[1].split(","): G.side_add(f)
	for where: String in (ALL if a.is_empty() else [a[0]]):
		Loader.enter(where)
		for i in 5: await physics_frame
		var L = G.level
		if not "_occ" in L: continue
		for q in L.props:
			if q.kind != "npc": continue
			var x: float = q.pos.x / L.SX; var y: float = q.pos.y / L.SY
			for o in L._occ:
				if not o.has("tex") or o.tex == null: continue
				var r: Rect2 = o.rect
				if x + 20 < r.position.x or x - 20 > r.end.x or y < r.position.y or y - 95 > r.end.y: continue
				var foot: float = o.line[clampi(int((x - r.position.x) / 8.0), 0, o.line.size() - 1)]
				if foot < y - 12.0: continue   # the depth pull lets a near miss through as well
				var img: Image = o.tex.get_image()
				if img.is_compressed(): img.decompress()
				var n := 0; var hit := 0
				for yy in range(int(y) - 90, int(y), 4):
					for xx in range(int(x) - 18, int(x) + 18, 4):
						n += 1
						var p := Vector2i(xx - int(r.position.x), yy - int(r.position.y))
						if Rect2i(Vector2i.ZERO, img.get_size()).has_point(p) and img.get_pixelv(p).a > 0.5: hit += 1
				if hit * 100 / n > 12: print("HIDDEN %s %s px %d,%d: %d%% behind foot %d of %s" % [where, q.id, x, y, hit * 100 / n, foot, r])
	quit()
