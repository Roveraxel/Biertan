## The Tinsmiths' Tower from the inside, the night before the hunter comes with the key: the player is Lorena, and she is
## leaving. Four floors side by side on one picture. She has no blade: she hides, and he looks for his bride with great
## courtesy. Caught once, she bites him and he faints; after that he carries her back up a floor.
## Built in Blender (tools/blender/town/tintower.py). Entered from FinQuest.use("tower"), ends there too (fin_tower_open).
extends PaintedLevel

const DIR := "res://sprites/Scenes/tintower/"
const K := 1.025
const LAND := {4: Vector2(330, 318), 3: Vector2(672, 250), 2: Vector2(503, 612), 1: Vector2(690, 612)}   # where she stands when she reaches a floor
const WALKS := {
	3: [Vector2(740, 270), Vector2(985, 262), Vector2(985, 372), Vector2(800, 366)],
	2: [Vector2(180, 690), Vector2(330, 605), Vector2(470, 690), Vector2(290, 725)],
	1: [Vector2(1000, 665)]}
const HIDES := {3: [Vector2(742, 366), Vector2(900, 384)], 2: [Vector2(224, 668), Vector2(424, 612), Vector2(378, 722)], 1: [Vector2(860, 712)]}
const FLOOR := {4: Rect2(60, 40, 526, 380), 3: Rect2(586, 40, 540, 380), 2: Rect2(60, 420, 526, 400), 1: Rect2(586, 420, 540, 400)}
const SAY := Color(0.93, 0.80, 0.82)
const LINES := ["Madam? They've started on the soup.", "I had a list of the dances. I had it in 1321.", "It's quite all right. One's always late to one's own.", "There was going to be a cake. In the shape of a church.",
	"I do beg your pardon. I thought you were a barrel.", "Mother chose the hymns. I'm sorry about the hymns."]

var storey := 4
var got := {}
var hidden := false
var baron: PixelFigure
var bpos := Vector2.ZERO
var bface := Vector2(0, 1)
var leg := 0
var wait := 0.0
var seen := 0.0               # 0..1: how sure he is
var out_t := 0.0              # fainted for this long
var say_t := 4.0
var asleep := false
var bolts := 0
var calm := 0.0
var alarm: Label3D
var _lids := {}

func ambient() -> Color: return Color(0.66, 0.66, 0.78)

func build() -> void:
	title = "THE TINSMITHS' TOWER"
	subtitle = "The night before · Lorena"
	rng = NetRandom.new(1321)
	crisp = true
	cam_size = 640.0 * Fx.S
	occ_dir = DIR
	paint_setup(DIR + "picture.png", DIR + "walk.png", 1180, 1010, K)
	spawn = pv(LAND[4])
	add_prop("task", "sheets", "The bed", pv(Vector2(467, 306)), "E   Take the sheets")
	add_prop("task", "bar", "The window", pv(Vector2(237, 232)), "E   Try the bars")
	add_prop("task", "hatch4", "The hatch", pv(Vector2(277, 345)), "E   Lift the hatch")
	add_prop("task", "snips", "The workbench", pv(Vector2(832, 262)), "E   Look on the bench")
	add_prop("task", "hatch3", "The hatch", pv(Vector2(1040, 352)), "E   Lift the hatch")
	add_prop("task", "tallow", "A tallow candle", pv(Vector2(400, 612)), "E   Take the candle")
	add_prop("task", "hatch2", "The hatch", pv(Vector2(160, 700)), "E   Lift the hatch")
	add_prop("task", "bolts", "The door", pv(Vector2(840, 588)), "E   Draw a bolt")
	for f in HIDES:
		for i in HIDES[f].size(): add_prop("task", "hide%d%d" % [f, i], "Behind here", pv(HIDES[f][i]), "E   Hide")
	add_torch(pv(Vector2(277, 270)), 260.0, Color(1, 0.72, 0.42), 0.6)
	add_torch(pv(Vector2(1030, 320)), 260.0, Color(1, 0.6, 0.3), 0.7)
	baron = PixelFigure.make(["vampire"], 1.4)
	add_child(baron)
	baron.visible = false
	alarm = Label3D.new()
	alarm.billboard = BaseMaterial3D.BILLBOARD_ENABLED; alarm.no_depth_test = true; alarm.pixel_size = 0.012; alarm.font_size = 48; alarm.outline_size = 12
	baron.add_child(alarm)
	alarm.position = Vector3(0, 2.0, 0)

