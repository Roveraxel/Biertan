## Sighișoara, the citadel on the hill where the hunter's road begins. Laid out from the real town (halved for
## play): the wall ring and its nine guild towers, the Clock Tower gate over the lower town, the street grid,
## the covered Scholars' Stairs up to the Church on the Hill. The spiriduși's lair is under the Butchers' Tower.
extends Village

const GAP := 110.0   # gate passage width
const GATE_LANE_TURN := 8.0
const GATE_LANE_SHIFT := -65.0   # px along the wall: centres the road on the arch   # degrees the road out of the Clock Tower turns from straight out of the wall
const CLUTTER := [["barrel", 18.0, 3.0], ["barrels", 30.0, 2.0], ["crate", 20.0, 2.0], ["sacks", 24.0, 2.0], ["firewood", 34.0, 3.0],
	["handcart", 40.0, 1.0], ["haycart", 55.0, 0.7], ["bench", 20.0, 1.0], ["trough", 30.0, 0.8], ["cauldron", 22.0, 0.5],
	["wheel", 0.0, 1.0], ["laundry", 0.0, 1.0], ["crow", 0.0, 1.5], ["lantern", 8.0, 1.0]]

static var dracul_door := Vector2.ZERO   # the door of Casa Vlad Dracul, on the square
static var cellar_door := Vector2.ZERO   # the hunter climbs back out here

var butcher: Prop
var butcher_at_tower := Vector2.ZERO
const SQUARE_LAWN := 780.0   # how far round the square the ground between the paths is lawn
var lawns: Array = []
var yards: Array = []   # earth yard cells inside the walls, drawn as one ground layer
var _citadel: Array
var _spawn_ref := Vector2.ZERO

var finale := false
var follower: Prop           # Azorel, at heel
var lorena_p: Prop
var mort: VampireBoss
var night := false
var night_t := 0.0
var bell_cd := 0.0
var _fin_t := 0.0
const DAWN_AFTER := 100.0

