## Sighișoara: the whole upper citadel, built house by house in Blender on a plan of slots (tools/blender/town, 2026-12-26)
## and dressed in pixel textures at the size of the figures: 5440x3060 px, one texel = one pixel of a sprite.
## Walkable ground is a mask over the picture (sprites/Scenes/sig_city/walk_mask.png, one cell = 6 px, white = walkable);
## buildings are cut-outs standing at the depth of their feet (occ/), all exported from the model by export.py.
## Act I: the bacon thieves (SigQuest). Act III: the last night and the wedding of the dead (FinQuest).
extends PaintedLevel

const DIR := "res://sprites/Scenes/sig_city/"
const K := 1.025    # map units per picture pixel: a figure is drawn 0.0205 m to the pixel, a map unit is 0.02 m

static var dracul_door := Vector2.ZERO   # the door of Casa Vlad Dracul; draculhouse puts the hunter back here
static var cellar_door := Vector2.ZERO   # the cellar under the Butchers' Tower; the cellar puts him back here
static var crate_hole := Vector2.ZERO   # where the spiriduși's stair from the deepest cellar comes out, behind the salt crate

var butcher: Prop
var butcher_at_tower := Vector2.ZERO
var _escort := false
var _birds: Array = []   # [node, kind, phase, speed]: pigeons round the spire, and a flock now and then
var _flock_t := 6.0
var _crow: Node3D   # the crow on its post by the Clock Tower, until shooed
var _bell_t := 40.0
var _caw_t := 12.0

var finale := false
var follower: Prop           # Azorel, at heel
var lorena_p: Prop
var mort: VampireBoss
var night := false
var night_t := 0.0
var bell_cd := 0.0
var _fin_t := 0.0
const DAWN_AFTER := 100.0

## Where things stand, in picture pixels.
const SQUARE := Vector2(3300, 1800)
const AT := {
	"spawn": Vector2(3120, 1900),
	"azorel": Vector2(3006, 1926),
	"notice": Vector2(2960, 1560),
	"stall": Vector2(2690, 1912),
	"keys": Vector2(2406, 1810),
	"crow": Vector2(3200, 2020),
	"dracul": Vector2(2582, 2320),
	"vlad": Vector2(2710, 3012),
	"travel": Vector2(2792, 2968),
	"thomas_tower": Vector2(482, 1628),
	"wife": Vector2(572, 1600),
	"hearth": Vector2(530, 1544),
	"mihai": Vector2(476, 1904),
	"flour": Vector2(410, 1680),
	"grating": Vector2(344, 1632),
	"hook": Vector2(418, 1540),
	"smoke": Vector2(476, 1732),
	"cellar": Vector2(280, 1552),
	"sign": Vector2(316, 1544),
	"crate": Vector2(240, 1648),
	"captain": Vector2(524, 1732),
	"tower": Vector2(5112, 1320),
	"bell": Vector2(2940, 2020),
	"priest": Vector2(2900, 1680),
	"joimarita": Vector2(3750, 1950),
	"baron": Vector2(3594, 1722),
	"lorena": Vector2(3400, 1970),
	"stair": Vector2(1628, 1584),
}
## Lanterns and lit doors that glow after dark: picture point and reach.
const GLOWS := [
	[Vector2(2560, 2290), 180], [Vector2(530, 1530), 160], [Vector2(5120, 1300), 180], [Vector2(2940, 2010), 160], [Vector2(2790, 2930), 200],
	[Vector2(2690, 1790), 140], [Vector2(3470, 1880), 140], [Vector2(3900, 1810), 140], [Vector2(3300, 1860), 220], [Vector2(3500, 2660), 140],
	[Vector2(760, 900), 160], [Vector2(3830, 560), 140], [Vector2(1180, 1840), 140], [Vector2(560, 1890), 140], [Vector2(1400, 2290), 140],
	[Vector2(2130, 2310), 140], [Vector2(4640, 1760), 140], [Vector2(4300, 2280), 140], [Vector2(3790, 1460), 140], [Vector2(1620, 1560), 120],
]
## The Butchers' Tower's smoke mouths: the smoke comes down into the yard instead of going up (the fourth clue).
const SMOKE_MOUTHS := [Vector2(270, 1290), Vector2(330, 1270)]
const FOLK := [Vector2(3160, 1660), Vector2(3800, 1690), Vector2(2520, 2480)]
var spire := Vector2(2850, 1640)   # the top of the Clock Tower's spire: pigeons circle it (from the model, marks.json)

