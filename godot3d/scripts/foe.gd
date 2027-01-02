## One of the dead: gets up out of the ground, comes on, shows its blow before it strikes, and falls to earth again.
class_name Foe
extends CharacterBody3D
signal done(f: Foe)
var man: Hunter; var battle: Battle; var lord := false
var hp := 115.0; var full := 115.0; var poise := 0; var state := "rise"; var t := 0.0; var wait := 1.0; var pinned := 0.0; var side := 1.0; var stuck := 0.0; var way := 0.0
var body: Node3D; var sk: Skeleton3D; var ap: AnimationPlayer; var _b := {}; var _hit := false; var _dir := Vector3.BACK; var _reach := 0.0; var _eye: StandardMaterial3D; var _step := 0; var _flash := 0.0

func _ready() -> void:
	var c := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.28; cap.height = 1.75; c.shape = cap; c.position.y = 0.9; add_child(c); collision_layer = 2; collision_mask = 3
	body = (load("res://assets/%s.glb" % ("mort" if lord else "strigoi")) as PackedScene).instantiate(); add_child(body); Mats.dress(body)
	ap = body.find_children("*", "AnimationPlayer", true, false)[0]; sk = body.find_children("*", "Skeleton3D", true, false)[0]; ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for i in sk.get_bone_count(): _b[sk.get_bone_name(i)] = i
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 1.0; var s := str(m.name)
		if s.begins_with("m_eye"): _eye = Mats.thing("eye").duplicate(); _eye.emission_enabled = true; _eye.emission = Color(1.0, 0.10, 0.03) if lord else Color(0.95, 0.62, 0.22); m.material_override = _eye
		if lord and not s.begins_with("m_eye") and not s.begins_with("m_face") and not s.begins_with("m_hand") and not s.begins_with("m_locks"):   # his clothes were cut from very dark cloth; by night they need some light of their own
			var mt := m.get_surface_override_material(0).duplicate(); m.set_surface_override_material(0, mt)
			if mt is StandardMaterial3D: mt.albedo_color = mt.albedo_color * 3.0
			elif s.begins_with("m_s"): mt.set_shader_parameter("dye", Vector3(2.8, 2.7, 2.6))
		if s.ends_with("_1") or s.ends_with("_2"): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var l := OmniLight3D.new(); l.light_color = Color(0.62, 0.74, 1.0); l.light_energy = 0.55; l.omni_range = 3.2; l.position = Vector3(0, 2.5, 1.3); l.shadow_enabled = false; l.light_specular = 0.4; body.add_child(l)   # the moon catches the dead more than it catches the walls
	if lord: hp = 560.0; full = hp
	side = 1.0 if randf() < 0.5 else -1.0; ap.play("Idle"); ap.seek(randf()); body.position.y = -2.0; battle.earth(global_position, 1.4)
	Sound.at(self, "moroi", 2.0, 0.75 if lord else 1.0); wait = randf_range(0.6, 1.8)

func _go(s: String) -> void: state = s; t = 0.0; _hit = false
func _play(a: String, blend: float, speed: float) -> void: ap.play(a, blend); ap.speed_scale = speed

func _physics_process(dt: float) -> void:
	t += dt; _flash = maxf(0.0, _flash - dt * 4.0); pinned = maxf(0.0, pinned - dt)
	var to := (man.global_position - global_position) * Vector3(1, 0, 1); var d := to.length(); var dir := to / maxf(d, 0.01); var want := Vector3.ZERO; var turn := 6.0; var reach_to := 0.0
	if pinned > 0.0 and state in ["come", "tell", "strike", "after"]: _go("pinned"); _play("Crouch_Idle", 0.35, 0.6)
	match state:
		"rise":
			body.position.y = -2.0 + 2.0 * smoothstep(0.0, 1.5 if not lord else 2.4, t); _dir = dir
			if fmod(t, 0.3) < dt: battle.earth(global_position, 0.5)
			if t > (1.7 if not lord else 2.7): body.position.y = 0.0; _go("come")
		"come":
			wait -= dt; _dir = dir; reach_to = 0.55 if d < 7.0 else 0.25
			var far := d > 7.0; var turnful: bool = wait <= 0.0 and battle.may_strike(self)
			if man.act == "dead": want = dir * 0.6 if d > 1.6 else Vector3.ZERO
			elif far: want = dir * (2.0 if not lord else 1.8)
			elif turnful: want = dir * ((4.4 if d > 2.6 else 2.6) if not lord else (3.4 if d > 3.2 else 1.8))
			else:   # walks round him and waits for its turn
				want = (dir.rotated(Vector3.UP, side * PI * 0.5) * 0.95 + dir * clampf(d - 3.2, -1.0, 1.0)) * (1.0 if not lord else 0.8)
				if randf() < dt * 0.25: side = -side
			want = _round(want, dt)
			var sp := Vector2(get_real_velocity().x, get_real_velocity().z).length()
			var a := "Idle" if sp < 0.2 else "Walk" if sp < 2.6 else "Sprint"
			if ap.current_animation != a: _play(a, 0.3, 1.0)
			ap.speed_scale = 1.0 if a == "Idle" else clampf(sp / (1.15 if a == "Walk" else 5.2), 0.55, 1.5)
			if turnful and d < (1.75 if not lord else 2.15): _go("tell"); _play("Sword_Attack" if lord or randf() < 0.6 else "Punch_Cross", 0.18, 0.5); Sound.at(self, "moroi" if lord else "shriek", -2.0, 0.8 if lord else 1.0)
		"tell":   # the blow is drawn back slowly enough to be seen
			_dir = dir; turn = 7.0; _flash = maxf(_flash, t * 1.6); want = dir * 0.3
			if t > (0.52 if not lord else 0.62): _go("strike"); ap.speed_scale = 1.35
		"strike":
			turn = 1.0; want = _dir * (3.4 if t < 0.20 else 0.4)
			if not _hit and t > 0.10:
				_hit = true; Sound.at(self, "swing", -8.0, 0.8)
				if d < (1.75 if not lord else 2.15) and dir.dot(body.global_basis.z) > 0.25 and man.wound(13.0 if not lord else 21.0, global_position): battle.hit_man(self)
			if t > 0.34 and lord and hp < full * 0.5 and d < 2.6 and not has_meta("twice"): set_meta("twice", true); _go("strike"); t = -0.22; _dir = dir; ap.seek(0.62); ap.speed_scale = 1.0
			elif t > 0.52: remove_meta("twice"); _go("after"); _play("Idle", 0.4, 1.0)
		"after":
			turn = 1.5
			if t > (0.85 if not lord else 0.7): wait = randf_range(0.9, 2.2) if not lord else randf_range(0.5, 1.3); _go("come")
		"hurt":
			want = -_dir * 2.6 * maxf(0.0, 1.0 - t * 4.5); turn = 0.0
			if t > 0.42: wait = randf_range(0.3, 1.0); _go("come"); _play("Idle", 0.2, 1.0)
		"pinned":
			turn = 0.0; if pinned <= 0.0: _go("come"); _play("Idle", 0.3, 1.0); wait = 0.4
		"dead":
			turn = 0.0
			if t > 2.0: body.position.y -= dt * 0.35; if fmod(t, 0.25) < dt: battle.earth(global_position + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), 0.5)
			if t > 4.4: queue_free()
	_reach = lerpf(_reach, reach_to, 1.0 - exp(-dt * 4.0))
	var v := Vector3(velocity.x, 0, velocity.z).lerp(want, 1.0 - exp(-dt * 8.0)); velocity = Vector3(v.x, -0.5 if is_on_floor() else velocity.y - 14.0 * dt, v.z)
	if state != "rise": move_and_slide()
	if turn > 0.0: body.rotation.y = lerp_angle(body.rotation.y, atan2(_dir.x, _dir.z), 1.0 - exp(-dt * turn))