func build() -> void:
	title = "SIGHIȘOARA"
	subtitle = "The citadel on the hill · Autumn, Anno MDXXI"
	load_map("sighisoara")
	finale = FinQuest.on()
	quest = FinQuest.new() if finale else SigQuest.new()
	if finale: subtitle = "The citadel on the hill · The wedding of the dead"
	ground = Color("2c3326")
	tile = "tile_grass_village"
	rng = NetRandom.new(1521)
	_citadel = m.lines("citadel")[0]
	building_sets = [[m.boxes("houses"), 0.0], [m.boxes("towers"), 0.0]]
	wall_lines = m.lines("walls")
	scatter(Rect2(Vector2.ZERO, size), 300, [Color("3a402c"), Color("2a2e22"), Color("46443a")])
	var roads := m.lines("roads")
	var east_gate_x: float = m.at(60, 0).x
	var clock_c := Vector2.ZERO
	for t0 in m.boxes("towers"):
		if t0.name == "Turnul cu Ceas": clock_c = t0.c
	for i in roads.size():
		var pts: Array = []
		var any_in := false
		for rp in roads[i]:
			if not inside(rp, _citadel) and rp.distance_to(clock_c) < 1600.0: continue   # the gate lane replaces these
			if rp.x >= east_gate_x or inside(rp, _citadel):
				pts.append(rp)
				if inside(rp, _citadel): any_in = true
		if pts.size() >= 2: add_path(pts, m.road_width[i], Color.WHITE, -990, "Cobbles" if any_in else "Path")
	# the Clock Tower is vaulted over a passage, the only way in or out; the wall stops at its sides
	var gates := []
	for t in m.boxes("towers"):
		if t.name == "Turnul cu Ceas": gates.append(_fixed(t))
	# a small wooden gate in the wall by the Butchers' Tower, so the cellar door outside can be reached
	var door_ref := m.at(-116, -99)
	var pw := _wall_point(door_ref)
	var pdir := _wall_dir(pw)
	pw += pdir * (340.0 if pdir.y < 0.0 else -340.0)   # up the wall to the north, where the road comes in
	var pang := rad_to_deg(atan2(-pdir.y, pdir.x))
	var postern := {"c": pw, "size": Vector2(GAP, 90.0), "angle": pang}
	var cut := gates.duplicate(); cut.append(postern)
	for w in m.lines("walls"):
		for run in _cut_at_gates(w, cut): add_curtain(run, 45.0, 46.0, "ring")
	WoodGate.make(self, pw, GAP, rad_to_deg(-pdir.angle()), "Postern gate")
	for t0 in m.boxes("towers"):
		var t := _fixed(t0)
		var gate: bool = t.name == "Turnul cu Ceas"
		var h := 269.0 if t.style == "clocktower" else (150.0 if t.name == "Turnul Croitorilor" else 125.0)
		var tb := add_block_rotated(t.c, t.size, t.angle, t.style, h, not gate)
		if gate:
			_gate_flanks(t)
			_gate_lane(t, tb)
	for b in m.boxes("houses"):
		if b.style == "church": add_church(b, 52.0 if b.name.contains("Capela") or b.area < 250.0 else 78.0, not (b.name.contains("Capela") or b.area < 250.0))
	for b in m.boxes("houses"):
		if b.style != "church": _row(b)
	_street_rows()   # then close the gaps the surveyed blocks leave along both sides of every street
	spawn = free_spot(m.at(76, 30), 140.0)   # the open citadel square, Piața Cetății
	# the way back up to the painted citadel (sig_town): just inside the Clock Tower passage
	if clock_c != Vector2.ZERO:
		var up_at := free_spot(clock_c + (spawn - clock_c).normalized() * 260.0, 80.0)
		spots["up_town"] = up_at
		add_trigger(Rect2(up_at - Vector2(90, 60), Vector2(180, 120)), _to_town)
	_frontage()
	# inside the walls the ground between the streets is earth yards; grass only beyond the walls
	var cell := 160.0
	var bb := Rect2(_citadel[0], Vector2.ZERO)
	for q in _citadel: bb = bb.expand(q)
	var cy := floorf(bb.position.y / cell) * cell   # on the same grid as the street-side cells, so no slivers of grass show between
	while cy < bb.end.y:
		var cx := floorf(bb.position.x / cell) * cell
		while cx < bb.end.x:
			if inside(Vector2(cx + cell / 2.0, cy + cell / 2.0), _citadel): yards.append(Rect2(cx - 2.0, cy - 2.0, cell + 4.0, cell + 4.0))
			cx += cell
		cy += cell
	# the lower town beyond the citadel wall stands on beaten earth too, not on grass between the houses
	var have := {}
	for q in yards: have[Vector2i(roundi((q.position.x + 2.0) / cell), roundi((q.position.y + 2.0) / cell))] = true
	for b in blocks:
		if b.style != "house": continue
		var ci := Vector2i(floori(b.c.x / cell), floori(b.c.y / cell))
		for dx in range(-4, 5):
			for dy in range(-4, 5):
				var k := Vector2i(ci.x + dx, ci.y + dy)
				if have.has(k): continue
				have[k] = true
				yards.append(Rect2(k.x * cell - 2.0, k.y * cell - 2.0, cell + 4.0, cell + 4.0))
	for rl in m.lines("roads"):
		for i in range(rl.size() - 1):
			var seg: float = rl[i].distance_to(rl[i + 1])
			var steps := maxi(1, ceili(seg / 100.0))
			for t in steps + 1:
				var pt: Vector2 = rl[i].lerp(rl[i + 1], float(t) / steps)
				var ci2 := Vector2i(floori(pt.x / cell), floori(pt.y / cell))
				for dx in range(-1, 2):
					for dy in range(-1, 2):
						var k2 := Vector2i(ci2.x + dx, ci2.y + dy)
						if have.has(k2): continue
						have[k2] = true
						yards.append(Rect2(k2.x * cell - 2.0, k2.y * cell - 2.0, cell + 4.0, cell + 4.0))
	var tc := Vector2.ZERO; var tn := 0
	for b in blocks:
		if b.style == "house": tc += b.c; tn += 1
	tc /= float(maxi(tn, 1))
	for w in m.lines("walls"):   # a strip of earth on the town side of every wall, so no grass shows between wall and houses
		for i in w.size() - 1:
			var steps2 := maxi(1, ceili(w[i].distance_to(w[i + 1]) / 100.0))
			for t in steps2 + 1:
				var pt2: Vector2 = w[i].lerp(w[i + 1], float(t) / steps2)
				var dir2 := (tc - pt2).normalized()
				for off in [60.0, 160.0, 260.0]:
					var q2: Vector2 = pt2 + dir2 * off
					var k4 := Vector2i(floori(q2.x / cell), floori(q2.y / cell))
					if have.has(k4): continue
					have[k4] = true
					yards.append(Rect2(k4.x * cell - 2.0, k4.y * cell - 2.0, cell + 4.0, cell + 4.0))
	for _pass in 3:   # holes: a cell with earth on three sides is earth too
		var add: Array[Vector2i] = []
		var cells := have.keys()
		var seen := {}
		for k3 in cells:
			for d3 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q3: Vector2i = k3 + d3
				if have.has(q3) or seen.has(q3): continue
				seen[q3] = true
				var n3 := 0
				for e3 in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if have.has(q3 + e3): n3 += 1
				if n3 >= 3: add.append(q3)
		for q3 in add:
			have[q3] = true
			yards.append(Rect2(q3.x * cell - 2.0, q3.y * cell - 2.0, cell + 4.0, cell + 4.0))
	# any grass the earth closes in on all sides is earth too: flood the open country in from the map edge
	var gx := ceili(size.x / cell); var gy := ceili(size.y / cell)
	var outside := {}
	var todo: Array[Vector2i] = []
	for x in gx:
		todo.append(Vector2i(x, 0)); todo.append(Vector2i(x, gy - 1))
	for y in gy:
		todo.append(Vector2i(0, y)); todo.append(Vector2i(gx - 1, y))
	while not todo.is_empty():
		var k5: Vector2i = todo.pop_back()
		if k5.x < 0 or k5.y < 0 or k5.x >= gx or k5.y >= gy or outside.has(k5) or have.has(k5): continue
		outside[k5] = true
		todo.append(k5 + Vector2i(1, 0)); todo.append(k5 + Vector2i(-1, 0)); todo.append(k5 + Vector2i(0, 1)); todo.append(k5 + Vector2i(0, -1))
	for x in gx:
		for y in gy:
			var k6 := Vector2i(x, y)
			if not have.has(k6) and not outside.has(k6):
				have[k6] = true
				yards.append(Rect2(x * cell - 2.0, y * cell - 2.0, cell + 4.0, cell + 4.0))
	# Piața Cetății: green lawns between the cobbled paths (Alex's reference picture, 2026-12-18; earth looked dead, paving flat)
	var sq_mid := m.at(76, 30)
	for i in range(yards.size() - 1, -1, -1):
		if (yards[i] as Rect2).get_center().distance_to(sq_mid) < SQUARE_LAWN:
			lawns.append(yards[i]); yards.remove_at(i)
	_spawn_ref = spawn
	# the covered Scholars' Stairs (Scara Acoperită), 1642, up to the Church on the Hill
	for s in m.lines("stairs"): add_covered_way(Rect2(), s[0], s[s.size() - 1], 130.0)
	_graves()
	_trees()
	_clutter()
	# _railings()   # dropped for now (Alex, 2026-11-21)
	if finale: _finale()
	else: _tutorial()
	for g in gates:
		var dir := _wall_dir(g.c)
		var n := Vector2(-dir.y, dir.x)
		add_torch(g.c + n * (maxf(g.size.x, g.size.y) * 0.6), 260.0, Color(1, 0.62, 0.3), 0.8)
		add_torch(g.c - n * (maxf(g.size.x, g.size.y) * 0.6), 260.0, Color(1, 0.62, 0.3), 0.8)
	add_brazier(m.at(77, 29)).base_energy = 0.7
	add_torch(m.at(84, -10), 220.0, Color(1, 0.55, 0.3), 0.6)      # Casa Vlad Dracul
	add_torch(m.at(-118, -92), 220.0, Color(1, 0.5, 0.25), 0.7)    # Butchers' Tower
	edge_walls()
	# outside the Clock Tower gate only a small yard is open, where Vlad's cart waits
	var ya := m.at(80, -92); var yb := m.at(195, -92)
	add_block(Rect2(ya.x, ya.y, yb.x - ya.x, 40), "hidden", 0)
	var yc := m.at(156, -20); var yd := m.at(195, -20)
	add_block(Rect2(yc.x, yc.y - 40, yd.x - yc.x, 40), "hidden", 0)

