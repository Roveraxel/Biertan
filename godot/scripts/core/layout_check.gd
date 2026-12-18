class_name LayoutCheck
## Layout validator: run a built level through ?validate=1 and read the "LAYOUT" lines in the console.
## Flags props and NPCs standing in or against buildings, quest targets the hunter cannot walk to, props a building hides
## from the camera, overlapping buildings, trees and graves on roads, and crowded houses.

static func _solid_at(L: Level, q: Vector2, pad: float) -> String:
	for b in L.blocks:
		if not b.solid: continue
		var r := deg_to_rad(b.angle)
		var up := Vector2(-sin(r), -cos(r))
		var rel: Vector2 = q - (b.c + up * b.size.y / 2.0)
		if absf(rel.dot(Vector2(cos(r), -sin(r)))) < b.size.x / 2.0 + pad and absf(rel.dot(up)) < b.size.y / 2.0 + pad: return str(b.style)
	for cb in L.cboxes:
		var cr := deg_to_rad(float(cb.angle))
		var crel: Vector2 = q - cb.c
		if absf(crel.dot(Vector2(cos(cr), -sin(cr)))) < cb.size.x / 2.0 + pad and absf(crel.dot(Vector2(-sin(cr), -cos(cr)))) < cb.size.y / 2.0 + pad: return "cbox"
	for t in L.trees:
		if q.distance_to(t.p) < 11.0 * t.sc + pad: return "tree"
	for w in L.walls:
		if Rect2(w.c - w.size / 2.0, w.size).grow(pad).has_point(q): return "wall"
	for cw in L.curtains:
		var lim: float = cw.thick / 2.0 + pad
		for i in cw.pts.size() - 1:
			if Level.dist_to_segment(q, cw.pts[i], cw.pts[i + 1]) < lim: return "curtain"
	return ""

static func _corners(b: Dictionary) -> Array:
	var r := deg_to_rad(b.angle)
	var up := Vector2(-sin(r), -cos(r)); var rt := Vector2(cos(r), -sin(r))
	var mid: Vector2 = b.c + up * b.size.y / 2.0
	var out := []
	for sx in [-0.45, 0.0, 0.45]:
		for sy in [-0.45, 0.0, 0.45]:
			out.append(mid + rt * b.size.x * sx + up * b.size.y * sy)
	return out

