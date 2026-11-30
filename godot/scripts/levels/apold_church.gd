## Apold: the old church. Round stone drums, round arches, small deep windows, a block of stone for an altar.
extends ChurchHall

func build() -> void:
	title = "THE CHURCH OF APOLD"
	subtitle = "Apold · Trappold"
	ext = "apold"; spawn = SPAWN_AT; ground = Color("181614"); tile = ""
	rng = NetRandom.new(1200)
	shell(Rect2(560, 520, 1280, 980), Rect2(1000, 300, 400, 220))
	add_patch(Vector2(1200, 1010), Vector2(1280, 980), "px_stone2", Color(0.42, 0.4, 0.37), 1.3, -989, false)
	add_patch(Vector2(1200, 410), Vector2(400, 220), "px_stone2", Color(0.34, 0.32, 0.3), 1.3, -989, false)
	_glb("window_round", Vector2(780, 530), 0.9); _glb("window_round", Vector2(1620, 530), 0.9)
	for y in [720.0, 1050.0, 1380.0]:
		pier("pier_round", Vector2(800, y), 48.0); pier("pier_round", Vector2(1600, y), 48.0)
	for y in [885.0, 1215.0]:
		_glb("arch_round", Vector2(800, y), 0.82, 4.8, PI / 2); _glb("arch_round", Vector2(1600, y), 0.82, 4.8, PI / 2)
	altar("altar_romanesque", Vector2(1200, 390), 1.5, 320.0)
	var night := G.side_has("ap_night") and not G.side_has("ap_dawn")
	if night: pews("pew_plain", [940.0, 1460.0], [1130.0])   # the benches pushed back to the wall for the supper of the dead
	else: pews("pew_plain", [940.0, 1460.0], [830.0, 930.0, 1030.0, 1130.0])
	add_decor(Vector2(1070, 440), "candelabra"); add_decor(Vector2(1330, 440), "candelabra")
	add_torch(Vector2(1200, 470), 380.0, Color(1, 0.7, 0.4), 0.55)
	add_torch(Vector2(1200, 1000), 680.0, Color(1, 0.75, 0.5), 0.28)
	lore("drums", "Stone drums", Vector2(870, 800), ["Round pillars as thick as an ox, the stone still marked by the mason's chisel. They were here before the walls round the church, before the tower, before anyone bothered to write the village down."])
	if night:
		quest = ApQuest.new()   # the night's objective and pointer
		_night_setup()
	lore("altar_stone", "Stone altar", Vector2(1200, 520), ["A block of stone and a bare cross. Whoever built this church wanted nothing between a man and the one thing he came to say."])


# ------------------------------------------------------------------ the night of the dead, held in the church
# Dumitru sets the table in the nave; the dead come up out of the floor graves of the aisles and from under the
# altar, and the hunter keeps them off it for three waves while the names are read.

const WAVE_TIME := [0.0, 30.0, 35.0, 40.0]
const TABLE_AT := Vector2(1200, 760)
const GRAVES := [Vector2(700, 1300), Vector2(1200, 560), Vector2(1700, 1300)]
var wave := 0
var food := 100.0
var wave_t := 0.0
var banner_pause_t := 0.0
var rest_t := 0.0
var restart_t := 0.0
var between := ""
var dead: Array[Enemy] = []
var costache: Enemy
var costache_down := false

func _night_setup() -> void:
	add_prop("task", "table", "The table", TABLE_AT, "")
	add_decor(TABLE_AT + Vector2(0, -10), "feast_table", 40.0)
	add_decor(TABLE_AT + Vector2(-110, 20), "chair"); add_decor(TABLE_AT + Vector2(110, 20), "chair", 0.0, true)
	add_decor(TABLE_AT + Vector2(-70, 25), "coliva"); add_decor(TABLE_AT + Vector2(70, 25), "colac"); add_decor(TABLE_AT + Vector2(60, -20), "wine")
	add_torch(TABLE_AT, 300.0, Color(1, 0.7, 0.4), 0.9)
	for g in GRAVES:
		add_decor(g + Vector2(0, 20), "grave_mound", 0.0)
		add_decor(g + Vector2(0, 50), "candles2")
		add_torch(g + Vector2(0, 30), 140.0, Color(1, 0.75, 0.4), 0.5)
	add_prop("npc", "dumitru_in", "Old Dumitru", TABLE_AT + Vector2(-200, -80), "", Color("6a5a40"))
	_begin.call_deferred()

func _begin() -> void:
	Hud.banner("THE NIGHT OF THE DEAD", "Dumitru reads the names in the old church. Under the floor stones, the dead are coming for their supper.")
	_start_wave(1)

func night_line() -> String:
	if between == "rest": return "The dead fall back. Wave %d/3 comes in %d s. Stay by the table." % [wave + 1, ceili(rest_t)]
	if wave == 3 and is_instance_valid(costache) and not costache_down:
		return "Last wave: stop that big one at the table. (Offerings left: %d%%)" % ceili(food)
	var hint := "" if G.side_has("ap_fire") else "  The Sâmedru fire on the hill would slow them."
	return "Wave %d/3: defend the table, knock the dead back. Offerings left: %d%%  ·  %d s%s" % [wave, ceili(food), ceili(maxf(0.0, WAVE_TIME[wave] - wave_t)), hint]

func _clear_dead() -> void:
	for e in dead:
		if is_instance_valid(e): e.queue_free()
	dead.clear()

