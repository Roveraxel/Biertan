## Biertan (Birthälm): the covered stair up the hill, three rings of wall, the marriage prison against the
## outer wall, and the hall church on top. By day it is a busy, friendly place with the baron's table laid in
## the middle ring; by night (once the hunter has said what the baron is) the gates shut and each ring has its guard.
## Built in Blender, tools/blender/town/biertanfort.py, on these same coordinates.
extends ModelledVillage

const Z := 1.5   # the fortress was first laid out at two thirds of this size; absolute points below are scaled by Z
const C := Vector2(1950, 1725)
const RX := [1575.0, 1080.0, 630.0]
const RY := [1350.0, 900.0, 480.0]
const GATE_DEG := [90.0, 20.0, 270.0]
const GATE_WIDTH := 150.0

var gates: Array[Gate] = []
var guard: Array = [[], [], []]
var spouse1: Prop
var spouse2: Prop
var _seen_t := 0.0

static func on_ring(i: int, deg: float, extra := 0.0) -> Vector2:
	var a := deg_to_rad(deg)
	return C + Vector2((RX[i] + extra) * cos(a), (RY[i] + extra) * sin(a))

static func in_band(i: int, deg: float, t := 0.5) -> Vector2:
	var a := deg_to_rad(deg)
	var rx: float = lerpf(RX[i + 1], RX[i], t) if i < 2 else lerpf(420.0, RX[2], t)
	var ry: float = lerpf(RY[i + 1], RY[i], t) if i < 2 else lerpf(220.0, RY[2], t)
	return C + Vector2(rx * cos(a), ry * sin(a))

func ambient() -> Color:
	return Color(0.95, 0.9, 0.82).lerp(Color(0.12, 0.14, 0.3), 0.85 if BtQuest.night() else 0.35)

func build() -> void:
	var night := BtQuest.night()
	title = "BIERTAN"
	subtitle = "Birthälm · The Locked Door" if night else "Birthälm · The Baron's Table"
	quest = BtQuest.new()
	rng = NetRandom.new(1519)
	cam_size = 900.0 * Fx.S
	lay("biertanfort", 3864.0, 3864.0)
	ground = Color("262a20")
	spawn = Vector2(1300, 2780) * Z
	for i in 3:   # the three gates
		var a := deg_to_rad(GATE_DEG[i])
		var tangent := Vector2(-RX[i] * sin(a), RY[i] * cos(a))
		var gate := Gate.make(self, on_ring(i, GATE_DEG[i]), Vector2(GATE_WIDTH + 10.0, 40.0), -rad_to_deg(tangent.angle()))
		gates.append(gate)
		if not night or G.side_has("bt_bolt%d" % i): gate.open()
		add_torch(on_ring(i, GATE_DEG[i], 70.0), 200.0, Color(1, 0.45, 0.3), 0.6)
	add_brazier(Vector2(C.x - 150, C.y + 168))
	add_brazier(Vector2(C.x + 150, C.y + 168))
	add_torch(Vector2(C.x, C.y + 170), 240.0, Color(1, 0.6, 0.35), 0.8)
	add_prop("task", "church", "The church door", Vector2(C.x, C.y + 160), "E   Enter the church")
	add_prop("task", "down", "Back down the hill", Vector2(1300, 2860) * Z, "E   Go back down to the road")
	# the marriage prison: a little tower against the outer wall, west of the gate
	var prison := in_band(0, 125.0, 0.75)
	add_prop("task", "prison", "The marriage prison", prison + Vector2(0, 86), "E   The marriage prison")
	if not night:
		var inw := (C - prison).normalized() * 190.0   # in front of the prison, toward the middle: clear of the wall
		spouse1 = add_prop("npc", "spouse1", "A husband", prison + inw + Vector2(-60, 0), "E   Talk to them", Color("6a5a4a"))
		spouse2 = add_prop("npc", "spouse2", "A wife", prison + inw + Vector2(60, 10), "E   Talk to them", Color("7a5a5a"))
	if night: _guards()
	else: _day()

