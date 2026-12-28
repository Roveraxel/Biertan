## Mălâncrav (Malmkrog) the morning after the Criș feast: the hunter wakes in a haystack without his trousers
## and pieces last night together from witnesses and three playable memories, and a fourth that is Azorel's: the only one who was sober. Then the crypt under the church,
## and at dusk Muma Pădurii at the forest edge, with moroi among her animals.
extends ModelledVillage

var hay_at := Vector2.ZERO
var edge_at := Vector2.ZERO
var dog_at := Vector2.ZERO
var flag: Decor
var kids: Array[Prop] = []
var granny: Prop
var laugh_t := 0.0
var scold_t := 0.0
var bark_t := 0.0
# the flashbacks
var in_flashback := false
var flash_id := ""
var flash_from := Vector2.ZERO
var saved_dusk := 0.0
var flash_props: Array[Prop] = []
var flash_foes: Array[Enemy] = []
# dusk
var dusk := false
var bear_ally: Prop
var moroi: Array[Enemy] = []
var bear_t := 0.0

func build() -> void:
	title = "MĂLÂNCRAV"
	subtitle = "Malmkrog · The Morning After"
	quest = MlQuest.new()
	arrive_flag = "ml_arrive"
	rng = NetRandom.new(1460)
	by_hour = true; pace = 1.15
	cam_size = 860.0 * Fx.S
	lay("malancrav")
	ground = Color("4a5a34")
	hay_at = at(1520, 690)   # Petru's yard; the haystack is his, and in the picture
	spawn = at(1520, 722)
	spots["shop"] = at(1026, 842); spots["shop_painted"] = true
	_people()
	_last_night()
	_church()
	# the edge of the village, where the forest begins
	edge_at = at(330, 850)
	if G.side_has("ml_crypt") and not G.side_has("ml_stake"): _dusk()
	add_prop("task", "road", "The road west", at(46, 872), "E   Take the road to Richiș")
	add_prop("troita", "troita", "Troiță", at(1210, 892), "E   Pray at the troiță")

func _people() -> void:
	add_prop("npc", "petru", "Petru · Farmer", at(1478, 748), "E   Speak with Petru", Color("6a5a3a"))
	add_prop("npc", "msexton", "The bell-ringer", at(1190, 520), "E   Speak with the bell-ringer", Color("3a3430"))
	add_prop("npc", "orchard", "The orchard keeper", at(2256, 754), "E   Speak with the orchard keeper", Color("5a4a2a"))
	add_prop("npc", "mbaker", "The baker", at(1330, 1186), "E   Speak with the baker", Color("6a5a4a"))
	add_prop("npc", "mchild", "A child", at(700, 880), "E   Speak with the child")
	add_prop("npc", "vladmarin", "Vlad Marin", at(VM.x, VM.y), "E   Speak with Vlad Marin")
	kids.append(add_prop("npc", "kidsa", "Children", at(1306, 818), "E   ..."))
	kids.append(add_prop("npc", "kidsb", "Children", at(1350, 814), "E   ..."))
	granny = add_prop("npc", "mgranny", "A grandmother", at(1560, 890), "E   ...")
	dog_at = at(1090, 800)
	add_decor(dog_at, "dog_bark")

## The three things from last night.
func _last_night() -> void:
	for q in [["cup", "empty_cup", "An empty cup", "E   Look at the cup", at(1440, 880)], ["twig", "wilted_twig", "A wilted twig", "E   Pick up the twig", at(230, 880)], ["stones", "plum_stones", "Plum stones", "E   Look at the plum stones", at(2180, 720)]]:
		if G.side_has("ml_f_" + q[0]): continue
		add_decor(q[4], q[1]); add_prop("task", q[0], q[2], q[4] + Vector2(0, 40), q[3])

## The tower, the weathervane, the crypt.
func _church() -> void:
	add_prop("task", "tower", "The church tower", at(961, 502), "E   Climb the tower")
	if not G.side_has("ml_pants"): flag = add_decor(at(930, 510), "trousers_flag")
	add_prop("task", "crypt", "The crypt stairs", at(1290, 520), "E   Go down into the crypt")

# ------------------------------------------------------------------ the morning after