func free_ok(p: Vector2, from: Vector2) -> bool:
	# stay off the town wall, and on the same side of it as the spot asked for
	return not near_wall(p, 45.0) and inside(p, _citadel) == inside(from, _citadel)

## The Clock Tower's surveyed outline takes in its annex; the tower itself is narrower.
func _fixed(t: Dictionary) -> Dictionary:
	if t.name != "Turnul cu Ceas": return t
	var f := t.duplicate()
	f.size = Vector2(250, 300)
	return f

## The point of the wall nearest to a spot.
func _wall_point(at: Vector2) -> Vector2:
	var best := INF; var q := at
	for w in m.lines("walls"):
		for i in w.size() - 1:
			var c := Geometry2D.get_closest_point_to_segment(at, w[i], w[i + 1])
			if c.distance_to(at) < best: best = c.distance_to(at); q = c
	return q

## Direction of the wall nearest to a point.
func _wall_dir(at: Vector2) -> Vector2:
	var best := INF; var dir := Vector2.RIGHT
	for w in m.lines("walls"):
		for i in w.size() - 1:
			var d := seg_dist(at, w[i], w[i + 1])
			if d < best and (w[i + 1] - w[i]).length_squared() > 1.0:
				best = d; dir = (w[i + 1] - w[i]).normalized()
	return dir

## Splits a wall line where it runs through a gate tower, into short pieces for the cutaway.
func _cut_at_gates(w: Array, gates: Array) -> Array:
	var runs := []
	var run := []
	for i in w.size() - 1:
		var a: Vector2 = w[i]; var b: Vector2 = w[i + 1]
		var steps := maxi(1, ceili(a.distance_to(b) / 20.0))
		for k in steps + 1:
			if k == 0 and i > 0: continue
			var p := a.lerp(b, k / float(steps))
			var stop := false
			for g in gates:
				if in_box(p, g, 10.0): stop = true
			if stop:
				if run.size() > 1: runs.append(run)
				run = []
				continue
			# keep a corner at the line's own vertices and every ~3 m between them
			if run.is_empty() or k == steps or run[-1].distance_to(p) >= 150.0: run.append(p)
	if run.size() > 1: runs.append(run)
	return runs

## A cobbled lane straight through the Clock Tower's arch, across the wall, out to the yard and in to the town.
## The tower is drawn about a metre out past the wall line (WorldBuilder), so the lane is centred there too.
func _gate_lane(t: Dictionary, tb: Dictionary) -> void:
	var dir := _wall_dir(t.c)
	var n := Vector2(-dir.y, dir.x)
	var mid := Vector2.ZERO
	for q in _citadel: mid += q
	mid /= _citadel.size()
	if n.dot(t.c - mid) < 0.0: n = -n   # n points out of the town
	var c: Vector2 = tb.c + n * 50.0 + dir * GATE_LANE_SHIFT   # under the arch: WorldBuilder sets the tower 1 m out from its block
	var out_dir := n.rotated(deg_to_rad(GATE_LANE_TURN))   # out of the arch toward the camera side, as the yard opens
	add_path([c - n * 520.0, c, c + out_dir * 900.0], GAP + 50.0, Color.WHITE, -990, "Cobbles")

## Solid shoulders either side of a gate passage, so the tower can be walked through.
func _gate_flanks(t: Dictionary) -> void:
	var dir := _wall_dir(t.c)
	var wall_angle := rad_to_deg(atan2(-dir.y, dir.x))
	var delta := deg_to_rad(t.angle - wall_angle)
	var along := absf(t.size.x * cos(delta)) + absf(t.size.y * sin(delta))
	var across := absf(t.size.x * sin(delta)) + absf(t.size.y * cos(delta))
	var half := maxf(20.0, (along - GAP) / 2.0)
	for side in [-1.0, 1.0]:
		add_block_rotated(t.c + dir * side * (GAP / 2.0 + half / 2.0), Vector2(half, across), wall_angle, "hidden", 100.0)

