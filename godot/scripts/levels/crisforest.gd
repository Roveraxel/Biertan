## Muma Pădurii's wood, west of Criș: a pack lying up by the path, four snares (the last holds a bear), the
## old oak, and on the way home a rot-touched pack whose alpha carries the mark. No wolf is killed here.
## Built in Blender, tools/blender/town/crisforest.py.
extends ModelledVillage

const MAGDA_COL := Color(1, 0.85, 0.7)

var pack: Array[Enemy] = []
var hunt: Array[Enemy] = []
var bear: Enemy
var hunting := false
var fled := 0
var hunt_total := 0
var magda_thrown := false
var mark_t := 0.0
var runners: Array[Dictionary] = []

func build() -> void:
	title = "THE FOREST OF CRIȘ"
	subtitle = "Muma Pădurii's wood"
	quest = CsQuest.new()
	rng = NetRandom.new(1453)
	by_hour = true; pace = 1.1
	cam_size = 820.0 * Fx.S
	lay("crisforest", 5152.0, 1932.0)
	ground = Color("20261a")
	spawn = at(130, 505)
	add_prop("task", "exit", "Back to Criș", at(60, 510), "")
	add_trigger(area(0, 400, 16, 640), leave)
	if not G.side_has("cs_pack1"): _den()
	_snares()
	_oak()
	if G.side_has("cs_muma") and not G.side_has("cs_wolves"): _start_hunt()

func _den() -> void:   # the first pack, lying up in the undergrowth by the path in
	for o in [Vector2(500, 425), Vector2(690, 430), Vector2(700, 520), Vector2(520, 540)]:
		var w := spawn_enemy("wolf", at(o.x, o.y))
		w.aggro = 1.0; w.flee_low = true
		w.fled.connect(func(_e): _pack_fled())
		pack.append(w)
	add_trigger(area(440, 370, 750, 580), _wake_pack)

func _snares() -> void:
	var fox := at(955, 405); var deer := at(1262, 562); var owl := at(1575, 455); var trap := at(1930, 408)
	if not G.side_has("cs_fox"):
		add_decor(fox, "fox_snare"); add_prop("task", "fox", "A fox in a snare", fox + Vector2(0, 50), "E   Prise the wire open")
	if not G.side_has("cs_deer"):
		add_decor(deer, "deer_snare"); add_prop("task", "deer", "A deer in a snare", deer + Vector2(0, 50), "E   Cut the rope")
	if not G.side_has("cs_owl"):
		add_decor(owl, "owl_snare"); add_prop("task", "owl", "An owl in a net", owl + Vector2(0, 50), "E   Untangle the net")
	if G.side_has("cs_bear"): return
	add_decor(trap + Vector2(80, 40), "leg_trap")
	if G.side_has("cs_bear_down"):
		_bear_down(trap)
		return
	bear = spawn_enemy("snarebear", trap)
	bear.aggro = 0.0
	bear.died.connect(func(_e): _bear_down(bear.pos))
	add_prop("task", "bear", "Something big in a snare", trap + Vector2(0, 150), "E   Go closer")

func _oak() -> void:
	var oak := at(2340, 452)
	add_decor(oak + Vector2(60, -20), "oak_twig")
	add_decor(oak + Vector2(-220, 130), "forest_offerings", 0.2)
	add_decor(oak + Vector2(230, -20), "witch_effigy", 0.25)
	add_torch(oak, 340.0, Color(0.65, 0.85, 0.55), 0.35)
	if not G.side_has("cs_muma"): add_prop("npc", "muma", "Muma Pădurii", oak, "E   Face her", Color("4a5a3a"))

func _prop(pid: String) -> Prop:
	for p in props:
		if is_instance_valid(p) and p.id == pid: return p
	return null

func _drop(pid: String) -> void:
	var p := _prop(pid)
	if p: remove_prop(p)

# ------------------------------------------------------------------ pack one, and Magda

func _wake_pack() -> void:
	var any := false
	for w in pack:
		if is_instance_valid(w) and w.aggro < 10.0:
			w.aggro = 2000.0; w.state = "chase"; any = true
	if not any: return
	Audio.sfx("howl", -6.0)
	Hud.toast("The undergrowth comes alive.")
	# Magda, who got here first, comes the other way at a dead run
	var from := at(800, 470)
	_run(add_prop("npc", "magda", "Magda", from, "", Color("8a3a4a")), from, at(60, 505), 2.2, "VLAAAAAD!!!")