func _process(dt: float) -> void:
	super(dt)
	if not is_instance_valid(G.player): return
	var bare := G.side_has("ml_pantsless") and not G.side_has("ml_pants") and not in_flashback
	G.player.no_trousers = bare
	if in_flashback and flash_id == "dog": _dog_step(dt)
	elif in_flashback:
		if G.player.drunk_t <= 0.0: G.player.drunk_t = 2.0
		cheer_t -= dt
		if cheer_t <= 0.0 and G.state == G.State.PLAY and is_instance_valid(friend):
			cheer_t = 3.4
			Fx.text(friend.pos, CHEER[cheer_n % CHEER.size()], Color(1, 0.92, 0.75), 95.0); cheer_n += 1
	if dusk: _dusk_step(dt)
	if not bare or G.state != G.State.PLAY: return
	var pl: Vector2 = G.player.pos
	laugh_t -= dt; scold_t -= dt; bark_t -= dt
	for kd in kids:
		if is_instance_valid(kd) and laugh_t <= 0.0 and pl.distance_to(kd.pos) < 420.0:
			laugh_t = 2.2
			Fx.text(kd.pos, "HAHAHA!" if randf() < 0.5 else "Look at his legs!", Fx.AMBER, 70.0)
	if is_instance_valid(granny) and scold_t <= 0.0 and pl.distance_to(granny.pos) < 420.0:
		scold_t = 3.0
		Fx.text(granny.pos, "Shame! SHAME!", Color(1, 0.7, 0.6), 70.0)
	if bark_t <= 0.0 and pl.distance_to(dog_at) < 380.0:
		bark_t = 1.6
		Fx.text(dog_at, "WOOF! WOOF!", Fx.AMBER, 50.0)
		Audio.sfx_at("bark", dog_at, -8.0)

# ------------------------------------------------------------------ the flashbacks

const VM := Vector2(1120, 905)
const CHEER := ["You're doing very well!", "Look at those ARMS!", "Behind you! No. The other behind!", "I believe in you!", "Salma should see this!"]
var friend: Prop                  # Vlad Marin, wherever there is a bad idea
var cheer_t := 0.0
var cheer_n := 0

func _bring_friend(at_: Vector2) -> void:
	friend = add_prop("npc", "vmlast", "Vlad Marin", free_spot(at_, 30.0), "")
	flash_props.append(friend); cheer_t = 1.5

func flash_line() -> String:
	match flash_id:
		"dog": return _dog_line()
		"cup": return "Last night, at the Criș feast. (Everything is spinning.)"
		"twig": return "Last night, at the forest edge. (You are very, very drunk.)"
	return "Last night, in the plum orchard. (The wolves are real.)"