## Keeps off the others, and steps round whatever it walked into.
func _round(want: Vector3, dt: float) -> Vector3:
	for o: Foe in battle.foes: if o != self and is_instance_valid(o): var k := (global_position - o.global_position) * Vector3(1, 0, 1); if k.length() < 1.4 and k.length() > 0.01: want += k.normalized() * (1.4 - k.length()) * 2.0
	var r := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	stuck = stuck + dt if want.length() > 0.5 and r < want.length() * 0.35 else maxf(0.0, stuck - dt)
	if stuck > 0.35: way = 0.9; side = -side; stuck = 0.0
	way = maxf(0.0, way - dt); return want.rotated(Vector3.UP, side * 1.25) if way > 0.0 else want

func wound(dmg: float, from: Vector3, heavy: bool) -> void:
	if state in ["dead", "rise"]: return
	var skid := lord and pinned <= 0.0
	hp -= dmg * (0.22 if skid else 1.0); _flash = 1.2; _dir = ((from - global_position) * Vector3(1, 0, 1)).normalized()
	Sound.at(self, "hit" if skid else "slash", -1.0 if skid else 0.0, 0.8 if skid else 1.0)
	if hp <= 0.0: _go("dead"); collision_layer = 0; _play("Death01", 0.1, 1.15); Sound.at(self, "kill", 0.0); _eye.emission_enabled = false; done.emit(self)
	elif lord and pinned > 0.0:
		poise += 1; if poise >= 6 and pinned > 0.25: poise = 0; pinned = 0.25; battle.hud.say("He tears himself loose!", 2.0)
	elif not lord and poise >= 2 and state in ["come", "tell", "strike", "hurt"]: poise = 0; if state == "hurt" or state == "come": wait = 0.0; _go("tell"); _play("Sword_Attack", 0.12, 0.6); Sound.at(self, "shriek", -3.0)   # it has had enough of being hit
	elif not lord or (pinned <= 0.0 and heavy and state != "strike"): poise += 0 if lord else 1; _go("hurt"); _play("Hit_Chest" if randf() < 0.5 else "Hit_Head", 0.05, 0.85)

func _process(dt: float) -> void:
	ap.advance(dt)
	_eye.emission_energy_multiplier = (2.2 if lord else 1.1) + _flash * 3.0
	if state == "dead": return
	# bent forward with its arms out in front, whatever the legs do
	var k := 1.0 if state in ["come", "rise", "after"] else 0.35
	_twist("DEF-spine.002", Vector3.RIGHT, (0.26 if not lord else 0.12) * k); _twist("DEF-spine.003", Vector3.RIGHT, (0.20 if not lord else 0.08) * k); _twist("DEF-head", Vector3.RIGHT, (-0.34 if not lord else -0.12) * k); _twist("DEF-head", Vector3.BACK, sin(Time.get_ticks_msec() * 0.0011 + side * 2.0) * 0.16 * k)
	if _reach > 0.02:
		for s: String in [".L", ".R"]: _twist("DEF-upper_arm" + s, Vector3.RIGHT, -_reach * (1.5 if s == ".L" else 1.15)); _twist("DEF-hand" + s, Vector3.RIGHT, _reach * 0.7)

func _twist(bone: String, axis: Vector3, a: float) -> void:
	var i: int = _b[bone]; var p := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion(); sk.set_bone_pose_rotation(i, p.inverse() * Quaternion(axis, a) * p * sk.get_bone_pose_rotation(i))
