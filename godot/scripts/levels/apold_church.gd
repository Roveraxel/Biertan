## Apold: the old church. Round stone drums, round arches, small deep windows, a block of stone for an altar.
extends ChurchHall

func build() -> void:
	title = "THE CHURCH OF APOLD"
	subtitle = "Apold · Trappold"
	ext = "apold"; ground = Color("0c0b10")
	rng = NetRandom.new(1200)
	hall("apold", 942, 818, -7.7692, -11.0)
	table_at = m(0, 2.2)
	graves = [m(-9.4, -3.6), m(0, 5.4), m(9.4, -3.6)]   # the three slabs in the floor
	add_torch(m(0, 14.0), 380.0, Color(1, 0.7, 0.4), 0.55)
	add_torch(m(0, 0), 680.0, Color(1, 0.75, 0.5), 0.28)
	lore("drums", "Stone drums", m(-6.0, -1.6), ["Round pillars as thick as an ox, the stone still marked by the mason's chisel. They were here before the walls round the church, before the tower, before anyone bothered to write the village down."])
	lore("altar_stone", "Stone altar", m(0, 13.6), ["A block of stone and a bare cross. Whoever built this church wanted nothing between a man and the one thing he came to say."])
	if G.side_has("ap_night") and not G.side_has("ap_dawn"):
		quest = ApQuest.new()   # the night's objective and pointer
		_night_setup()

# ------------------------------------------------------------------ the night of the dead, held in the church
# Dumitru sets the table in the nave; the dead come up out of the floor graves of the aisles and from under the
# altar, and the hunter keeps them off it for three waves while the names are read.

const WAVE_TIME := [0.0, 30.0, 35.0, 40.0]
var table_at := Vector2.ZERO
var graves: Array[Vector2] = []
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
	add_prop("task", "table", "The table", table_at, "")
	add_decor(table_at + Vector2(0, -10), "feast_table", 40.0)
	add_decor(table_at + Vector2(-110, 20), "chair"); add_decor(table_at + Vector2(110, 20), "chair", 0.0, true)
	add_decor(table_at + Vector2(-70, 25), "coliva"); add_decor(table_at + Vector2(70, 25), "colac"); add_decor(table_at + Vector2(60, -20), "wine")
	add_torch(table_at, 300.0, Color(1, 0.7, 0.4), 0.9)
	for g in graves:
		add_decor(g + Vector2(0, 50), "candles2")
		add_torch(g + Vector2(0, 30), 140.0, Color(1, 0.75, 0.4), 0.5)
	add_prop("npc", "dumitru_in", "Old Dumitru", table_at + Vector2(-150, -40), "", Color("6a5a40"))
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
		var g: Vector2 = graves[i % 3]
		var e := spawn_enemy("dead_big" if w == 3 else "dead", _free(g + Vector2(rng.range_f(-70.0, 70.0), rng.range_f(-50.0, 50.0)), 30.0))
		e.goal = table_at
		if w == 1: e.speed = 165.0
		dead.append(e)
	if w == 3 and not is_instance_valid(costache) and not costache_down:
		costache = spawn_enemy("costache", _free(m(0, -9.6), 30.0))   # in through the door, in a bedsheet
		costache.goal = table_at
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
		if wave == 1: add_decor(table_at + Vector2(-40, 30), "pot_steam")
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
		"(It goes down like a wardrobe. The sheet slides off.)",
		"(Muddy boots. There's still a clothes peg on one corner.)",
		"Moș Costache: Ow.",
		"> There's a queue."])

func _dawn() -> void:
	wave = 0
	G.start_dialogue("Dawn", [
		"(Dumitru reads the last one and folds the paper. They stop where they are, a bit embarrassed. Then somebody pulls out a bench.)",
		"An old woman: Too sweet.", "A man in a Sunday coat: The wine's not what it was.", "An old woman: You weren't what you were either.",
		"(They eat. It takes them as long as it takes. You count plates. Sixty-three.)",
		"(There's a girl by the window. She isn't looking at the table. She has the face of somebody who has knocked at the wrong house.)",
	], _by_the_window)

func _by_the_window() -> void:
	G.start_choice("By the window", ["(Dumitru has seen her too. He's looking at you, not at her.)"], ["(Lay another plate.)", "(Leave it.)"], func(pick: int):
		if pick == 0:
			G.side_add("ap_plate")
			G.start_dialogue("By the window", [
				"(You take a plate. Colivă, bread, a drop of wine. You put it down at the end of the bench, where there's room, and move up the candle.)",
				"> I should have asked if you were hungry.",
				"(She looks at the plate. She looks at your hands. Then she sits down, very straight, the way you sit in other people's houses.)",
				"(She eats all of it.)",
				"(When the sun gets to the window there are sixty-four empty plates, and the smell of candles.)",
				"Dumitru: Her name was Măriuca. I've got it written down. I just never read it out.",
				"(He lights a candle from the Sâmedru fire and puts it in your hand.)"], _to_the_village)
		else:
			G.start_dialogue("By the window", [
				"(You look at the floor. When you look up the sun has got to the window and there's nobody there.)",
				"Dumitru: Hm.",
				"(He lights a candle from the Sâmedru fire and puts it in your hand. He doesn't say what it's for.)"], _to_the_village))

func _to_the_village() -> void:
	G.side_add("ap_dawn")
	G.dusk = 0.3
	Loader.goto_level("apold")

## The nearest open floor to p.
func _free(p: Vector2, r: float) -> Vector2:
	for ring in 8:
		for i in (1 if ring == 0 else 8):
			var q := p + Vector2.from_angle(i * PI / 4.0) * ring * 40.0
			if is_free(q, r): return q
	return p