func flashback(id: String) -> void:
	in_flashback = true; flash_id = id
	flash_from = G.player.pos
	if id == "dog":
		_dog_begin()
		return
	if G.STORIES.has("flash_" + id):   # the memory comes back as a picture first, then he is in it
		await G.show_story("flash_" + id)
		Hud.fade_to(0.0, 0.6)
	saved_dusk = G.dusk; G.dusk = 0.75
	WorldBuilder.apply_darkness(self)
	G.player.drunk_t = 2.0
	Audio.sfx("blip", -4.0, 0.5)
	var g: Vector2 = G.player.pos
	match id:
		"cup":
			Hud.banner("LAST NIGHT · CRIȘ", "The feast. Your cup is never empty for long.")
			_bring_friend(g + Vector2(-190, -40))
			G.start_choice("Last night", [
				"(You're standing on the table. You have opinions.)", "Vlad Marin: Tell them! Tell them all of it!",
			], ["(Dance.)", "I'll wrestle all of you.", "(Sing.)"], func(pick: int):
				var said := ["(You dance. It's going very well. Then there's no more table.)", "(Nobody wants to. You explain to them why they do.)", "(You know one song. It's about Ion's mother. It isn't about that Ion's mother, but he can't know that.)"]
				G.start_dialogue("Last night", [said[pick], "Vlad Marin: That's what I'd have done.", "Ion: What did you say?", "(Vlad Marin holds your coat. He says you don't need any help. He says it from quite far away.)"], func():
					Hud.banner("THE BRAWL", "There are two of everybody. Hit the one in the middle.")
					for i in 4:
						var a := i * PI / 2.0 + 0.4
						var e := spawn_enemy("brawler", free_spot(g + Vector2(cos(a), sin(a)) * 320.0, 30.0))
						flash_foes.append(e)
						e.died.connect(func(_e): _foe_down())))
		"twig":
			Hud.banner("LAST NIGHT · THE FOREST EDGE", "An old woman under the trees. You have something important to tell her.")
			flash_props.append(add_prop("npc", "muma", "Muma Pădurii", free_spot(g + Vector2(0, -180), 30.0), ""))
			_bring_friend(g + Vector2(-230, 70))
			flash_props.append(add_prop("npc", "mbear", "The bear", free_spot(g + Vector2(260, -60), 40.0), ""))
			G.start_choice("Last night", [
				"(She's standing at the edge of the wood. The moon's on her. She has moss in her hair and a beetle.)",
				"Vlad Marin: Tell her. If you don't tell them, they leave you. If you do tell them they leave you as well, but you've told them.",
				"(You've had a lot to drink, and you've never been so sure of anything.)",
			], ["You're the most beautiful woman in Transylvania.", "I'll look after them. All of them. I swear on my hat.", "Take my flute."], func(pick: int):
				var said := [
					"(She goes green. All the way down.)",
					"(She looks at the hat. It's a good hat.)",
					"(She takes it by one end, the way you'd take a mouse.)"]
				G.start_dialogue("Last night", [
					said[pick],
					"(Then you say the other two as well. Then you get down on one knee, and stay there, because the ground's very comfortable.)",
					"> Never again. You hear me? Not one. Not without asking.",
					"Muma Pădurii: Asking what?",
					"> If they're hungry.",
					"(She's quiet for a while. The bear puts his paw on your shoulder. You both nearly go over.)",
					"Vlad Marin: I never said anything like that to Salma.", "Muma Pădurii: (without looking at him) She told me.",
					"Muma Pădurii: Sleep. Then come and say it again.",
				], func():
					G.side_add("ml_fluier")
					_end_flash()))
		_:
			Hud.banner("LAST NIGHT · THE PLUM ORCHARD", "The top tree has the best plums. You fall out of it. Then the wolves come.")
			_bring_friend(g + Vector2(-170, -60))
			G.start_dialogue("Last night", [
				"Vlad Marin: Salma liked plums. (He looks up.) The good ones are at the top. You could do it. Look at you.",
				"(The best ones are at the top. You're at the top.)", "(You're not at the top.)", "(Yellow eyes. Six of them, or three, and you're seeing double.)", "Vlad Marin: Three of them, one of you. That's nearly fair.", "(He's in the tree. He got up there very quickly, for a man with a broken heart.)", "(A branch. A barrel lid.)", "> COME ON, THEN.",
			], func():
				for i in 3:
					var a := i * 2.1
					var e := spawn_enemy("wolf", free_spot(g + Vector2(cos(a), sin(a)) * 380.0, 30.0))
					e.flee_low = true; e.aggro = 3000.0; e.state = "chase"
					flash_foes.append(e)
					e.fled.connect(func(_e): _foe_down()))

func _foe_down() -> void:
	for e in flash_foes:
		if is_instance_valid(e) and not e.fleeing and not e.fainted: return
	if flash_id == "cup":
		G.start_dialogue("Last night", [
			"(Ion's asleep. You've put a coat on him. It's his.)",
			"Vlad Marin: Beautiful. Nobody ever hit anybody for me. (He's got two cups. They're both for you.)",
			"(You take a cup for the road. You remember the road. You remember most of the cup.)",
		], _end_flash)
	elif flash_id == "stones":
		await G.show_story("flash_stones2")
		Hud.fade_to(0.0, 0.6)
		G.start_dialogue("Last night", [
			"(They run. You run after them, to say no hard feelings.)", "(There's a church in the way.)",
			"(Up. A rope. You pull it. It's the loudest thing you've ever done and you do it again.)",
			"(And from a long way off, over all the hills, something answers. One stroke. Like somebody clearing his throat.)",
			"> I AM THE KING OF MĂLÂNCRAV!", "Vlad Marin: (from a long way down) A king needs a FLAG!", "(That's true. You look down to see what you've got.)",
		], _end_flash)

func _end_flash() -> void:
	if not in_flashback: return
	for p in flash_props:
		if is_instance_valid(p): remove_prop(p)
	for e in flash_foes:
		if is_instance_valid(e): e.queue_free()
	for e in Enemy.fainted_ones.duplicate():
		if is_instance_valid(e) and e.kind == "brawler": e.queue_free()
	flash_props.clear(); flash_foes.clear()
	G.player.drunk_t = 0.0
	G.dusk = saved_dusk
	WorldBuilder.apply_darkness(self)
	G.player.pos = flash_from
	G.side_add("ml_f_" + flash_id)
	for p in props.duplicate():
		if is_instance_valid(p) and p.id == flash_id: remove_prop(p)
	in_flashback = false
	if flash_id != "dog": Hud.toast("Remembered %d/%d" % [MlQuest.remembered(), MlQuest.FLASH.size()])

