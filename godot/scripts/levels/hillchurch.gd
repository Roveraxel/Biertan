## Inside the Church on the Hill, Sighișoara: the wedding of the dead. The coffin is open before the altar, the
## fir tree stands where the bride should, and the groom gets cold feet: he would rather live in sin with Joimărița, for if he is married he dies. Then the sexton
## comes to have him wed to the tree by force, gives himself away,
## lifts the crypt slabs and lets his wolves in at the door, and the wedding has to be defended. The old bell rope
## by the tower door stuns the dead for a few seconds.
## Built in Blender (tools/blender/town/halls.py hill) after the real one: three naves, the painted walls of 1483 and after,
## the choir above the crypt.
extends ChurchHall

## Metres of the model, x from the middle, y to the north.
const SLABS_AT: Array[Vector2] = [Vector2(-11.4, 8.4), Vector2(-4.2, 1.4), Vector2(4.2, 1.4), Vector2(11.4, 8.4), Vector2(-3.6, -8.2), Vector2(3.6, -8.2)]
var ALTAR := Vector2.ZERO      # where the wedding stands: under the arch, before the choir
var BELL_AT := Vector2.ZERO
var DOOR_AT := Vector2.ZERO
var WEDDING_AREA := Rect2()
var SLABS: Array[Vector2] = []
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

## The wedding of the dead is set only once the last night is over and all three things are ready (or it is done).
static func wedding_day() -> bool:
	return G.side_has("fin_done") or (FinQuest.on() and FinQuest.prep() == FinQuest.PREP.size())

func build() -> void:
	title = "THE CHURCH ON THE HILL"
	subtitle = "The Saxon hall church · A wedding"
	hall("hill", 1290.0, 1046.0, -9.5584, -15.0)
	cam_size = 810.0 * Fx.S   # the altar and the slabs in sight while the dead are up
	ALTAR = m(0, 11.0); BELL_AT = m(-13.2, -11.6); DOOR_AT = m(0, -14.2)
	WEDDING_AREA = Rect2(ALTAR + Vector2(-300, 40), Vector2(600, 260))
	for sl in SLABS_AT: SLABS.append(m(sl.x, sl.y))
	quest = FinQuest.new()
	rng = NetRandom.new(1345)
	add_torch(ALTAR, 420.0, Color(1, 0.65, 0.35), 0.8)
	for sl in SLABS: add_decor(sl, "grating").visible = false   # the crypt slabs are painted; the markers stay for the dead to rise from
	add_prop("task", "bell", "The bell rope", BELL_AT + Vector2(0, 30), "E   Ring the bell")
	follower = add_prop("npc", "azorel", "Azorel", spawn + Vector2(50, 0), "E   Azorel", Color("d8d0c0"))
	add_prop("task", "down", "The church door", DOOR_AT, "E   Go back out")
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
	if has("ml_c_vladmarin"): guests.append(["vladmarin", "Vlad Marin", Vector2(330, 215)])
	if has("favour_solomonar"): guests.append(["solomonar", "The miller", Vector2(-440, -60)])
	for it in guests: allies[it[0]] = add_prop("npc", it[0], it[1], ALTAR + it[2], "E   Talk")
	add_decor(ALTAR + Vector2(80, -30), "joimarita", 20.0)
	add_prop("task", "joimarita", "Joimărița", ALTAR + Vector2(80, 30), "E   Speak with Joimărița")
	add_trigger(WEDDING_AREA, _cold_feet)   # reaching the wedding party starts the ceremony
	spots["altar"] = ALTAR + Vector2(0, 60)
	if has("fin_done"): phase = 4
	elif has("w7_done"):   # out of the memory, into the same breath
		phase = -1
		spawn = ALTAR + Vector2(0, 230)
		_after_winter.call_deferred()

func pointer() -> Array:
	if phase == 0: return [WEDDING_AREA.get_center() + Vector2(0, 80), "The wedding"]   # in the aisle before the party: the altar itself is solid
	return []

func line() -> String:
	match phase:
		0: return "The church on the hill. Everybody is here. Even the weather."
		1, 2: return "The Keeper has opened the crypt. Keep them off the baron! (The guests' courage: %d%%  ·  %d s)" % [ceili(courage), ceili(maxf(0.0, WAVE_TIME[phase] - wave_t))]
		3: return "The Keeper. Soft hands, good boots, and nowhere left to run."
	if phase == 5: return "The church on the hill. Empty, cold, and smelling of candles."
	return "The bells of Sighișoara."

