## A frame-animated pixel-art character (made with PixelLab) standing in the 3D world. Frames live in
## res://sprites/Pixel/<name>/ as rotation_<dir>.png and <anim>_<dir>_<frame>.png. The figure turns toward
## where it moves or looks and plays idle, walk, attack, hurt, death (and rise, charge) as its owner says.
class_name PixelFigure
extends Node3D

const DIRS := ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"]
const ONCE := ["death", "attack", "rise"]

static var _lib := {}
static var _shadow_mesh: PlaneMesh
static var _shadow_mat: StandardMaterial3D

var fig_name := ""
var height := 1.25          # metres the body stands tall (the canvas is larger)
var cur := "idle"
var dir := "south"
var flip := false
var t0 := 0.0
var hover := 0.0            # metres off the ground (iele, shades)
var sink := 0.0             # 0..1 of the body under the earth (a buried moroi)
var sway := 0.0             # degrees
var alpha := 1.0
var hurt := 0.0             # 0..1: flares red and squashes against the blow
var pale := 0.0            # 0..1: struck, white for a blink
var crouch := 0.0          # 0..1: gathered to spring
var strike_fps := 12.0
var _white: ShaderMaterial
var tint_mul := Color.WHITE
var lit := true             # takes the light of nearby fires
var board: Node3D
var sprite: Sprite3D
var _behind := 0.0   # 0..1: how far he has gone behind a painted building, eased
var shadow: MeshInstance3D
var _stills := {}
var _clips := {}
var _px := 0.01
var _base_y := 0.5
var _tint := Color.WHITE
var _tick := 0
var _fade := 1.0
var model: Node3D              # a 3D model standing in for the sprite (res://models/figures/<name>.glb)
var _anim: AnimationPlayer
var _meshes: Array = []
var _model_name := ""
var _mat: StandardMaterial3D
var _model_scale := 1.0
const MODEL_TONE := 0.8        # cloth brightness of the models under the world's light
const MODEL_HEIGHT := 1.72      # metres: how tall the models are built (hat included)
static var _model_scenes := {}

static func has_model(char_name: String) -> bool:
	var p := "res://models/figures/%s.glb" % char_name
	if not _model_scenes.has(char_name): _model_scenes[char_name] = load(p) if ResourceLoader.exists(p) else null
	return _model_scenes[char_name] != null

