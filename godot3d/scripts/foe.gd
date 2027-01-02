## One of the dead: gets up out of the ground, comes on, shows its blow before it strikes, and falls to earth again.
class_name Foe
extends CharacterBody3D
signal done(f: Foe)
var man: Hunter; var battle: Battle; var lord := false
var hp := 92.0; var full := 92.0; var poise := 0; var state := "rise"; var t := 0.0; var wait := 1.0; var pinned := 0.0; var side := 1.0; var dart_t := 0.0; var fast := false; var step_cd := 1.0; var hop_cd := 0.0; var _from := Vector3.ZERO; var _to := Vector3.ZERO; var _air := 0.5; var _out := Vector3.ZERO; var stuck := 0.0; var way := 0.0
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
	t += dt; step_cd -= dt; hop_cd -= dt; _flash = maxf(0.0, _flash - dt * 4.0); pinned = maxf(0.0, pinned - dt)
	var to := (man.global_position - global_position) * Vector3(1, 0, 1); var d := to.length(); var dir := to / maxf(d, 0.01); var want := Vector3.ZERO; var turn := 6.0; var reach_to := 0.0
	if pinned > 0.0 and state in ["come", "tell", "strike", "after", "fade"]: body.visible = true; _go("pinned"); _play("Crouch_Idle", 0.35, 0.6)
	match state:
		"rise":
			body.position.y = -2.0 + 2.0 * smoothstep(0.0, 1.5 if not lord else 2.4, t); _dir = dir
			if fmod(t, 0.3) < dt: battle.earth(global_position, 0.5)
			if t > (1.7 if not lord else 2.7): body.position.y = 0.0; _go("come")
		"come":   # the lord walks; the others are never still: low to the ground, a dart to the side, a stop, a dart again
			wait -= dt; dart_t -= dt; _dir = dir; reach_to = 0.0 if not lord else 0.5; turn = 12.0
			var mine: bool = wait <= 0.0 and battle.may_strike(self)
			if man.act == "dead": want = dir * 0.8 if d > 1.4 else Vector3.ZERO
			elif lord:
				if mine and d > 3.4 and step_cd <= 0.0: _go("fade"); Sound.at(self, "moroi", 0.0, 0.6); battle.mist(global_position); return
				want = dir * ((3.6 if d > 3.2 else 2.0) if mine else 1.7) if mine or d > 5.0 else (dir.rotated(Vector3.UP, side * PI * 0.5) * 1.1 + dir * clampf(d - 3.6, -1.0, 1.0))
				if mine and d < 2.15: _go("tell"); _play("Sword_Attack", 0.18, 0.55); Sound.at(self, "moroi", -2.0, 0.8); return
			else:
				if mine and d > 2.4 and d < 6.5 and dart_t < 0.15 and step_cd <= 0.0: step_cd = 3.2; _go("coil"); _play("Crouch_Idle", 0.12, 1.0); Sound.at(self, "shriek", -4.0, 1.15); return
				if mine and d <= 2.0: _go("tell"); _play("Sword_Attack" if randf() < 0.5 else "Punch_Cross", 0.10, 0.8); return
				if dart_t <= 0.0:
					fast = not fast; dart_t = randf_range(0.30, 0.60) if fast else randf_range(0.25, 0.8); if fast and randf() < 0.55: side = -side
				if mine: want = dir * 5.0
				elif d > 8.0: want = dir * 5.4
				elif fast: want = (dir.rotated(Vector3.UP, side * PI * 0.5) + dir * clampf((d - 4.2) * 0.6, -0.9, 0.9)).normalized() * 5.2
				else: want = dir.rotated(Vector3.UP, side * PI * 0.5) * 0.5
			want = _round(want, dt)
			var sp := Vector2(get_real_velocity().x, get_real_velocity().z).length(); var a: String = "Idle" if sp < 0.2 else "Walk" if sp < 2.6 else "Sprint"
			if not lord: a = "Crouch_Idle" if sp < 0.35 else "Crouch_Fwd" if sp < 2.2 else "Sprint"
			if ap.current_animation != a: _play(a, 0.3 if lord else 0.13, 1.0)
			var pace: float = {"Walk": 1.15, "Sprint": 5.2, "Crouch_Fwd": 0.9}.get(a, 1.0); ap.speed_scale = 1.0 if "Idle" in a else clampf(sp / pace, 0.55, 2.4)
		"coil":   # gathers itself, eyes alight: this is when to roll
			_dir = dir; turn = 16.0; _flash = maxf(_flash, t * 2.4)
			if t > 0.48: _go("leap"); _from = global_position; var l := minf(d + 0.3, 6.4); _to = global_position + dir * maxf(l - 0.7, 0.8); _air = 0.34 + l * 0.035; _play("Jump_Start", 0.06, 2.6); ap.seek(0.35); Sound.at(self, "swing", -3.0, 0.7); battle.earth(global_position, 0.35)
		"leap":   # through the air with its claws out
			turn = 0.0; var k := clampf(t / _air, 0.0, 1.0); reach_to = 1.0; want = (_to - _from) / _air; body.position.y = sin(k * PI) * 1.15
			if k > 0.3 and ap.current_animation != "Jump": _play("Jump", 0.12, 1.5)
			if not _hit and k > 0.72 and d < 1.25: _hit = true; if man.wound(13.0, global_position): battle.hit_man(self)
			if k >= 1.0:
				body.position.y = 0.0; battle.earth(global_position, 0.35); Sound.at(self, "dodge", -8.0, 0.8)
				if d < 2.0 and randf() < 0.55: _go("tell"); t = 0.18; _play("Punch_Cross", 0.08, 1.1)
				else: _go("after"); _play("Jump_Land", 0.06, 1.5)
		"hop":   # back out of reach before the blade comes
			turn = 6.0; _dir = dir; want = _out * 7.5 * (1.0 - smoothstep(0.22, 0.40, t)); body.position.y = sin(clampf(t / 0.34, 0.0, 1.0) * PI) * 0.35
			if t > 0.42: body.position.y = 0.0; wait = randf_range(0.1, 0.9); _go("come")
		"fade":   # the lord is smoke; he stands again behind the man
			turn = 0.0; body.visible = t < 0.10
			if t > 0.55:
				var b := man.facing() * -1.0; var p := man.global_position + b.rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 1.9; p.y = global_position.y; global_position = battle.free_spot(p, man.global_position); velocity = Vector3.ZERO; to = (man.global_position - global_position) * Vector3(1, 0, 1); _dir = to.normalized(); body.rotation.y = atan2(_dir.x, _dir.z)
				body.visible = true; battle.mist(global_position); step_cd = randf_range(6.0, 9.0); _go("tell"); t = -0.18; _play("Sword_Attack", 0.05, 0.5); Sound.at(self, "moroi", 0.0, 0.7)
		"tell":   # the blow is drawn back slowly enough to be seen
			_dir = dir; turn = 9.0; _flash = maxf(_flash, t * 2.0); want = dir * (0.3 if lord else 1.2)
			if t > (0.44 if not lord else 0.58): _go("strike"); ap.speed_scale = 1.9 if not lord else 1.4
		"strike":
			turn = 1.5; want = _dir * (5.0 if t < 0.14 else 0.5)
			if not _hit and t > 0.08:
				_hit = true; Sound.at(self, "swing", -8.0, 0.8 if lord else 1.15)
				if d < (1.75 if not lord else 2.15) and dir.dot(body.global_basis.z) > 0.25 and man.wound(9.0 if not lord else 21.0, global_position): battle.hit_man(self)
			if t > (0.26 if not lord else 0.34) and not has_meta("twice") and d < 2.6 and (not lord or hp < full * 0.5): set_meta("twice", true); _go("strike"); t = -0.16 if not lord else -0.22; _dir = dir; _play("Sword_Attack", 0.05, 1.5 if not lord else 1.0); ap.seek(0.62)
			elif t > (0.34 if not lord else 0.52):
				remove_meta("twice")
				if not lord and randf() < 0.6: _hop(-dir)
				else: _go("after"); _play("Idle" if lord else "Crouch_Idle", 0.3, 1.0)
		"after":
			turn = 1.5
			if t > (0.55 if not lord else 0.7): wait = randf_range(0.5, 1.6) if not lord else randf_range(0.5, 1.3); _go("come")
		"hurt":
			want = -_dir * 2.6 * maxf(0.0, 1.0 - t * 4.5); turn = 0.0
			if t > (0.42 if lord else 0.26):
				wait = randf_range(0.3, 1.0)
				if lord: _go("come"); _play("Idle", 0.2, 1.0)
				else: _hop(-dir if randf() < 0.5 else dir.rotated(Vector3.UP, side * 1.9))
		"pinned":
			turn = 0.0; if pinned <= 0.0: _go("come"); _play("Idle", 0.3, 1.0); wait = 0.4
		"dead":
			turn = 0.0
			if t > 2.0: body.position.y -= dt * 0.35; if fmod(t, 0.25) < dt: battle.earth(global_position + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), 0.5)
			if t > 4.4: queue_free()
	_reach = lerpf(_reach, reach_to, 1.0 - exp(-dt * 4.0))
	var v := Vector3(velocity.x, 0, velocity.z).lerp(want, 1.0 - exp(-dt * (8.0 if lord else 20.0))); velocity = Vector3(v.x, -0.5 if is_on_floor() else velocity.y - 14.0 * dt, v.z)
	if state != "rise": move_and_slide()
	if turn > 0.0: body.rotation.y = lerp_angle(body.rotation.y, atan2(_dir.x, _dir.z), 1.0 - exp(-dt * turn))