func build() -> void:
	title = "SIGHIȘOARA"
	subtitle = "The citadel on the hill · Autumn, Anno MDXXI"
	finale = FinQuest.on()
	quest = FinQuest.new() if finale else SigQuest.new()
	if finale: subtitle = "The citadel on the hill · The wedding of the dead"
	crisp = true; by_hour = true; pace = 1.1
	cam_size = 860.0 * Fx.S
	paint_setup("", DIR + "walk_mask.png", 5440, 3060, K)
	for t in [["tl", 0, 0], ["tr", 1, 0], ["bl", 0, 1], ["br", 1, 1]]:   # four textures: one that large is past what a browser will take
		tiles.append([DIR + "tiles/sig_city_%s.png" % t[0], Rect2(t[1] * PW / 2.0, t[2] * PH / 2.0, PW / 2.0, PH / 2.0)])
	occ_dir = DIR + "occ/"
	glows = GLOWS
	spawn = pp(AT.spawn.x, AT.spawn.y)
	rng = NetRandom.new(1191)
	add_block(Rect2(-200, -200, size.x + 400, 200), "hidden", 0.0)
	add_block(Rect2(-200, size.y, size.x + 400, 200), "hidden", 0.0)
	add_block(Rect2(-200, 0, 200, size.y), "hidden", 0.0)
	add_block(Rect2(size.x, 0, 200, size.y), "hidden", 0.0)
	cellar_door = P("cellar")
	crate_hole = P("crate") + Vector2(40, 50)
	dracul_door = P("dracul")
	spots["church"] = pp(1428, 1332)
	spots["shop"] = pp(3470, 1950)   # Meister Georg the cutler, at the striped stall painted in the square
	spots["shop_painted"] = true
	if not finale:   # the church on the hill is open from the start; in the last act the stair waits for the wedding
		add_trigger(Rect2(pp(1210, 1000), pp(92, 36)), to_church)
		add_trigger(Rect2(pp(700, 900), pp(130, 40)), to_church)
	if finale: _finale()
	else: _tutorial()

func P(k: String) -> Vector2: return pp(AT[k].x, AT[k].y)

## By the cellar door in the Butchers' Tower yard: up from the cellar, or waking after a fall in it.
static func yard_spot() -> Vector2: return PaintedLevel.spot(AT["cellar"].x, AT["cellar"].y, K) + Vector2(0, 60)

## Where the hunter stands when he comes back down from the church.
static func church_spot() -> Vector2: return PaintedLevel.spot(1428.0, 1332.0, K)

# ------------------------------------------------------------------ act I: the bacon thieves

