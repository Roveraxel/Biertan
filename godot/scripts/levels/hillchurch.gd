## Inside the Church on the Hill, Sighișoara: the wedding of the dead. The coffin is open before the altar, the
## fir tree stands where the bride should, and the groom gets cold feet. Then the sexton comes for his master,
## lifts the crypt slabs and lets his wolves in at the door, and the wedding has to be defended. The old bell rope
## by the tower door stuns the dead for a few seconds.
extends Level

## The hall is one painted picture (Nano Banana, 2336x1752, upscaled 2x; sprites/Scenes/hillchurch/), laid on the floor
## under an orthographic camera like Sighișoara. Positions below are map pixels: painting pixels times SX across, SY down.
const PAINTING := "res://sprites/Scenes/hillchurch/hillchurch.png"
const PW := 2336.0
const PH := 1752.0
const SX := 2400.0 / 2336.0
var SY := SX / sin(deg_to_rad(Fx.PITCH))
var painted := true
var cam_size := 1500.0 * Fx.S   # most of the hall on screen: the altar is always in sight
const ALTAR := Vector2(1207, 769)
const BELL_AT := Vector2(760, 1708)
const DOOR_AT := Vector2(1182, 2086)
const WEDDING_AREA := Rect2(907, 809, 600, 260)
const SLABS: Array[Vector2] = [Vector2(396, 1447), Vector2(884, 1584), Vector2(1515, 1584), Vector2(1998, 1447), Vector2(920, 1969), Vector2(1479, 1969)]
## Pillars in the painting: centre x, foot y, half width, top y (where the capital starts). Feet are solid; the
## hunter shows through when he walks behind one.
const PILLARS := [[540, 800, 48, 495], [960, 800, 38, 600], [1380, 800, 38, 600], [1795, 800, 48, 495],
	[540, 1245, 48, 950], [960, 1245, 48, 950], [1380, 1245, 48, 950], [1795, 1245, 48, 950],
	[175, 800, 30, 495], [2175, 800, 30, 495], [175, 1250, 30, 950], [2175, 1250, 30, 950]]
## Pews in the painting: x0, y0, x1, y1.
const PEWS := [[530, 880, 790, 940], [580, 975, 790, 1040], [530, 1350, 790, 1410], [530, 1440, 790, 1505],
	[1545, 880, 1800, 940], [1545, 975, 1760, 1040], [1545, 1350, 1800, 1410], [1545, 1440, 1800, 1505]]
var _occ: Array = []
var _paint_mats: Array = []

func pp(x: float, y: float) -> Vector2: return Vector2(x * SX, y * SY)
func box(x0: float, y0: float, x1: float, y1: float) -> void: add_block(Rect2(pp(x0, y0), pp(x1 - x0, y1 - y0)), "hidden", 0.0)
const WAVE_TIME := [0.0, 34.0, 40.0]
const SAY := Color(1, 0.88, 0.6)

var phase := 0               # 0 before, 1-2 waves, 3 the sexton, 4 judgement done, 5 an ordinary day (no wedding)
var wave_t := 0.0
var courage := 100.0         # the wedding holds as long as the guests do
var foes: Array[Enemy] = []
var sexton: Enemy
var allies := {}             # id -> Prop
var ally_t := 2.0
var ally_i := 0
var stake_decor: Decor
var follower: Prop
var bell_cd := 0.0

static func has(f: String) -> bool: return G.side_has(f)

func ambient() -> Color:
	if phase in [1, 2, 3]: return Color(0.3, 0.3, 0.42)   # his earth takes the light out of the morning
	return Color(0.52, 0.44, 0.38)   # the first sun through the high windows