func _process(dt: float) -> void:
	super(dt)
	tint = Color(0.55, 0.55, 0.72) if phase in [1, 2, 3] else Color.WHITE   # the hall darkens while the dead are up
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
		"The baron: I find I don't want to lie down. It's a very good tree. But I waited two hundred years to stand next to somebody, and I'd like it to be somebody who answers.",
		"(He gets down on one knee. You can hear it.)", "The baron: Madam. You don't care for my coat, my collar, my cuffs or my century. I wondered if you might go on not caring for them.",
		"(She's gone red to the ears. It's like a barn door opening in May.)", "Joimărița: Hands.",
		"(He gives them to her. Nine fingers. She turns them over. She takes her time.)", "Joimărița: Not a day's work in two hundred years. (She doesn't let go.) They'll learn.",
		"Lorena: I TOLD you.", "> You didn't tell me anything.", "Lorena: I told you to LOOK.",
		"Father Bálint: (He turns over two pages at once.) Then I'll marry the pair of you, and we can eat.",
		"The baron: Ah. No. If I'm married, I die. That was rather the idea.",
		"(Everybody looks at the tree. Everybody looks at Joimărița.)", "Joimărița: Then we won't get married.",
		"Father Bálint: You'll live together. Unmarried. In BIERTAN.", "Joimărița: There's a lot to do there.", "Father Bálint: I'm going to need the big jug.",
		"(By the door, where the crypt stair comes up, somebody's clapping. Slowly. Soft hands.)",
	], func():
		G.start_dialogue("The Keeper", [
			"(Good boots. A ring of keys. A sack on his shoulder, and the sack's moving.)",
			"> It's all right. He's himself. He can't get into your head any more.",
			"(The Keeper looks at you for quite a long time. Then he laughs until he has to hold on to the font.)",
			"My HEAD? Nobody's ever been in my head. Fourteen years I've fed him, hunter. I fetched them, I put the bags out, I sold the prayers. He'd wake up and I'd wash his shirt.",
			"And then he goes off his food. He starts remembering. So I thought, there's a man on the road who does this for a living. Well. If you want a thing done right.",
			"(He points at the baron, and then at the tree.) He's going to stand next to THAT, and Father's going to say the words, and then he'll be quiet, and nobody'll have anything to tell anybody.",
			"You managed it at Apold. First blow. I hardly had to ask. What was she called? You never did ask that. I entered it for you.",
			"(You can smell snow.)",
		], func():
			if G.side_has("w7_done"): _answer()
			else: Loader.goto_level("winter1507")))   # the night he means, walked through once

func _after_winter() -> void:
	while G.transitioning or not built: await get_tree().process_frame
	if is_inside_tree(): _answer()

## Back from the winter of 1507 (or straight on, once he has been there).
func _answer() -> void:
	phase = -1
	G.start_dialogue("The Keeper", [
			"(Nobody breathes. Azorel has been growling at this man for six weeks. He looks up at you.)",
			"(You take the knife off your belt. You put it on the wedding table, next to the bread, with the handle to Lorena.)",
			"> Măriuca.", "(It's quiet long enough to hear that he hasn't got anything written down for this.)" if G.side_has("ap_plate") else "(It's quiet long enough to hear your own voice come back.)",
			"The Keeper: As you like. (He turns the sack over the crypt stones. It all comes out.)", "GET UP! Take the groom to his tree!",
			"Magda: Pick your knife up, you idiot! NOW it's for something!",
		], func():
			Audio.set_music("music_vlad", -6.0)
			Audio.sfx("shriek", -2.0, 0.6)
			_wave(1))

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
	Hud.banner(["THE CRYPT OPENS", "MORE OF THEM, AND HIS WOLVES"][w - 1], ["They want to drag the baron to the fir tree. If he is wed to it, he dies. Knock them back!", "Everybody who came up the road with you is fighting. So fight."][w - 1])

func _sexton() -> void:
	phase = 3
	Hud.banner("THE KEEPER", "The sack's empty. He's got a spade. He's never held one.")
	sexton = spawn_enemy("sexton", DOOR_AT + Vector2(0, -100))
	sexton.hp = 420.0; sexton.max_hp = 420.0; sexton.dmg = 20.0; sexton.speed = 100.0
	sexton.state = "chase"; sexton.aggro = 9000.0
	if sexton.fig: sexton.fig.scale *= 1.3
	sexton.boss_title = "THE KEEPER OF BIERTAN"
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
			Fx.text(p.pos, "(a sack of flour, from a height)", Color(0.8, 0.88, 1), 90.0)