func _tutorial() -> void:
	add_prop("npc", "azorel", "Azorel", P("azorel"), "E   Speak to Azorel", Color("d8d0c0"))
	add_decor(P("notice") + Vector2(0, -16), "town_notice", 20.0)
	add_block(Rect2(P("notice") + Vector2(-44, -34), Vector2(88, 26)), "hidden", 0.0)   # the board's legs and frame are solid
	add_prop("task", "notice", "Notice board", P("notice") + Vector2(0, 30), "E   Read the notice board")
	if not G.side_has("sig_keys"):
		add_decor(P("keys"), "crate", 18.0)
		add_prop("task", "watch_keys", "Watchman's chest", P("keys") + Vector2(0, 28), "E   Pick up dropped keys & open chest")
	if not G.side_has("sig_crow"):
		_crow = add_decor(P("crow"), "crow", 10.0)
		add_prop("task", "clock_crow", "Clock Tower crow", P("crow") + Vector2(0, 24), "E   Shoo the crow")
	add_prop("npc", "vlad", "Laurențiu · Merchant", P("vlad"), "E   Speak with Laurențiu", Color("4a5a6a"))
	add_prop("troita", "travel", "The Clock Tower gate", P("travel"), "E   Set out from the Clock Tower gate")
	butcher_at_tower = P("thomas_tower")
	butcher = add_prop("npc", "butcher", "Meister Thomas · Guild master", butcher_at_tower if G.side_has("sig_job") else P("stall"), "E   Speak with Meister Thomas", Color("6a3a30"))
	if G.side_has("sig_job"): spots["butcher"] = butcher_at_tower
	add_prop("task", "portrait", "Casa Vlad Dracul", P("dracul"), "E   Look into Casa Vlad Dracul")
	add_torch(P("dracul") + Vector2(0, 20), 260.0, Color(1, 0.6, 0.3), 0.8)
	# the butchers' quarter by the tower
	add_prop("npc", "butcherwife", "Frau Gertrud", P("wife"), "E   Speak with Frau Gertrud", Color("5a4a5a"))
	add_prop("npc", "child", "Mihai", P("mihai"), "E   Speak with Mihai", Color("6a5a40"))
	# the hearth, the smoking hook, the cellar grating, the cellar door, the ox-head sign, the salt crate and the flour prints are painted into the map
	add_prop("task", "hearth", "Hearth", P("hearth"), "E   Look at the hearth")
	add_torch(pp(530, 1500), 200.0, Color(1, 0.55, 0.25), 0.6)
	for c in ["flour", "grating", "hook"]:
		add_prop("clue", c, "", P(c), "E   Examine")
	var breath := Node3D.new()   # the painted cellar grating breathes out into the yard
	breath.position = Fx.to3(P("grating") + Vector2(0, -14), 0.01)
	add_child(breath)
	Atmosphere.smoke(breath)
	add_prop("clue", "smoke", "", P("smoke"), "E   Examine")
	add_prop("task", "cellar", "Cellar door", cellar_door, "E   Try the cellar door")
	add_prop("task", "sign", "Guild sign", P("sign"), "E   Look at the guild sign")
	add_prop("task", "crate", "Crate", P("crate"), "E   Look at the crate")
	for i in FOLK.size():
		add_prop("npc", "folk_%d" % [1, 2, 4][i], ["Lukas, night watch", "Katharina", "Rozalia"][i], pp(FOLK[i].x, FOLK[i].y), "E   Speak with " + ["the watchman", "the egg woman", "the woman at the gate"][i])   # not folk_3: Hans looks too much like Meister Thomas

## After giving the job Meister Thomas walks with the hunter to the Butchers' Tower and waits at Gertrud's door.
func butcher_to_tower() -> void:
	spots["butcher"] = butcher_at_tower
	if not is_instance_valid(butcher): return
	_escort = true
	butcher.follow(true)

func _escort_step() -> void:
	if not _escort or not is_instance_valid(butcher) or not is_instance_valid(G.player): return
	if G.player.pos.distance_to(butcher_at_tower) > 420.0: return
	_escort = false
	butcher.follow(false)
	butcher.walk(find_path(butcher.pos, butcher_at_tower, 8.0, butcher), 90.0)

# ------------------------------------------------------------------ act III: the last night and the morning after

func ambient() -> Color:
	if not finale: return Color(1, 1, 1)
	if night: return Color(0.2, 0.22, 0.34)
	if G.side_has("fin_dawn"): return Color(0.88, 0.68, 0.5)   # sunrise on a wedding morning
	return Color(0.95, 0.9, 0.82).lerp(Color(0.12, 0.14, 0.3), 0.7)

