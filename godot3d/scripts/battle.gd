## The night in the square: he waits on the bench until midnight, the dead get up, and last of all their lord.
## Steel skids off the lord; only while the clock tower strikes does it bite.
class_name Battle
extends Node3D
var town: Node3D; var man: Hunter; var hud: Hud; var foes: Array = []; var on := false; var wave := 0; var t := 0.0; var bell_t := 0.0; var strokes := 0; var lord: Foe; var music: AudioStreamPlayer; var fires: Array = []; var bot := false; var won := false; var night_no := 0; var _slow := 0.0; var log_: Array = []
const BENCH := Vector3(15.6, 0, 2.6)
const SPOTS := [Vector3(9.5, 0, 7.0), Vector3(19.5, 0, 14.5), Vector3(3.5, 0, 15.5), Vector3(12.0, 0, 4.5)]

func _ready() -> void:
	man = town.man; hud = town.hud; man.aim = _aim; man.struck.connect(_struck); man.began.connect(func(at: Vector3) -> void: for f: Foe in foes.duplicate(): f.sees(at)); man.fell.connect(_fell); process_mode = Node.PROCESS_MODE_ALWAYS
	music = AudioStreamPlayer.new(); music.stream = load("res://assets/audio/music_boss.ogg"); (music.stream as AudioStreamOggVorbis).loop = true; music.volume_db = -60; add_child(music)

func begin() -> void:
	if on: return
	on = true; won = false; night_no += 1; var me := night_no; hud.key = ""; hud.task = ""; hud.help_t = 0.0
	if not bot: await _dark(1.0, 1.2); _bell(); await get_tree().create_timer(1.6).timeout
	town.night(true); _braziers(true); man.global_position = Vector3(12.0, 0.05, 11.5); man.velocity = Vector3.ZERO; man.yaw = 0.25; man.body.rotation.y = 0.25; man.pitch = -0.14; man.draw_sword(true); hud.life = 1.0; hud.life_slow = 1.0; wave = 0; t = 0.0; bell_t = 0.0
	music.volume_db = -11; music.play(); _bell(); hud.banner("Midnight", "The dead of Sighișoara are getting up.")
	if not bot: await _dark(0.0, 1.4)
	hud.help = "Left click: strike, click again for a second blow    Right click or Space: roll away"; hud.help_t = 12.0
	await get_tree().create_timer(1.0 if bot else 2.0).timeout
	if me == night_no and man.hp > 0.0: _next()

func _dark(to: float, s: float) -> void: var w := create_tween(); w.tween_property(hud, "black", to, s); await w.finished

func _next() -> void:
	wave += 1
	if wave > 1 and wave < 4: man.hp = minf(100.0, man.hp + 35.0); hud.life = man.hp / 100.0; hud.life_slow = hud.life   # he gets his breath back
	match wave:
		1: _rise(SPOTS[0], false)
		2: _rise(SPOTS[1], false); _rise(SPOTS[2], false)
		3: lord = _rise(SPOTS[3], true); hud.foe = "The Strigoi Mort"; hud.foe_life = 1.0; hud.foe_slow = 1.0; hud.banner("The Strigoi Mort", "Steel skids off him. Wait for the bell."); bell_t = 9.0
		4: _win()

func _rise(at: Vector3, big: bool) -> Foe:
	if at.distance_to(man.global_position) < 3.0: at += (at - man.global_position + Vector3(0.1, 0, 0.1)).normalized() * 3.0
	var f := Foe.new(); f.lord = big; f.man = man; f.battle = self; f.position = at * Vector3(1, 0, 1); foes.append(f); add_child(f); f.done.connect(_done); return f

func _done(f: Foe) -> void:
	foes.erase(f); log_.append("down " + ("lord" if f.lord else "strigoi")); _stop(0.16)
	if f.lord: lord = null; hud.foe = ""; hud.hint = ""
	if foes.is_empty(): var me := night_no; await get_tree().create_timer(2.2).timeout; if on and me == night_no and man.hp > 0.0: _next()