## Houses wall to wall along both sides of each street inside the citadel, set back by half the street,
## as the old town's rows stand: a house is skipped only where it would block a lane, the square or the wall.
func _street_rows() -> void:
	var roads := m.lines("roads")
	var depth := 300.0
	for i in roads.size():
		var half: float = m.road_width[i] / 2.0
		if half < road_min_half: continue
		var r: Array = roads[i]
		for k in r.size() - 1:
			var a: Vector2 = r[k]; var b: Vector2 = r[k + 1]
			var seg := a.distance_to(b)
			if seg < 200.0: continue
			var dir := (b - a) / seg
			var nrm := Vector2(-dir.y, dir.x)
			var ang := rad_to_deg(atan2(-dir.y, dir.x))
			for side in [-1.0, 1.0]:
				var t := 60.0
				while t < seg - 60.0:
					var w := 240.0 + rng.f() * 90.0
					if t + w > seg - 40.0: break
					var c: Vector2 = a + dir * (t + w / 2.0) + nrm * side * (half + depth / 2.0 + 12.0)
					var sz := Vector2(w, depth)
					var ok := inside(c, _citadel) and not near_wall(c, depth * 0.6 + 120.0) and not _on_the_square(c, sz, ang) \
						and not blocks_street(c, sz, ang, 0.9) and not blocked(c, 80.0) \
						and not blocked(c + dir * w * 0.36, 55.0) and not blocked(c - dir * w * 0.36, 55.0)
					if ok: add_block_rotated(c, sz, ang, "house", 46.0 + rng.f() * 18.0)
					t += w if ok else 30.0

## The survey draws a whole street row as one outline: split it into narrow houses of varied height, gable
## after gable, as the citadel's rows really stand.
func _row(b: Dictionary) -> void:
	var la := long_axis(b)
	var axis: Vector2 = la[0]; var length: float = la[1]; var depth: float = la[2]; var long_x: bool = la[3]
	# a deep block is two rows back to back: a house on the street, another on the yard behind
	var rows := 2 if depth > 520.0 else 1
	var row_depth := minf(depth / rows - (40.0 if rows > 1 else 0.0), 480.0)
	var n := maxi(1, roundi(length / (260.0 + rng.f() * 120.0)))
	var seg := length / n
	var across := Vector2(-axis.y, axis.x)
	for row in rows:
		var off := Vector2.ZERO if rows == 1 else across * (-1.0 if row == 0 else 1.0) * (depth / 4.0)
		for i in n:
			var c: Vector2 = b.c + off + axis * (-length / 2.0 + seg * (i + 0.5))
			var w := seg + 4.0
			var h := 46.0 + rng.f() * 18.0
			var sz := Vector2(w, row_depth) if long_x else Vector2(row_depth, w)
			# outlines fitted with boxes poke into the street: shrink a house until every street stays open
			var tries := 0
			var hit := func(s_sz: Vector2) -> bool:
				var r := minf(s_sz.x, s_sz.y) * 0.34
				var d := maxf(s_sz.x, s_sz.y) * 0.28
				return blocks_street(c, s_sz, b.angle, 0.96) or blocked(c, r) or blocked(c + axis * d, r) or blocked(c - axis * d, r)
			while tries < 7 and hit.call(sz):
				sz *= 0.9; tries += 1
			if minf(sz.x, sz.y) < 90.0 or hit.call(sz) or _on_the_square(c, sz, b.angle): continue
			add_block_rotated(c, sz, b.angle, "house", h)

## Piața Cetății gets a proper frontage: an unbroken row of facades along its north side, as the real square has.
func _frontage() -> void:
	var sq := m.at(76, 30)
	var n := 0
	for i in 9:
		var c := sq + Vector2(-9.0 * 50.0 + i * 3.6 * 50.0 + rng.f() * 20.0, -11.5 * 50.0 + rng.f() * 30.0)
		var sz := Vector2(3.5 * 50.0, 5.5 * 50.0)
		if blocked(c, 120.0): continue
		add_block_rotated(c, sz, 0.0, "house", 52.0 + rng.f() * 14.0)
		n += 1
	# life on the square: the old chestnut, café tables under closed parasols, planters and benches at the facades
	var Q := 50.0
	add_decor(sq + Vector2(5.5 * Q, -2.5 * Q), "tree_chestnut", 70.0)
	for i in 2:   # thinned out: the square was crowded (Alex 2026-12-17)
		add_decor(sq + Vector2((-4.0 + i * 6.4) * Q, -7.4 * Q), "cafe_table", 40.0, i % 2 == 1)
	for i in 3:
		add_decor(sq + Vector2((-7.5 + i * 7.2) * Q, -8.7 * Q), "planter", 20.0)
	add_decor(sq + Vector2(2.0 * Q, 5.5 * Q), "street_bench", 30.0)
	for i in 5:   # and down the east side
		var c := sq + Vector2(11.5 * 50.0 + rng.f() * 30.0, -8.0 * 50.0 + i * 3.8 * 50.0 + rng.f() * 20.0)
		if blocked(c, 120.0): continue
		add_block_rotated(c, Vector2(5.0 * 50.0, 3.6 * 50.0), 0.0, "house", 52.0 + rng.f() * 14.0)

## Piața Cetății stays open: no house stands on the market stalls, the well or the middle of the square.
func _on_the_square(c: Vector2, sz: Vector2, angle: float) -> bool:
	if c.distance_to(m.at(77, 29)) < 420.0: return true
	var box := {"c": c, "size": sz, "angle": angle}
	for q in [[88, 18], [62, 22], [92, 40], [66, 40], [76, 30]]:
		if in_box(m.at(q[0], q[1]), box, 110.0): return true
	return false