## Keeps off the others, and steps round whatever it walked into.
func _round(want: Vector3, dt: float) -> Vector3:
	for o: Foe in battle.foes: if o != self and is_instance_valid(o): var k := (global_position - o.global_position) * Vector3(1, 0, 1); if k.length() < 1.4 and k.length() > 0.01: want += k.normalized() * (1.4 - k.length()) * 2.0
	var r := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	stuck = stuck + dt if want.length() > 0.5 and r < want.length() * 0.35 else maxf(0.0, stuck - dt)
	if stuck > 0.35: way = 0.9; side = -side; stuck = 0.0
	way = maxf(0.0, way - dt); return want.rotated(Vector3.UP, side * 1.25) if way > 0.0 else want

func _hop(out: Vector3) -> void: _go("hop"); _out = out.normalized(); _play("Jump_Start", 0.05, 2.4); ap.seek(0.3); hop_cd = 2.6; Sound.at(self, "dodge", -9.0, 1.2)

## He has begun a blow: one that sees it coming is gone before it lands, but not every time.
func sees(from: Vector3) -> void:
	if lord or hop_cd > 0.0 or not state in ["come", "after"]: return
	var d := (global_position - from) * Vector3(1, 0, 1)
	if d.length() < 3.0 and randf() < 0.42: _hop(d.normalized().rotated(Vector3.UP, randf_range(-0.9, 0.9)))

