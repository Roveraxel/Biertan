## One-off edit of Sighișoara's baked layout (levels/layout/sighisoara.scn), 2026-12-18: Piața Cetății becomes a real
## square framed by houses, after Alex's reference picture. Run headless from godot/:
##   godot --headless -s tools/sig_square.gd
## Streets stop at the plaza edge, houses frame north/west/east (gaps where a street enters), the centre stays open
## (well, notice board, fire), life goes round the edges. Kept as a record of what was done to the snapshot.
extends SceneTree

const FRAME := false   # true: also clip streets and frame with houses (tried 2026-12-18: streets wrap the square, every plot hit one)

const PATH := "res://levels/layout/sighisoara.scn"
const K := 0.02
const PLAZA := Rect2(4150, 3060, 900, 790)
const HW := 200.0; const HD := 220.0   # frame house width and depth
const SLOTS := [   # front-edge centres; the house stands north of its front edge
	Vector2(4255, 3060), Vector2(4460, 3060), Vector2(4665, 3060), Vector2(4870, 3060),
	Vector2(4050, 3330), Vector2(4050, 3600), Vector2(4050, 3850),
	Vector2(5150, 3330), Vector2(5150, 3600), Vector2(5150, 3850)]
const DROP_HOUSES := ["house_203"]   # stood mid-square on the east side; its picture hid the tree, the crowd and the café
const KEEP_PROPS := ["town_notice_88", "town_well_12", "town_stall_14"]
const NEW_PROPS := [   # [sprite, x, y, radius, flip]; fitted to the open ground between the streets (tests/plan check)
	["tree_chestnut", 4700, 3225, 70.0, false],   # in front of the NE houses, not behind their pictures
	["cafe_open_red", 4800, 3400, 40.0, false], ["cafe_open_orange", 4935, 3405, 40.0, true],
	["cafe_open_orange", 4810, 3525, 40.0, false], ["cafe_open_red", 4945, 3530, 40.0, true],
	["town_stall", 4870, 3660, 55.0, true],   # the market keeps to the east edge; the middle stays open
	["handcart", 5000, 3610, 30.0, true], ["crate", 4790, 3700, 22.0, false], ["crate", 4975, 3690, 22.0, true],
	["barrels", 4520, 3590, 28.0, false],
	["flower_barrel_purple", 4455, 3555, 20.0, false], ["flower_barrel_pink", 4430, 3620, 20.0, false],
	["flower_barrel_pink", 4405, 3240, 20.0, false], ["flower_barrel_purple", 4615, 3150, 20.0, true], ["flower_barrel_pink", 5010, 3330, 20.0, false],
	["barrel", 4700, 3120, 16.0, false], ["barrels", 4935, 3135, 28.0, true],
	["street_bench", 4560, 3430, 30.0, false]]

func _initialize() -> void:
	var root_n: Node3D = (load(PATH) as PackedScene).instantiate()
	var plaza_poly := PackedVector2Array([PLAZA.position, Vector2(PLAZA.end.x, PLAZA.position.y), PLAZA.end, Vector2(PLAZA.position.x, PLAZA.end.y)])
	if FRAME: _frame(root_n, plaza_poly)
	_furnish(root_n)
	var pk := PackedScene.new(); pk.pack(root_n)
	print("SQUARE save ", ResourceSaver.save(pk, PATH))
	root_n.free()
	quit()