func _graves() -> void:
	var n := 0
	for cem in m.lines("cemeteries"):
		var bb := bounds(cem)
		var x := bb.position.x
		while x < bb.end.x and n < 140:
			var y := bb.position.y
			while y < bb.end.y and n < 140:
				var p := Vector2(x + rng.f() * 20.0, y + rng.f() * 20.0)
				y += 90.0
				if p.x < 40.0 or p.y < 40.0 or p.x > size.x - 40.0 or p.y > size.y - 40.0 or not inside(p, cem): continue
				add_block(Rect2(p.x - 9, p.y - 4, 18, 8), "stone", 14.0 + rng.f() * 8.0)
				n += 1
			x += 70.0

func _trees() -> void:
	var lt0 := m.at(135, 60); var lt1 := m.at(260, -175)
	var n := 0
	var x := 120.0
	while x < size.x - 120.0:
		var y := 120.0
		while y < size.y - 120.0:
			if n >= 260: return
			var p := Vector2(x + (rng.f() - 0.5) * 240.0, y + (rng.f() - 0.5) * 240.0)
			y += 340.0
			var wood := false
			for w in m.lines("woods"):
				if inside(p, w):
					wood = true
					break
			if not wood and inside(p, _citadel): continue
			if p.x > lt0.x and p.y > lt0.y and p.y < lt1.y: continue   # the lower town
			if not wood and rng.f() < 0.35: continue
			if near_road(p, 70.0) or near_building(p, 90.0) or near_wall(p, 170.0): continue
			add_tree(p, rng.f() < 0.2)
			n += 1
		x += 340.0

## Strada Zidul Cetății: the lane under the citadel wall has an iron railing on its open side, where the ground drops.
## Every drawn street running along the town wall gets railing pieces down its edge on the wall side.
func _railings() -> void:
	var placed := 0
	for road in roads:   # only roads that are actually drawn
		var half: float = float(road.width) / 2.0
		var r: Array = road.pts
		for k in r.size() - 1:
			var a: Vector2 = r[k]; var b: Vector2 = r[k + 1]
			var seg := a.distance_to(b)
			if seg < 120.0: continue
			var dir := (b - a) / seg
			if absf(dir.x) < 0.94: continue   # pieces face the camera: a slanted run would step like stairs
			var t := 40.0
			while t < seg - 40.0:
				var p := a + dir * t
				t += 95.0
				if not near_wall(p, 300.0) or near_wall(p, half + 40.0): continue
				var w := _wall_point(p)
				var side := Vector2(-dir.y, dir.x)
				if side.dot(w - p) < 0.0: side = -side   # on the edge toward the wall, where the ground falls away
				var q := p + side * (half + 14.0)
				if blocked(q, 30.0): continue
				add_decor(q, "iron_railing", 0.0)
				placed += 1

## Barrels, firewood, carts and crows against the house fronts, off the cobbles; market stalls and a well on
## the citadel square.
func _clutter() -> void:
	add_decor(m.at(66, 40), "town_well", 45.0)
	add_decor(m.at(88, 18), "town_stall", 55.0)   # Meister Thomas's stall; one stall only, the square was crowded (Alex 2026-12-17)
	var total := 0.0
	for c in CLUTTER: total += c[2]
	var roads := m.lines("roads")
	var n := 0
	for i in roads.size():
		if n >= 420: break
		var width: float = m.road_width[i]
		if width < 140.0: continue
		var road: Array = roads[i]
		var next := 200.0 + rng.f() * 400.0
		for k in road.size() - 1:
			if n >= 420: break
			var a: Vector2 = road[k]; var b: Vector2 = road[k + 1]
			var length := a.distance_to(b)
			if length < 1.0: continue
			var dir := (b - a) / length; var nrm := Vector2(-dir.y, dir.x)
			var s := next
			while s < length:
				var side := -1.0 if rng.f() < 0.5 else 1.0
				var p := a + dir * s + nrm * side * (width / 2.0 + 40.0)
				next = s
				var skip := p.distance_to(_spawn_ref) < 200.0 or p.x < 60.0 or p.y < 60.0 or p.x > size.x - 60.0 or p.y > size.y - 60.0
				if not skip and p.x < m.at(60, 0).x and not inside(p, _citadel): skip = true
				if not skip: skip = near_road(p, 35.0) or near_building(p, 4.0) or near_wall(p, 40.0)
				if not skip:
					var pick := rng.f() * total
					var c: Array = CLUTTER[0]
					for cc in CLUTTER:
						pick -= cc[2]
						if pick <= 0.0:
							c = cc
							break
					add_decor(p, c[0], c[1], rng.f() < 0.5)
					n += 1
				s += 260.0 + rng.f() * 320.0
			next = maxf(0.0, next - length)

## The camera-facing front of the house nearest to g.
func _facade(g: Vector2) -> Vector2:
	var best: Dictionary = m.boxes("houses")[0]; var bd := INF
	for b in m.boxes("houses"):
		if g.distance_to(b.c) < bd:
			bd = g.distance_to(b.c); best = b
	var p: Vector2 = best.c
	while in_box(p, best, 2.0): p.y += 4.0
	p.x = clampf(g.x, p.x - best.size.x * 0.3, p.x + best.size.x * 0.3)
	while in_box(p, best, 2.0): p.y += 4.0
	return p

## A free spot that can be walked to in a straight line from where the hunter starts: the people and the
## notice board of the opening job all stand in the open on the square.
func _on_square(g: Vector2, clear: float) -> Vector2:
	var ok := func(p: Vector2) -> bool:
		return not blocked(p, clear) and not near_building(p, clear) and not near_wall(p, 45.0) and line_clear(spawn, p)
	if ok.call(g): return g
	var r := 30.0
	while r <= 700.0:
		for k in 16:
			var p := g + Vector2.from_angle(k * PI / 8.0) * r
			if ok.call(p): return p
		r += 30.0
	return free_spot(g, clear)

