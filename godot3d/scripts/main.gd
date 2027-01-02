## A first walk through Sighisoara in three dimensions.
extends Node3D
var man: Hunter; var hud: Hud
var info: Dictionary
var rect := Vector4(-68.6869, -77.2727, 137.3737, 154.5455)
var mask: Image
var sun: DirectionalLight3D; var env: Environment; var sky_mat: ShaderMaterial; var battle: Battle; var amb: AudioStreamPlayer
var folk: Array[Node] = []

func _ready() -> void:
	info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/town.json"))
	mask = (load("res://assets/ground_mask.png") as Texture2D).get_image()
	_light(); _town(); _land(); _green()
	man = Hunter.new(); add_child(man); man.global_position = Vector3(10.1, 0.1, 14.1); man.yaw = 0.35; man.body.rotation.y = 0.35; man.on_stone = _under
	var l := CanvasLayer.new(); add_child(l); hud = Hud.new(); l.add_child(hud)
	_folk()
	battle = Battle.new(); battle.town = self; add_child(battle)
	amb = AudioStreamPlayer.new(); var a := amb; var s: AudioStreamOggVorbis = load("res://assets/audio/amb.ogg"); s.loop = true; a.stream = s; a.volume_db = -12; add_child(a); a.play()
	_test()

const SKY_TURN := 0.0   # turns the photographed sun over the lamp that casts the shadows
func _light() -> void:
	sun = DirectionalLight3D.new(); sun.rotation = Vector3(deg_to_rad(-27), deg_to_rad(-62), 0); sun.light_color = Color(1.0, 0.86, 0.70); sun.light_energy = 1.35; sun.shadow_enabled = true; sun.shadow_bias = 0.03; sun.shadow_normal_bias = 1.2; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 110; sun.directional_shadow_split_1 = 0.07; sun.directional_shadow_split_2 = 0.18; sun.directional_shadow_split_3 = 0.42; sun.directional_shadow_blend_splits = true; add_child(sun)
	env = Environment.new(); var e := env; var sky := Sky.new(); sky_mat = ShaderMaterial.new(); sky_mat.shader = load("res://shaders/sky.gdshader"); sky_mat.set_shader_parameter("pano", load("res://assets/tex/sky.hdr")); sky.sky_material = sky_mat
	e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; e.sky_rotation = Vector3(0, SKY_TURN, 0); e.background_energy_multiplier = 1.0; e.ambient_light_energy = 1.0; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.25; e.tonemap_white = 6.0
	e.fog_enabled = true; e.fog_light_color = Color(0.72, 0.71, 0.68); e.fog_density = 0.0055; e.fog_sky_affect = 0.15; e.fog_sun_scatter = 0.25; e.fog_aerial_perspective = 0.4
	e.glow_enabled = true; e.glow_intensity = 0.35; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	e.adjustment_enabled = true; e.adjustment_saturation = 0.88; e.adjustment_contrast = 1.0
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)