func on_enter() -> void:
	super()
	G.player.unarmed = true
	G.player.guise = "npc_lorena"
	var dog := prop_by_id("azorel")
	if dog: remove_prop(dog)
	Audio.set_music("music_vlad", -14.0)
	for f in FLOOR:   # the other floors are out of sight
		var r: Rect2 = FLOOR[f]
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(r.size.x * SX * Fx.S, r.size.y * SY * Fx.S)
		q.mesh = pm; q.position = Fx.to3(pv(r.get_center()), 0.02)
		var mt := Mats.unlit(Color(0.043, 0.035, 0.055)); mt.no_depth_test = true; mt.render_priority = 120; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		q.material_override = mt
		add_child(q)
		_lids[f] = q
	_lids[storey].visible = false
	for f in [3, 2, 1]:   # testing: straight to a floor
		if G.side_has("tt_%d" % f): _go.call_deferred(f); return
	_open.call_deferred()

func _open() -> void:
	while G.transitioning: await get_tree().process_frame
	if not is_inside_tree(): return
	G.start_dialogue("Lorena", [
		"Right. (She tries the door. She tries it again, with a chair.)", "He'll come. He'll come up that road with his face on, and the dog, and he'll stand under the window and say nothing for a while.",
		"I'm not sitting here for THAT.", "(Below, somebody's walking about. He's humming a wedding march. He's got as far as the second verse.)"])

# ------------------------------------------------------------------ the quest of one night

func talk(_npc: String) -> bool: return false
func marker(_npc: String) -> bool: return false
func pending(p: Prop) -> bool: return p.id == _next()

func _next() -> String:
	match storey:
		4: return "sheets" if not got.has("sheets") else ("bar" if not got.has("bar") else "hatch4")
		3: return "snips" if not got.has("snips") else "hatch3"
		2: return "tallow" if not got.has("tallow") else "hatch2"
	return "bolts"

func target() -> Array:
	var p := prop_by_id(_next())
	return [p.pos, p.display] if p else []

func objective() -> String:
	match storey:
		4: return "Get out of the loft. You need something to climb down, and something to lift the hatch."
		3: return "The workshop. The hatch is wired shut. (Hide, and he walks past.)"
		2: return "The store. The hatch squeals. It wants grease."
	return "The door. Three bolts. He is asleep in the chair. (%d/3)" % bolts

func use(p: Prop) -> void:
	if hidden: return
	if p.id.begins_with("hide"):
		if storey == int(p.id.substr(4, 1)): _hide(p)
		return
	match p.id:
		"sheets": _take("sheets", ["(Three sheets and a bolster. Good linen. There's a B on it, with a crown.)", "It'll do for me, then."], "A rope of bedsheets.")
		"bar": _take("bar", ["(The mortar's four hundred years old. So's the bar. It comes out like a tooth.)", "(The next one comes out as well. You could get your head through. Then you look down.)", "No."], "An iron bar.")
		"hatch4":
			if got.has("sheets") and got.has("bar"): _down(3, ["(You get the bar under it, and lean.)", "(You tie the sheets to the bed. Granny's knot. Granny got out of worse.)"])
			else: G.start_dialogue("The hatch", ["(It's heavy, and it's a long way down. You want something to lift it with, and something to hold on to.)"])
		"snips": _take("snips", ["(Pots, spoons, a christening mug with the wrong name on it. Tin snips.)", "I'll bring them back."], "Tin snips.")
		"hatch3":
			if got.has("snips"): _down(2, ["(Snip.)", "(Below, the humming stops. Then it starts again, a bit nearer.)"])
			else: G.start_dialogue("The hatch", ["(Wired shut, with a neat little bow. This is a tinsmiths' tower. There'll be something on the bench.)"])
		"tallow": _take("tallow", ["(Mutton fat. You can smell the sheep.)"], "A lump of tallow.")
		"hatch2":
			if got.has("tallow"): _down(1, ["(You do the hinges, and then your nose, by accident.)", "(It opens without a sound. You've never been so proud of anything.)"])
			else:
				G.start_dialogue("The hatch", ["(It SQUEALS.)", "(You put it down again. Everything's very quiet. Somebody says \"Madam?\")"])
				seen = 0.0; wait = 0.0; leg = 0; out_t = 0.0
		"bolts": _bolt()