func _start_wave(w: int) -> void:
	wave = w; wave_t = 0.0; food = 100.0; between = ""; banner_pause_t = 2.8
	_clear_dead()
	var n: int = [6, 8, 5][w - 1]
	for i in n:
		var g: Vector2 = GRAVES[i % 3]
		var e := spawn_enemy("dead_big" if w == 3 else "dead", _free(g + Vector2(rng.range_f(-120.0, 120.0), rng.range_f(-80.0, 80.0)), 30.0))
		e.goal = TABLE_AT
		if w == 1: e.speed = 165.0
		dead.append(e)
	if w == 3 and not is_instance_valid(costache) and not costache_down:
		costache = spawn_enemy("costache", _free(Vector2(1200, 1380), 30.0))   # in through the door, in a bedsheet
		costache.goal = TABLE_AT
		costache.died.connect(func(_e): _costache_down())
	Hud.banner(["THE FIRST WAVE", "THE SECOND WAVE", "THE LAST WAVE"][w - 1], ["They rise from the floor graves and head straight for the table.", "They grab what they can. Hit them and they drop it.", "Bigger ones from under the stones, and something very big in a bedsheet."][w - 1])
	Audio.sfx("moroi", -6.0, 0.8)

func _process(dt: float) -> void:
	super(dt)
	if wave == 0: return
	if between == "rest":
		if G.state == G.State.PLAY:
			rest_t -= dt
			if rest_t <= 0.0: _start_wave(wave + 1)
		return
	if G.state != G.State.PLAY or banner_pause_t > 0.0:
		if banner_pause_t > 0.0 and G.state == G.State.PLAY: banner_pause_t = maxf(0.0, banner_pause_t - dt)
		for e in dead:
			if is_instance_valid(e): e.slow_k = 0.0
		if is_instance_valid(costache): costache.slow_k = 0.0
		return
	if restart_t > 0.0:
		restart_t -= dt
		if restart_t <= 0.0: _start_wave(wave)
		return
	wave_t += dt
	var fire := G.side_has("ap_fire")
	for e in dead:
		if not is_instance_valid(e): continue
		e.slow_k = 0.55 if fire else 1.0   # the fire's glow through the windows
		if e.at_goal() and e.stun_t <= 0.0: food -= (1.8 if e.kind == "dead_big" else 2.4) * dt
	var big := is_instance_valid(costache) and not costache_down
	if big:
		costache.slow_k = 1.0
		if costache.at_goal(): food -= 5.0 * dt
	var table_prop: Prop = prop_by_id("table")
	if table_prop and is_instance_valid(table_prop.label): table_prop.label.text = "The table (%d%% left)" % maxi(0, ceili(food))
	if food <= 0.0:
		Hud.banner("THE DEAD TAKE EVERYTHING", "The table is bare. Dumitru sighs and starts again.")
		_clear_dead()
		restart_t = 3.0; food = 100.0
		return
	var standing := 0
	for e in dead:
		if is_instance_valid(e) and e.hp > 0.0: standing += 1
	if wave_t < WAVE_TIME[wave] and standing > 0: return
	if wave == 3 and big: return
	for e in dead:
		if is_instance_valid(e):
			Fx.text(e.pos, "...fine.", Color(0.75, 0.8, 0.9), 50.0)
			get_tree().create_timer(0.4, false).timeout.connect(e.queue_free)
	dead.clear()
	if wave < 3:
		between = "rest"; rest_t = 8.0
		if wave == 1: add_decor(TABLE_AT + Vector2(-40, 30), "pot_steam")
		Hud.toast("The dead fall back. Hold the table." if wave == 1 else "The dead fall back. One more wave.")
	else: _dawn()

func help(_id: String) -> void:
	pass

func _costache_down() -> void:
	costache_down = true
	var at := costache.pos
	get_tree().create_timer(0.1, false).timeout.connect(costache.queue_free)
	add_prop("npc", "costache", "Moș Costache", at + Vector2(0, 40), "E   Look at the 'ghost'", Color("e0e0e0"))
	G.start_dialogue("The big ghost", [
		"(The big ghost goes down hard on the flagstones and stays down. The bedsheet slides off.)",
		"Muddy boots. A clothes peg still on one corner of the sheet. A smell of țuică you could light a lamp with.",
		"Moș Costache, the village drunk. (He groans.) My head hurts... I've got a bump, a cucui... buy me a țuică and the pain will go away.",
		"(You buy him one. You don't drink any.)"])

func _dawn() -> void:
	wave = 0
	G.start_dialogue("Dawn", [
		"The last name is read. The dead stop. One by one they sit down at the table in the nave, and eat.",
		"\"Too sweet,\" says an old woman about the colivă. \"My mother made it better.\" \"The wine's not what it was,\" says a man in a Sunday coat.",
		"At first light, when the sun reaches the round windows, they fade, still grumbling about the leftovers.",
		"Dumitru blows out the candles, except one, lit from the Sâmedru fire. He gives it to you.",
	], func():
		G.side_add("ap_dawn")
		G.dusk = 0.3
		Loader.goto_level("apold"))

## The nearest open floor to p.
func _free(p: Vector2, r: float) -> Vector2:
	for ring in 8:
		for i in (1 if ring == 0 else 8):
			var q := p + Vector2.from_angle(i * PI / 4.0) * ring * 40.0
			if is_free(q, r): return q
	return p