func _town() -> void:
	Mats.ground(rect, true)
	var t: Node3D = (load("res://assets/town.glb") as PackedScene).instantiate(); add_child(t)
	for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false): m.material_override = Mats.town(str(m.name).get_slice("_", 0))
	var f := FileAccess.get_file_as_bytes("res://assets/town_col.bin").to_float32_array(); var v := PackedVector3Array(); v.resize(f.size() / 3)
	for i in v.size(): v[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	var s := ConcavePolygonShape3D.new(); s.backface_collision = true; s.set_faces(v); _solid(s, Vector3.ZERO)
	_solid(WorldBoundaryShape3D.new(), Vector3.ZERO)
	var g := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(230, 230); g.mesh = p; g.material_override = Mats.ground(rect, false); add_child(g)

## Day, or the night of the fight: the same town under another light, and nobody in the square.
func night(on: bool) -> void:
	sun.light_color = Color(0.70, 0.80, 1.0) if on else Color(1.0, 0.86, 0.70); sun.light_energy = 0.75 if on else 1.35; sun.rotation = Vector3(deg_to_rad(-48 if on else -27), deg_to_rad(-62), 0)
	sky_mat.set_shader_parameter("tint", Vector3(0.075, 0.092, 0.125) if on else Vector3.ONE); sky_mat.set_shader_parameter("most", 9.0 if on else 60.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if on else Environment.AMBIENT_SOURCE_SKY; env.ambient_light_color = Color(0.42, 0.50, 0.64); env.ambient_light_energy = 0.42 if on else 1.0
	env.fog_light_color = Color(0.060, 0.074, 0.098) if on else Color(0.72, 0.71, 0.68); env.fog_density = 0.016 if on else 0.0055; env.fog_sun_scatter = 0.05 if on else 0.25; env.fog_sky_affect = 0.35 if on else 0.15
	env.adjustment_saturation = 0.62 if on else 0.88
	for n in folk: if is_instance_valid(n): n.queue_free()
	folk.clear(); walkers.clear()
	if not on: _folk()
	amb.stream = load("res://assets/audio/amb_evening.ogg" if on else "res://assets/audio/amb.ogg"); (amb.stream as AudioStreamOggVorbis).loop = true; amb.play()

func _solid(s: Shape3D, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); c.shape = s; b.add_child(c); b.position = at; add_child(b); return b

## The hills round the town: woods all the way to the haze.
func _land() -> void:
	var n := FastNoiseLite.new(); n.seed = 7; n.frequency = 0.006; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var R := 46; var K := 84
	var spots: Array[Transform3D] = []; var r0 := RandomNumberGenerator.new(); r0.seed = 3
	var hgt := func(x: float, z: float) -> float:
		var d := Vector2(x, z).length(); return smoothstep(95.0, 330.0, d) * (34.0 + 46.0 * n.get_noise_2d(x, z)) + smoothstep(300.0, 620.0, d) * (45.0 + 60.0 * n.get_noise_2d(z * 0.7, x * 0.7)) - 0.15
	for i in R + 1:
		var d := 82.0 + 620.0 * pow(float(i) / R, 1.7)
		for j in K + 1:
			var a := TAU * j / K; var x := cos(a) * d; var z := sin(a) * d; var y: float = hgt.call(x, z)
			var wood := smoothstep(-0.25, 0.15, n.get_noise_2d(x * 1.7 + 90.0, z * 1.7)) * smoothstep(100.0, 150.0, d); st.set_color(Color(0.20, 0.23, 0.10).lerp(Color(0.085, 0.115, 0.05), wood)); st.set_uv(Vector2(x, z) / 9.0); st.add_vertex(Vector3(x, y, z))
	for i in R:
		for j in K: var o := i * (K + 1) + j; for q: int in [o, o + 1, o + K + 2, o, o + K + 2, o + K + 1]: st.add_index(q)
	st.generate_normals(); var m := MeshInstance3D.new(); m.mesh = st.commit(); var sm := StandardMaterial3D.new(); sm.vertex_color_use_as_albedo = true; sm.roughness = 1.0; sm.metallic_specular = 0.1; sm.cull_mode = BaseMaterial3D.CULL_DISABLED; sm.albedo_texture = load("res://assets/tex/leather_alb.png"); sm.albedo_color = Color(1.6, 1.6, 1.6); m.material_override = sm; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m)
	for k in 5200:
		var a := r0.randf() * TAU; var d := 104.0 + 330.0 * pow(r0.randf(), 1.25); var x := cos(a) * d; var z := sin(a) * d
		if n.get_noise_2d(x * 1.7 + 90.0, z * 1.7) < -0.08: continue
		var s := r0.randf_range(1.5, 2.6); spots.append(Transform3D(Basis(Vector3.UP, r0.randf() * TAU).scaled(Vector3(s, s * r0.randf_range(0.9, 1.25), s)), Vector3(x, hgt.call(x, z) - 0.3, z)))
	var ms := (load("res://assets/bush.glb") as PackedScene).instantiate(); var lf: MeshInstance3D = ms.find_children("*", "MeshInstance3D", true, false)[0]; _many(lf.mesh, Mats.leaves("leaves.png", 0.0, false, Vector3(0.80, 0.85, 0.72)), spots, false, 2.6); ms.queue_free()

func _many(mesh: Mesh, mat: Material, at: Array, shade := true, grow := 1.0, far := 0.0) -> void:
	if at.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, (at[i] as Transform3D).scaled_local(Vector3.ONE * grow) if grow != 1.0 else at[i])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if far > 0.0: n.visibility_range_end = far
	add_child(n)

func _green() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 5; var by := {"tree_a": [], "tree_b": [], "tree_c": [], "shrub": []}
	for t: Array in info.trees:
		var k: String = "shrub" if t[0] == "bush" else ["tree_a", "tree_a", "tree_b", "tree_b", "tree_c"][r.randi() % 5]; var s: float = clampf(t[4], 0.55, 1.3)
		by[k].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.95, 1.15), s)), Vector3(t[1], t[2], t[3])))
		if k != "shrub": var c := CylinderShape3D.new(); c.radius = 0.24 * s; c.height = 4.0; _solid(c, Vector3(t[1], t[2] + 2.0, t[3]))
	var bark := Mats.bark()
	for k: String in by:
		var s := (load("res://assets/%s.glb" % k) as PackedScene).instantiate()
		for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			var mt: Material = bark if "bark" in str(m.name) else Mats.leaves("leaf_ash.png" if "ash" in str(m.name) else "leaf_oak.png", 0.03, false, Vector3(0.62, 0.62, 0.50))
			for t: Transform3D in by[k]: var one := MeshInstance3D.new(); one.mesh = m.mesh; one.material_override = mt; add_child(one); one.transform = t   # one by one, so those out of sight cost nothing
		s.queue_free()
	# grass, in squares of 14 m that fade out of sight
	var g := FileAccess.get_file_as_bytes("res://assets/grass.bin").to_float32_array(); var cells := {}
	for i in range(0, g.size(), 4):
		var p := Vector3(g[i], g[i + 1], g[i + 2])
		var c := Vector2i(int(floor(p.x / 14.0)), int(floor(p.z / 14.0))); if not cells.has(c): cells[c] = []
		for k in 3: var o := Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-0.3, 0.3)) * minf(k, 1.0); var w := r.randf_range(0.30, 0.62); cells[c].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(w, g[i + 3] * r.randf_range(0.14, 0.42), w)), p + o))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := PI * k / 3.0; var x := Vector3(cos(a), 0, sin(a)) * 0.27; var h := Vector3(0, 0.36, 0); var v := [-x, x, x + h, -x + h]; var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
		for q: int in [0, 1, 2, 0, 2, 3]: st.set_uv(uv[q]); st.set_normal(Vector3.UP); st.add_vertex(v[q])
	var tuft := st.commit(); var gm := Mats.leaves("tuft.png", 0.03, true, Vector3(0.58, 0.68, 0.52))
	for c: Vector2i in cells: _many(tuft, gm, cells[c], false, 1.0, 38.0)

