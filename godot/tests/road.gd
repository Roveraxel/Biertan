## Builds the road for each of its six routes and uses everything on it. godot --headless -s tests/road.gd
extends SceneTree
func _initialize() -> void: _go()
func _go() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	for i in 10: await process_frame
	var g := root.get_node("G"); var ld := root.get_node("Loader")
	var rs: GDScript = load("res://scripts/levels/road_stretch.gd")
	g.set("instant", true)
	for r: String in ["sighisoara_viscri", "viscri_crit", "crit_saschiz", "saschiz_sapartoc", "sapartoc_apold", "apold_cris"]:
		rs.set("route_key", r); rs.set("next_dest", r.get_slice("_", 1))
		ld.call("unload")
		await ld.call("enter", "road_stretch", null, true)
		g.set("state", 1 if false else g.get("state"))
		for i in 30: await process_frame
		var lv = g.get("level")
		var names := []
		for p in lv.props.duplicate():
			names.append(p.id)
			if p.id != "continue" and is_instance_valid(p):
				lv.use(p)
				for k in 20:
					await process_frame
					g.call("end_dialogue") if g.has_method("end_dialogue") else null
		print("ROUTE ", r, " ", names, " | ", lv.objective(), " | foes ", lv.hostile)
	quit()