static func _files(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var seen := {}
	var names := ResourceLoader.list_directory(path)
	if names.is_empty() and DirAccess.dir_exists_absolute(path): names = DirAccess.get_files_at(path)
	for f in names:
		var n: String = f.trim_suffix(".import").trim_suffix(".remap")
		if n.ends_with(".png") and not seen.has(n):
			seen[n] = true
			out.append(n)
	return out

static func library(char_name: String) -> Dictionary:
	if _lib.has(char_name): return _lib[char_name]
	var stills := {}
	var tmp := {}
	var path := "res://sprites/Pixel/" + char_name
	for f in _files(path):
		var parts := f.trim_suffix(".png").split("_")
		if parts.size() == 2 and parts[0] == "rotation":
			stills[parts[1]] = load(path + "/" + f)
			continue
		if parts.size() < 3 or not parts[parts.size() - 1].is_valid_int(): continue
		var key := "_".join(parts.slice(0, parts.size() - 1))
		if not tmp.has(key): tmp[key] = {}
		tmp[key][int(parts[parts.size() - 1])] = path + "/" + f
	var clips := {}
	for key in tmp:
		var idx: Array = tmp[key].keys()
		idx.sort()
		var frames: Array[Texture2D] = []
		for i in idx: frames.append(load(tmp[key][i]))
		clips[key] = frames
	_lib[char_name] = {"stills": stills, "clips": clips}
	return _lib[char_name]

static var _gaps := {}
## Empty rows under the lowest opaque pixel of the south-facing still, as a share of its height.
static func _foot_gap(char_name: String, still: Texture2D) -> float:
	if _gaps.has(char_name): return _gaps[char_name]
	var g := 0.03
	var img := still.get_image()
	if img:
		if img.is_compressed(): img.decompress()
		var h := img.get_height()
		var found := false
		for y in range(h - 1, -1, -1):
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.5: found = true; break
			if found: g = float(h - 1 - y) / h; break
	_gaps[char_name] = g
	return g

## People are drawn a touch smaller so a door is clearly taller than a person.
static func _person_k(n: String) -> float:
	return 0.86 if (n.begins_with("npc_") or n == "hunter") else 1.0

static func exists(char_name: String) -> bool:
	return has_model(char_name) or not library(char_name).stills.is_empty()

## The first of `names` that has been drawn, as a figure `h` metres tall; null when none has.
static func make(names, h: float) -> PixelFigure:
	for n in (names if names is Array else [names]):
		if exists(n):
			var f := PixelFigure.new()
			f.height = h
			f._build()
			f.set_figure(n)
			return f
	return null

func _build() -> void:
	board = Node3D.new()
	board.rotation.x = -deg_to_rad(Fx.PITCH * 0.55); board.add_to_group("ybill")   # stands up, leaning back toward the camera
	add_child(board)
	sprite = Sprite3D.new()
	sprite.shaded = false
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.rotation.x = -deg_to_rad(Fx.PITCH * 0.45)  # the rest of the way to face the camera
	board.add_child(sprite)
	if _shadow_mesh == null:
		_shadow_mesh = PlaneMesh.new()
		_shadow_mesh.size = Vector2(0.9, 0.6)
		_shadow_mat = Mats.unlit(Color(0, 0, 0, 0.45), Fx.circle_tex())
		_shadow_mat.render_priority = -10   # under the buildings cut out of a painted map
	shadow = MeshInstance3D.new()
	shadow.mesh = _shadow_mesh
	shadow.material_override = _shadow_mat
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position.y = 0.015
	add_child(shadow)
	t0 = randf()
	_tick = randi() % 6

func set_figure(char_name: String) -> void:
	if char_name == fig_name or not exists(char_name): return
	fig_name = char_name
	_use_model(char_name)
	if model != null: return
	var lib := library(char_name)
	_stills = lib.stills
	_clips = lib.clips
	var still: Texture2D = _stills.get("south", _stills.values()[0])
	_px = height * _person_k(char_name) / maxf(1.0, still.get_height() * 0.82)
	# stand on the feet actually drawn: animals sit high in their canvas, people near the bottom
	_base_y = (0.47 - _foot_gap(char_name, still)) * still.get_height() * _px
	sprite.pixel_size = _px
	sprite.texture = still

func _use_model(char_name: String) -> void:
	if model != null: model.queue_free(); model = null; _anim = null; _meshes.clear()
	if sprite: sprite.visible = true
	if not has_model(char_name): return
	model = _model_scenes[char_name].instantiate()
	_model_scale = height * _person_k(char_name) / MODEL_HEIGHT
	model.scale = Vector3.ONE * _model_scale
	add_child(model)
	_model_name = char_name
	sprite.visible = false
	_anim = model.find_child("AnimationPlayer", true, false)
	for a in ["idle", "walk"]:
		if _anim and _anim.has_animation(a): _anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_meshes = model.find_children("*", "MeshInstance3D", true, false)
	_mat = StandardMaterial3D.new()   # unlit, vertex colours, tinted by the level's light like the drawn figures
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.vertex_color_use_as_albedo = true
	for m: MeshInstance3D in _meshes: m.material_override = _mat

func _tick_model(state: String, vel: Vector2, facing: Vector2, dt: float) -> void:
	vel = vel.rotated(Fx.yaw); facing = facing.rotated(Fx.yaw)
	var speed := vel.length() * Fx.S
	var look := vel if speed >= 0.3 else facing
	if look.length_squared() > 0.0001:
		var want := atan2(look.x, look.y)
		model.rotation.y = lerp_angle(model.rotation.y, want, 1.0 - exp(-dt * 14.0))
	if state == "move": state = "walk" if speed > 0.3 else "idle"
	if state == "death": state = "die"
	if state != cur:
		cur = state
		if _anim and _anim.has_animation(state):
			_anim.speed_scale = clampf(speed * 0.55, 0.8, 1.8) if state == "walk" else 1.0
			_anim.play(state, 0.08)
	elif cur == "walk" and _anim: _anim.speed_scale = clampf(speed * 0.55, 0.8, 1.8)
	# an attack or a hurt that has run its course goes back to standing
	if _anim and cur in ["attack", "hurt"] and not _anim.is_playing(): cur = "idle"; _anim.play("idle", 0.1)
	model.position.y = hover - sink * height
	_tick += 1
	if _tick % 6 == 0 or _tint == Color.WHITE:
		_tint = Fx.light_at(global_position) if lit else Color.WHITE
	if _mat:
		var tc := _tint * Color(tint_mul.r, tint_mul.g, tint_mul.b, 1.0)
		_mat.albedo_color = Color(tc.r, tc.g, tc.b, alpha * tint_mul.a)
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha * tint_mul.a < 0.99 else BaseMaterial3D.TRANSPARENCY_DISABLED
	shadow.visible = alpha > 0.1

func has_clip(anim: String) -> bool:
	return _clips.has(anim + "_south") or _clips.has(anim + "_east")

func _clip_length(anim: String) -> float:
	for k in [anim + "_" + dir, anim + "_east", anim + "_south"]:
		if _clips.has(k): return _clips[k].size() / 12.0
	return 0.0

static func dir_from(v: Vector2, eight: bool) -> String:
	var a := rad_to_deg(atan2(v.x, v.y))   # 0 = facing the camera (south), clockwise seen from above
	if a < 0: a += 360.0
	var i := (roundi(a / 45.0) % 8) if eight else (roundi(a / 90.0) % 4 * 2)
	return DIRS[i]

var _phase := randf() * TAU
var _lean := 0.0

## Begins a blow now, whatever the figure was doing, so that its frames run out in `seconds`.
func strike(seconds: float) -> void:
	cur = "attack"; t0 = 0.0
	strike_fps = clampf(_clip_length("attack") * 12.0 / maxf(seconds, 0.05), 8.0, 26.0) if has_clip("attack") else 12.0

func _blink(tex: Texture2D) -> void:
	if pale <= 0.0:
		if _white and sprite.material_overlay: sprite.material_overlay = null
		return
	if _white == null:
		_white = ShaderMaterial.new()
		_white.shader = preload("res://scripts/actors/blink.gdshader")
	_white.set_shader_parameter("tex", tex)
	_white.set_shader_parameter("k", pale)
	sprite.material_overlay = _white

## A picture of him as he stands, left hanging in the air for a moment (the dash).
func leave_ghost(life := 0.22) -> void:
	if sprite == null or sprite.texture == null or not sprite.visible: return
	var g := Sprite3D.new()
	g.texture = sprite.texture; g.flip_h = sprite.flip_h; g.pixel_size = sprite.pixel_size; g.shaded = false
	g.texture_filter = sprite.texture_filter; g.render_priority = -1
	g.modulate = Color(0.62, 0.68, 0.85, 0.42)
	Fx.root().add_child(g)
	g.global_transform = sprite.global_transform
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, life)
	tw.tween_callback(g.queue_free)