# ------------------------------------------------------------------ what Azorel remembers

const BARK := 240.0
var master: Prop                  # the hunter, seen from below
var dog_stage := 0                # 0 bring him to the church, 1 the smell, 2 the man
var stray := 0.0                  # he has seen something interesting
var stray_in := 7.0
var stray_at := Vector2.ZERO
var bark_cd := 0.0
var steer_t := 0.0
var trail: Array = []             # [where, what the nose says]
var stranger: Prop
var put_away: Array = []
var ambushes: Array = []

func dog_target() -> Array:
	if flash_id != "dog": return []
	match dog_stage:
		0: return [master.pos, "Him"] if stray > 0.0 and is_instance_valid(master) else [at(961, 545), "The church"]
		1: return [trail[0][0], "That smell"] if not trail.is_empty() else []
	return [stranger.pos, "Him"] if is_instance_valid(stranger) else []

func _dog_line() -> String:
	match dog_stage:
		0: return "He has sat down. BARK at him. (Attack: bark)" if stray > 0.0 else "Take him home. He follows you, more or less. Bark at the wolves. (Attack: bark)"
		1: return "He has gone up the tower to be king. There is a smell."
	return "Somebody is at the crypt. BARK."

func _dog_begin() -> void:
	await Hud.fade_to(1.0, 0.4)
	saved_dusk = G.dusk; G.dusk = 0.9
	WorldBuilder.apply_darkness(self)
	for p in props:   # everybody is in bed
		if is_instance_valid(p) and p.kind in ["npc", "task", "clue"]:
			put_away.append(p); p.visible = false; p.remove_from_group("interact")
	if is_instance_valid(flag): flag.visible = false
	G.player.guise = "npc_azorel"; G.player.unarmed = true
	G.player.pos = free_spot(at(2150, 800)); G.player.vel = Vector2.ZERO
	get_tree().current_scene.snap_camera()
	master = add_prop("npc", "drunkhunter", "", free_spot(at(2210, 790)), "")
	flash_props.append(master)
	dog_stage = 0; stray = 0.0; stray_in = 6.0
	ambushes = [at(1840, 800), at(1330, 850)]
	Hud.banner("LAST NIGHT · AZOREL", "Somebody had to stay sober.")
	await Hud.fade_to(0.0, 0.5)
	G.start_dialogue("Azorel", [
		"(He's fallen out of a tree. He's all right. He's told the tree it's all right too.)", "(He smells of plums, and plums, and bear.)",
		"(The tall one's asleep under what's left of it. He's still complaining.)",
		"(There's hay by the church. If he lies down here the wolves will come back.)", "(You'll have to walk him.)"])

func _dog_step(dt: float) -> void:
	if G.state != G.State.PLAY or not is_instance_valid(master) and dog_stage == 0: return
	bark_cd -= dt; steer_t -= dt
	var pl: Player = G.player
	if bark_cd <= 0.0 and Input.is_action_just_pressed("attack"): _bark()
	match dog_stage:
		0:
			for a in ambushes.duplicate():
				if pl.pos.distance_to(a) < 420.0:
					ambushes.erase(a)
					for i in 2:
						var e := spawn_enemy("wolf", free_spot(a + Vector2(-260 + i * 520, -240), 30.0))
						e.flee_low = true; e.aggro = 3000.0; e.state = "chase"
						flash_foes.append(e)
					Hud.toast("Wolves. They've smelt the plums. BARK.")
			if stray <= 0.0:
				stray_in -= dt
				if stray_in <= 0.0:
					stray = 1.0
					stray_at = free_spot(master.pos + Vector2.from_angle(rng.f() * TAU) * 130.0)
					Fx.text(master.pos, ["LOOK at that MOON!", "I know that cow.", "I'm going to lie down here. For a bit.", "Shhh. Listen. It's ME."][int(rng.f() * 4.0) % 4], Color(1, 0.92, 0.75), 80.0)
			if steer_t <= 0.0:
				steer_t = 0.5
				var to := stray_at if stray > 0.0 else pl.pos + Vector2.from_angle(rng.f() * TAU) * 60.0
				if master.pos.distance_to(to) > 90.0 and (stray > 0.0 or master.pos.distance_to(pl.pos) < 700.0): master.walk(find_path(master.pos, free_spot(to), 8.0, master), 150.0)
			if stray <= 0.0 and master.pos.distance_to(at(961, 545)) < 230.0: _dog_church()
		1:
			if not trail.is_empty() and pl.pos.distance_to(trail[0][0]) < 70.0:
				var it: Array = trail.pop_front()
				Fx.text(it[0], it[1], Color(0.8, 0.95, 0.8), 70.0)
				Audio.sfx("blip", -10.0, 0.7)
				if trail.is_empty(): _stranger()