func _finale() -> void:
	var has := func(f: String) -> bool: return G.side_has(f)
	follower = add_prop("npc", "azorel", "Azorel", P("azorel"), "E   Azorel", Color("d8d0c0"))
	add_prop("troita", "travel", "The Clock Tower gate", P("travel"), "E   Set out from the Clock Tower gate")
	add_prop("npc", "captain", "The spiriduș captain", P("captain"), "E   Speak with the captain")
	add_prop("npc", "butcher", "Meister Thomas · Guild master", P("thomas_tower"), "E   Speak with Meister Thomas", Color("6a3a30"))
	add_decor(P("hearth") + Vector2(40, -10), "hams_rack", 30.0)
	add_torch(P("dracul") + Vector2(0, 20), 260.0, Color(1, 0.6, 0.3), 0.8)
	if has.call("fin_lorena"):
		add_prop("npc", "baron", "The baron of Biertan", P("baron"), "E   Speak with the baron", Color("5a2030"))
	add_prop("task", "dracul_door", "Casa Vlad Dracul", dracul_door, "E   Go into the house with the dragon")
	add_decor(P("tower") + Vector2(-40, -20), "garlic_braid"); add_decor(P("tower") + Vector2(40, -20), "garlic_braid", 0.0, true)
	add_prop("task", "tower", "The Tinsmiths' Tower", P("tower"), "E   Unlock the tower")
	if has.call("fin_lorena"): lorena_p = add_prop("npc", "lorena", "Lorena", P("lorena"), "E   Speak with Lorena", Color("5a3a30"))
	add_decor(P("bell") + Vector2(0, -30), "bell_rope")
	add_prop("task", "bell", "The Clock Tower bell", P("bell"), "E   Ring the bell")
	if has.call("fin_dawn"):   # the wedding of the dead wants three things
		add_prop("npc", "bvlad", "Laurențiu", P("vlad"), "E   Speak with Laurențiu")
		add_prop("npc", "bmagda", "Magda", P("vlad") + Vector2(110, 0), "E   Speak with Magda")
		add_prop("npc", "finpriest", "Father Bálint", P("priest"), "E   Wake the priest", Color("3a3430"))
		add_decor(P("joimarita") + Vector2(0, -30), "joimarita", 20.0)
		add_prop("task", "joimarita", "Joimărița", P("joimarita") + Vector2(0, 40), "E   Speak with Joimărița")
	add_prop("task", "stair", "The Scholars' Stair", P("stair"), "E   Climb to the Church on the Hill")

func midnight() -> void:
	night = true; night_t = 0.0
	WorldBuilder.apply_darkness(self)
	var b := _prop("baron")
	var at := b.pos if b else spawn
	if b: remove_prop(b)
	Audio.sfx("bell", -2.0, 0.6)
	Hud.banner("MIDNIGHT", "He warned you. Hold him until first light. The Clock Tower bell pins him.")
	mort = spawn_enemy("strigoi_mort", at, VampireBoss)
	Audio.set_music("music_vlad", -6.0)

func night_line() -> String:
	return "Hold him until first light. Ring the Clock Tower bell to pin him, then strike. (Dawn in %d s)" % ceili(maxf(0.0, DAWN_AFTER - night_t))

func bell_ready() -> bool: return night and is_instance_valid(mort) and mort.stun_t2 <= 0.0 and bell_cd <= 0.0

func ring_bell() -> void:
	if not night or not is_instance_valid(mort):
		G.start_dialogue("The Clock Tower bell", ["The rope of the great bell. Seven wooden figures up there keep the days of the week; tonight they are all looking down."])
		return
	if bell_cd > 0.0:
		Hud.toast("The bell is still swinging back.")
		return
	bell_cd = 8.0
	mort.stun_t2 = 4.5
	Audio.sfx("bell", 0.0, 0.6)
	Fx.shake(0.3)
	Fx.ring(mort.pos, Color(1, 0.85, 0.5, 0.9), 140.0, 0.6)
	Hud.toast("DONG. The bell's voice pins him where he stands. Strike!")

## Worn down, or simply outlasted: either way the sky is going grey.
func mort_down(v: VampireBoss) -> void:
	if not night: return
	night = false
	G.boss = null
	var at := v.pos
	v.queue_free()
	mort = null
	G.side_add("fin_dawn")
	G.start_dialogue("First light", [
		"(It's grey over the Clock Tower. A cock, in the lower town. The thing in front of you stops with one arm up, like a man who has come into a room and forgotten what for.)",
		"(Then it's him. He looks at your knife, and at the hole in his coat. He starts to laugh. He has to sit down on the cobbles for it.)",
		"The baron: Oh, no. No, no. It isn't as simple as that. Do you think I haven't tried?",
		"The baron: The river. The mill. I had a tree fall on me in 1440, I'd gone to a good deal of trouble over it. (He wipes his eyes.) Did I hurt anybody?", "> No.",
		"The baron: I'm so tired of it. Two hundred years, and I didn't even enjoy it.",
		"(You wipe the blade. You think about it for a while.)",
		"> You died before the wedding.", "The baron: The night before. I had the shirt on.",
		"> Where I come from, when a lad dies single they marry him to a fir tree. So he can lie down. Priest, table, everything.",
		"The baron: And then?", "> Then he stays down.", "(It's quiet. A shutter opens somewhere.)",
		"The baron: For good?", "> For good.", "The baron: (He does up a button that isn't there.) I should like that. If it isn't too much trouble.",
		"Lorena: (from the steps, arms folded) I'll do candles.",
	], func():
		G.player.coins += 50
		Audio.set_music("music_hub", -9.0)
		Hud.toast("A wedding of the dead wants a fir tree, a priest and a table.")
		Loader.goto_level("sighisoara", at))