## Biertan by day: the market at the foot of the stair, the baron's table by the church, one thing in each wall.
func _day() -> void:
	var has := func(f: String) -> bool: return G.side_has(f)
	var fled: bool = has.call("bt_fled")
	for it in [["market1", "A woman with a basket", Vector2(1040, 2700) * Z], ["market2", "The chestnut seller", Vector2(1560, 2730) * Z], ["market3", "An old man", Vector2(930, 2560) * Z]]:
		add_prop("npc", it[0], it[1], it[2], "E   Talk")
	add_decor(Vector2(1610, 2700) * Z, "barrel"); add_decor(Vector2(1000, 2760) * Z, "crate"); add_decor(Vector2(880, 2600) * Z, "bench")
	add_torch(Vector2(1300, 2650) * Z, 420.0, Color(1, 0.75, 0.5), 0.6)
	# Laurențiu and Magda, by the old graves in the middle ring (at the foot of the stair once it is over)
	var gr := in_band(1, 195.0)
	add_prop("task", "grave", "An old grave", gr + Vector2(0, 30), "E   Look at the grave")
	var cart := Vector2(1480, 2800) * Z if fled else gr + Vector2(150, 60)
	add_decor(cart + Vector2(0, -40), "handcart", 30.0)
	var v := add_prop("npc", "bvlad", "Laurențiu", cart + Vector2(-55, 30), "E   Speak with Laurențiu")
	var mg := add_prop("npc", "bmagda", "Magda", _clear(cart + (Vector2(55, 30) if fled else Vector2(10, -95))), "E   Speak with Magda")
	v.facing = Vector2(1, 0); mg.facing = Vector2(-1, 0)
	add_prop("clue", "kennel", "A kennel", in_band(0, 62.0) + Vector2(0, 50), "E   Look at the kennel")
	# the sexton's house in the inner ring, the best house inside the walls
	var sh := in_band(2, 150.0)
	add_prop("task", "ledger", "The Keeper's house", sh + Vector2(0, 85), "E   Look inside")
	if fled: return
	# the baron's table
	var tb := in_band(1, 62.0)
	for cx in [-230.0, 230.0]:
		for cy in [-125.0, 105.0]:
			add_decor(tb + Vector2(cx, cy), "lantern_iron", 10.0)
			add_torch(tb + Vector2(cx, cy - 10.0), 160.0, Color(1, 0.7, 0.4), 0.5)
	add_decor(tb + Vector2(-160, 95), "bench", 20.0); add_decor(tb + Vector2(160, 95), "bench", 20.0, true)
	add_decor(tb, "long_feast", 50.0)
	add_decor(tb + Vector2(-90, -10), "wine_mug")
	add_torch(tb, 380.0, Color(1, 0.7, 0.4), 0.8)
	add_prop("clue", "salt", "The baron's table", tb + Vector2(-140, 70), "E   Look at the table")
	add_prop("clue", "wine", "The baron's cup", tb + Vector2(120, 70), "E   Look at his cup")
	add_prop("clue", "garlic", "The kitchen", in_band(1, 38.0) + Vector2(0, 60), "E   Look round the kitchen")
	for i in 3: add_prop("npc", "servant", "A servant", tb + Vector2(-160 + i * 160, -95), "E   Talk")
	add_prop("clue", "servant", "The servants", tb + Vector2(0, -60), "E   Look at the servants")
	if not has.call("ion_home"):
		spots["ioncell"] = in_band(1, 24.0, 0.3)
		add_decor(spots["ioncell"], "grating")
		add_prop("task", "ioncell", "The baron's cellar", spots["ioncell"] + Vector2(0, 40), "E   Open the cellar")
		if has.call("ion_free"): ionut_out()
		add_prop("task", "tilecart", "A cart of tiles", Vector2(1700, 2790) * Z, "E   Look at the cart")
	var at_door: bool = has.call("bt_supper")
	var where := Vector2(1300, 2540) * Z
	if has.call("bt_invited"): where = tb + Vector2(230, 20)
	if at_door: where = Vector2(C.x - 80, C.y + 200)
	add_prop("npc", "baron", "The baron of Biertan", where, "E   Speak with the baron", Color("5a2030"))
	add_prop("npc", "bsexton", "The Keeper", Vector2(C.x - 200, C.y + 205) if at_door else sh + Vector2(110, 80), "E   Speak with the Keeper", Color("3a3430"))

## The baron walks up to his table once the hunter has been asked.
func seat_baron() -> void:
	var b := _prop("baron")
	if b: b.pos = in_band(1, 62.0) + Vector2(230, 20)
	spots["baron"] = in_band(1, 62.0) + Vector2(230, 20)

func _prop(pid: String) -> Prop:
	for p in props:
		if is_instance_valid(p) and p.id == pid: return p
	return null