func _frame(root_n: Node3D, plaza_poly: PackedVector2Array) -> void:
	# 1. streets: the parts inside the plaza go (it is all paved); the rest end at its edge
	var rs := root_n.get_node("Roads")
	var kept_roads: Array = []   # [pts, width]
	for r in rs.get_children():
		var pts := PackedVector2Array()
		for p in r.get_children():
			if p is Marker3D: pts.append(Vector2((p.position.x + r.position.x) / K, (p.position.z + r.position.z) / K))
		var w := float(r.get_meta("width", 110.0)); var cob := bool(r.get_meta("cobble", true))
		var parts: Array = Geometry2D.clip_polyline_with_polygon(pts, plaza_poly)
		rs.remove_child(r); r.free()
		for part in parts:
			if part.size() < 2: continue
			var nr := Node3D.new(); nr.name = "road_%d" % rs.get_child_count()
			nr.set_meta("width", w); nr.set_meta("cobble", cob)
			rs.add_child(nr); nr.owner = root_n
			for q in part:
				var mk := Marker3D.new(); mk.position = Vector3(q.x * K, 0, q.y * K)
				nr.add_child(mk); mk.owner = root_n
			kept_roads.append([part, w])
	# 2. frame houses where no street passes (those gaps are the ways in)
	var feet: Array[Rect2] = []
	for s in SLOTS:
		var f := Rect2(s.x - HW / 2.0, s.y - HD, HW, HD)
		if _on_road(f, kept_roads): print("gap for a street at ", s); continue
		feet.append(f)
	# 3. houses inside the plaza or in a frame plot go
	var hs := root_n.get_node("Houses")
	var dropped := 0
	for mk in hs.get_children():
		var b: Dictionary = mk.get_meta("block", {})
		if str(b.get("style", "")) != "house": continue
		var hf := _foot(b)
		var hit := hf.intersects(PLAZA.grow(-10.0))
		for f in feet: hit = hit or hf.intersects(f.grow(10.0))
		if hit: hs.remove_child(mk); mk.free(); dropped += 1
	var rng := RandomNumberGenerator.new(); rng.seed = 18122026
	var n := 0
	for f in feet:
		var c := Vector2(f.get_center().x, f.end.y)
		var mk := Node3D.new(); mk.name = "house_sq_%d" % n
		var lk := "house_sq_%d" % n
		mk.position = Vector3(c.x * K, 0, c.y * K)
		mk.set_meta("lk", lk)
		mk.set_meta("block", {"c": c, "size": Vector2(HW, HD), "h": 48.0 + rng.randf() * 12.0, "style": "house", "angle": 0.0, "solid": true, "lk": lk})
		hs.add_child(mk); mk.owner = root_n
		n += 1
	print("FRAME houses dropped %d added %d" % [dropped, n])

func _furnish(root_n: Node3D) -> void:
	var hs := root_n.get_node("Houses")
	for nm in DROP_HOUSES:
		var h := hs.get_node_or_null(NodePath(nm))
		if h: hs.remove_child(h); h.free()
	# 4. props: the plaza is cleared but for the well, the notice board and Thomas's stall; then its edges are furnished
	var ps := root_n.get_node("Props")
	var cleared := 0
	for mk in ps.get_children():
		var p := Vector2(mk.position.x / K, mk.position.z / K)
		if PLAZA.grow(20.0).has_point(p) and not (str(mk.name) in KEEP_PROPS) or str(mk.name) == "tree_chestnut_0":
			ps.remove_child(mk); mk.free(); cleared += 1
	for i in NEW_PROPS.size():
		var e: Array = NEW_PROPS[i]
		var mk := Node3D.new(); mk.name = "sq_%s_%d" % [e[0], i]
		mk.position = Vector3(float(e[1]) * K, 0, float(e[2]) * K)
		mk.set_meta("lk", "sq_%s_%d" % [e[0], i]); mk.set_meta("sprite", e[0]); mk.set_meta("radius", e[3]); mk.set_meta("flip", e[4])
		ps.add_child(mk); mk.owner = root_n
	print("FURNISH props cleared %d added %d" % [cleared, NEW_PROPS.size()])

func _foot(b: Dictionary) -> Rect2:
	var a := deg_to_rad(float(b.get("angle", 0.0)))
	var up := Vector2(-sin(a), -cos(a)); var rt := Vector2(cos(a), -sin(a))
	var c: Vector2 = b.c; var sz: Vector2 = b.size
	var r := Rect2(c - rt * sz.x / 2.0, Vector2.ZERO)
	for q in [c + rt * sz.x / 2.0, c - rt * sz.x / 2.0 + up * sz.y, c + rt * sz.x / 2.0 + up * sz.y]: r = r.expand(q)
	return r

func _on_road(f: Rect2, roads: Array) -> bool:
	for rw in roads:
		var pts: PackedVector2Array = rw[0]; var half: float = rw[1] / 2.0 + 10.0
		for i in pts.size() - 1:
			for q in [f.position, f.end, Vector2(f.position.x, f.end.y), Vector2(f.end.x, f.position.y), f.get_center()]:
				if Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1]).distance_to(q) < half: return true
			# a street crossing the plot without touching its corners
			if Geometry2D.segment_intersects_segment(pts[i], pts[i + 1], f.position, f.end) != null: return true
			if Geometry2D.segment_intersects_segment(pts[i], pts[i + 1], Vector2(f.position.x, f.end.y), Vector2(f.end.x, f.position.y)) != null: return true
	return false