func _prop(pid: String) -> Prop:
	for p in props:
		if is_instance_valid(p) and p.id == pid: return p
	return null

# ------------------------------------------------------------------ the painting

func on_enter() -> void:
	super()
	var marks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(occ_dir + "marks.json"))
	spire = Vector2(marks.spire[0], marks.spire[1])
	_add_mouths()
	_add_life(marks.chimneys)
	_add_wheel()
	if G.side_has("fin_tower_open") and not G.side_has("fin_lorena"): _tower_opens.call_deferred()

## Her night is over (tintower.gd): the key turns.
func _tower_opens() -> void:
	while G.transitioning or not built: await get_tree().process_frame
	if is_inside_tree(): quest._tower_door()

## Shooed: the crow takes off over the Clock Tower and is gone.
func crow_flies() -> void:
	if not is_instance_valid(_crow): return
	var tw := create_tween()
	tw.tween_property(_crow, "position", _crow.position + Vector3(2.5, 3.0, -6.0), 1.6).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_crow, "scale", Vector3(0.6, 0.6, 0.6), 1.6)
	tw.tween_callback(_crow.queue_free)

## The town breathing: chimney smoke, pigeons round the Clock Tower spire, a flock crossing now and then.
func _add_life(chimneys: Array) -> void:
	for i in range(0, chimneys.size(), 3):   # every third house has a fire in
		var c := Vector2(chimneys[i][0], chimneys[i][1])
		var n := Node3D.new()
		n.position = Fx.to3(pp(c.x, c.y), 0.01)
		add_child(n)
		var sm := Atmosphere.smoke(n)
		sm.amount = 14
		sm.scale_amount_min = 1.3; sm.scale_amount_max = 2.1
		var g := Gradient.new()   # a thin grey thread against the roofs
		g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		g.colors = PackedColorArray([Color(0.5, 0.49, 0.48, 0), Color(0.45, 0.45, 0.45, 0.55), Color(0.4, 0.4, 0.42, 0)])
		sm.color_ramp = g
	for i in 5:
		_birds.append([_bird(), "pigeon", TAU * i / 5.0 + randf() * 0.4, 0.55 + randf() * 0.25])

## The seven wooden figures of the Clock Tower, one for each day, on their turning wheel: at the stroke the next one comes
## round to the front. wheel.png holds 28 pictures of the niche, four to a day.
const NICHE := Rect2(2784, 2420, 64, 112)
const WHEEL := 28
var _wheel: ShaderMaterial
var _wheel_at := 0

func _add_wheel() -> void:
	var m := MeshInstance3D.new()
	var line := PackedFloat32Array(); line.resize(9); line.fill(2990.0)   # a little before the tower's own cut-out
	m.mesh = _standing(NICHE, line)
	_wheel = _sharp(ScenePacks.picture(DIR + "wheel.png"), true)
	_wheel.render_priority = -4
	_wheel.set_shader_parameter("part", Vector4(0, 0, 1.0 / WHEEL, 1))
	_mats.append(_wheel)
	m.material_override = _wheel
	add_child(m)

func _turn_wheel() -> void:
	for i in 4:
		_wheel_at = (_wheel_at + 1) % WHEEL
		_wheel.set_shader_parameter("part", Vector4(float(_wheel_at) / WHEEL, 0, 1.0 / WHEEL, 1))
		await get_tree().create_timer(0.35).timeout

## One small dark bird, a flat sprite on the picture; its wings beat by squashing it.
func _bird() -> MeshInstance3D:
	var img := Image.create(9, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color(0.12, 0.11, 0.12, 0.95)
	for p in [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 3), Vector2i(6, 2), Vector2i(7, 2), Vector2i(8, 1)]:
		img.set_pixelv(p, ink)
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(9 * 3.6 * Fx.S, 5 * 3.6 * Fx.S)
	m.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.no_depth_test = true
	mat.render_priority = 30
	m.material_override = mat
	add_child(m)
	return m