## Only one comes at him at a time; the rest walk round.
func may_strike(f: Foe) -> bool:
	for o: Foe in foes: if o != f and (o.state in ["tell", "strike", "coil", "leap"] or (o.wait <= 0.0 and o.state == "come" and o.get_index() < f.get_index())): return false
	return man.act != "dead"

func _near(from: Vector3, dir: Vector3, far: float) -> Foe:
	var best: Foe = null; var m := 99.0
	for f: Foe in foes:
		if f.state in ["rise", "dead", "fade"]: continue
		var d := (f.global_position - from) * Vector3(1, 0, 1); var k := d.length() * (1.0 + 0.6 * d.angle_to(dir))
		if d.length() < far and k < m: m = k; best = f
	return best

func _aim(from: Vector3, dir: Vector3) -> Vector3: var f := _near(from, dir, 3.6); return ((f.global_position - from) * Vector3(1, 0, 1)).normalized() if f else dir

func _struck(from: Vector3, dir: Vector3, heavy: bool) -> void:
	for f: Foe in foes.duplicate():
		var d := (f.global_position - from) * Vector3(1, 0, 1)
		if d.length() < (2.15 if not f.lord else 2.35) and d.angle_to(dir) < 1.15 and not f.state in ["rise", "fade"] and not (f.state == "hop" and f.t < 0.3):
			var at := f.global_position + Vector3(0, 1.25, 0) - d.normalized() * 0.2; var skid := f.lord and f.pinned <= 0.0
			f.wound(34.0 if heavy else 25.0, from, heavy); spray(at, d.normalized(), skid); _stop(0.05 if not heavy else 0.09); man.shake = maxf(man.shake, 0.35 if not heavy else 0.55); log_.append("blow")
			if f.lord: hud.foe_life = f.hp / f.full

func hit_man(_f: Foe) -> void: hud.life = maxf(0.0, man.hp / 100.0); hud.hurt = 1.0; _stop(0.07); log_.append("he is hit, %d left" % man.hp)
func _stop(s: float) -> void: _slow = s; Engine.time_scale = 0.06   # the world holds its breath when a blow lands

func _bell() -> void:
	strokes += 1; var n := Node3D.new(); add_child(n); n.global_position = Vector3(10.1, 14, 41.9); var p := AudioStreamPlayer.new(); p.stream = load("res://assets/audio/bell%s.ogg" % ["", "_2", "_3"][strokes % 3]); p.pitch_scale = 0.62; p.volume_db = -3; add_child(p); p.finished.connect(p.queue_free); p.play(); n.queue_free()

func _process(dt: float) -> void:
	if _slow > 0.0: _slow -= dt / maxf(Engine.time_scale, 0.01); if _slow <= 0.0: Engine.time_scale = 1.0
	for f: OmniLight3D in fires: f.light_energy = 2.4 + 0.5 * sin(Time.get_ticks_msec() * 0.011 + f.position.x) + 0.35 * sin(Time.get_ticks_msec() * 0.027 + f.position.z * 3.0)
	if not on:
		var at := man.global_position.distance_to(BENCH) < 3.2
		hud.task = "" if at else "Go to the big tree in the square and wait there for midnight"
		hud.key = "Sit under the tree until midnight" if at and not hud.paused else ""
		if at and not hud.paused and Input.is_physical_key_pressed(KEY_E): begin()
		return
	t += dt
	if lord and is_instance_valid(lord):
		bell_t -= dt
		if bell_t <= 0.0: bell_t = 13.0; _bell(); lord.pinned = 4.5; man.shake = maxf(man.shake, 0.3)
		hud.hint = "The bell holds him. Strike now!" if lord.pinned > 0.0 else "Steel skids off him. Wait for the bell."
	if bot: _bot()

func _fell() -> void:
	night_no += 1
	log_.append("he fell"); hud.life = 0.0; await get_tree().create_timer(2.6).timeout; await _dark(1.0, 1.0)
	for f: Foe in foes: f.queue_free()
	foes.clear(); lord = null; hud.foe = ""; hud.hint = ""; man.act = ""; on = false; await get_tree().create_timer(0.6).timeout; begin()