## The bacon thieves: the butcher on the square, the clues and the cellar at the Butchers' Tower.
func _tutorial() -> void:
	var at := func(x: float, y: float) -> Vector2: return free_spot(m.at(x, y))
	# Azorel waits by the hunter on the square; the notice board; Vlad's cart for the road east
	add_prop("npc", "azorel", "Azorel", _on_square(m.at(76, 30) + Vector2(-90, 60), 50.0), "E   Speak to Azorel", Color("d8d0c0"))
	_want_folk = true
	var nb := _on_square(m.at(76, 30) + Vector2(220, -60), 60.0)
	add_decor(nb + Vector2(0, -16), "town_notice", 20.0)
	add_prop("task", "notice", "Notice board", nb, "E   Read the notice board")
	if false and ModelKit.exists("street_bench_wood"):   # sprite benches on the square instead (see _frontage)
		for bo in [Vector2(-180, -40), Vector2(180, 110)]:
			var bp := _on_square(m.at(76, 30) + bo, 30.0)
			add_block_rotated(bp, Vector2(54.0, 20.0), 0.0, "street_bench", 14.0, true)
	if not G.side_has("sig_keys"):
		var kp := _on_square(m.at(96, -24), 30.0)
		add_decor(kp, "crate", 18.0)
		add_prop("task", "watch_keys", "Watchman's chest", kp + Vector2(0, 28), "E   Pick up dropped keys & open chest")
	if not G.side_has("sig_crow"):
		var cp := free_spot(m.at(118, -50), 30.0)
		add_decor(cp, "crow", 10.0)
		add_prop("task", "clock_crow", "Clock Tower crow", cp + Vector2(0, 24), "E   Shoo the crow")
	add_prop("npc", "vlad", "Vlad Laurențiu · Merchant", at.call(150, -62), "E   Speak with Vlad Laurențiu", Color("4a5a6a"))
	add_decor(at.call(160, -70), "horse_cart", 70.0)   # Vlad's căruță, horse and all
	var tr: Vector2 = at.call(135, -82)   # a troiță by the road out of the gate yard
	add_decor(tr, "troita", 22.0)
	add_prop("troita", "troita", "Troiță", tr + Vector2(0, 30), "E   Pray at the troiță")
	# Meister Thomas keeps his stall on the square until he hands out the job, then waits at the tower
	var at_square := _on_square(m.at(86, 12), 40.0)
	butcher_at_tower = at.call(-92, -76)
	butcher = add_prop("npc", "butcher", "Meister Thomas · Guild master", butcher_at_tower if G.side_has("sig_job") else at_square, "E   Speak with Meister Thomas", Color("6a3a30"))
	var face := free_spot(_facade(m.at(86, -8)), 25.0)   # hung on the house front, off the street
	_dracul_house(face)
	add_prop("task", "portrait", "Casa Vlad Dracul", face + Vector2(0, 26), "E   Look into Casa Vlad Dracul")
	# the butchers' quarter by the tower
	var wife: Vector2 = at.call(-100, -80)
	add_prop("npc", "butcherwife", "Frau Gertrud", wife, "E   Speak with Frau Gertrud", Color("5a4a5a"))
	# Mihai plays by the woodpile behind Gertrud's kitchen, a few steps from the tower
	var mihai_at := free_spot(wife + Vector2(180, -40), 75.0)
	add_prop("npc", "child", "Mihai", mihai_at, "E   Speak with Mihai", Color("6a5a40"))
	var hearth := free_spot(wife + Vector2(-60, -40))
	add_decor(hearth + Vector2(0, -12), "hearth", 26.0)
	add_prop("task", "hearth", "Hearth", hearth, "E   Look at the hearth")
	add_torch(wife + Vector2(-60, -40), 160.0, Color(1, 0.55, 0.25), 0.6)
	for c in [["flour", -97, -86, "flour"], ["grating", -107, -91, "grating"], ["hook", -91, -97, "hook_wall"]]:
		var cp: Vector2 = at.call(c[1], c[2])
		if c[0] == "hook":
			var hw := wall_door(cp, 320.0, func(p): return inside(p, _citadel) and not near_wall(p, 55.0))
			if hw != cp: cp = hw + Vector2(0, 32)
		add_decor(cp + Vector2(0, -8), c[3])
		add_prop("clue", c[0], "", cp, "E   Examine")
	var smoke_at: Vector2 = at.call(-112, -114)
	add_decor(smoke_at + Vector2(0, -6), "grating").smoke = true   # the cellar breathes out through the street
	add_prop("clue", "smoke", "", smoke_at, "E   Examine")
	var cd0: Vector2 = at.call(-116, -99)
	cellar_door = cellar_tower(cd0, 1800.0, func(p): return inside(p, _citadel) and not near_lines(p, [_citadel + [_citadel[0]]], 330.0) and not near_wall(p, 300.0) and not near_building(p, 230.0))   # the way down, in a cellar tower
	var cw := cellar_door - Vector2(0, 16)
	add_prop("task", "cellar", "Cellar door", cellar_door, "E   Try the cellar door")
	var gs: Vector2 = free_spot(cw + Vector2(68, 8), 24.0)   # the guild's sign hangs beside the cellar door, off the street
	add_decor(gs + Vector2(0, -10), "guild_sign")
	add_prop("task", "sign", "Guild sign", gs + Vector2(0, 14), "E   Look at the guild sign")
	var crate: Vector2 = free_spot(cw + Vector2(96, 26), 38.0)
	add_decor(crate + Vector2(0, -14), "crate", 16.0)
	add_decor(crate + Vector2(-44, -2), "crate", 16.0); add_decor(crate + Vector2(26, -34), "crate", 14.0)   # a stack, so it can be found
	add_prop("task", "crate", "Crate", crate, "E   Look at the crate")

