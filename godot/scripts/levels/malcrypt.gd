## The crypt under the church of Mălâncrav: two waves up the lower stair, then the Crypt Warden.
extends PaintedLevel

var lower_stair := Vector2.ZERO

var wave := 0
var foes: Array[Enemy] = []
var warden: CryptWarden

func m(x: float, y: float) -> Vector2: return pp(PW / 2.0 + x * 39.6, PH / 2.0 - (y - 2.6) * 19.8)

func build() -> void:
	title = "THE CRYPT"
	subtitle = "Under the church of Mălâncrav"
	quest = MlQuest.new()
	rng = NetRandom.new(1461)
	var dir := "res://sprites/Scenes/halls/malcrypt/"
	crisp = true
	cam_size = 740.0 * Fx.S
	occ_dir = dir
	paint_setup(dir + "picture.png", dir + "walk.png", 1800, 640, 1.025)
	ground = Color("0c0b10")
	spawn = m(-16.4, 0)
	lower_stair = m(15.4, 0)   # they climb out over the curb
	for x in [-12.6, 0.0, 12.6]: add_torch(m(x, 7.0), 330.0, Color(1, 0.6, 0.32), 0.9)
	add_torch(m(17.6, 0), 260.0, Color(0.6, 0.65, 1), 0.35)
	var a := m(-20.9, 2.0); var b := m(-19.6, -2.0)
	add_trigger(Rect2(a, b - a), leave)
	spots["stairs"] = m(-19.0, 0)
	if G.side_has("ml_crypt"): return
	var c := m(-13.0, 8.0); var d := m(-9.0, -8.0)
	add_trigger(Rect2(c, d - c), func():
		if wave != 0: return
		Audio.sfx("bell", -10.0, 0.6)
		_start_wave(1))

func target() -> Array:
	if wave >= 4 or G.side_has("ml_crypt"): return to_spot("stairs", "Back up the stairs")
	return []

func line() -> String:
	match wave:
		0: return "The crypt. Something is coming up the lower stair."
		1: return "The moroi climb out of the crypt stairs. (%d left)" % _alive()
		2: return "Strigoi, leaping between the pews. (%d left)" % _alive()
		3: return "The Crypt Warden."
	return "The crypt is quiet. Back up the stairs."

func _alive() -> int:
	var n := 0
	for e in foes:
		if is_instance_valid(e) and e.hp > 0.0: n += 1
	return n

func _start_wave(w: int) -> void:
	wave = w; foes.clear()
	if w == 1:
		Hud.banner("THE FIRST WAVE", "Moroi drag themselves up out of the lower stair.")
		for o in [Vector2(0, -120), Vector2(0, 120), Vector2(-120, -190), Vector2(-120, 190)]: _add("moroi", lower_stair + o)
	elif w == 2:
		Hud.banner("THE SECOND WAVE", "Strigoi. They go over the pews like cats.")
		for o in [Vector2(-160, -190), Vector2(-160, 190), Vector2.ZERO]: _add("strigoi", lower_stair + o)
	else:
		warden = spawn_enemy("warden", lower_stair + Vector2(-150, 0), CryptWarden)
		warden.call_up.connect(func():
			for o in [Vector2(0, -170), Vector2(0, 170)]: _add("moroi", lower_stair + o))
		warden.beaten.connect(_won)

func _add(kind: String, g: Vector2) -> void:
	var e := spawn_enemy(kind, g)
	e.state = "chase"; e.aggro = 4000.0
	foes.append(e)
	e.died.connect(func(_e):
		if wave in [1, 2] and _alive() == 0: _start_wave(wave + 1))

func _won() -> void:
	wave = 4
	for e in foes:
		if is_instance_valid(e) and e.hp > 0.0: e.queue_free()
	G.side_add("ml_crypt")
	G.start_dialogue("The crypt", [
		"(Silence. Dust coming down from the vault. The Warden's shovel lies across the lower stair like a bar across a door.)",
		"(Up above, the light through the door has gone orange. Dusk already. And from the edge of the village, a sound you know: wolves... no. Moroi. Hunting.)"])

func leave() -> void:
	if G.state != G.State.PLAY or G.transitioning: return
	if wave in [1, 2, 3]:
		Hud.toast("Not with the dead at your back.")
		return
	Loader.goto_level("malancrav", ModelledVillage.plan_spot(1290, 545))