func _take(what: String, lines: Array, said: String) -> void:
	if got.has(what): return
	G.start_dialogue("Lorena", lines, func():
		got[what] = true
		Audio.sfx("coin", -6.0)
		Hud.toast(said))

func _down(to: int, lines: Array) -> void:
	G.start_dialogue("Lorena", lines, func(): _go(to))

func _go(to: int) -> void:
	G.transitioning = true
	await Hud.fade_to(1.0, 0.25)
	storey = to
	for f in _lids: _lids[f].visible = f != to
	G.player.pos = pv(LAND[to]); G.player.vel = Vector2.ZERO
	get_tree().current_scene.snap_camera()
	seen = 0.0; out_t = 0.0; leg = 1; wait = 0.6; say_t = 2.0; calm = 1.5
	asleep = to == 1 and bolts < 2
	baron.visible = WALKS.has(to)
	if WALKS.has(to): bpos = pv(WALKS[to][0] if to == 1 else WALKS[to][2])
	bface = Vector2(0, 1)
	_put_baron(0.0)
	Audio.sfx("step_wood", -2.0)
	await Hud.fade_to(0.0, 0.25)
	G.transitioning = false
	Hud.toast({3: "He is up here. Keep out of his sight, or hide.", 2: "It is dark. He is here before you.", 1: "The ground floor. The door."}.get(to, ""))

# ------------------------------------------------------------------ hiding, and being looked for

func _hide(p: Prop) -> void:
	hidden = true
	G.input_block = 0.25
	G.player.frozen = true
	G.player.pos = p.pos
	G.player.fig.visible = false
	Audio.sfx("step_wood", -8.0, 1.2)
	Hud.toast("Hidden. Press E to come out.")

func _come_out() -> void:
	hidden = false
	G.player.frozen = false
	G.player.fig.visible = true

func _process(dt: float) -> void:
	super(dt)
	if not is_instance_valid(G.player) or G.state != G.State.PLAY or G.transitioning: return
	if hidden and G.input_block <= 0.0 and Input.is_action_just_pressed("interact"):
		G.input_block = 0.25
		_come_out()
	if not baron.visible: return
	calm = maxf(0.0, calm - dt)
	if out_t > 0.0:
		out_t -= dt
		if out_t <= 0.0:
			baron.set_lying(false)
			calm = 1.0
			Fx.text(bpos, "I'm so sorry. Did I nod off?", SAY, 80.0)
		return
	if asleep:
		_put_baron(dt)
		return
	_walk_baron(dt)
	_look(dt)

func _walk_baron(dt: float) -> void:
	var way: Array = WALKS[storey]
	var to := pv(way[leg % way.size()]) if storey != 1 else G.player.pos
	var d := to - bpos
	var v := Vector2.ZERO
	if wait > 0.0: wait -= dt
	elif d.length() < 14.0:
		leg += 1; wait = 1.1 + rng.f() * 0.9
	else:
		v = d.normalized() * (105.0 if storey != 1 else 80.0) * (0.35 if seen > 0.05 else 1.0)
		bpos += v * dt
	if v != Vector2.ZERO: bface = v.normalized()
	elif wait > 0.0: bface = bface.rotated(sin(Time.get_ticks_msec() * 0.002) * dt * 1.6)   # he looks about him
	say_t -= dt
	if say_t <= 0.0:
		say_t = 7.0 + rng.f() * 4.0
		Fx.text(bpos, LINES[int(rng.f() * LINES.size()) % LINES.size()], SAY, 90.0)
	_put_baron(dt, v)

