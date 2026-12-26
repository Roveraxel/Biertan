## Șapartoc, the village of three churches (Orthodox, Catholic, Reformed) on one little hill, nearly empty.
## A light walks between the churches at night. Pastures with cows on every side, and a bull who minds them.
## Built in Blender, tools/blender/town/sapartoc.py. Quest: The Three Churches.
extends ModelledVillage

const LAMPS_AT := [Vector2(770, 545), Vector2(945, 548), Vector2(1120, 512), Vector2(1485, 525), Vector2(1735, 600)]   # the lane from church to church
const PASTURES := [Vector2(180, 1180), Vector2(2320, 760), Vector2(1720, 1385), Vector2(1450, 240)]

var lamp_at: Array[Vector2] = []
var lamp_decor: Array = []
var lamp_light: Array = []
var lamp_pool: Array = []
var ana_at := Vector2.ZERO
var bull_home := Vector2.ZERO
var priest: Prop
var _sleeper: Decor
var bull: Bull

func build() -> void:
	title = "ȘAPARTOC"
	subtitle = "The village of three churches"
	quest = SpQuest.new()
	arrive_flag = "sp_arrive"
	rng = NetRandom.new(1390)
	by_hour = true; pace = 1.15
	cam_size = 860.0 * Fx.S
	lay("sapartoc")
	ground = Color("4a5a34")
	spawn = at(995, 90)   # the lane from Saschiz comes in from the north
	spots["shop"] = at(1255, 1056); spots["shop_painted"] = true   # by the well
	spots["cart"] = at(1330, 965)
	_people()
	_lamps()
	_churches()
	_pastures()
	var road := add_prop("task", "road", "The road south", at(1114, 1400), "E   Take the road south")
	add_trigger(area(1050, 1432, 1180, 1449), func(): quest.use(road))

func _people() -> void:
	add_prop("npc", "radu", "Radu · Innkeeper", at(1470, 1266), "E   Speak with Radu", Color("3a5a8a"))
	add_torch(at(1470, 1250), 240.0, Color(1, 0.62, 0.3), 0.7); glows.append([Vector2(1410, 1246) * PLAN, 110.0])
	add_torch(at(1650, 1250), 220.0, Color(1, 0.62, 0.3), 0.6); glows.append([Vector2(1650, 1256) * PLAN, 200.0])   # the inn garden
	for q in [Vector2(1648, 1222), Vector2(1560, 1272)]: add_decor(at(q.x, q.y), "lantern")
	add_prop("npc", "horia", "Horia · Mayor", at(1765, 928), "E   Speak with Horia", Color("4a4a5a"))
	add_decor(at(1795, 924), "letters")
	add_prop("task", "materials", "Old barn", at(645, 1366), "E   Take planks and tools")
	add_decor(at(712, 1360), "planks")
	add_prop("troita", "troita", "Troiță", at(1080, 920), "E   Pray at the troiță")

func _lamps() -> void:
	add_prop("clue", "light", "The light", at(1030, 604), "E   Watch the light")
	add_prop("clue", "door", "The door", at(1836, 572), "E   Watch the door")
	for i in SpQuest.LAMPS:
		lamp_at.append(at(LAMPS_AT[i].x, LAMPS_AT[i].y))
		lamp_light.append(null); lamp_pool.append(null)
		var lit: bool = G.side_has("sp_ana") or G.side_has("sp_lamp%d" % i)
		lamp_decor.append(add_decor(lamp_at[i], "lamp_lit" if lit else "lamp_post", 12.0))
		if lit: _light_at(i)
		add_prop("task", "lamp%d" % i, "Lamp", lamp_at[i] + Vector2(0, 30), "E   Light the lamp")
	ana_at = at(960, 452)   # the old orchard between the churches
	if G.side_has("sp_done"): add_decor(ana_at + Vector2(0, -40), "hammock"); add_decor(ana_at + Vector2(40, -20), "book")
	elif G.side_has("sp_ana"): _show_ana()

func _churches() -> void:
	add_prop("task", "canteen", "The Catholic church", at(530, 500), "E   Set up the canteen")
	if G.side_has("sp_canteen"): canteen()
	add_prop("task", "concert", "The Reformed church", at(1788, 560), "E   Set up the concert hall")
	if G.side_has("sp_concert"): concert()
	add_prop("task", "mass", "The Orthodox church", at(1166, 414), "E   The first mass")
	var flock := at(210, 745)
	for it in [[Vector2(-120, -40), "sheep_lie"], [Vector2(110, -60), "sheep_graze"], [Vector2(40, 100), "sheep_lie"], [Vector2(-150, 90), "sheep_graze"], [Vector2(170, 60), "sheep_graze"]]:
		add_decor(flock + it[0], it[1], 14.0, rng.f() < 0.5)
	if G.side_has("sp_priest"):
		priest = add_prop("npc", "traveller", "Father Bálint", at(1240, 425), "E   Speak with Father Bálint", Color("2a2a2a"))
		return
	priest = add_prop("npc", "traveller", "A man among the sheep", flock, "E   Wake him", Color("2a2a2a"))
	if priest.fig: priest.fig.visible = false   # lying down, snoring: the drawing below, not the standing figure
	_sleeper = add_decor(flock + Vector2(0, 4), "priest_sleep")
	add_decor(flock + Vector2(30, -20), "wine_jug")

func _pastures() -> void:   # a few cows in each
	for c in PASTURES:
		var home := at(c.x, c.y)
		add_decor(free_spot(home + Vector2(240, 120)), "trough", 25.0)
		for i in 4:
			var cow := spawn_enemy("cow", free_spot(home + Vector2((rng.f() - 0.5) * 520.0, (rng.f() - 0.5) * 340.0)))
			cow.home = home
			cow.hurted.connect(_on_cow_hit)
	bull_home = at(2380, 700)