static func run(L: Level) -> Array[String]:
	var out: Array[String] = []
	var tag := "LAYOUT %s " % L.id
	# 1. props and NPCs standing in, or tight against, a building or wall
	for p in L.props:
		if not is_instance_valid(p) or not p.visible: continue
		var hit := _solid_at(L, p.pos, 0.0)
		if hit != "": out.append(tag + "PROP_IN_SOLID %s (%s) at %d,%d" % [p.id, hit, p.pos.x, p.pos.y]); continue
		var near := _solid_at(L, p.pos, 26.0)
		if near != "" and p.kind in ["npc", "task", "clue"] and not (p.id in L.layout_ok): out.append(tag + "PROP_TIGHT %s (%s) at %d,%d" % [p.id, near, p.pos.x, p.pos.y])
	# 2. quest targets the hunter can walk to from the spawn
	var n := 0
	var by_mask: bool = L.get("reach_by_mask") == true   # painted maps with curving streets: reachability is the walk mask's single connected area (checked when it was baked)
	for p in L.props:
		if by_mask: break
		if not is_instance_valid(p) or not p.visible or not (p.kind in ["npc", "task", "clue", "troita"]) or n >= 40: continue
		n += 1
		var goal: Vector2 = p.pos
		for off in [Vector2(0, 46), Vector2(46, 0), Vector2(-46, 0), Vector2(0, -46), Vector2(0, 90), Vector2(70, 70), Vector2(-70, 70)]:   # somewhere to stand beside it
			if _solid_at(L, p.pos + off, 8.0) == "": goal = p.pos + off; break
		var path := L.find_path(L.spawn, goal, 8.0, null, 1800.0)
		var cur := L.spawn; var blocked := false; var why := ""
		for w in path:
			for k in 8:
				var q := cur.lerp(w, k / 8.0)
				var sh := _solid_at(L, q, 1.0)
				if sh != "": blocked = true; why = "%s at %d,%d" % [sh, q.x, q.y]; break
			if blocked: break
			cur = w
		if blocked or cur.distance_to(goal) > 60.0: out.append(tag + "UNREACHABLE %s at %d,%d (%s, path of %d points)" % [p.id, p.pos.x, p.pos.y, why, path.size()])
	# 2b. spawn, bounds, exits and quest-pointer spots (audit 2026-12-17: buildings moved, these did not)
	var bounds := Rect2(Vector2.ZERO, L.size)
	var sp_hit := _solid_at(L, L.spawn, 4.0)
	if sp_hit != "": out.append(tag + "SPAWN_IN_SOLID (%s) at %d,%d" % [sp_hit, L.spawn.x, L.spawn.y])
	if not bounds.has_point(L.spawn): out.append(tag + "SPAWN_OUT_OF_BOUNDS at %d,%d size %d,%d" % [L.spawn.x, L.spawn.y, L.size.x, L.size.y])
	for p in L.props:
		if is_instance_valid(p) and p.visible and not bounds.grow(-20.0).has_point(p.pos): out.append(tag + "PROP_OUT_OF_BOUNDS %s at %d,%d" % [p.id, p.pos.x, p.pos.y])
	for i in L.exits.size():
		var ex: Vector2 = L.exits[i]
		if not _walk_to(L, L.spawn, ex): out.append(tag + "EXIT_UNREACHABLE #%d at %d,%d" % [i, ex.x, ex.y])
	for k in L.spots:
		var v = L.spots[k]
		if not (v is Vector2): continue
		var sq: Vector2 = v
		if not bounds.has_point(sq): out.append(tag + "SPOT_OUT_OF_BOUNDS %s at %d,%d" % [k, sq.x, sq.y]); continue
		if L.prop_by_id(str(k)) != null: continue   # props are checked above
		var stand := _stand_beside(L, sq)
		if stand == Vector2.INF: out.append(tag + "SPOT_IN_SOLID %s at %d,%d" % [k, sq.x, sq.y])
		elif not _walk_to(L, L.spawn, stand): out.append(tag + "SPOT_UNREACHABLE %s at %d,%d" % [k, sq.x, sq.y])
	# 3. a building just south of the prop covers it from the camera
	for p in L.props:
		if not is_instance_valid(p) or not p.visible or not (p.kind in ["npc", "task", "clue"]): continue
		var b: Dictionary = L.hiding_block(p.pos)   # one rule, shared with Level.settle_visible
		if not b.is_empty(): out.append(tag + "HIDDEN_BEHIND %s by %s at %d,%d" % [p.id, b.style, b.c.x, b.c.y])
	# 4. overlapping buildings
	var big: Array = []
	for b in L.blocks:
		if b.solid and b.style in ["house", "church", "tower", "cellartower", "clocktower"]: big.append(b)
	for i in big.size():
		for j in range(i + 1, big.size()):
			var a: Dictionary = big[i]; var c: Dictionary = big[j]
			if a.c.distance_to(c.c) > (a.size.length() + c.size.length()) * 0.6: continue
			var inside := 0
			for q in _corners(a):
				if _solid_at_block(c, q): inside += 1
			if inside >= 4: out.append(tag + "OVERLAP %s/%s at %d,%d" % [a.style, c.style, a.c.x, a.c.y])
	# trees and graves on roads
	if L.has_method("near_road"):
		var on_road := 0
		for t in L.trees:
			if L.near_road(t.p, 40.0): on_road += 1
		if on_road > 0: out.append(tag + "TREES_ON_ROAD %d" % on_road)
		var graves := 0
		for d in L.decors:
			if is_instance_valid(d) and str(d.sprite_name).begins_with("grave") and L.near_road(d.pos, 30.0): graves += 1
		if graves > 0: out.append(tag + "GRAVES_ON_ROAD %d" % graves)
	# 5. crowded houses
	var worst := 0; var worst_at := Vector2.ZERO
	for a in big:
		var k := 0
		for c in big:
			if c != a and a.c.distance_to(c.c) < 170.0: k += 1
		if k > worst: worst = k; worst_at = a.c
	if worst >= 5: out.append(tag + "CROWDED %d neighbours within 170 px at %d,%d" % [worst, worst_at.x, worst_at.y])
	out.append(tag + "done: %d issues, %d blocks, %d props" % [out.size(), L.blocks.size(), L.props.size()])
	return out

static func _solid_at_block(b: Dictionary, q: Vector2) -> bool:
	var r := deg_to_rad(b.angle)
	var up := Vector2(-sin(r), -cos(r))
	var rel: Vector2 = q - (b.c + up * b.size.y / 2.0)
	return absf(rel.dot(Vector2(cos(r), -sin(r)))) < b.size.x / 2.0 and absf(rel.dot(up)) < b.size.y / 2.0

## A free place to stand at or beside q, or INF.
static func _stand_beside(L: Level, q: Vector2) -> Vector2:
	for off in [Vector2.ZERO, Vector2(0, 46), Vector2(46, 0), Vector2(-46, 0), Vector2(0, -46), Vector2(0, 90), Vector2(70, 70), Vector2(-70, 70)]:
		if _solid_at(L, q + off, 8.0) == "": return q + off
	return Vector2.INF

## True when a path from a to b exists and every step of it is clear.
static func _walk_to(L: Level, a: Vector2, b: Vector2) -> bool:
	if L.get("reach_by_mask") == true: return true
	var path := L.find_path(a, b, 8.0, null, 1800.0)
	var cur := a
	for w in path:
		for k in 8:
			if _solid_at(L, cur.lerp(w, k / 8.0), 1.0) != "": return false
		cur = w
	return cur.distance_to(b) <= 60.0
