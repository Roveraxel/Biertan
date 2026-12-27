## godot --headless --fixed-fps 60 -s tests/walk_town.gd -- [level] [part parts]   — walks Sighișoara (or viscri, draculhouse, ...) on foot, with the movement keys, to every
## prop, exit and named spot, and prints the ones he cannot get to. The story bot jumps from place to place; this one does not.
extends "res://tests/fight.gd"
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader")
	G.instant = true
	await process_frame
	G.state = G.State.PLAY
	var where := "sighisoara" if OS.get_cmdline_user_args().is_empty() else OS.get_cmdline_user_args()[0]
	G.side_add("sig_cellar"); G.side_add("vis_crypt"); G.side_add("cr_roses"); G.side_add("sx_giant")   # no spiriduși in the cellars: they would stop him
	for f in ["rc_iele", "bt_fled", "tn_done"]: G.side_add(f)   # nor anybody waiting for a fight
	Loader.enter(where)
	for i in 5: await physics_frame
	var L = G.level; var p = G.player
	for c in L.get_children():
		if c is Area3D: c.monitoring = false   # stay in town
	for e in load("res://scripts/actors/enemy.gd").all.duplicate(): e.free()
	for q in L.props:
		if q.kind == "npc": q.set_solid(false)   # a player walks round people; this walker only knows the ground
	var W := {"mask": L.mask if "mask" in L else L.MASK, "painting": "town", "CELL": float(L.CELL), "SX": float(L.SX), "SY": float(L.SY)}
	_grid(W)
	var m: float = p.global_position.x / p.pos.x   # metres to a unit
	for b in L.find_children("*", "StaticBody3D", true, false):   # barrels, braziers, carts: he walks round them like a player
		for s in b.get_children():
			if not (s is CollisionShape3D and s.shape is CylinderShape3D) or s.disabled: continue
			var r: float = s.shape.radius / m + 17.0
			var at := Vector2(s.global_position.x, s.global_position.z) / m
			var a := _cell(W, at - Vector2(r, r)); var z := _cell(W, at + Vector2(r, r))
			for y in range(a.y, z.y + 1):
				for x in range(a.x, z.x + 1):
					var q := Vector2((x + 0.5) * W.CELL * W.SX, (y + 0.5) * W.CELL * W.SY)
					if grid.is_in_boundsv(Vector2i(x, y)) and q.distance_to(at) < r: grid.set_point_solid(Vector2i(x, y))
	var before := {}   # every cell a hunter fits on, joined up or not
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			if not grid.is_point_solid(Vector2i(x, y)): before[Vector2i(x, y)] = true
	_flood(_cell(W, p.pos))
	var cut := 0
	for c in before:
		if grid.is_point_solid(c):
			cut += 1
			if cut % 12 == 1: print("CUT OFF near px %d,%d" % [c.x * W.CELL, c.y * W.CELL])
	print("ground: %d cells, %d of them cut off" % [before.size(), cut])
	var goals := []
	for n in get_nodes_in_group("interact"): goals.append([n.id if "id" in n else str(n), n.pos])
	for k in L.spots:
		if L.spots[k] is Vector2: goals.append(["spot " + k, L.spots[k]])
	# and a scatter over every street
	var i0 := 0
	var gap := 30 if grid.region.size.x > 700 else 14
	for y in range(4, grid.region.size.y, gap):
		for x in range(4, grid.region.size.x, gap):
			if not grid.is_point_solid(Vector2i(x, y)): goals.append(["street", Vector2((x + 0.5) * W.CELL * W.SX, (y + 0.5) * W.CELL * W.SY)]); i0 += 1
	var bad := 0
	var part := OS.get_cmdline_user_args().slice(1)   # "0 2" = the first half, for two runs side by side
	var from: Vector2 = p.pos; var tour := []   # always on to the nearest one left
	while not goals.is_empty():
		var n := 0
		for k in goals.size():
			if from.distance_squared_to(goals[k][1]) < from.distance_squared_to(goals[n][1]): n = k
		from = goals[n][1]; tour.append(goals.pop_at(n))
	goals = tour
	if part.size() == 2: goals = goals.slice(goals.size() * int(part[0]) / int(part[1]), goals.size() * (int(part[0]) + 1) / int(part[1]))
	print("to walk: ", goals.size())
	for g in goals:
		var to := _cell(W, g[1]); var still := 0; var path := PackedVector2Array(); var last := Vector2.ZERO; var ok := false
		for f in 6000:
			await physics_frame
			if G.current != where: print("left town on the way to ", g); quit(); return
			if G.state == G.State.DIALOGUE: G.advance_dialogue(); continue
			var here := _cell(W, p.pos)
			var close := 0
			for k in mini(12, path.size()):
				if here.distance_squared_to(Vector2i(path[k])) <= here.distance_squared_to(Vector2i(path[close])): close = k
			path = path.slice(close)
			if path.is_empty() or still > 20 or here.distance_to(Vector2i(path[0])) > 6.0:   # finding a way is the slow part: only when needed
				path = grid.get_point_path(here, to)
			if path.size() <= (6 if gap == 30 else 3): ok = true; break
			var q: Vector2 = path[mini(3, path.size() - 1)]
			_keys((Vector2((q.x + 0.5) * W.CELL * W.SX, (q.y + 0.5) * W.CELL * W.SY) - p.pos).normalized())
			still = still + 1 if p.pos.distance_to(last) < 0.3 else 0
			last = p.pos
			if still > 90: break
		if not ok:
			bad += 1
			print("CANNOT REACH %s px %d,%d: stopped at px %d,%d" % [g[0], g[1].x / W.SX, g[1].y / W.SY, p.pos.x / W.SX, p.pos.y / W.SY])
			p.pos = L.spawn
	print("WALK: %d places, %d not reached" % [goals.size(), bad])
	quit()