func _on_cow_hit(cow: Enemy) -> void:
	if is_instance_valid(bull) or G.side_has("sp_bull"): return
	var pl: Vector2 = G.player.pos
	var from := (pl - (pl - cow.pos).normalized() * 900.0).clamp(Vector2(200, 200), size - Vector2(200, 200))
	bull = spawn_enemy("bull", free_spot(from, 70.0), Bull)   # out in the open, never wedged in a tree or a yard
	bull.beaten.connect(func(): G.side_add("sp_bull"); bull = null)

func _light_at(i: int) -> void:
	if lamp_light[i] == null: lamp_light[i] = add_torch(lamp_at[i] + Vector2(0, -40), 200.0, Color(1, 0.7, 0.35), 0.7)
	if lamp_pool[i] == null: lamp_pool[i] = glow_at(lamp_at[i], 130.0)

func light_lamp(i: int) -> void:
	remove_decor(lamp_decor[i])
	lamp_decor[i] = add_decor(lamp_at[i], "lamp_lit", 12.0)
	_light_at(i)

func lamps_out() -> void:
	for i in SpQuest.LAMPS:
		remove_decor(lamp_decor[i])
		lamp_decor[i] = add_decor(lamp_at[i], "lamp_post", 12.0)
		if lamp_light[i] != null:
			lamp_light[i].queue_free()
			lamp_light[i] = null
		if lamp_pool[i] != null:
			lamp_pool[i].queue_free()
			lamp_pool[i] = null

func summon() -> void:
	# the light of the lamps runs down the path, lamp to lamp, and gathers in front of the hunter
	G.player.frozen = true
	var pp: Vector2 = G.player.pos
	ana_at = free_spot(pp + G.player.facing * 110.0 + Vector2(0, 10), 30.0)
	var wisp := add_torch(lamp_at[0] + Vector2(0, -40), 240.0, Color(0.75, 0.88, 1.0), 1.2)
	Audio.sfx("bell", -14.0, 1.8)
	for i in lamp_at.size():
		var tw := create_tween()
		tw.tween_property(wisp, "position", Fx.to3(lamp_at[i], 1.2), 0.35)
		await tw.finished
		Fx.ring(lamp_at[i], Color(0.75, 0.88, 1.0, 0.7), 60.0)
		Audio.sfx("blip", -10.0, 1.4 + i * 0.1)
	var tw2 := create_tween()
	tw2.tween_property(wisp, "position", Fx.to3(ana_at, 1.2), 0.6)
	await tw2.finished
	for k in 3:
		Fx.ring(ana_at, Color(0.8, 0.9, 1.0, 0.8 - k * 0.2), 40.0 + k * 30.0)
		await G.wait(0.15)
	wisp.queue_free()
	Audio.sfx("bell", -12.0, 1.5)
	Hud.banner("ANA", "Manole's wife, walled up to guard a holy place.")
	_show_ana()
	G.player.frozen = false
	G.start_dialogue("Ana", [
		"(The light stops. There's a woman under it. She has mortar in her hair and her sleeves rolled up.)",
		"You lit them.", "> In your order.", "Nobody does it in my order.",
		"I'm Ana. My husband built the first one, and it kept falling down, so he put me in the wall. Then it stood. He was very pleased.",
		"> I'm sorry.",
		"He didn't say it was only the one. So when they built another I thought, I suppose that's me as well. And then a third.",
		"If I let go of one, it goes. So I run. Do you know what that hill is like in winter?",
		"I heard them leaving. I tried to say it wasn't meant like that. But I'm mostly doors.",
	], func(): G.side_add("sp_ana"); Hud.toast("Tell Radu what the ghost said."))

func _show_ana() -> void:
	add_prop("npc", "ana", "Ana", ana_at, "E   Speak with Ana", Color("d8e0f0"))
	add_torch(ana_at + Vector2(0, -40), 260.0, Color(0.7, 0.85, 1), 0.8)

func ana_retires() -> void:
	for p in props:
		if p.id == "ana": p.pos = ana_at + Vector2(0, -30)
	add_decor(ana_at + Vector2(0, -40), "hammock")
	add_decor(ana_at + Vector2(40, -20), "book")

func canteen() -> void:   # soup under the wall of the Catholic church
	add_decor(at(650, 512), "table", 30.0); add_decor(at(780, 512), "table", 30.0, true)
	add_decor(at(715, 522), "pot_fire", 20.0)
	add_torch(at(715, 520), 220.0, Color(1, 0.55, 0.25), 0.8); glow_at(at(715, 520), 120.0)

func concert() -> void:
	for k in 3: add_decor(at(1900 + k * 44, 560), "music_stand", 10.0, k == 2)
	add_torch(at(1944, 556), 200.0, Color(1, 0.75, 0.45), 0.6); glow_at(at(1944, 556), 110.0)

func priest_to_church() -> void:
	var dest := at(1240, 425)
	if is_instance_valid(_sleeper): remove_decor(_sleeper)   # up out of the grass
	if priest.fig: priest.fig.visible = true
	priest.walk(find_path(priest.pos, dest, 8.0, priest, 500.0), 60.0)   # mostly straight
	priest.display = "Father Bálint"
	if priest.label: priest.label.text = "Father Bálint"
	spots["traveller"] = dest

func ambient() -> Color:
	return Color(0.27, 0.3, 0.44)   # the light walks between the churches at night