func _put_baron(dt: float, v := Vector2.ZERO) -> void:
	baron.position = Fx.to3(bpos)
	baron.tick("move", v, bface, dt)
	alarm.text = "zzz" if asleep else ("!" if seen > 0.6 else ("?" if seen > 0.08 else ""))
	alarm.modulate = Color(1, 0.35, 0.3) if seen > 0.6 else Color(1, 0.92, 0.7)

func _look(dt: float) -> void:
	var to: Vector2 = G.player.pos - bpos
	var sees: bool = not hidden and calm <= 0.0 and (to.length() < 62.0 or to.length() < 260.0 and absf(bface.angle_to(to)) < 0.85)
	seen = clampf(seen + dt * (1.5 if to.length() < 140.0 else 0.95) if sees else seen - dt * 0.7, 0.0, 1.0)
	if sees: bface = bface.slerp(to.normalized(), minf(1.0, dt * 3.0)) if to.length() > 1.0 else bface
	if seen >= 1.0: _caught()

func _caught() -> void:
	seen = 0.0
	if storey == 1:
		_last_bite()
		return
	if not got.has("bitten"):
		got["bitten"] = true
		G.start_dialogue("The baron", [
			"There you are. You've lost a shoe. No, you haven't. Forgive me. (He holds out his hand.) My bride.",
			"(You bite it.)", "(He looks at his finger. He looks at you. He says \"Oh\", and goes over like a wardrobe.)", "Lorena: ...Hello?", "(He's breathing. Well. He isn't, but he's not doing it in the same way as before.)"], func(): _faint(12.0))
	else:
		G.start_dialogue("The baron", [["There you are. The stairs are no place for that dress. (He carries you back up. He's very careful about your head.)",
			"Not that finger, please. (He carries you back up. He asks if you're warm enough.)", "They'll wait. They've waited this long. (He carries you back up. He's humming.)"][int(rng.f() * 3.0) % 3]], func(): _go(storey))

func _faint(t: float) -> void:
	out_t = t
	alarm.text = ""
	baron.set_lying(true)
	Audio.sfx("step_wood", 0.0, 0.5)
	Hud.toast("He has fainted. Go!")

# ------------------------------------------------------------------ the door

func _bolt() -> void:
	if out_t <= 0.0 and not asleep: return   # not with him at her shoulder
	bolts += 1
	Audio.sfx("step_wood", -2.0, 0.7 + 0.1 * bolts)
	if bolts == 1: Hud.toast("The first bolt. He turns over in the chair.")
	elif bolts == 2:
		asleep = false; calm = 0.6; seen = 0.0
		Hud.toast("The second bolt SHRIEKS.")
		Fx.text(bpos, "Madam?", SAY, 90.0)
	else: _out()

func _last_bite() -> void:
	G.start_dialogue("The baron", [
		"(He's between you and the door. He's straightened his collar.)", "You came down. I knew you would. They said, she's got cold feet, and I said, no, no.",
		"Lorena: Who told you I was your bride?", "(He opens his mouth. Nothing comes out. It goes on not coming out. He puts his hand up to his throat, as if there was a string there.)",
		"Lorena: Somebody TOLD you. Somebody said, she's in Viscri, go and get her. Who?", "He... feeds... (He looks frightened. It makes him about nineteen.) I was to have been married in the morning.",
		"Lorena: I know, love.", "(She does feel bad about it. She bites him anyway.)"], func():
			_faint(60.0)
			Hud.toast("The last bolt."))

func _out() -> void:
	G.start_dialogue("Lorena", ["(It goes. You put your shoulder to the door. It doesn't move.)", "(It's locked on the OUTSIDE.)", "(You say something your grandmother taught you. Then you sit down on the step with the candlestick, next to him, and wait till one of them wakes up or turns up.)",
		"(It gets light. There's a dog barking. There's a key in the lock.)"], func():
			G.side_add("fin_tower_open")
			Loader.card = "In the morning."
			Loader.goto_level("sighisoara", FinQuest.tower_step if FinQuest.tower_step != Vector2.ZERO else null))