func _bark() -> void:
	bark_cd = 0.7
	var p: Vector2 = G.player.pos
	Audio.sfx("bark", -4.0)
	Fx.text(p, "WOOF!", Fx.AMBER, 50.0)
	Fx.ring(p, Color(1, 0.9, 0.7, 0.7), BARK, 0.35)
	for e in flash_foes:
		if is_instance_valid(e) and e.hp > 0.0 and not e.fleeing and e.pos.distance_to(p) < BARK: e.hurt(e.max_hp * 0.45, (e.pos - p).normalized())
	if dog_stage == 0 and stray > 0.0 and master.pos.distance_to(p) < BARK:
		stray = 0.0; stray_in = 9.0 + rng.f() * 5.0
		Fx.text(master.pos, ["All RIGHT, all right.", "Who's a good dog. Who IS it.", "You're very strict."][int(rng.f() * 3.0) % 3], Color(1, 0.92, 0.75), 80.0)
	if dog_stage == 2 and is_instance_valid(stranger) and stranger.pos.distance_to(p) < BARK: _stick()

func _dog_church() -> void:
	dog_stage = 1
	for e in flash_foes:
		if is_instance_valid(e): e.queue_free()
	flash_foes.clear()
	G.start_dialogue("Azorel", [
		"(He's found a door. He's found some stairs. He's told you to guard the kingdom.)", "(BONG.)", "(BONG.)",
		"(You put your ears flat. And then the wind goes round, and there's a smell.)", "(It isn't plums.)"], func():
			if is_instance_valid(master): remove_prop(master)
			trail = [[free_spot(at(1040, 560)), "(old earth. from a deep place)"], [free_spot(at(1130, 556)), "(boots. they've never been rained on)"], [free_spot(at(1215, 548)), "(soap)"]]
			for it in trail: add_decor(it[0], "wet_steps"))

func _stranger() -> void:
	dog_stage = 2
	stranger = add_prop("npc", "stranger", "", at(1290, 512), "")
	stranger.facing = Vector2(0, -1)
	if stranger.fig: stranger.fig.tint_mul = Color(0.06, 0.05, 0.09); stranger.fig.lit = false
	flash_props.append(stranger)
	Fx.text(stranger.pos, "(whistling. and keys)", Color(0.85, 0.85, 1.0), 90.0)

func _stick() -> void:
	dog_stage = 3
	G.start_dialogue("Azorel", [
		"(The whistling stops.)", "Somebody: Good dog. GOOD dog. Shhh.", "(You're not a good dog. You're a LOUD dog.)",
		"(He's got a little bag in one hand. He's pushing it in between two stones. He feels about behind him with the other hand, and finds something.)",
		"(It's a stick.)", "(He throws it.)", "(It's a VERY good stick.)", "(When you get back with it there's nobody there. Only the smell, and the bag.)",
		"(You've never told anybody about the stick.)"], func():
			await Hud.fade_to(1.0, 0.4)
			_dog_end()
			_end_flash()
			G.player.vel = Vector2.ZERO
			get_tree().current_scene.snap_camera()
			await Hud.fade_to(0.0, 0.4)
			G.start_dialogue("The crypt stairs", ["(Azorel's got his nose between two stones. He pulls. It's a little linen bag, full of earth, tied with a wick.)", "> Who put that there?", "(Azorel looks at the ground. He looks as if he'd rather not say.)", "> All right. Move over."], func(): Hud.toast("The crypt. Something is stirring in it.")))

func _dog_end() -> void:
	G.player.guise = ""; G.player.unarmed = false
	for p in put_away:
		if is_instance_valid(p): p.visible = true; p.add_to_group("interact")
	put_away.clear()
	if is_instance_valid(flag): flag.visible = true