## The painting on the floor, and a see-through copy of each pillar laid over the hunter when he is behind it.
func on_enter() -> void:
	var tex := load(PAINTING) as Texture2D
	if tex == null: return
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(size.x * Fx.S, size.y * Fx.S)
	q.mesh = pm
	q.position = Fx.to3(size / 2.0, 0.002)
	q.material_override = _flat(tex, false)
	_paint_mats.append(q.material_override)
	add_child(q)
	var k := tex.get_width() / PW
	var parts := []
	for pl in PILLARS: parts.append([Rect2(pl[0] - pl[2] - 20, pl[3], (pl[2] + 20) * 2.0, pl[1] - pl[3]), pl[1]])
	parts.append([Rect2(1030, 1470, 270, 130), 1600.0])   # the door arch
	var img := tex.get_image()
	if img.is_compressed(): img.decompress()
	for it in parts:
		var r: Rect2 = it[0]
		var cut := img.get_region(Rect2i(Vector2i(r.position * k), Vector2i(r.size * k)))
		var m := MeshInstance3D.new()
		var cm := PlaneMesh.new(); cm.size = Vector2(r.size.x * SX * Fx.S, r.size.y * SY * Fx.S)
		m.mesh = cm
		m.position = Fx.to3(pp(r.get_center().x, r.get_center().y), 0.004)
		m.material_override = _flat(ImageTexture.create_from_image(cut), true)
		m.visible = false
		add_child(m)
		_occ.append({"base": it[1], "x0": r.position.x, "x1": r.end.x, "top": r.position.y, "node": m})