func wound(dmg: float, from: Vector3, heavy: bool) -> void:
	if state in ["dead", "rise", "fade"]: return
	body.position.y = 0.0
	var skid := lord and pinned <= 0.0
	hp -= dmg * (0.22 if skid else 1.0); _flash = 1.2; _dir = ((from - global_position) * Vector3(1, 0, 1)).normalized()
	Sound.at(self, "hit" if skid else "slash", -1.0 if skid else 0.0, 0.8 if skid else 1.0)
	if hp <= 0.0: _go("dead"); collision_layer = 0; _play("Death01", 0.1, 1.15); Sound.at(self, "kill", 0.0); _eye.emission_enabled = false; done.emit(self)
	elif lord and pinned > 0.0:
		poise += 1; if poise >= 6 and pinned > 0.25: poise = 0; pinned = 0.25; battle.hud.say("He tears himself loose!", 2.0)
	elif not lord and poise >= 2 and state in ["come", "tell", "strike", "hurt", "coil"]: poise = 0; if state == "hurt" or state == "come": wait = 0.0; _go("tell"); _play("Sword_Attack", 0.12, 0.6); Sound.at(self, "shriek", -3.0)   # it has had enough of being hit
	elif not lord or (pinned <= 0.0 and heavy and state != "strike"): poise += 0 if lord else 1; _go("hurt"); _play("Hit_Chest" if randf() < 0.5 else "Hit_Head", 0.05, 0.85)

func _process(dt: float) -> void:
	ap.advance(dt)
	_eye.emission_energy_multiplier = (2.2 if lord else 1.1) + _flash * 3.0
	if state == "dead": return
	# bent forward with its arms out in front, whatever the legs do
	var k := 1.0 if state in ["come", "rise", "after"] else 0.35
	if not lord:   # head up like a dog's while the back stays low; quick small turns of it
		var tw := sin(Time.get_ticks_msec() * 0.0017 + side * 2.0); tw = signf(tw) * pow(absf(tw), 0.3)
		var low := 1.0 if ap.current_animation in ["Crouch_Fwd", "Crouch_Idle"] else 0.0; _twist("DEF-spine.003", Vector3.RIGHT, 0.10 + 0.18 * low); _twist("DEF-head", Vector3.RIGHT, -0.15 - 0.25 * low); _twist("DEF-head", Vector3.BACK, tw * 0.22 * k)
		if ap.current_animation == "Sprint" and state != "strike": _twist("DEF-spine.001", Vector3.RIGHT, 0.45); _twist("DEF-head", Vector3.RIGHT, -0.40); _twist("DEF-upper_arm.L", Vector3.RIGHT, 0.6); _twist("DEF-upper_arm.R", Vector3.RIGHT, 0.6)
		if _reach > 0.02: _twist("DEF-upper_arm.L", Vector3.RIGHT, -_reach * 1.9); _twist("DEF-upper_arm.R", Vector3.RIGHT, -_reach * 1.7); _twist("DEF-spine.002", Vector3.RIGHT, 0.3 * _reach)
		return
	_twist("DEF-spine.002", Vector3.RIGHT, (0.26 if not lord else 0.12) * k); _twist("DEF-spine.003", Vector3.RIGHT, (0.20 if not lord else 0.08) * k); _twist("DEF-head", Vector3.RIGHT, (-0.34 if not lord else -0.12) * k); _twist("DEF-head", Vector3.BACK, sin(Time.get_ticks_msec() * 0.0011 + side * 2.0) * 0.16 * k)
	if _reach > 0.02:
		for s: String in [".L", ".R"]: _twist("DEF-upper_arm" + s, Vector3.RIGHT, -_reach * (1.5 if s == ".L" else 1.15)); _twist("DEF-hand" + s, Vector3.RIGHT, _reach * 0.7)

func _twist(bone: String, axis: Vector3, a: float) -> void:
	var i: int = _b[bone]; var p := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.get_rotation_quaternion(); sk.set_bone_pose_rotation(i, p.inverse() * Quaternion(axis, a) * p * sk.get_bone_pose_rotation(i))
