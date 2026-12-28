## The three children come down from the giant behind the hunter, and run to Ilinca in Saschiz.
## Godot --headless --fixed-fps 30 -s tests/children_home.gd
extends "res://tests/fight.gd"
func _far() -> Array:
	return G.level.props.filter(func(p): return p.id.begins_with("kid")).map(func(p): return roundi(p.pos.distance_to(G.player.pos)))
func _go(to: Vector2) -> void:
	for q in G.level.find_path(G.player.pos, to, 26.0, null, 1800.0):
		var left := 60
		while G.player.pos.distance_to(q) > 6.0 and left > 0:
			left -= 1
			G.player.pos = G.player.pos.move_toward(q, 6.5); await physics_frame
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader"); G.instant = true
	await process_frame
	G.state = G.State.PLAY
	for f in ["sx_arrive", "sx_job", "sx_brawl", "sx_carts", "sx_c_tracks", "sx_c_clayhorse", "sx_c_stones"]: G.side_add(f)
	Loader.enter("uriasi")
	for i in 30: await physics_frame
	G.level._on_sat(); G.level.giant.hp = 0.0
	for i in 240: await physics_frame
	print("sitting ", G.level.homecoming, " following ", G.level.coming)
	await _go(G.level.spawn)
	for i in 400: await physics_frame
	print("at the gate: following ", G.level.coming, " how far behind ", _far())
	Loader.enter("saschiz")
	for i in 30: await physics_frame
	print("in Saschiz ", _far())
	G.player.pos = G.level.spots["ilinca"] + Vector2(0, 245)   # up the street, already in sight of her
	for i in 1500: await physics_frame   # they have the whole village to cross
	var near: Array = G.level.props.filter(func(p): return p.id.begins_with("kid")).map(func(p): return roundi(p.pos.distance_to(G.level.spots["ilinca"])))
	var ok: bool = near.size() == 3 and near.max() < 260 and G.level.kids.is_empty()
	print("with Ilinca ", near, " CHILDREN ", "PASS" if ok else "FAIL")
	G.level.quest.talk("ilinca")
	quit()