func _flat(t: Texture2D, over: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = t
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.texture_repeat = false
	mat.disable_fog = true
	mat.disable_receive_shadows = true
	if over:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mat.render_priority = 20
		mat.albedo_color = Color(1, 1, 1, 0.42)
	return mat

func clamp_cam(t: Vector3, half: Vector2) -> Vector3:
	var w := size.x * Fx.S; var d := size.y * Fx.S
	t.x = w / 2.0 if half.x * 2.0 >= w else clampf(t.x, half.x, w - half.x)
	t.z = d / 2.0 if half.y * 2.0 >= d else clampf(t.z, half.y, d - half.y)
	return t

## Pillars go see-through over the hunter, and the hall darkens while the dead are up.
func _paint_step() -> void:
	var t := Color(0.55, 0.55, 0.72) if phase in [1, 2, 3] else Color.WHITE
	for pm in _paint_mats: pm.albedo_color = t
	if not is_instance_valid(G.player): return
	var hx: float = G.player.pos.x / SX; var hy: float = G.player.pos.y / SY
	for o in _occ:
		o.node.visible = hy < o.base and hy > o.top - 6.0 and hx > o.x0 - 4.0 and hx < o.x1 + 4.0
		o.node.material_override.albedo_color = Color(t.r, t.g, t.b, 0.42)

## A hall-church fitting built in Blender (models/interior/<name>.glb), stood on the map at p.
func _glb(name: String, p: Vector2, sc: float = 1.0, up: float = 0.0, yaw: float = 0.0) -> void:
	var ps := load("res://models/interior/%s.glb" % name) as PackedScene
	if ps == null: return
	var n := ps.instantiate() as Node3D
	n.position = Fx.to3(p, up)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * sc
	add_child(n)

## The wedding of the dead is set only once the last night is over and all three things are ready (or it is done).
static func wedding_day() -> bool:
	return G.side_has("fin_done") or (FinQuest.on() and FinQuest.prep() == FinQuest.PREP.size())

func build() -> void:
	title = "THE CHURCH ON THE HILL"
	subtitle = "The Saxon hall church · A wedding"
	size = Vector2(PW * SX, PH * SY)
	spawn = Vector2(1182, 1890)
	ground = Color("22201e")
	tile = ""
	quest = FinQuest.new()
	rng = NetRandom.new(1345)
	# the walls round the painted floor, the altar, the door's stonework, the pillar feet and the pews
	box(-200, -200, PW + 200, 520); box(1080, 500, 1270, 560)
	box(-200, 0, 150, PH); box(2205, 0, PW + 200, PH)
	box(-200, 1595, 1105, PH + 200); box(1195, 1595, PW + 200, PH + 200)
	box(1030, 1480, 1105, 1600); box(1195, 1480, 1300, 1600)
	for pl in PILLARS: box(pl[0] - pl[2], pl[1] - 45, pl[0] + pl[2], pl[1])
	for pw in PEWS: box(pw[0], pw[1] + 15, pw[2], pw[3])
	add_torch(ALTAR, 420.0, Color(1, 0.65, 0.35), 0.8)
	for sl in SLABS: add_decor(sl, "grating").visible = false   # the crypt slabs are painted; the markers stay for the dead to rise from
	add_prop("task", "bell", "The bell rope", BELL_AT + Vector2(0, 40), "E   Ring the bell")
	follower = add_prop("npc", "azorel", "Azorel", spawn + Vector2(50, 0), "E   Azorel", Color("d8d0c0"))
	add_prop("task", "down", "The church door", Vector2(1182, 2067), "E   Go back out")
	add_block(Rect2(1000, 2130, 360, 60), "hidden", 0.0)   # nothing beyond the door: he used to walk on into the dark
	add_trigger(Rect2(1090, 2085, 190, 45), _go_out)   # walking into the doorway leads out, E does too
	if not wedding_day():   # any other day: an empty church, a candle or two, nobody in it yet
		subtitle = "The Saxon hall church"
		phase = 5
		return
	# the wedding
	add_decor(ALTAR + Vector2(0, 120), "long_feast", 50.0)
	add_decor(ALTAR + Vector2(-150, -40), "coffin" if ResourceLoader.exists("res://sprites/Props/coffin.png") else "sarcophagus")
	add_tree(ALTAR + Vector2(170, -90), true)   # the fir, in the bride's place
	add_torch(ALTAR, 620.0, Color(1, 0.78, 0.5), 1.0)
	for p in [ALTAR + Vector2(-330, 150), ALTAR + Vector2(330, 150)]: add_brazier(p)
	var guests := [["baron", "The baron of Biertan", Vector2(-60, -20)], ["finpriest", "Father Bálint", Vector2(40, -90)], ["lorena", "Lorena", Vector2(-130, 175)],
		["bvlad", "Vlad Laurențiu", Vector2(140, 175)], ["bmagda", "Magda", Vector2(210, 120)], ["butcher", "Meister Thomas", Vector2(-330, 60)],
		["captain", "The spiriduș captain", Vector2(-120, 210)], ["mbear", "The bear", Vector2(420, 40)]]
	if has("favour_solomonar"): guests.append(["solomonar", "The Solomonar", Vector2(-440, -60)])
	for it in guests: allies[it[0]] = add_prop("npc", it[0], it[1], ALTAR + it[2], "E   Talk")
	add_decor(ALTAR + Vector2(80, -30), "joimarita", 20.0)
	add_prop("task", "joimarita", "Joimărița", ALTAR + Vector2(80, 30), "E   Speak with Joimărița")
	add_trigger(WEDDING_AREA, _cold_feet)   # reaching the wedding party starts the ceremony
	spots["altar"] = ALTAR + Vector2(0, 60)
	if has("fin_done"): phase = 4

func pointer() -> Array:
	if phase == 0: return [WEDDING_AREA.get_center() + Vector2(0, 80), "The wedding"]   # in the aisle before the party: the altar itself is solid
	return []

func line() -> String:
	match phase:
		0: return "The church on the hill. Everybody is here. Even the weather."
		1, 2: return "The sexton has opened the crypt. Keep them off the wedding! (The guests' courage: %d%%  ·  %d s)" % [ceili(courage), ceili(maxf(0.0, WAVE_TIME[phase] - wave_t))]
		3: return "The sexton. Soft hands, good boots, and nowhere left to run."
	if phase == 5: return "The church on the hill. Empty, cold, and smelling of candles."
	return "The bells of Sighișoara."

func _process(dt: float) -> void:
	super(dt)
	_paint_step()
	if not is_instance_valid(G.player): return
	var pl: Player = G.player
	bell_cd = maxf(0.0, bell_cd - dt)
	if is_instance_valid(follower) and phase in [0, 4, 5]:
		var to := pl.pos + Vector2(50, 20) - follower.pos
		if to.length() > 60.0: follower.pos += to.limit_length(200.0 * dt)
	if not phase in [1, 2, 3] or G.state != G.State.PLAY: return
	_allies(dt)
	if phase == 3: return
	wave_t += dt
	for e in foes:
		if is_instance_valid(e) and e.kind.begins_with("dead") and e.at_goal() and e.stun_t <= 0.0: courage -= (2.2 if e.kind == "dead_big" else 1.6) * dt
	if courage <= 0.0:
		courage = 100.0; wave_t = 0.0
		Hud.banner("THE GUESTS BREAK AND RUN", "Magda rounds them up again by the ear. Once more.")
		_clear()
		get_tree().create_timer(2.5, false).timeout.connect(func(): _wave(phase))
		return
	if wave_t >= WAVE_TIME[phase]:
		_clear()
		if phase == 1: _wave(2)
		else: _sexton()

# ------------------------------------------------------------------ the wedding that was planned, and the other one

func _cold_feet() -> void:
	if phase != 0 or G.state != G.State.PLAY or G.transitioning: return
	phase = -1
	Audio.sfx("step_wood", 0.0, 0.5)   # the great door swings shut behind you
	G.start_dialogue("The wedding of the dead", [
		"(The coffin's open, on two trestles. The fir's standing where the bride goes, with Magda's ribbons on it. Thirty spiriduși are holding their hats.)",
		"Father Bálint: ...bury, and at the same time join, which I grant you is unusual...",
		"(The baron looks at the coffin. He looks at the tree. Then he looks for rather a long time at the young woman who's been telling him all morning about his cuffs.)",
		"The baron: Father. Forgive me. One moment.", "(A hat falls.)",
		"The baron: I don't want to marry a tree. It's a very good tree. But I waited two hundred years to stand next to somebody, and I'd like it to be somebody who answers.",
		"(He gets down on one knee. You can hear it.)", "The baron: Madam. You don't care for my coat, my collar, my cuffs or my century. I wondered if you might go on not caring for them.",
		"(She's gone red to the ears. It's like a barn door opening in May.)", "Joimărița: Hands.",
		"(He gives them to her. Nine fingers. She turns them over. She takes her time.)", "Joimărița: Not a day's work in two hundred years. (She doesn't let go.) They'll learn.",
		"Lorena: I TOLD you.", "> You didn't tell me anything.", "Lorena: I told you to LOOK.",
		"Father Bálint: Is SHE baptised?", "Joimărița: I'm Thursday.", "Father Bálint: I'm going to need the big jug.",
		"(By the door, where the crypt stair comes up, somebody's clapping. Slowly. Soft hands.)",
	], func():
		G.start_dialogue("The sexton", [
			"(Good boots. A ring of keys. A sack on his shoulder, and the sack's moving.)",
			"(In a small, dazed voice:) Where am I? Why am I in my own cellar? (In his own:) You tied a very poor knot, hunter.",
			"Thirty years I've kept your door, my lord. I fed you a valley with a teaspoon. I never took more than a third. And you'd leave me for a girl with weeds in her hair.",
			"A lord who's lying down is no good to me. A lord who's happy, that's bankruptcy.",
			"(He looks at the pews. He looks at every one of them, and they look at their feet. He knows how to do this.)",
			"Good people. You've got the dead walking about in your church. You're frightened. That's only sensible. And there, look, there's a man with a blade. You've had him before. Some of you have had him before.",
			"Apold, wasn't it? What was she called? You never asked. I entered it for you.",
			"(Nobody breathes. Azorel sits down on your foot.)",
			"(You take the knife off your belt. You put it on the wedding table, next to the bread, with the handle to the bride.)",
			"> Măriuca.", "(It's quiet long enough to hear that he hasn't got anything written down for this.)" if G.side_has("ap_plate") else "(It's quiet long enough to hear your own voice come back.)",
			"The sexton: As you like. (He turns the sack over the crypt stones. It all comes out.)", "GET UP! There's a wedding, and nobody asked you!",
			"Magda: Pick your knife up, you idiot! NOW it's for something!",
		], func():
			Audio.set_music("music_vlad", -6.0)
			Audio.sfx("shriek", -2.0, 0.6)
			_wave(1)))

func _clear() -> void:
	for e in foes:
		if is_instance_valid(e): e.queue_free()
	foes.clear()

func _edge_spot(i: int, _n: int) -> Vector2:
	return SLABS[i % SLABS.size()] + Vector2(rng.f() * 60.0 - 30.0, rng.f() * 40.0 - 20.0)

func _wave(w: int) -> void:
	phase = w; wave_t = 0.0
	WorldBuilder.apply_darkness(self)
	var n: int = [7, 9][w - 1]
	for i in n:
		var e := spawn_enemy("dead_big" if (w == 2 and i % 3 == 0) else "dead", _edge_spot(i, n))
		e.goal = ALTAR + Vector2(0, 120)
		foes.append(e)
	for i in (2 if w == 1 else 4):
		var wf := spawn_enemy("wolf", DOOR_AT + Vector2(-80.0 + i * 50.0, -90))
		wf.state = "chase"; wf.aggro = 4000.0; wf.flee_low = true
		foes.append(wf)
	Hud.banner(["THE CRYPT OPENS", "MORE OF THEM, AND HIS WOLVES"][w - 1], ["They go for the wedding table. Knock them back; they cannot be killed.", "Everybody who came up the road with you is fighting. So fight."][w - 1])

func _sexton() -> void:
	phase = 3
	Hud.banner("THE SEXTON", "The sack's empty. He's got a spade. He's never held one.")
	sexton = spawn_enemy("sexton", DOOR_AT + Vector2(0, -100))
	sexton.hp = 420.0; sexton.max_hp = 420.0; sexton.dmg = 20.0; sexton.speed = 100.0
	sexton.state = "chase"; sexton.aggro = 9000.0
	if sexton.fig: sexton.fig.scale *= 1.3
	sexton.boss_title = "THE SEXTON OF BIERTAN"
	G.boss = sexton
	sexton.call_thralls.connect(func(_e):
		for i in 3:
			var e := spawn_enemy("dead", _edge_spot(i, 3))
			e.goal = ALTAR + Vector2(0, 120)
			foes.append(e))
	sexton.died.connect(func(_e): _judgement())

## Everybody who came up the road takes a turn.
func _allies(dt: float) -> void:
	ally_t -= dt
	if ally_t > 0.0: return
	ally_t = 2.6
	var acts := ["mbear", "lorena", "bmagda", "captain", "azorel"]
	if allies.has("solomonar"): acts.append("solomonar")
	ally_i = (ally_i + 1) % acts.size()
	var who: String = acts[ally_i]
	var p: Prop = follower if who == "azorel" else allies.get(who)
	if not is_instance_valid(p): return
	var live := Enemy.all.filter(func(e): return is_instance_valid(e) and e.hp > 0.0 and not e.fleeing and not e.fainted)
	if live.is_empty(): return
	live.sort_custom(func(a, b): return a.pos.distance_to(p.pos) < b.pos.distance_to(p.pos))
	var near: Enemy = live[0]
	match who:
		"mbear":
			near.hurt(18.0, (near.pos - p.pos).normalized())
			Fx.text(p.pos, "GRRAWR", SAY, 90.0)
		"azorel":
			var wolves := live.filter(func(e): return e.kind == "wolf")
			if not wolves.is_empty(): wolves[0].hurt(10.0, Vector2.RIGHT)
			Fx.text(p.pos, "(Azorel, going for a throat)", SAY, 60.0)
		"lorena":
			for e in live:
				if e.pos.distance_to(ALTAR) < 420.0 and not e.kind.begins_with("dead"): e.hurt(7.0, (e.pos - ALTAR).normalized())
			Fx.ring(p.pos, Color(0.95, 0.95, 0.8, 0.8), 120.0, 0.4)
			Fx.text(p.pos, "GARLIC!", SAY, 80.0)
		"bmagda":
			for e in live:
				if e.kind.begins_with("dead") and e.pos.distance_to(ALTAR) < 380.0: e.hurt(1.0, (e.pos - ALTAR).normalized())
			Fx.ring(p.pos, Color(1, 0.8, 0.6, 0.8), 260.0, 0.5)
			Fx.text(p.pos, "OFF the table! HAIDA! OUT!", SAY, 80.0)
		"captain":
			var dead := live.filter(func(e): return e.kind.begins_with("dead"))
			if not dead.is_empty():
				var e: Enemy = dead[randi() % dead.size()]
				e.hurt(1.0, Vector2.from_angle(randf() * TAU))
				Fx.text(e.pos, "(tripped, by somebody very small)", SAY, 50.0)
		"solomonar":
			Fx.shake(0.15)
			for e in live:
				if randf() < 0.6:
					Fx.ring(e.pos, Color(0.9, 0.95, 1, 0.8), 50.0, 0.3)
					e.hurt(6.0 if not e.kind.begins_with("dead") else 1.0, Vector2.DOWN)
			Fx.text(p.pos, "(he opens the book. Hail, on the uninvited only)", Color(0.8, 0.88, 1), 90.0)

# ------------------------------------------------------------------ the sexton's hands

func _judgement() -> void:
	phase = 4
	G.boss = null
	_clear()
	await G.show_story("sexton_end")
	WorldBuilder.apply_darkness(self)
	Audio.set_music("music_hub", -9.0)
	var at := sexton.pos if is_instance_valid(sexton) else ALTAR + Vector2(0, 400)
	G.start_dialogue("The sexton's hands", [
		"(He sits down in a pew with his keys in his lap. The dead are standing about in the aisle, not sure whose fault it is.)",
		"(Under the floor, quite close, a small dog barks. Three times. They look at their feet. They go back down, one after the other, and the last one pulls the stone over.)",
		"(Joimărița comes down the aisle with her ribbons on and the pot of coals in her hand.)", "Joimărița: Hands.",
		"(He doesn't want to. Nobody does. He holds them out.)", "(White. Not a mark on them.)",
		"Joimărița: Not one day.", "The sexton: I kept books.", "Joimărița: Of other people's graves. And somebody else always had the spade.",
		"(She tips the pot. He yells, more surprised than anything.)", "Joimărița: That's ten. There's a tower in Biertan with one bed, one plate and one spoon, and since this morning it's got a spinning wheel. Hemp. The rough sort.",
		"I'll come by on the Thursday before Easter and look at what you've spun, and then I'll look at your hands. Every year. Till I like them.",
		"The sexton: And what do I get?", "Joimărița: (kindly) A third.", "(Two spiriduși and a bear see him down the hill.)",
	], func():
		G.start_dialogue("The wedding", [
			"(It's the thirteenth of November. Two days later it's the fast, and nobody can marry anybody. He's cut it fine, for a man who's had since 1321.)",
			"(Father Bálint does it in Latin and in Hungarian, and in some Saxon the groom has to help him with.)",
			"Father Bálint: I need a witness. For the book. What's your name?", "(You tell him. All the bells go at once, right over your head.)", "Lorena: Is THAT how you spell it?",
			"(You haven't brought a present. You've got a piece of oak, with one end sharp. You know what it's for. You've thought about it a bit longer.)",
			"(You push it into the crack between two flagstones, and pour the rest of the wine on it.)", "(At \"I will\" it puts out leaves.)",
			"(They go down the hill together, arguing about his coat. Behind them, all along the aisle, there are snowdrops coming up between the stones, and the spiriduși are walking round them.)",
			"(There's a place laid at the end of the table that nobody's sitting at. You did that. Nobody asks. When you look again the plate's empty.)" if G.side_has("ap_plate") else "(You look at the end of the table. There ought to have been one more plate.)",
			"(Magda's crying. Vlad holds out a handkerchief without looking, and she takes it without looking.)", "Magda: It's hay fever.",
			"(The Solomonar has it raining, out of tact, only on the other side of the wall.)",
			"(The bells go on down the valley. Criș. Mălâncrav. Richiș. Biertan.)", "Lorena: Right. Home. And now, from the beginning, and slowly. The trousers.",
		], func():
			G.side_add("fin_done")
			stake_decor = add_decor(ALTAR + Vector2(-260, 60), "oak_twig")
			G.player.coins += 100
			G.ending_t = 0.0
			G.state = G.State.ENDING))

func talk(id: String) -> bool:
	if phase in [1, 2, 3]: return true
	match id:
		"baron": G.start_dialogue("The baron of Biertan", ["Is it straight? She'll say it isn't."])
		"lorena": G.start_dialogue("Lorena", ["There. No. There. Take your hat off. No, put it on again."])
		"bvlad", "bmagda": G.start_dialogue("Magda and Vlad", ["Magda: Stand straight.", "Vlad: I'm straight.", "Magda: Then stand somewhere else, you make the tree look crooked."])
		"butcher": G.start_dialogue("Meister Thomas", ["Hats! Look at them! HATS!"])
		"captain": G.start_dialogue("The spiriduș captain", ["Tell him to go faster. It's getting COLD."])
		"mbear": G.start_dialogue("The bear", ["(Somebody's put a ribbon on it. It has decided not to notice. It's looking at the ham.)"])
		"solomonar": G.start_dialogue("The Solomonar", ["Dry till the vows. Then a drop, for luck. I haven't done a wedding since... no. I haven't done a wedding."])
		"finpriest": G.start_dialogue("Father Bálint", ["After."])
		"azorel": G.start_dialogue("Azorel", ["(He's got a sausage. He isn't eating it. He's looking after it for somebody very small.)"])
		_: return false
	return true

func use(p: Prop) -> void:
	match p.id:
		"joimarita": G.start_dialogue("Joimărița", ["(She's looking at the coffin the way she'd look at bad thread.)", "Who made that?"] if phase == 0 else ["(She takes your hands and turns them over.)", "This one's dry."])
		"bell": _ring()
		"down": _go_out()

func _go_out() -> void:
	if phase in [1, 2, 3]:
		Hud.toast("Not in the middle of a wedding.")
		return
	Loader.card = "300 steps down.\nMuch better."
	Loader.goto_level("sighisoara", load("res://scripts/levels/sighisoara.gd").church_spot())

## The old bell rope by the tower door: the dead cannot stand its voice.
func _ring() -> void:
	if phase not in [1, 2, 3]:
		G.start_dialogue("The bell rope", ["(The bell rope. Not yet.)"])
		return
	if bell_cd > 0.0:
		Hud.toast("The bell is still swinging back.")
		return
	bell_cd = 8.0
	courage = minf(100.0, courage + 10.0)
	Audio.sfx("bell", 0.0, 0.6)
	Fx.shake(0.3)
	Fx.ring(BELL_AT, Color(1, 0.85, 0.5, 0.9), 600.0, 0.7)
	for e in Enemy.all:
		if not is_instance_valid(e) or e.hp <= 0.0: continue
		if e.kind.begins_with("dead"): e.stun_t = 4.0
		elif e == sexton: e.stun_t = 1.5
	Hud.toast("DONG. The dead cover their ears and stand still.")