# ------------------------------------------------------------------ the trousers

func climb_tower() -> void:
	G.start_dialogue("The church tower", [
		"(It's a lot of steps when you're sober. The whole village has come out to watch you go up.)",
		"(There they are, full of wind. There's a hole in the seat. You're sure that's new.)",
		"(You put them on. Up there. There's no other way to do it.)", "(Applause.)",
		"The bell-ringer, from below: Biertan rang back! Last night! Did you hear it?",
		"(Under the church, something moves over in its sleep and doesn't go back to it.)",
	], func():
		G.side_add("ml_pants")
		G.player.no_trousers = false
		if is_instance_valid(flag): remove_decor(flag)
		Audio.sfx("bell", -6.0, 0.8)
		Hud.banner("THE BELL ANSWERS", "Something under the church has woken up."))

# ------------------------------------------------------------------ dusk, the moroi and Muma Pădurii

func _dusk() -> void:
	G.dusk = 0.8
	add_prop("npc", "muma", "Muma Pădurii", edge_at + Vector2(-120, -80), "E   Speak with Muma Pădurii", Color("4a5a3a"))
	for i in 4: add_decor(free_spot(edge_at + Vector2(-300 + i * 180, 160 + (i % 2) * 70), 20.0), "sheep_lie", 0.0, i % 2 == 1)
	bear_ally = add_prop("npc", "mbear", "The bear", free_spot(edge_at + Vector2(200, -40), 40.0), "E   Look at the bear")
	if G.side_has("ml_moroi"): return
	dusk = true
	for o in [Vector2(-700, -500), Vector2(-800, 300), Vector2(600, -600), Vector2(700, 500)]:
		var e := spawn_enemy("moroi", free_spot(edge_at + o, 30.0))
		e.state = "chase"; e.aggro = 3000.0
		moroi.append(e)
		e.died.connect(func(_e): _moroi_down())

func on_enter() -> void:
	super()
	if G.side_has("ml_crypt") and not G.side_has("ml_stake"): G.dusk = 0.8   # the loader resets the hour on arrival

func _dusk_step(dt: float) -> void:
	if not is_instance_valid(bear_ally): return
	bear_t -= dt
	var best: Enemy = null; var bd := INF
	var bp := bear_ally.pos
	for e in moroi:
		if is_instance_valid(e) and e.hp > 0.0 and bp.distance_to(e.pos) < bd:
			bd = bp.distance_to(e.pos); best = e
	if best == null: return
	if bd > 110.0: bear_ally.pos = bp.move_toward(best.pos, 150.0 * dt)
	elif bear_t <= 0.0:
		bear_t = 1.1
		best.hurt(16.0, (best.pos - bp).normalized())
		Fx.text(bp, "GRRRAWR", Fx.AMBER, 90.0)
		Audio.sfx_at("boss_roar", bp, -10.0, 1.2)

func _moroi_down() -> void:
	for e in moroi:
		if is_instance_valid(e) and e.hp > 0.0: return
	if not dusk: return
	dusk = false
	G.side_add("ml_moroi")
	Hud.banner("THE ANIMALS ARE SAFE", "The bear sits down among the sheep, enormously pleased with itself.")

func muma_talk() -> void:
	if not G.side_has("ml_moroi"):
		G.start_dialogue("Muma Pădurii", ["You said a lot of things. (She points with her chin at what's coming out of the trees.) Now say it again."])
		return
	if G.side_has("ml_stake"):
		G.start_dialogue("Muma Pădurii", ["You're still here. (She isn't sorry about it.)"])
		return
	G.start_dialogue("Muma Pădurii", [
		"(She's got your flute. She's been trying to play it. There's bark in the holes.)",
		"They all swear. They swear like birds sing. Then it's noon.",
		"> It's evening.", "It's evening. (She gives it back.)",
		"Mine are yours to look after, wherever there's more than three trees. And you're mine. That's how it goes, it goes both ways. Nobody ever listens to that part.",
		"(She puts a branch in your hands. Oak, one end sharp.) He fell by himself, in the wind. He said you could have him.",
		"> What's it for?", "People like you always know what it's for. Think about it a bit longer this time.",
	], func():
		G.side_add("ml_stake")
		Hud.toast("The fluier, returned.  Muma's oak branch hangs on your belt."))
