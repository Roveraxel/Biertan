## godot --headless --fixed-fps 60 -s tests/mute.gd   — presses E on everybody in every place (at the start of its chapter, and on every road), names whoever stays silent
extends "res://tests/fight.gd"
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader")
	G.instant = true
	await process_frame
	var jobs := []
	for w in ["stana", "sighisoara", "viscri", "crit", "saschiz", "sapartoc", "apold", "cris", "malancrav", "richisvillage", "biertanfort", "gorge", "vineyard", "forest", "tunnel", "critforest", "crisforest", "richisforest", "ieleridge", "uriasi", "hillchurch", "draculhouse", "sacristy", "crypt", "malcrypt"]: jobs.append([w, ""])
	for r in ["sighisoara_viscri", "viscri_crit", "crit_saschiz", "saschiz_sapartoc", "sapartoc_apold", "apold_cris"]: jobs.append(["road_stretch", r])
	for j in jobs:
		for done in ([""] if j[1] == "" else ["", "rs_enc_" + j[1]]):
			G.state = G.State.PLAY; G.side.clear()
			for c in G.CHAPTERS: if c.level == j[0]: for f in c.flags: G.side_add(f)
			if done != "": G.side_add(done)
			if j[1] != "":
				var rs: GDScript = load("res://scripts/levels/road_stretch.gd"); rs.set("route_key", j[1]); rs.set("next_dest", j[1].get_slice("_", 1))
			Loader.enter(j[0])
			for i in 60:
				await physics_frame
				while G.state == G.State.DIALOGUE: G.advance_dialogue()
			for e in load("res://scripts/actors/enemy.gd").all.duplicate(): e.free()
			var ids := []
			for q in G.level.props: if q.kind == "npc": ids.append(q.id)
			for id in ids:
				if id == "azorel": continue
				var q = G.level.prop_by_id(id) if is_instance_valid(G.level) else null
				if q == null: continue
				G.state = G.State.PLAY
				load("res://scripts/core/events.gd").prop_used(q)
				if G.state == G.State.PLAY and not G.transitioning: print("MUTE %s %s %s: %s" % [j[0], j[1], done, id])
				var n := 0
				while G.state == G.State.DIALOGUE and n < 60: G.advance_dialogue(); n += 1
				if G.current != j[0]: break
	print("MUTE CHECK DONE")
	quit()