## After giving the job Meister Thomas walks down to the tower WITH the hunter, as he says he will; near the tower
## he goes to his place at Gertrud's door. (Before he walked alone for a minute and seemed to appear there: Game_changes #2.)
var _escort := false
## Townsfolk on Piața Cetății by day (Alex's reference, 2026-12-18): a knot of talkers under the chestnut, people at
## the café tables, buyers at the stalls. Quiet: nobody to speak to, they make the square lived in.
const FOLK_AT := [Vector2(4635, 3300), Vector2(4700, 3330), Vector2(4775, 3315), Vector2(4780, 3262), Vector2(4625, 3245),
	Vector2(4800, 3760), Vector2(4930, 3710)]   # the café's guests sit in its pictures now
var _want_folk := false
func after_layout() -> void:   # LevelLoader: final coordinates, after compact and the baked layout
	if _want_folk: _townsfolk()
	for pr in props.duplicate():   # houses from the baked layout may now stand in front of things placed before it
		if is_instance_valid(pr) and pr.kind in ["npc", "task", "clue"]: settle_visible(pr)

func _townsfolk() -> void:
	for i in FOLK_AT.size():
		var f := add_prop("npc", "folk_%d" % (i + 1), "", nearest_free(FOLK_AT[i], 16.0, 160.0), "")
		f.remove_from_group("interact")

func butcher_to_tower() -> void:
	spots["butcher"] = butcher_at_tower
	_escort = true
	butcher.follow(true)

func _escort_step() -> void:
	if not _escort or not is_instance_valid(butcher) or not is_instance_valid(G.player): return
	if G.player.pos.distance_to(butcher_at_tower) > 420.0: return
	_escort = false
	butcher.follow(false)
	butcher.walk(find_path(butcher.pos, butcher_at_tower, 8.0, butcher), 90.0)


# ------------------------------------------------------------------ act 3: the last night and the morning after

func ambient() -> Color:
	if not finale: return Color(0.94, 0.86, 0.72)   # a warm autumn afternoon in the town
	if night: return Color(0.2, 0.22, 0.34)
	if G.side_has("fin_dawn"): return Color(0.88, 0.68, 0.5)   # sunrise on a wedding morning
	return Color(0.95, 0.9, 0.82).lerp(Color(0.12, 0.14, 0.3), 0.7)

func _finale() -> void:
	var has := func(f: String) -> bool: return G.side_has(f)
	var sq := m.at(76, 30)
	var at := func(x: float, y: float) -> Vector2: return free_spot(m.at(x, y))
	follower = add_prop("npc", "azorel", "Azorel", _on_square(sq + Vector2(-90, 60), 50.0), "E   Azorel", Color("d8d0c0"))
	var tr: Vector2 = at.call(135, -82)
	add_decor(tr, "troita", 22.0)
	add_prop("troita", "troita", "Troiță", tr + Vector2(0, 30), "E   Pray at the troiță")
	# the spiriduși at the Butchers' Tower, and Meister Thomas
	var bt: Vector2 = at.call(-92, -76)
	add_prop("npc", "captain", "The spiriduș captain", bt + Vector2(70, 40), "E   Speak with the captain")
	add_prop("npc", "butcher", "Meister Thomas · Guild master", bt, "E   Speak with Meister Thomas", Color("6a3a30"))
	add_decor(bt + Vector2(-80, -10), "hams_rack", 30.0)
	# the baron, at the house with the dragon on its sign
	var face := _facade(m.at(86, -8))
	_dracul_house(face)
	var dawn: bool = has.call("fin_dawn")
	# before he hands over the key he is inside the house; afterwards he comes out onto the square
	if has.call("fin_lorena"):
		add_prop("npc", "baron", "The baron of Biertan", _on_square(sq + Vector2(160, -40), 50.0), "E   Speak with the baron", Color("5a2030"))
	add_prop("task", "dracul_door", "Casa Vlad Dracul", dracul_door, "E   Go into the house with the dragon")
	# the Tinsmiths' Tower, hung with garlic from the inside
	var tw := Vector2.ZERO
	for t in m.boxes("towers"):
		if t.name == "Turnul Cositorarilor": tw = t.c
	var door := free_spot(tw + Vector2(0, -150), 40.0)
	add_decor(door + Vector2(-40, -20), "garlic_braid"); add_decor(door + Vector2(40, -20), "garlic_braid", 0.0, true)
	add_prop("task", "tower", "The Tinsmiths' Tower", door, "E   Unlock the tower")
	if has.call("fin_lorena"): lorena_p = add_prop("npc", "lorena", "Lorena", _on_square(sq + Vector2(40, 90), 50.0), "E   Speak with Lorena", Color("5a3a30"))
	# the Clock Tower bell
	var clock := Vector2.ZERO
	for t in m.boxes("towers"):
		if t.style == "clocktower": clock = t.c
	add_decor(free_spot(clock + Vector2(-160, 120), 30.0), "bell_rope")
	add_prop("task", "bell", "The Clock Tower bell", free_spot(clock + Vector2(-160, 160), 30.0), "E   Ring the bell")
	if dawn:
		# the wedding of the dead wants three things
		var cart: Vector2 = at.call(150, -62)
		add_decor(at.call(160, -70), "haycart", 55.0)
		add_prop("npc", "bvlad", "Vlad Laurențiu", cart, "E   Speak with Vlad")
		add_prop("npc", "bmagda", "Magda", cart + Vector2(110, 0), "E   Speak with Magda")
		add_prop("npc", "finpriest", "Father Bálint", _on_square(sq + Vector2(-240, -80), 50.0), "E   Wake the priest", Color("3a3430"))
		var j := _on_square(sq + Vector2(260, 80), 60.0)
		add_decor(j + Vector2(0, -30), "joimarita", 20.0)
		add_prop("task", "joimarita", "Joimărița", j + Vector2(0, 40), "E   Speak with Joimărița")
	var st: Array = m.lines("stairs")[0]
	add_prop("task", "stair", "The Scholars' Stair", free_spot(st[0] + (st[1] - st[0]).normalized() * 120.0, 40.0), "E   Climb to the Church on the Hill")