func _win() -> void:
	won = true; log_.append("won"); var w := create_tween(); w.tween_property(music, "volume_db", -50.0, 4.0); hud.banner("First light", "He is earth again. The town can sleep.", 6.0)
	await get_tree().create_timer(5.0).timeout; if not bot: await _dark(1.0, 1.5)
	music.stop(); _braziers(false); town.night(false); man.draw_sword(false); hud.life = -1.0; on = false; if not bot: await _dark(0.0, 2.0)

## Three iron baskets of fire, lit for the night.
func _braziers(lit: bool) -> void:
	for c in get_tree().get_nodes_in_group("brazier"): c.queue_free()
	fires.clear(); if not lit: return
	for at: Vector3 in [Vector3(7.0, 0, 9.0), Vector3(17.5, 0, 8.5), Vector3(12.5, 0, 18.0), Vector3(2.0, 0, 19.0), Vector3(23.0, 0, 16.0)]:
		var n := Node3D.new(); n.add_to_group("brazier"); add_child(n); n.global_position = at; var iron := Sword._mat(Color(0.06, 0.055, 0.05), 0.6, 0.6)
		for k in 3: var a := TAU * k / 3.0; var l := Sword._piece([[Vector3(cos(a), 0, sin(a)) * 0.27, 0.014, 0.014], [Vector3(cos(a), 0, sin(a)) * 0.15 + Vector3(0, 0.45, 0), 0.014, 0.014], [Vector3(cos(a), 0, sin(a)) * 0.25 + Vector3(0, 0.92, 0), 0.014, 0.014]], 6, iron); n.add_child(l)
		n.add_child(Sword._piece([[Vector3(0, 0.62, 0), 0.0, 0.0], [Vector3(0, 0.63, 0), 0.15, 0.15], [Vector3(0, 0.72, 0), 0.22, 0.22], [Vector3(0, 0.86, 0), 0.26, 0.26], [Vector3(0, 0.86, 0), 0.235, 0.235], [Vector3(0, 0.80, 0), 0.0, 0.0]], 14, iron))
		for k in 9: var a := k * 2.4; var r := 0.16 * sqrt(k / 9.0); n.add_child(Sword._piece([[Vector3(cos(a) * r - 0.1 * sin(a), 0.80 + 0.012 * k, sin(a) * r + 0.1 * cos(a)), 0.03, 0.03], [Vector3(cos(a) * r + 0.1 * sin(a), 0.86 + 0.012 * k, sin(a) * r - 0.1 * cos(a)), 0.026, 0.026]], 6, Mats.thing("coal")))
		for k in 2: var q := MeshInstance3D.new(); var m := QuadMesh.new(); m.size = Vector2(0.62, 0.95) * (1.0 - 0.25 * k); q.mesh = m; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/fire.gdshader"); q.material_override = sm; q.position = Vector3(0.05 * k, 1.28, 0.04 * k); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(q)
		var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.52, 0.20); l.omni_range = 11.0; l.omni_attenuation = 1.25; l.light_energy = 2.4; l.position = Vector3(0, 1.45, 0); l.shadow_enabled = at.x in [7.0, 17.5]; l.shadow_bias = 0.05; n.add_child(l); fires.append(l)
		var c := CylinderShape3D.new(); c.radius = 0.28; c.height = 1.0; var b: StaticBody3D = town._solid(c, at + Vector3(0, 0.5, 0)); b.add_to_group("brazier")

func _bits(at: Vector3, n: int, c: Color, size: float, life: float, dir: Vector3, spread: float, v0: float, v1: float, g: float) -> void:
	var p := CPUParticles3D.new(); p.one_shot = true; p.explosiveness = 0.92; p.amount = n; p.lifetime = life; p.direction = dir; p.spread = spread; p.initial_velocity_min = v0; p.initial_velocity_max = v1; p.gravity = Vector3(0, g, 0); p.scale_amount_min = 0.4; p.scale_amount_max = 1.5
	var m := QuadMesh.new(); m.size = Vector2.ONE * size; var k := StandardMaterial3D.new(); k.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; k.albedo_color = c; k.albedo_texture = _soft(); k.roughness = 1.0; m.material = k; p.mesh = m
	var cu := Curve.new(); cu.add_point(Vector2(0, 0.5)); cu.add_point(Vector2(0.3, 1)); cu.add_point(Vector2(1, 0)); p.scale_amount_curve = cu; p.angle_max = 360.0; add_child(p); p.global_position = at; p.emitting = true; p.finished.connect(p.queue_free)