## Advance one frame. `vel` in pixels a second; `facing` is where it looks when it stands still.
var _lying := false

## Out cold: the picture lies flat on the ground, head to one side, instead of standing up.
func set_lying(on: bool) -> void:
	if on == _lying: return
	_lying = on
	if board == null:   # a 3D model just tips over onto its side
		rotation.z = deg_to_rad(84.0) if on else 0.0
		return
	if on:
		board.basis = Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0)
		board.position.y = 0.04
		sprite.rotation.x = 0.0
	else:
		board.basis = Basis(); board.rotation.x = -deg_to_rad(Fx.PITCH * 0.55)
		board.position.y = 0.0
		sprite.rotation.x = -deg_to_rad(Fx.PITCH * 0.45)

func tick(state: String, vel: Vector2, facing: Vector2, dt: float) -> void:
	if model != null:
		_tick_model(state, vel, facing, dt)
		return
	var speed := vel.length() * Fx.S
	var look := vel if speed >= 0.3 else facing
	if look.length_squared() > 0.0001: dir = dir_from(look, _stills.has("south-east"))
	if state == "move": state = "walk" if speed > 0.3 else "idle"
	# a strike plays through once it starts, even if the game's attack window is shorter
	var locked := cur == "attack" and t0 < _clip_length("attack") * 12.0 / strike_fps
	if state != cur and not (locked and state != "death" and state != "hurt"):
		cur = state
		t0 = 0.0
	t0 += dt
	var fps := 7.0
	match cur:
		"walk": fps = clampf(speed * 3.2, 6.0, 14.0)
		"charge": fps = 14.0
		"attack": fps = strike_fps
		"death": fps = 10.0
	flip = false
	# a figure drawn without a strike (the wolf of old) springs with a quick burst of its run
	var anim := cur
	if cur == "attack" and not has_clip("attack"):
		anim = "walk"; fps = 18.0
	if anim == "walk" and not has_clip("walk") and has_clip("charge"):   # drawn only charging (the bull): a slower charge is his walk
		anim = "charge"; fps = clampf(speed * 2.4, 5.0, 10.0)
	if cur == "dormant":
		anim = "rise"; fps = 0.0
	elif cur == "rise": fps = 11.0
	var frames: Array = _clips.get(anim + "_" + dir, [])
	if frames.is_empty():
		# a missing side borrows its mirror (west from east and so on), else the camera-facing clip
		var mirror := dir.replace("west", "@").replace("east", "west").replace("@", "east")
		if mirror != dir and _clips.has(anim + "_" + mirror):
			frames = _clips[anim + "_" + mirror]
			flip = true
		else: frames = _clips.get(anim + "_south", [])
	var tex: Texture2D
	if not frames.is_empty():
		var i := int(t0 * fps)
		i = mini(i, frames.size() - 1) if anim in ONCE else i % frames.size()
		tex = frames[i]
	else:
		tex = _stills.get(dir, _stills.get("south"))
	sprite.texture = tex
	sprite.flip_h = flip
	# drawn life on top of the drawn frames: he breathes, leans into a run, sinks before a spring and gives under a blow
	var breath := sin((Time.get_ticks_msec() * 0.001 + _phase) * 2.3) * 0.011 if cur == "idle" else 0.0
	_lean = lerpf(_lean, clampf(-vel.x * Fx.S * 0.55, -3.5, 3.5) if cur == "walk" else 0.0, 1.0 - exp(-dt * 10.0))
	var tall := 1.0 + breath - 0.06 * hurt - 0.10 * crouch
	sprite.position = Vector3(0, _base_y * tall - sink * height * 1.25 + hover, 0)
	sprite.rotation.z = deg_to_rad(sway + _lean)
	sprite.scale = Vector3(1.0 - breath * 0.5 + 0.08 * hurt + 0.07 * crouch, tall, 1.0)
	_blink(tex)
	_tick += 1
	if _tick % 6 == 0 or _tint == Color.WHITE:
		_tint = Fx.light_at(global_position) if lit else Color.WHITE
	var c := Color(_tint.r * tint_mul.r, _tint.g * tint_mul.g, _tint.b * tint_mul.b, alpha * tint_mul.a)
	if hurt > 0.0: c = c.lerp(Color(1, 0.25, 0.2, c.a), hurt * 0.75)
	c = Color(c.r * _fade, c.g * _fade * 0.9, c.b * _fade * 0.9, c.a)
	if is_instance_valid(G.level):
		_behind = move_toward(_behind, Behind.cover(G.level, Vector2(global_position.x, global_position.z) / Fx.S, height), dt * 5.0)
		if _behind > 0.0: c = c.lerp(Color(Behind.DARK, c.a), minf(1.0, _behind * 1.25))
	sprite.modulate = c
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD if c.a >= 0.99 else SpriteBase3D.ALPHA_CUT_DISABLED

## A corpse darkens, then fades (k from 1 to 0).
func fade_to(k: float) -> void:
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	sprite.modulate.a = k

func become_corpse() -> void:
	shadow.visible = false
	var c := sprite.modulate
	sprite.modulate = Color(c.r * 0.7, c.g * 0.6, c.b * 0.6, c.a)