func _process(dt: float) -> void:
	super(dt)
	_escort_step()
	if not finale or not is_instance_valid(G.player): return
	var pl: Player = G.player
	if not G.side_has("fin_arrive") and G.state == G.State.PLAY and not G.transitioning:
		_fin_t += dt
		if _fin_t > 0.6: quest.arrive()
	if is_instance_valid(follower):   # Azorel, half a pace ahead
		var to := pl.pos + Vector2(50, 20) - follower.pos
		if to.length() > 60.0: follower.pos += to.limit_length(200.0 * dt)
	if not night or G.state != G.State.PLAY: return
	bell_cd = maxf(0.0, bell_cd - dt)
	night_t += dt
	if night_t >= DAWN_AFTER and is_instance_valid(mort): mort_down(mort)

func midnight() -> void:
	night = true; night_t = 0.0
	WorldBuilder.apply_darkness(self)
	var b := _prop("baron")
	var at := b.pos if b else spawn
	if b: remove_prop(b)
	Audio.sfx("bell", -2.0, 0.6)
	Hud.banner("MIDNIGHT", "He warned you. Hold him until first light. The Clock Tower bell pins him.")
	mort = spawn_enemy("strigoi_mort", at, VampireBoss)
	Audio.set_music("music_vlad", -6.0)

func night_line() -> String:
	return "Hold him until first light. Ring the Clock Tower bell to pin him, then strike. (Dawn in %d s)" % ceili(maxf(0.0, DAWN_AFTER - night_t))

func bell_ready() -> bool: return night and is_instance_valid(mort) and mort.stun_t2 <= 0.0 and bell_cd <= 0.0

func ring_bell() -> void:
	if not night or not is_instance_valid(mort):
		G.start_dialogue("The Clock Tower bell", ["The rope of the great bell. Seven wooden figures up there keep the days of the week; tonight they are all looking down."])
		return
	if bell_cd > 0.0:
		Hud.toast("The bell is still swinging back.")
		return
	bell_cd = 8.0
	mort.stun_t2 = 4.5
	Audio.sfx("bell", 0.0, 0.6)
	Fx.shake(0.3)
	Fx.ring(mort.pos, Color(1, 0.85, 0.5, 0.9), 140.0, 0.6)
	Hud.toast("DONG. The bell's voice pins him where he stands. Strike!")

## Worn down, or simply outlasted: either way the sky is going grey.
func mort_down(v: VampireBoss) -> void:
	if not night: return
	night = false
	G.boss = null
	var at := v.pos
	v.queue_free()
	mort = null
	G.side_add("fin_dawn")
	G.start_dialogue("First light", [
		"(Grey over the Clock Tower. A cock, somewhere in the lower town. The thing in front of you stops in the middle of a step, like a man who has forgotten why he came into a room.)",
		"(Then it is only him again. On his knees on the cobbles, in a coat two hundred years old, with a bandaged hand.)",
		"The baron: Did I hurt anyone? (No.) You are sure. (Yes.) ...Thank you. That is twice I have had to ask a stranger that. I do not want there to be a third.",
		"Two hundred years, hunter. I never asked for one of them. All I ever wanted was to stand up in a church beside somebody.",
		"Lorena, from the tower steps, with her arms folded: Then somebody had better bury him properly. As a groom. It is what he is owed, and it is the only thing that will hold.",
		"(The wedding of the dead: the unmarried are buried in their wedding clothes, with a fir tree standing where the bride should. Biertan refused it to him in 1321.)",
		"The baron: (very quietly) I should like that. If it is not too much trouble.",
	], func():
		G.player.coins += 50
		Audio.set_music("music_hub", -9.0)
		Hud.toast("A wedding of the dead wants a fir tree, a priest and a table.")
		Loader.goto_level("sighisoara", at))

func _prop(pid: String) -> Prop:
	for p in props:
		if is_instance_valid(p) and p.id == pid: return p
	return null

## Casa Vlad Dracul stands out on the square: ochre walls, a dark roof, the dragon sign over the door, lamps.
func _dracul_house(face: Vector2) -> void:
	var best: Dictionary = {}; var bd := INF
	for b in blocks:
		if b.style == "house" and b.c.distance_to(face) < bd:
			bd = b.c.distance_to(face); best = b
	if not best.is_empty():
		best["dracul"] = true
		best.h = maxf(best.h, 64.0)
	dracul_door = face + Vector2(60, 10)
	add_decor(face + Vector2(130, 6), "lamp_lit")
	add_torch(face + Vector2(60, 30), 260.0, Color(1, 0.6, 0.3), 0.8)

## Back to the painted citadel square under the clock tower.
func _to_town() -> void:
	if G.state != G.State.PLAY or G.transitioning or G.player.pos.distance_to(spawn) < 200.0: return
	Loader.goto_level("sig_town", load("res://scripts/levels/sig_town.gd").gate_spot())