func mist(at: Vector3) -> void: _bits(at + Vector3(0, 1.0, 0), 34, Color(0.035, 0.035, 0.045, 0.55), 1.0, 0.9, Vector3.UP, 180.0, 0.4, 1.8, 0.4); _bits(at + Vector3(0, 0.9, 0), 30, Color(0.02, 0.02, 0.025, 0.9), 0.09, 0.8, Vector3.UP, 180.0, 1.5, 4.0, -1.0)
## A place near p where nothing stands.
func free_spot(p: Vector3, from: Vector3) -> Vector3:
	for k in 9:
		var q := from + (p - from).rotated(Vector3.UP, [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, 3.1][k]); var r := PhysicsRayQueryParameters3D.create(from + Vector3(0, 0.9, 0), q + (q - from).normalized() * 0.4 + Vector3(0, 0.9, 0), 1); r.exclude = [man.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(r).is_empty(): return q
	return p
static var _sf: GradientTexture2D
func _soft() -> Texture2D:
	if not _sf: _sf = GradientTexture2D.new(); var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 1)); g.set_color(1, Color(1, 1, 1, 0)); _sf.gradient = g; _sf.fill = GradientTexture2D.FILL_RADIAL; _sf.fill_from = Vector2(0.5, 0.5); _sf.fill_to = Vector2(1.0, 0.5); _sf.width = 64; _sf.height = 64
	return _sf
func earth(at: Vector3, k: float) -> void: _bits(at + Vector3(0, 0.05, 0), int(26 * k), Color(0.075, 0.055, 0.04, 0.95), 0.085, 0.9, Vector3.UP, 42.0, 1.0, 3.4 * sqrt(k), -8.0); _bits(at, int(9 * k) + 2, Color(0.22, 0.19, 0.16, 0.28), 0.9, 1.6, Vector3.UP, 75.0, 0.3, 0.9, 0.1)
func spray(at: Vector3, dir: Vector3, steel: bool) -> void:
	if steel: _bits(at, 14, Color(1.0, 0.75, 0.35, 0.9), 0.022, 0.35, -dir + Vector3.UP * 0.5, 55.0, 2.5, 6.0, -9.0)
	else: _bits(at, 26, Color(0.10, 0.02, 0.015, 0.95), 0.05, 0.6, dir + Vector3.UP * 0.5, 38.0, 1.5, 4.5, -9.0); _bits(at, 5, Color(0.16, 0.11, 0.09, 0.35), 0.5, 0.9, dir, 50.0, 0.3, 1.0, 0.0)

## Plays the fight by itself for the test: keeps his distance, rolls when a blow is drawn back, strikes after it.
var _bt := 0.0
func _bot() -> void:
	man.driven = true; var f := _near(man.global_position, man.facing(), 99.0); if not f or man.act == "dead": man.drive = Vector2.ZERO; return
	var d := (f.global_position - man.global_position) * Vector3(1, 0, 1); man.yaw = lerp_angle(man.yaw, atan2(-d.x, -d.z) + 0.25, 0.06); var l := d.rotated(Vector3.UP, -man.yaw).normalized(); var go := Vector2(l.x, l.z)
	if (f.state == "tell" and f.t > (0.30 if f.lord else 0.16) and d.length() < 2.6) or (f.state == "leap" and f.t > 0.1): man.drive = Vector2(-go.y, go.x); man.roll(); return
	var hit_him := not f.lord or f.pinned > 0.0 or f.state == "after"
	man.drive = go if d.length() > 1.6 and (hit_him or d.length() > 4.0) else Vector2.ZERO
	if d.length() < 2.0 and f.state != "strike" and hit_him: man.strike()