func _life_step(dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for b in _birds:
		var m: MeshInstance3D = b[0]
		if b[1] == "pigeon":   # a loose ring round the spire, a little above it on the picture
			var a: float = b[2] + t * b[3]
			m.position = Fx.to3(pp(spire.x + cos(a) * 95.0, spire.y + 40.0 + sin(a) * 40.0), 0.02)
		else:   # a flock bird crossing the screen
			b[2] += dt
			m.position += Vector3(b[3], 0, -b[3] * 0.18) * dt
			if b[2] > 14.0: m.visible = false
		m.scale = Vector3(1, 1, 0.45 + 0.55 * absf(sin(t * 9.0 + b[2] * 3.0)))
	_birds = _birds.filter(func(b): return b[0].visible or b[1] == "pigeon")
	_flock_t -= dt
	if _flock_t <= 0.0 and is_instance_valid(G.player):   # a flock passes over, starting off the left edge of the screen
		_flock_t = 18.0 + randf() * 14.0
		var start := Fx.to3(G.player.pos + Vector2(-760, -260 + randf() * 300.0), 0.02)
		for i in 6:
			var m := _bird()
			m.position = start + Vector3(-absf(i - 2.5) * 0.25, 0, (i - 2.5) * 0.22)
			_birds.append([m, "flock", 0.0, 1.6 + randf() * 0.2])
	_bell_t -= dt
	if _bell_t <= 0.0:   # the Clock Tower strikes; the crows answer
		_bell_t = 75.0 + randf() * 30.0
		Audio.sfx("bell", -16.0, 0.9)
		_turn_wheel()
	_caw_t -= dt
	if _caw_t <= 0.0:
		_caw_t = 20.0 + randf() * 25.0
		Audio.sfx("crow", -20.0, 0.9 + randf() * 0.2)

func _add_mouths() -> void:
	for at in SMOKE_MOUTHS:
		var n := Node3D.new()
		n.position = Fx.to3(pp(at.x, at.y), 0.01)
		add_child(n)
		var p := Atmosphere.smoke(n)
		p.direction = Vector3(0.35, 0, 1)   # drifting down the picture, into the yard
		p.spread = 20.0
		p.gravity = Vector3(0.05, 0, 0.12)
		p.initial_velocity_min = 0.12; p.initial_velocity_max = 0.25
		p.amount = 40
		p.scale_amount_min = 1.6; p.scale_amount_max = 2.6
		var g := Gradient.new()   # thicker and darker than cellar-grating smoke, so it reads against the white tower
		g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		g.colors = PackedColorArray([Color(0.42, 0.4, 0.38, 0), Color(0.38, 0.37, 0.36, 0.7), Color(0.32, 0.32, 0.34, 0)])
		p.color_ramp = g

func _process(dt: float) -> void:
	super(dt)
	_life_step(dt)
	_escort_step()
	if not finale or not is_instance_valid(G.player): return
	var pl: Player = G.player
	if not G.side_has("fin_arrive") and G.state == G.State.PLAY and not G.transitioning:
		_fin_t += dt
		if _fin_t > 0.6: quest.arrive()
	if is_instance_valid(follower):   # Azorel, half a pace ahead
		var to := pl.pos + Vector2(50, 20) - follower.pos
		if to.length() > 60.0: follower.pos += to.limit_length(200.0 * dt)
	if not night or G.state != G.State.PLAY: return
	bell_cd = maxf(0.0, bell_cd - dt)
	night_t += dt
	if night_t >= DAWN_AFTER and is_instance_valid(mort): mort_down(mort)

## The way up to the church on the hill, where the vampire waits.
func to_church() -> void:
	if G.state != G.State.PLAY or G.transitioning: return
	G.transitioning = true
	await Hud.fade_to(1.0, 0.3)
	for i in range(1, STAIR_STEPS + 1, 6):   # the covered stair had 300 steps before 1849
		Hud.loading("%d" % i)
		await get_tree().create_timer(0.025).timeout
	Hud.loading("%d steps.\n%d too many." % [STAIR_STEPS, STAIR_STEPS - 1])
	await get_tree().create_timer(1.4).timeout
	G.transitioning = false
	Loader.card = "%d steps.\n%d too many." % [STAIR_STEPS, STAIR_STEPS - 1]
	Loader.goto_level("hillchurch")

const STAIR_STEPS := 300
