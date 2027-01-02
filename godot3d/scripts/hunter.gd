## The hunter: walks and runs by the keys, looked at from behind.
class_name Hunter
extends CharacterBody3D

const WALK := 1.55
const RUN := 4.3
const PACE := {"Walk": 1.15, "Jog_Fwd": 4.2}   # metres a second at which the feet do not slide
var ap: AnimationPlayer
var sk: Skeleton3D
var body: Node3D
var cam: Camera3D
var yaw := 0.0
var pitch := -0.16
var busy := false          # at the table: the table moves his hands
var gait := 0.0            # 0 stands, 1 walks, 2 runs
var _b := {}
var _head_meshes: Array = []
var _shells: Array = []
var _dist := 3.1
var _step := 0
var _lean := 0.0
var _steps := {}
var _foot: AudioStreamPlayer
var on_stone: Callable

func _ready() -> void:
	floor_max_angle = deg_to_rad(52); floor_snap_length = 0.45
	var c := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.27; cap.height = 1.72; c.shape = cap; c.position.y = 0.88; add_child(c)
	body = Node3D.new(); add_child(body); var it: Node3D = (load("res://assets/hunter.glb") as PackedScene).instantiate(); it.rotation.y = PI; body.add_child(it); Mats.dress(it)
	ap = it.find_children("*", "AnimationPlayer", true, false)[0]; ap.playback_default_blend_time = 0.25
	sk = body.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count(): _b[sk.get_bone_name(i)] = i
	ease_stance(ap, sk)
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		m.extra_cull_margin = 0.5
		for n in ["m_face", "m_cap", "m_beard", "m_hair", "m_eye", "m_vest", "m_wool", "m_lining", "m_strap", "m_belt", "m_bag", "m_flap", "m_shirt", "m_breeches"]: if str(m.name).begins_with(n): _head_meshes.append(m)
		if not str(m.name)[-1].is_valid_int() or not ("m_cap_" in str(m.name) or "m_beard_" in str(m.name) or "m_hair_" in str(m.name) or "m_wool_" in str(m.name)): continue
		_shells.append(m); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam = Camera3D.new(); cam.fov = 62; cam.near = 0.04; cam.far = 900; cam.top_level = true; add_child(cam); cam.make_current()
	_foot = AudioStreamPlayer.new(); _foot.volume_db = -13; add_child(_foot)
	for k in ["cobble", "grass", "earth"]:
		_steps[k] = []
		for i in range(1, 7): _steps[k].append(load("res://assets/audio/step_%s%s.ogg" % [k, "" if i == 1 else "_%d" % i]))

func _unhandled_input(e: InputEvent) -> void:
	if busy: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * 0.0026; pitch = clampf(pitch - e.relative.y * 0.0022, -1.05, 0.55)
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: _dist = maxf(1.7, _dist - 0.25)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _dist = minf(5.0, _dist + 0.25)

func _key(a: int, b: int) -> float: return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0

func _physics_process(dt: float) -> void:
	if busy: velocity = Vector3.ZERO; return
	var d := Vector2(_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT), _key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP)).limit_length(1.0)
	var run := Input.is_physical_key_pressed(KEY_SHIFT)
	var want := Vector3(d.x, 0, d.y).rotated(Vector3.UP, yaw) * (RUN if run else WALK)
	var v := Vector3(velocity.x, 0, velocity.z).lerp(want, 1.0 - exp(-dt * (9.0 if want.length() > 0.1 else 12.0)))
	velocity = Vector3(v.x, velocity.y - 14.0 * dt if not is_on_floor() else -0.5, v.z)
	move_and_slide()
	if v.length() > 0.25:
		var to := atan2(-v.x, -v.z); var diff := wrapf(to - body.rotation.y, -PI, PI)
		body.rotation.y += diff * (1.0 - exp(-dt * 11.0)); _lean = lerpf(_lean, clampf(diff * 0.25, -0.16, 0.16), 1.0 - exp(-dt * 6.0))
	else: _lean = lerpf(_lean, 0.0, 1.0 - exp(-dt * 6.0))