func _run(who: Prop, from: Vector2, to: Vector2, secs: float, shout: String) -> void:
	Fx.text(from, shout, MAGDA_COL, 70.0)
	runners.append({who = who, from = from, to = to, secs = secs, shout = shout, t = 0.0})

func _pack_fled() -> void:
	for w in pack:
		if is_instance_valid(w) and not w.fleeing: return
	if not G.side_has("cs_pack1"):
		G.side_add("cs_pack1")
		Hud.toast("The pack breaks and runs. Not one of them dead.")

# ------------------------------------------------------------------ the snares and the bear

func free_animal(p: Prop) -> void:
	var lines: Array
	match p.id:
		"fox": lines = ["(It bites you. Twice. Then it holds still and looks somewhere else, like a man at the barber's.)", "(The wire's off. It's gone before you've stood up.)"]
		"deer": lines = ["(In to the knees. You talk to it the way you talk to sheep. You tell it about cheese.)", "(One cut.)", "(It stops at the edge and looks back. You wave. You're glad nobody saw.)"]
		_: lines = ["(An owl in a fowler's net, wings all wrong. It clacks at you.)", "> I know. I know.", "(Strand by strand. When it's out it walks round you once, on foot, very angry, and then remembers that it can fly.)"]
	G.start_dialogue(p.display, lines, func():
		G.side_add("cs_" + p.id)
		for d in decors.duplicate():
			if is_instance_valid(d) and d.sprite_name == p.id + "_snare": remove_decor(d)
		remove_prop(p)
		Audio.sfx("blip", -6.0, 1.2)
		Hud.toast("Freed %d/4" % (CsQuest.freed() + (1 if G.side_has("cs_bear") else 0))))

func wake_bear() -> void:
	if not is_instance_valid(bear) or bear.aggro > 10.0: return
	G.start_dialogue("The last snare", [
		"(Brown, and bigger than the cart. A trap on the hind leg. The leaves are trodden flat all round: that's days.)",
		"(It looks at you, and it looks at the chain, and the chain goes.)",
		"(Azorel gets in front of you.)", "> No. No, no. Azorel!",
	], func():
		bear.aggro = 3000.0; bear.state = "chase"
		Audio.sfx("boss_roar", -2.0, 0.7)
		Hud.banner("THE BEAR IN THE SNARE", "Beat it back. Don't kill it.")
		_drop("bear"))

func _bear_down(at: Vector2) -> void:
	if not G.side_has("cs_bear_down"):
		G.side_add("cs_bear_down")
		Hud.toast("The bear sinks down, panting. Now free it.")
	add_prop("task", "bandage", "The bear", at + Vector2(0, 80), "E   Free and bandage the bear")

func bandage_bear() -> void:
	G.start_dialogue("The bear", [
		"(Boot on one side, both hands on the other. It watches your hands. It could have them if it liked.)",
		"(You tear a strip off your shirt and tie it. A bow, because that's what your fingers do.)",
		"(It smells the bow. It smells you. It looks at your face as if it meant to know it again.)",
		"(Then it goes home.)",
	], func():
		G.side_add("cs_bear")
		if is_instance_valid(bear): bear.queue_free()
		for e in Enemy.fainted_ones.duplicate():
			if is_instance_valid(e) and e.kind == "snarebear": e.queue_free()
		_drop("bandage")
		Hud.toast("Freed %d/4" % (CsQuest.freed() + 1)))

# ------------------------------------------------------------------ Muma Pădurii

func meet_muma() -> void:
	if not CsQuest.all_freed():
		G.start_dialogue("Muma Pădurii", ["(There's an old woman under the oak. You took her for part of it.)", "There's things of mine hanging in your wire.", "> It's not my wire.", "It's never anybody's wire. Come back when they're down."])
		return
	if G.side_has("cs_muma"): return
	G.start_dialogue("Muma Pădurii", [
		"(She stands up. She goes on standing up for a while.)",
		"Four. And the bear. He'd have had your face off.", "> He thought about it.", "He thinks slowly. It's saved a lot of people.",
		"Three oaks, for a lord's staircase. I had one of them since before there was a church. And not one of them came and said, listen, we need a roof.",
		"> Would you have said yes?", "(She looks at you.) Nobody's ever tried it.",
		"> They've gone mad down there. They say it's you.",
		"Me? (She laughs. A branch comes down somewhere.) It's the bread, boy.",
		"> And the wolves?",
		"(She stops.)", "No. That's not the bread. Somebody's put something in the ground by their den. In a little bag. I can't pick it up. It isn't mine and it isn't anybody's. It smells of a man who washes a lot.",
		"You've got something on your hands too. But you know about yours.",
		"(She breaks a twig off the oak, asks its pardon, and pushes it in your coat.)", "Go home by the path. If they come, don't run. They don't want to. They'll be glad if you stop them.",
	], func():
		G.side_add("cs_muma")
		_drop("muma")
		Audio.sfx("howl", -4.0, 0.8)
		_start_hunt())