## Townspeople: who, where, which way he looks (0 is towards the south), what he does.
func _folk() -> void:
	for p: Array in [["stout_man", 14.9, 21.5, 0.0, "Idle"], ["woman", 14.2, 24.3, 170.0, "Idle_Talking"], ["old_woman", 24.5, 12.7, 185.0, "Idle"], ["young_man", 23.9, 9.7, 10.0, "Idle_Talking"], ["old_man", 15.6, 9.0, 205.0, "Idle_Talking"], ["stout_man", 14.5, 7.6, 30.0, "Idle"], ["old_woman", 2.0, 10.9, 120.0, "Idle_Talking"], ["woman", 3.3, 10.0, 300.0, "Idle"], ["young_man", -2.0, 17.0, 90.0, "Walk"], ["woman", 30.0, 20.0, 270.0, "Walk"]]:
		var n: Node3D = (load("res://assets/%s.glb" % p[0]) as PackedScene).instantiate(); add_child(n); folk.append(n); Mats.dress(n); n.position = Vector3(p[1], 0, p[2]); n.rotation.y = deg_to_rad(p[3])
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false): m.extra_cull_margin = 0.5
		var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]; Hunter.ease_stance(ap, n.find_children("*", "Skeleton3D", true, false)[0], 0.95 if "woman" in p[0] else 0.72); ap.play(p[4]); ap.seek(randf() * 2.0)
		if p[4] == "Walk": walkers.append([n, n.position, Vector3(28.0, 0, 16.8) if p[0] == "young_man" else Vector3(6.0, 0, 19.0)])
		else: var c := CapsuleShape3D.new(); c.radius = 0.3; c.height = 1.75; folk.append(_solid(c, n.position + Vector3(0, 0.88, 0)))

var walkers := []
func _physics_process(dt: float) -> void:
	for w: Array in walkers:
		var n: Node3D = w[0]; var d: Vector3 = w[2] - n.position
		if d.length() < 0.5: var t: Vector3 = w[1]; w[1] = w[2]; w[2] = t; continue
		n.rotation.y = lerp_angle(n.rotation.y, atan2(d.x, d.z), 1.0 - exp(-dt * 4.0)); n.position += n.basis.z.normalized() * 1.12 * dt

func _under(p: Vector3) -> String:
	if p.y > 3.0: return "grass"
	var q := Vector2i(int((p.x - rect.x) / rect.z * mask.get_width()), int((p.z - rect.y) / rect.w * mask.get_height())); if not Rect2i(Vector2i.ZERO, mask.get_size()).has_point(q): return "grass"
	var c := mask.get_pixelv(q); return "cobble" if c.r > 0.5 else "earth" if c.g + c.b > 0.4 else "grass"

func _process(_dt: float) -> void: hud.paused = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _testing

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# ?at=x,z,yaw,pitch stands him somewhere for a picture
var _testing := false
func _test() -> void:
	if "--fight" in OS.get_cmdline_user_args(): _testing = true; battle.bot = true; battle.begin()
	if not OS.has_feature("web"): return
	var q = JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('at') || ''")
	if str(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('fight') || ''")) != "": _testing = true; hud.help_t = 0.0; battle.bot = true; battle.begin()
	if q is String and q != "": var a: PackedStringArray = q.split(","); _testing = true; hud.help_t = 0.0; man.global_position = Vector3(float(a[0]), float(a[4]) if a.size() > 4 else 0.1, float(a[1])); man.yaw = deg_to_rad(float(a[2])); man.body.rotation.y = man.yaw + (deg_to_rad(float(a[5])) if a.size() > 5 else 0.0); man.pitch = deg_to_rad(float(a[3])); man._dist = float(a[6]) if a.size() > 6 else 3.1