func _process(dt: float) -> void:
	var real := get_real_velocity(); var sp := Vector2(real.x, real.z).length() if not busy else 0.0
	gait = lerpf(gait, clampf(sp / WALK, 0.0, 1.0) + clampf((sp - WALK) / (RUN - WALK), 0.0, 1.0), 1.0 - exp(-dt * 9.0))
	body.rotation.z = -_lean * 0.5
	if not busy: _move(sp); _camera(dt)

## The library's idle is a fighter's, legs wide. He is only waiting: bring the legs most of the way back under him.
static func ease_stance(player: AnimationPlayer, sk: Skeleton3D, hard := 0.72) -> void:
	for n: String in ["Idle", "Idle_Talking"]: if player.has_animation(n): _ease(player.get_animation(n), sk, hard)

static func _ease(a: Animation, sk: Skeleton3D, hard: float) -> void:
	if a.has_meta("eased"): return
	a.set_meta("eased", true)
	for t in a.get_track_count():
		var b := str(a.track_get_path(t).get_concatenated_subnames()); var i := sk.find_bone(b); if i < 0: continue
		var leg := "thigh" in b or "shin" in b or "foot" in b
		for k in a.track_get_key_count(t):
			if leg and a.track_get_type(t) == Animation.TYPE_ROTATION_3D: a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Quaternion).slerp(sk.get_bone_rest(i).basis.get_rotation_quaternion(), hard))
			elif b == "DEF-hips" and a.track_get_type(t) == Animation.TYPE_POSITION_3D: a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3).lerp(sk.get_bone_rest(i).origin, hard))

## The library walks and runs for him (Quaternius, CC0); how fast it plays follows how fast he really goes.
func _move(sp: float) -> void:
	var a := "Idle"; var v := 1.0
	if sp > 0.25: a = "Walk"; v = sp / PACE.Walk
	if sp > 2.5: a = "Jog_Fwd"; v = sp / PACE.Jog_Fwd
	if ap.current_animation != a: ap.play(a, 0.28)
	ap.speed_scale = clampf(v, 0.5, 1.9) if sp > 0.25 else 1.0
	if sp > 0.3:
		var n := int(ap.current_animation_position / ap.current_animation_length * 2.0)
		if n != _step:
			_step = n
			if is_on_floor():
				var k: String = on_stone.call(global_position) if on_stone.is_valid() else "cobble"
				_foot.stream = _steps[k].pick_random(); _foot.pitch_scale = randf_range(0.92, 1.06); _foot.play()

func _camera(dt: float) -> void:
	var eye := global_position + Vector3(0, 1.58, 0)
	var q := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var side := eye + q.x * 0.42
	var sp := get_world_3d().direct_space_state
	side = _clear(sp, eye, side, 0.12)
	var to := _clear(sp, side, side + q.z * _dist * (1.0 - 0.25 * maxf(pitch, 0.0)), 0.16)
	var k := 1.0 - exp(-dt * 16.0)
	var l := (cam.global_position - side).length(); var want := (to - side).length()
	l = want if want < l or l > 8.0 else lerpf(l, want, 1.0 - exp(-dt * 4.0))   # quick to come in from a wall, slow to go back out
	cam.global_position = side + q.z * l
	cam.global_basis = q
	cam.fov = lerpf(cam.fov, 62.0 + 6.0 * clampf(gait - 1.0, 0.0, 1.0), k * 0.3)
	_heads(l > 0.75)

func _clear(sp: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, r: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(a, b + (b - a).normalized() * r); q.exclude = [get_rid()]
	var h := sp.intersect_ray(q)
	return b if h.is_empty() else a + (b - a).normalized() * maxf(0.02, (h.position - a).length() - r)

func _heads(on: bool) -> void:
	for m: MeshInstance3D in _head_meshes:
		if _shells.has(m): m.visible = on
		else: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
