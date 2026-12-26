## Apold (Trappold) in its valley at the end of October: the fortified church, the long farmyards, the brook.
## Nobody has kept Moșii in years, and the dead have come home to empty tables. Built in Blender,
## tools/blender/town/apold.py. Quest: Sâmedru's Fire (the night itself is held in apold_church.gd).
extends ModelledVillage

var fire_at := Vector2.ZERO
var pub_door := Vector2.ZERO
var grave_at: Array[Vector2] = []
var pub_pending := false
var pub_t := 0.0

func build() -> void:
	title = "APOLD"
	subtitle = "Trappold · Sâmedru's Fire"
	quest = ApQuest.new()
	arrive_flag = "ap_arrive"
	rng = NetRandom.new(1440)
	by_hour = true; pace = 1.15
	cam_size = 860.0 * Fx.S
	lay("apold")
	ground = Color("4a5a34")
	pub_door = at(540, 1208)
	spawn = at(797, 80)   # the road from Șapartoc comes down from the north
	if G.side_has("ap_dawn") and not G.side_has("ap_done"): spawn = pub_door + Vector2(0, 190)
	spots["shop"] = at(1010, 812); spots["shop_painted"] = true   # by the well
	_people()
	_graveyard()
	_hill()
	var road := add_prop("task", "road", "The road west", at(50, 1082), "E   Take the road west")
	add_trigger(area(0, 1010, 14, 1160), func(): quest.use(road))

func _people() -> void:
	add_prop("npc", "dumitru", "Old Dumitru · Shepherd", at(1170, 640), "E   Speak with Dumitru", Color("5a4a3a"))
	add_torch(at(1196, 600), 240.0, Color(1, 0.6, 0.3), 0.6)
	add_prop("npc", "granny", "The grandmother", at(365, 912), "E   Speak with the grandmother", Color("3a3430"))
	add_decor(at(400, 908), "pot_steam", 20.0)
	add_prop("npc", "baker", "The baker's wife", at(1010, 1170), "E   Speak with the baker's wife", Color("6a5a4a"))
	add_torch(at(960, 1165), 200.0, Color(1, 0.55, 0.25), 0.6); glows.append([Vector2(960, 1162) * PLAN, 110.0])
	add_prop("task", "cellar", "The cellar", at(1628, 420), "E   Go down into the cellar")
	add_prop("clue", "chairs", "Empty chairs", at(330, 1130), "E   Look at the table")
	add_decor(at(1300, 640), "wet_steps")
	add_prop("clue", "footprints", "Footprints", at(1300, 654), "E   Look at the footprints")
	var ch := add_prop("task", "church_door", "The church door", at(1255, 432), "E   Go into the church")
	ch.set_meta("goto", "apold_church"); ch.set_meta("back", at(1230, 450))
	add_prop("troita", "troita", "Troiță", at(1420, 836), "E   Pray at the troiță")
	add_prop("task", "pub", "The pub", pub_door, "")
	if G.side_has("ap_dawn") and not G.side_has("ap_done"): _pub_scene()
	if G.side_has("ap_night") and not G.side_has("ap_dawn"): spots["table"] = spots["church_door"]   # the night is held in the church

func _graveyard() -> void:
	for i in 3:
		grave_at.append(at(1960 + i * 100, 440))
		add_decor(grave_at[i], "grave_mound", 18.0)
		var kept := G.side_has("ap_grave%d" % i)
		add_decor(grave_at[i] + Vector2(0, 30), "candles2" if kept else "stubs")
		if kept: _candle_light(i)
		add_prop("task", "grave%d" % i, "A grave", grave_at[i] + Vector2(0, 60), "E   Set two candles")
	add_prop("task", "noname", "A grave with no name", at(2262, 470), "E   Look at the grave")
	add_prop("clue", "stubs", "Candle stubs", at(2060, 392), "E   Look at the graves")
	if G.side_has("ap_night"): return   # the table is in the church for the night of the dead
	var table_at := at(1800, 575)
	add_decor(table_at, "feast_table", 40.0)
	add_decor(table_at + Vector2(-110, 30), "chair"); add_decor(table_at + Vector2(110, 30), "chair", 0.0, true)

func _hill() -> void:
	fire_at = at(1690, 226)
	if G.side_has("ap_fire") and not G.side_has("ap_dawn"): _blaze()
	add_prop("clue", "woodpile", "The woodpile", at(1650, 244), "E   Look at the woodpile")
	add_prop("task", "fire", "The Sâmedru fire", at(1735, 244), "E   Light the Sâmedru fire")

func _candle_light(i: int) -> void:
	add_torch(grave_at[i] + Vector2(0, 20), 140.0, Color(1, 0.75, 0.4), 0.5)
	glow_at(grave_at[i] + Vector2(0, 30), 80.0)

func candles_on(i: int) -> void:
	add_decor(grave_at[i] + Vector2(0, 30), "candles2")
	_candle_light(i)

func _blaze() -> void:
	add_decor(fire_at, "bonfire")
	add_torch(fire_at + Vector2(0, -40), 700.0, Color(1, 0.55, 0.2), 1.4)
	glow_at(fire_at, 520.0)

func light_fire() -> void:
	G.side_add("ap_fire")
	_blaze()
	Audio.sfx("fire", -4.0, 0.8)
	Hud.banner("SÂMEDRU'S FIRE", "The light runs down the hill. The dead in it slow, and squint.")

func begin_night() -> void:
	spots["table"] = spots["church_door"]
	Hud.toast("Dumitru carries the table into the old church.")
	Loader.goto_level("apold_church", null)

# ------------------------------------------------------------------ the pub

func _process(dt: float) -> void:
	super(dt)
	if not pub_pending or G.state != G.State.PLAY or G.transitioning: return
	pub_t += dt
	if pub_t > 0.8:
		pub_pending = false
		_pub_dialogue()

func _pub_scene() -> void:
	# he can stand at the door and look through the window, no further
	for r in [Rect2(-260, -260, 520, 40), Rect2(-260, 260, 520, 40), Rect2(-300, -260, 40, 560), Rect2(260, -260, 40, 560)]:
		add_block(Rect2(pub_door + r.position, r.size), "hidden", 0.0)
	add_prop("npc", "pubcostache", "Moș Costache", pub_door + Vector2(-90, 70), "", Color("e0d0c0"))
	for i in 3: add_prop("npc", "pubghost", "", pub_door + Vector2(50 + i * 55, 45), "", Color("c0d0e0"))
	add_decor(pub_door + Vector2(-50, 80), "tuica")
	add_decor(pub_door + Vector2(105, 20), "bench2")
	add_torch(pub_door + Vector2(0, 60), 300.0, Color(1, 0.65, 0.35), 0.8)
	pub_pending = true

func _pub_dialogue() -> void:
	G.start_dialogue("Through the pub window", [
		"(Moș Costache has a bandage round his head and an audience.)",
		"Costache: Two of them. With these hands.", "Somebody: Yesterday it was one.", "Costache: Two, and a moroi. No, I tell a lie. Three.",
		"(At the corner table three pale people are listening politely. One of them bends over to the others: he ate the whole colivă. By himself. In a sheet.)",
		"(Costache sees you through the glass and lifts his cup. So do they.)",
	], func():
		G.side_add("ap_done"); G.side_add("token_samedru_candle")
		G.player.coins += 20
		Audio.sfx("coin", -4.0)
		Hud.toast("Quest complete: Sâmedru's Fire.  Token: a candle lit from Sâmedru's fire")
		for b in blocks.duplicate():
			if b.style == "hidden" and b.c.distance_to(pub_door) < 500.0: remove_block(b))