## Biertan by night: the guards of the three walls.
func _guards() -> void:
	var has := func(f: String) -> bool: return G.side_has(f)
	if not has.call("bt_bolt0"):
		# each wall's guards wait in front of its gate, on the side the hunter comes from
		for i in 3: _guard(0, "thrall", on_ring(0, 72.0 + i * 12.0, 170.0))
		var lair := on_ring(0, 55.0, 330.0)
		for o in [Vector2(-120, -60), Vector2(110, -90), Vector2(150, 70), Vector2(-90, 100)]:
			var w := _guard(0, "wolf", lair + o)
			w.aggro = 1.0; w.flee_low = true
			w.fled.connect(func(_e): _guard_down(0))
		add_trigger(Rect2(lair.x - 260, lair.y - 220, 520, 440), func():
			var any := false
			for e in guard[0]:
				if is_instance_valid(e) and e.kind == "wolf" and e.aggro < 10.0:
					e.aggro = 3000.0; e.state = "chase"; any = true
			if any:
				Audio.sfx("howl", -6.0, 0.9)
				Hud.toast("Rot-eyed wolves rise out of the bracken."))
	if not has.call("bt_bolt1"):
		for d in [-5.0, 12.0, 30.0, 45.0]:
			var gp := in_band(0, d, 0.45)
			_guard(1, "moroi", gp)
		for d in [5.0, 38.0]: _guard(1, "strigoi", in_band(0, d, 0.6))
	if not has.call("bt_bolt2"):
		for d in [250.0, 290.0]: _guard(2, "thrall", in_band(1, d))   # the baron's grey servants
		var s := _guard(2, "sexton", in_band(1, 270.0, 0.6))
		s.hp = 260.0; s.max_hp = 260.0; s.dmg = 18.0
		s.flee_low = true   # he does not stay to lose
		s.fled.connect(func(_e):
			Hud.toast("\"He's got my LEGS, hunter!\" The Keeper drops his keys and runs for the wall.")
			_guard_down(2))
		s.call_thralls.connect(func(_e):
			for o in [Vector2(-120, 0), Vector2(120, 0)]: _guard(2, "thrall", in_band(1, 270.0, 0.6) + o))

func _guard(ring: int, kind: String, g: Vector2) -> Enemy:
	var e := spawn_enemy(kind, free_spot(g))
	guard[ring].append(e)
	if kind != "wolf" or ring != 0: e.died.connect(func(_e): _guard_down(ring))
	spots["guard%d" % ring] = g
	return e

func _guard_down(ring: int) -> void:
	for e in guard[ring]:
		if is_instance_valid(e) and e.hp > 0.0 and not e.fleeing and not e.fainted: return
	if G.side_has("bt_bolt%d" % ring): return
	G.side_add("bt_bolt%d" % ring)
	gates[ring].open()
	Audio.sfx("ward")
	Hud.banner("THE %s GATE OPENS" % ["OUTER", "MIDDLE", "INNER"][ring],
		["The wolves are gone into the bracken. Up by the middle gate, the old graves are not quiet.", "The graves are still. Above you, the baron's own servants line the inner wall.", "The last gate. The church door stands in front of you, and behind it the door of 1515."][ring])

## Ionuț comes up out of the cellar.
func ionut_out() -> void:
	add_prop("npc", "ionut", "Ionuț", spots["ioncell"] + Vector2(60, 70), "E   Speak with Ionuț", Color("4a6a3a"))

## Ionuț goes down to Laurențiu's cart and home.
func ionut_leaves() -> void:
	var p := _prop("ionut")
	if p: p.walk(find_path(p.pos, on_ring(1, 20.0), 8.0, p), 150.0, func(): p.retire())

func reconciled() -> void:
	var prison := in_band(0, 125.0, 0.75)
	var inw := (C - prison).normalized() * 260.0
	if is_instance_valid(spouse1): spouse1.pos = prison + inw + Vector2(-30, 0)
	if is_instance_valid(spouse2): spouse2.pos = prison + inw + Vector2(30, 0)
	spots["spouse1"] = prison + inw + Vector2(-30, 0)

func _process(dt: float) -> void:
	super(dt)
	var due := not G.side_has("bt_arrive") or (BtQuest.night() and not G.side_has("bt_night_seen"))
	if not due or G.state != G.State.PLAY or G.transitioning:
		_seen_t = 0.0
		return
	_seen_t += dt
	if _seen_t > 0.6: quest.arrive()

## The nearest spot to p that no wall or block covers.
func _clear(p: Vector2) -> Vector2:
	for r in [0.0, 50.0, 90.0, 130.0, 180.0]:
		for i in 8:
			var q := p + Vector2(r, 0).rotated(i * PI / 4.0)
			if is_free(q, 40.0): return q
	return p
