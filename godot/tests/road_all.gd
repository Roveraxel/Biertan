## godot --headless --fixed-fps 60 -s tests/road_all.gd   — every road: the fight is won for real, then E on whoever is there, down to the last question
extends "res://tests/fight.gd"
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader")
	G.instant = true
	await process_frame
	for r in ["sighisoara_viscri", "crit_saschiz", "sapartoc_apold", "apold_cris"]:
		G.state = G.State.PLAY; G.side.clear()
		var rs: GDScript = load("res://scripts/levels/road_stretch.gd"); rs.set("route_key", r); rs.set("next_dest", r.get_slice("_", 1))
		Loader.enter("road_stretch")
		for i in 60:
			await physics_frame
			while G.state == G.State.DIALOGUE: G.advance_dialogue()
		for e in load("res://scripts/actors/enemy.gd").all.duplicate(): e.hurt(9999.0, Vector2.RIGHT)
		for i in 260: await physics_frame
		for q in G.level.props.duplicate():
			if not is_instance_valid(q): continue
			if q.kind != "npc" or q.id == "azorel": continue
			G.player.pos = q.pos + Vector2(-50, 30)
			for i in 4: await physics_frame
			var near = load("res://scripts/actors/interact.gd").nearest(G.player.pos)
			var offered: String = near.id if near else "nothing"; var who: String = q.id
			if near: near.interact()
			var n := 0
			while G.state == G.State.DIALOGUE and n < 90: n += 1; G.dlg_sel = 0; G.advance_dialogue()
			print("ROAD %s: %s, E offers %s, %d lines" % [r, who, offered, n])
	quit()