# ------------------------------------------------------------------ the sexton's hands

func _judgement() -> void:
	phase = 4
	G.boss = null
	_clear()
	await G.show_story("sexton_end")
	WorldBuilder.apply_darkness(self)
	Audio.set_music("music_hub", -9.0)
	var at := sexton.pos if is_instance_valid(sexton) else ALTAR + Vector2(0, 400)
	G.start_dialogue("The Keeper's hands", [
		"(He sits down in a pew with his keys in his lap. The dead are standing about in the aisle, not sure whose fault it is.)",
		"(Under the floor, quite close, a small dog barks. Three times. They look at their feet. They go back down, one after the other, and the last one pulls the stone over.)",
		"(Joimărița comes down the aisle with her ribbons on and the pot of coals in her hand.)", "Joimărița: Hands.",
		"(He doesn't want to. Nobody does. He holds them out.)", "(White. Not a mark on them.)",
		"Joimărița: Not one day.", "The Keeper: I kept books.", "Joimărița: Of other people's graves. And somebody else always had the spade.",
		"(She tips the pot. He yells, more surprised than anything.)", "Joimărița: That's ten. There's a tower in Biertan with one bed, one plate and one spoon, and since this morning it's got a spinning wheel. Hemp. The rough sort.",
		"I'll come by on the Thursday before Easter and look at what you've spun, and then I'll look at your hands. Every year. Till I like them.",
		"The Keeper: And what do I get?", "Joimărița: (kindly) A third.", "(Two spiriduși and a bear see him down the hill.)",
	], func():
		G.start_dialogue("The wedding", [
			"(So there's a church full of people, a table with eleven hams on it, a priest, a tree, and no wedding.)",
			"Magda: Well, I'm not carrying it all down again.", "(So you eat.)",
			"Father Bálint: What do I put in the book? I've got to put something.", "Joimărița: Put that it rained.",
			"(You've got a piece of oak in your coat, with one end sharp. You know what it's for. You push it into the crack between two flagstones, and pour the rest of the wine on it. It puts out leaves.)",
			"(They leave before the cheese. Ahead of them lies all of Biertan to be swept, and she has seen the state of his stairs. You can hear them the whole way down the hill, arguing about his coat.)",
			"The baron: (a long way off) And at midnight, madam?", "Joimărița: (a long way off) At midnight you'll be too tired.",
			"(There's a place laid at the end of the table that nobody's sitting at. You did that. Nobody asks. When you look again the plate's empty.)" if G.side_has("ap_plate") else "(You look at the end of the table. There ought to have been one more plate.)",
			"(There's a small light on the window ledge. It's got a strip of your shirt round its neck. It's watching the colac.)" if G.side_has("rs_named") else "(The candles are nearly down.)",
			"(Magda's crying. Vlad holds out a handkerchief without looking, and she takes it without looking.)", "Magda: It's hay fever.",
			"(The miller has gone round and tasted the stew before anybody else could. He's sitting down now. He's telling the font that he's married.)",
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
		"vladmarin":
			if has("vm_listen"): G.start_dialogue("Vlad Marin", ["(He holds up one finger. There's a widow from Copșa Mare talking to him. He's nodding.)", "(It's costing him a great deal.)"])
			else: G.start_dialogue("Vlad Marin", ["Look at him. Dead two hundred years, and HE gets one.", "> Have you eaten?", "I've drunk."])
		"captain": G.start_dialogue("The spiriduș captain", ["Tell him to go faster. It's getting COLD."])
		"mbear": G.start_dialogue("The bear", ["(Somebody's put a ribbon on it. It has decided not to notice. It's looking at the ham.)"])
		"solomonar": G.start_dialogue("The miller", ["Forty loaves. I counted them out and I'll count them back.", "(He moves the mushrooms to the far end of the table.)"])
		"finpriest": G.start_dialogue("Father Bálint", ["After."])
		"azorel": G.start_dialogue("Azorel", ["(He's got a sausage. He isn't eating it. He's looking after it for somebody very small.)"])
		_: return false
	return true

func use(p: Prop) -> void:
	match p.id:
		"joimarita": G.start_dialogue("Joimărița", ["(She's looking at the coffin the way she'd look at bad thread.)", "Who made that?"] if phase == 0 else ["(She takes your hands and turns them over.)", "This one's dry."])
		"bell": _ring()
		"down": _go_out()

func _leave() -> void: _go_out()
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
