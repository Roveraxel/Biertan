## godot --headless --fixed-fps 60 -s tests/door_probe.gd -- level prop dx dy   — sets the hunter down dx,dy from a prop, walks him straight at it, says how near he gets
extends "res://tests/fight.gd"
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader")
	G.instant = true
	await process_frame
	G.state = G.State.PLAY
	var a := OS.get_cmdline_user_args()
	for f in ["rc_iele", "bt_fled", "tn_done"]: G.side_add(f)
	Loader.enter(a[0])
	for i in 20: await physics_frame
	for e in load("res://scripts/actors/enemy.gd").all.duplicate(): e.free()
	var L = G.level; var p = G.player; var to: Vector2 = L.prop_by_id(a[1]).pos
	p.pos = to + Vector2(float(a[2]), float(a[3]))
	var best := 1e9
	for f in 400:
		await physics_frame
		if G.state == G.State.DIALOGUE: G.advance_dialogue(); continue
		_keys((to - p.pos).normalized()); best = minf(best, p.pos.distance_to(to))
	print("PROBE %s from %s,%s: nearest %.0f, offered: %s" % [a[1], a[2], a[3], best, G.near.id if "near" in G and G.near else "?"])
	quit()
