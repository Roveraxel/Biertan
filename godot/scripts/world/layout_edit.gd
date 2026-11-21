## Hand placement on top of the generated towns. Run the game from the Godot editor, press P and drag a
## building with the mouse; J / K turn the one you last touched, H puts it back where the generator had it.
## (F2 also toggles; P is easier on a Mac keyboard.)
## Every change is saved at once to data/layout_overrides.json (commit that file to keep it).
## Only in debug runs: the published web build just reads the file.
class_name LayoutEdit
extends Node

const PATH := "res://data/layout_overrides.json"
static var _data = null   # {level_id: {key: [dx, dz, yaw_deg]}}
static var _inst: LayoutEdit = null

var active := false
var held: Sprite3D = null
var last: Sprite3D = null
var grab := Vector3.ZERO

## Called by WorldBuilder for every draggable sprite: tags it and applies any saved offset.
static func place(sp: Sprite3D, key: String) -> void:
	var lid: String = G.current
	sp.set_meta("drag_key", key)
	sp.set_meta("drag_level", lid)
	sp.set_meta("drag_home", sp.position)
	sp.set_meta("drag_basis", sp.basis)
	sp.add_to_group("draggable")
	var ov = _load().get(lid, {}).get(key)
	if ov is Array and ov.size() >= 3: _apply(sp, ov)
	if OS.is_debug_build() and _inst == null and Engine.get_main_loop() is SceneTree:
		_inst = LayoutEdit.new()
		_inst.name = "LayoutEdit"
		print("LayoutEdit ready: press P in the game to drag buildings")
		(Engine.get_main_loop() as SceneTree).root.call_deferred("add_child", _inst)

static func _apply(sp: Sprite3D, ov: Array) -> void:
	sp.position = (sp.get_meta("drag_home") as Vector3) + Vector3(float(ov[0]), 0.0, float(ov[1]))
	if absf(float(ov[2])) > 0.01:
		if sp.is_in_group("ybill"): sp.remove_from_group("ybill")
		sp.basis = Basis(Vector3.UP, deg_to_rad(float(ov[2]))) * (sp.get_meta("drag_basis") as Basis)
	else:
		sp.basis = sp.get_meta("drag_basis")

static func _load() -> Dictionary:
	if _data == null:
		_data = {}
		if FileAccess.file_exists(PATH):
			var j = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if j is Dictionary: _data = j
	return _data

func _save(sp: Sprite3D) -> void:
	var lid: String = sp.get_meta("drag_level")
	var d := _load()
	if not d.has(lid): d[lid] = {}
	var off: Vector3 = sp.position - (sp.get_meta("drag_home") as Vector3)
	var yaw: float = float(sp.get_meta("drag_yaw", 0.0))
	if off.length() < 0.01 and absf(yaw) < 0.01: d[lid].erase(sp.get_meta("drag_key"))
	else: d[lid][sp.get_meta("drag_key")] = [snappedf(off.x, 0.01), snappedf(off.z, 0.01), snappedf(yaw, 0.1)]
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(d, "\t", true)); f.close()
	else: Hud.toast("Could not write %s" % PATH)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_P or e.keycode == KEY_F2):
		active = not active
		if is_instance_valid(G.player): G.player.frozen = active
		Hud.toast("Layout edit ON: drag buildings, J/K turn, H reset, P to finish" if active else "Layout edit OFF (saved to data/layout_overrides.json)")
		print("LayoutEdit ", "on" if active else "off")
		get_viewport().set_input_as_handled()
		return
	if not active: return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			held = _pick(e.position)
			if held:
				last = held
				grab = held.position - _ground(e.position)
		elif held:
			_save(held); held = null
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseMotion and held:
		var g := _ground(e.position) + grab
		held.position = Vector3(g.x, held.position.y, g.z)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and is_instance_valid(last):
		var yaw: float = float(last.get_meta("drag_yaw", 0.0))
		if e.keycode == KEY_J: yaw -= 2.0
		elif e.keycode == KEY_K: yaw += 2.0
		elif e.keycode == KEY_H:
			yaw = 0.0
			last.position = last.get_meta("drag_home")
		else: return
		last.set_meta("drag_yaw", yaw)
		var off: Vector3 = last.position - (last.get_meta("drag_home") as Vector3)
		_apply(last, [off.x, off.z, yaw])
		_save(last)
		get_viewport().set_input_as_handled()

## Where the mouse ray meets the ground.
func _ground(mp: Vector2) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	var o := cam.project_ray_origin(mp); var n := cam.project_ray_normal(mp)
	if absf(n.y) < 0.0001: return o
	return o + n * (-o.y / n.y)

## The draggable sprite under the mouse: its picture's outline on screen holds the point; nearest the camera wins.
func _pick(mp: Vector2) -> Sprite3D:
	var cam := get_viewport().get_camera_3d()
	var best: Sprite3D = null; var best_d := INF
	for n in get_tree().get_nodes_in_group("draggable"):
		var sp := n as Sprite3D
		if sp == null or not sp.is_visible_in_tree(): continue
		var bb := sp.get_aabb()
		var r := Rect2(); var first := true
		for i in 8:
			var wp := sp.global_transform * bb.get_endpoint(i)
			if cam.is_position_behind(wp): first = true; break
			var spp := cam.unproject_position(wp)
			if first: r = Rect2(spp, Vector2.ZERO); first = false
			else: r = r.expand(spp)
		if r.size == Vector2.ZERO or not r.has_point(mp): continue
		var d := cam.global_position.distance_to(sp.global_position)
		if d < best_d: best_d = d; best = sp
	return best
