## godot --headless --fixed-fps 60 -s tests/road_vlad.gd   — the road to Viscri: Vlad stops, the pedlar speaks, before and after the wolves
extends "res://tests/fight.gd"
func _say(what: String) -> void:
	for i in 40: await physics_frame
	var n := 0
	while G.state == G.State.DIALOGUE and n < 30:
		print(what, " | ", G.dlg_name if "dlg_name" in G else "", " | ", Hud_line()); n += 1; G.advance_dialogue()
		for i in 12: await physics_frame
	if n == 0: print(what, " | NOTHING, state ", G.state)
func Hud_line() -> String:
	for k in ["dlg", "dialogue", "dlg_lines", "lines"]:
		if k in G: return str(G.get(k)).left(200)
	return "?"
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader")
	G.instant = true
	await process_frame
	G.state = G.State.PLAY
	var rs: GDScript = load("res://scripts/levels/road_stretch.gd"); rs.set("route_key", "sighisoara_viscri"); rs.set("next_dest", "viscri")
	Loader.enter("road_stretch")
	await _say("arrive")
	var L = G.level
	for id in ["cartvlad", "pedlar"]:
		var q = L.prop_by_id(id); G.player.pos = q.pos + Vector2(20, 40)
		for i in 5: await physics_frame
		await _say("walks up to " + id)
		var near = load("res://scripts/actors/interact.gd").nearest(G.player.pos); print("E offers: ", near.id if near else "none")
		if near: near.interact()
		await _say("E on " + id)
	for e in load("res://scripts/actors/enemy.gd").all.duplicate(): e.hurt(9999, Vector2.ZERO) if e.has_method("hurt") else e.free()
	for i in 90: await physics_frame
	print("hostile ", L.hostile)
	for id in ["cartvlad", "pedlar"]:
		var q = L.prop_by_id(id); G.player.pos = q.pos + Vector2(20, 40)
		for i in 5: await physics_frame
		var near = load("res://scripts/actors/interact.gd").nearest(G.player.pos); if near: near.interact()
		await _say("after, E on " + id)
	quit()
