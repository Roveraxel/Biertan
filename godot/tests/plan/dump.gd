## godot --headless -s tests/plan/dump.gd -- <level> <out.json> : writes the built level's roads, houses, walls and
## props as JSON, for tests/plan/plan.py to draw a top-down plan (audit 2026-12-17: camera shots hide layout).
extends SceneTree
func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	_run()
func _v(p: Vector2) -> Array: return [snappedf(p.x, 1), snappedf(p.y, 1)]
func _run() -> void:
	var G = root.get_node("G"); var Loader = root.get_node("Loader")
	var args := OS.get_cmdline_user_args()
	G.instant = true
	await process_frame
	G.state = G.State.PLAY
	Loader.enter(args[0])
	for i in 20: await process_frame
	var L = G.level
	var out := {"size": _v(L.size), "spawn": _v(L.spawn), "roads": [], "blocks": [], "curtains": [], "props": [], "trees": [], "decors": []}
	for r in L.roads: out.roads.append({"w": r.width, "pts": r.pts.map(func(p): return _v(p))})
	for b in L.blocks: out.blocks.append({"c": _v(b.c), "size": _v(b.size), "angle": b.angle, "style": b.style})
	for c in L.curtains: out.curtains.append(c.pts.map(func(p): return _v(p)))
	for p in L.props: if is_instance_valid(p): out.props.append({"id": p.id, "kind": p.kind, "p": _v(p.pos)})
	for t in L.trees: out.trees.append(_v(t.p))
	for d in L.decors: if is_instance_valid(d): out.decors.append({"s": d.sprite_name, "p": _v(d.pos)})
	FileAccess.open(args[1], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