# ------------------------------------------------------------------ pack two, rot-touched

func _start_hunt() -> void:
	hunting = true; fled = 0; hunt.clear()
	for g in [at(1900, 440), at(1960, 520), at(1580, 440), at(1600, 520), at(1280, 540), at(1180, 500)]:
		var w := spawn_enemy("wolf", g)
		w.hp = 26.0; w.max_hp = 26.0; w.speed = 165.0; w.aggro = 3000.0; w.state = "chase"; w.flee_low = true
		w.fled.connect(func(_e): _hunt_fled())
		hunt.append(w)
	var a := spawn_enemy("wolf", at(1420, 505))
	a.hp = 70.0; a.max_hp = 70.0; a.speed = 158.0; a.dmg = 11.0; a.aggro = 3000.0; a.state = "chase"; a.flee_low = true; a.rot_mark = true
	if a.fig: a.fig.scale *= 1.25
	a.fled.connect(func(_e): _hunt_fled())
	hunt.append(a)
	hunt_total = hunt.size()
	Hud.banner("THE ROT-TOUCHED PACK", "Red eyes between the trees. The alpha has a mark burning on its flank.")
	magda_thrown = false

func _hunt_fled() -> void:
	fled += 1
	if not magda_thrown and fled >= 2:
		magda_thrown = true
		var from: Vector2 = G.player.pos + Vector2(-420, 180)
		var mg := add_prop("npc", "magda", "Magda", from, "", Color("8a3a4a"))
		G.player.haste_t = 30.0
		Hud.toast("Magda's bandage: faster on your feet for 30 seconds.")
		_run(mg, from, from + Vector2(-900, 300), 1.6, "HAIDA!")
		Fx.text(from, "Your feet look swollen, take this!", MAGDA_COL, 70.0)
	var alpha_left := false
	for w in hunt:
		if is_instance_valid(w) and not w.fleeing and w.rot_mark: alpha_left = true
	if alpha_left and fled < hunt_total: return
	if not hunting: return
	hunting = false
	for w in hunt:
		if is_instance_valid(w) and not w.fleeing:
			w.flee_low = true; w.hp = 1.0; w.hurt(0.1, Vector2.RIGHT)
	G.side_add("cs_wolves")
	Hud.banner("THE MARK IS BROKEN", "The alpha shakes itself like a wet dog, looks at you, and trots off. The rest follow.")

## Where the marked alpha is, or null once it has run.
func alpha_pos() -> Variant:
	for w in hunt:
		if is_instance_valid(w) and not w.fleeing and w.rot_mark: return w.pos
	return null

func hunt_line() -> String:
	var left := 0; var alpha := false
	for w in hunt:
		if is_instance_valid(w) and not w.fleeing:
			left += 1
			if w.rot_mark: alpha = true
	return "Break the rot mark on the alpha's flank. (%d wolves on you)" % left if alpha else "Get back to Criș."

func _process(dt: float) -> void:
	super(dt)
	for r in runners.duplicate():
		r.t += dt
		if not is_instance_valid(r.who): runners.erase(r); continue
		r.who.pos = r.from.lerp(r.to, minf(r.t / r.secs, 1.0))
		if randf() < dt * 3.0: Fx.text(r.who.pos, r.shout, MAGDA_COL, 70.0)
		if r.t >= r.secs:
			remove_prop(r.who); runners.erase(r)
	if not hunting: return
	mark_t -= dt
	var a = alpha_pos()
	if mark_t > 0.0 or a == null: return
	mark_t = 0.45   # the rot mark burns on its flank, a dull red pulse
	Fx.ring(a + Vector2(0, -10), Color(0.75, 0.12, 0.15, 0.9), 34.0, 0.4)

func leave() -> void:
	if G.state != G.State.PLAY or G.transitioning: return
	if hunting:
		Hud.toast("They'd follow you right into the village. Deal with them here.")
		return
	Loader.goto_level("cris", ModelledVillage.plan_spot(150, 610))
