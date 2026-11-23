## The in-game layout editor (F4): pull the camera back and arrange the village like a strategy game.
## Click to select, drag to move, Q / E to turn, Del to remove, Ctrl+Z to undo. The palette on the left adds
## houses, walls, fences, props and roads. Edits are saved per level by LayoutEdit (levels/layout/<id>.json).
class_name LayoutEditor
extends CanvasLayer

const S := Fx.S
const SNAP := 20.0
const HOUSES := {
	"Saxon house": ["h_saxon", Vector2(250, 170), 44.0], "Saxon house 2": ["h_v1", Vector2(250, 170), 44.0],
	"Saxon house 3": ["h_v2", Vector2(250, 170), 44.0], "Saxon house 4": ["h_v3", Vector2(250, 170), 44.0],
	"Saxon house 5": ["h_v5", Vector2(300, 190), 48.0], "Saxon house 6": ["h_v6", Vector2(250, 170), 44.0],
	"Big farmhouse": ["h_big", Vector2(320, 200), 52.0],
	"Prispă house (white)": ["h_ro", Vector2(340, 190), 44.0], "Prispă house (ochre)": ["h_ro3", Vector2(340, 190), 44.0],
	"Prispă house (blue)": ["h_ro2", Vector2(340, 190), 44.0],
}
const WALLS := {
	"Stone wall piece": ["wall", Vector2(110, 26), 22.0],
}
## Props that are painted as a line with the brush: [sprite, collision radius, spacing along the stroke] (px)
const FENCE_PROPS := {"Wattle fence": ["wattle_fence", 26.0, 56.0], "Iron railing": ["iron_railing", 24.0, 64.0], "Planks": ["planks", 0.0, 70.0], "Hitching post": ["hitching_post", 14.0, 90.0], "Boulder": ["forest_boulder", 40.0, 90.0]}

var active := false
var L: Level
var data := {}
var tool := "select"          # select | place | road
var place_kind := ""          # house | wall | prop
var place_item := ""
var sel := {}                 # {"kind": "block"|"decor"|"road", "ref": ..., "i": point index}
var hover := {}
var drag := {}
var snap_on := true
var cmode := false             # collision view and editing
var stroke := {}               # a brush stroke in progress: {pieces, last, spacing, blocks}
var cbox_from := Vector2.ZERO
var cbox_on := false
var road_brush := false
var road_cobble := false
var road_pts: Array = []
var undo_stack: Array[Callable] = []
var dirty := false
var uid := 0
var focus: Node3D
var _msg := ""
var _msg_t := 0.0
var _road_redraw_t := 0.0

var overlay: Control
var top: PanelContainer
var left: PanelContainer
var cat: OptionButton
var search: LineEdit
var list: ItemList
var help: Label
var _entries: Array = []

func _init() -> void:
	layer = 30
	visible = false
	name = "LayoutEditor"

func _ready() -> void:
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.draw.connect(_paint)
	add_child(overlay)
	top = PanelContainer.new()
	top.position = Vector2(8, 8)
	add_child(top)
	var hb := HBoxContainer.new()
	top.add_child(hb)
	for b in [["Select", "select"], ["Undo", "undo"], ["Save", "save"], ["Export file", "export"], ["Reset layout", "reset"], ["Snap", "snap"], ["Collision  V", "cmode"], ["Add box", "cbox"], ["Exit  F4", "exit"]]:
		var btn := Button.new(); btn.text = b[0]; btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_button.bind(b[1]))
		hb.add_child(btn)
	left = PanelContainer.new()
	left.position = Vector2(8, 52)
	left.custom_minimum_size = Vector2(250, 0)
	add_child(left)
	var vb := VBoxContainer.new()
	left.add_child(vb)
	cat = OptionButton.new(); cat.focus_mode = Control.FOCUS_NONE
	for n in ["Houses", "Walls and fences", "Props", "Roads"]: cat.add_item(n)
	cat.item_selected.connect(func(_i): _fill())
	vb.add_child(cat)
	search = LineEdit.new(); search.placeholder_text = "search props..."
	search.text_changed.connect(func(_t): _fill())
	vb.add_child(search)
	list = ItemList.new(); list.custom_minimum_size = Vector2(240, 380)
	list.focus_mode = Control.FOCUS_NONE
	list.item_selected.connect(_chosen)
	vb.add_child(list)
	help = Label.new()
	help.text = "Click: select  ·  drag: move\nQ / E: turn  ·  R: flip  ·  Del: remove\nCtrl+Z: undo  ·  Ctrl+S: save\nWASD: pan  ·  wheel: zoom\nRight click: cancel / finish road"
	help.add_theme_font_size_override("font_size", 12)
	vb.add_child(help)
	_fill()

func toggle() -> void:
	if active: _exit()
	else: _enter()

func _enter() -> void:
	L = G.level
	if L == null: return
	data = LayoutEdit.load_data(L.id)
	for k in ["moved"]: if not data.has(k): data[k] = {}
	if not data.has("removed"): data["removed"] = []
	if not data.has("solids_removed"): data["solids_removed"] = []
	if not data.has("solids_changed"): data["solids_changed"] = {}
	cmode = false; stroke = {}; cbox_on = false
	uid = 0
	for b in L.blocks: uid = maxi(uid, _num(b.get("lk", "")))
	active = true; visible = true; dirty = false
	undo_stack.clear(); sel = {}; drag = {}; road_pts = []
	tool = "select"; place_kind = ""
	G.state = G.State.EDIT
	focus = Node3D.new(); L.add_child(focus)
	focus.global_position = G.player.global_position
	G.cam_look = focus
	get_tree().current_scene.zoom = 2.2
	_say("Layout editor: " + L.id)

func _exit() -> void:
	_save()
	active = false; visible = false
	if dirty and is_instance_valid(L): WorldBuilder.rebuild(L)
	G.cam_look = null
	if is_instance_valid(focus): focus.queue_free()
	get_tree().current_scene.zoom = 1.0
	get_tree().current_scene.snap_camera()
	G.state = G.State.PLAY

func _num(lk: String) -> int:
	if lk.begins_with("u") and lk.length() > 1 and lk.substr(1).is_valid_int(): return lk.substr(1).to_int()
	return 0

func _say(t: String) -> void:
	_msg = t; _msg_t = 4.0

# ------------------------------------------------------------------ palette

func _fill() -> void:
	list.clear(); _entries.clear()
	var c := cat.selected
	var q := search.text.strip_edges().to_lower()
	search.visible = c == 2
	if c == 0:
		for n in HOUSES: _entries.append(["house", n, n])
	elif c == 1:
		for n in WALLS: _entries.append(["wall", n, n])
		for n in FENCE_PROPS: _entries.append(["prop", FENCE_PROPS[n][0], n])
	elif c == 2:
		var names: Array = Decor.SIZES.keys(); names.sort()
		for n in names:
			if q == "" or q in String(n): _entries.append(["prop", n, n])
	else:
		_entries = [["road", "Dirt road", "Dirt road"], ["road", "Cobbled lane", "Cobbled lane"]]
	for e in _entries: list.add_item(e[2])

func _chosen(i: int) -> void:
	var e: Array = _entries[i]
	if e[0] == "road":
		tool = "road"; place_kind = "road"; road_cobble = e[1] == "Cobbled lane"; road_pts = []
		_say("Click to lay road points. Right click or Enter finishes.")
	else:
		tool = "place"; place_kind = e[0]; place_item = e[1]
		_say("Click to place. Right click to stop.")
	sel = {}

func _button(id: String) -> void:
	match id:
		"select": tool = "select"; road_pts = []; list.deselect_all()
		"undo": _undo()
		"save": _save()
		"export": LayoutEdit.export_file(L.id, _collect()); _say("Exported " + L.id + ".json")
		"reset":
			LayoutEdit.reset(L.id); data = {"moved": {}, "removed": []}
			_say("Layout reset. Re-enter the level to see the generated one.")
		"snap": snap_on = not snap_on; _say("Snap " + ("on" if snap_on else "off"))
		"cmode": _set_cmode(not cmode)
		"cbox":
			_set_cmode(true); tool = "cbox"; _say("Drag a rectangle to make a collision box.")
		"exit": _exit()

# ------------------------------------------------------------------ saving

## The whole layout as it stands: the moved / removed bookkeeping plus everything the editor added.
func _collect() -> Dictionary:
	var d := {"v": 1, "moved": data.moved, "removed": data.removed, "blocks": [], "props": []}
	for b in L.blocks:
		if b.get("user", false):
			d.blocks.append({"lk": b.lk, "style": b.style, "sprite": b.get("sprite", ""), "x": b.c.x, "y": b.c.y, "w": b.size.x, "d": b.size.y, "tall": b.h, "angle": b.angle})
	for x in L.decors:
		if is_instance_valid(x) and x.get_meta("user", false):
			d.props.append({"lk": x.get_meta("lk"), "sprite": x.sprite_name, "x": x.pos.x, "y": x.pos.y, "flip": x.sprite.flip_h if x.sprite else false, "radius": x.radius / maxf(x.scale_k, 0.01)})
	if data.has("roads"): d["roads"] = data.roads
	d["solids_removed"] = data.solids_removed; d["solids_changed"] = data.solids_changed
	d["cboxes"] = []
	for cb in L.cboxes: d.cboxes.append({"x": cb.c.x, "y": cb.c.y, "w": cb.size.x, "d": cb.size.y, "angle": cb.angle})
	return d

func _save() -> void:
	if L == null: return
	_say(LayoutEdit.save_data(L.id, _collect()))

func _ser_roads() -> Array:
	var out := []
	for r in L.roads:
		var pts := []
		for p in r.pts: pts.append([snappedf(p.x, 0.1), snappedf(p.y, 0.1)])
		out.append({"pts": pts, "width": r.width, "cobble": r.cobble})
	return out

func _roads_copy() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r in L.roads: out.append({"pts": (r.pts as Array).duplicate(), "width": r.width, "cobble": r.cobble})
	return out

func _set_roads(rs: Array[Dictionary]) -> void:
	L.roads = rs
	data["roads"] = _ser_roads()
	_redraw_roads()
	dirty = true

func _redraw_roads() -> void:
	var w: Node = L.get_node_or_null("World")
	if w == null: return
	for c in w.get_children():
		var n := String(c.name)
		if n.begins_with("Road") or n.begins_with("Cobbles") or n.begins_with("Yards"): c.free()
	WorldBuilder.L = L; WorldBuilder.root = w
	WorldBuilder._roads()

func _push_roads_undo(before: Array[Dictionary]) -> void:
	undo_stack.append(func(): _set_roads(before))

func _undo() -> void:
	if undo_stack.is_empty(): _say("Nothing to undo"); return
	var f: Callable = undo_stack.pop_back()
	f.call()
	sel = {}
	_save_quiet()

func _save_quiet() -> void:
	LayoutEdit.save_data(L.id, _collect())

# ------------------------------------------------------------------ collision

func _set_cmode(on: bool) -> void:
	cmode = on; sel = {}; hover = {}; drag = {}
	if not on and tool == "cbox": tool = "select"
	_say("Collision view on: red shapes block the hunter. Click one to move, turn (Q/E), resize (corners), Del." if on else "Collision view off")

func _shapes() -> Array:
	var out := []
	if L.solids == null: return out
	for cs in L.solids.get_children():
		if cs is CollisionShape3D and is_instance_valid(cs): out.append(cs)
	return out

## Four corners (map) of a box shape, or an octagon for a circle.
func _shape_corners(cs: CollisionShape3D) -> Array[Vector2]:
	var st := LayoutEdit.shape_state(cs)
	var c := Vector2(st[0], st[1])
	var out: Array[Vector2] = []
	if cs.shape is CylinderShape3D:
		for i in 12: out.append(c + Vector2(cos(i * TAU / 12.0), sin(i * TAU / 12.0)) * st[2] * 0.5)
		return out
	var r := deg_to_rad(float(st[4]))
	var right := Vector2(cos(r), -sin(r)); var up := Vector2(-sin(r), -cos(r))
	var hx: Vector2 = right * st[2] / 2.0; var hy: Vector2 = up * st[3] / 2.0
	out.append_array([c - hx - hy, c + hx - hy, c + hx + hy, c - hx + hy])
	return out

func _in_shape(cs: CollisionShape3D, p: Vector2) -> bool:
	var st := LayoutEdit.shape_state(cs)
	var c := Vector2(st[0], st[1])
	if cs.shape is CylinderShape3D: return p.distance_to(c) <= st[2] * 0.5 + 6.0
	var r := deg_to_rad(float(st[4]))
	var v: Vector2 = p - c
	return absf(v.dot(Vector2(cos(r), -sin(r)))) <= st[2] / 2.0 + 4.0 and absf(v.dot(Vector2(-sin(r), -cos(r)))) <= st[3] / 2.0 + 4.0

func _pick_shape() -> Dictionary:
	var m := get_viewport().get_mouse_position()
	var mw := _mouse_world()
	if not sel.is_empty() and sel.kind == "shape" and is_instance_valid(sel.ref) and sel.ref.shape is BoxShape3D:
		var cr := _shape_corners(sel.ref)
		for i in 4:
			if _scr(cr[i]).distance_to(m) < 14.0: return {"kind": "shape_h", "ref": sel.ref, "i": i}
	var best := {}; var ba := INF
	for cs in _shapes():
		if _in_shape(cs, mw):
			var st := LayoutEdit.shape_state(cs)
			var a: float = st[2] * st[3]
			if a < ba: ba = a; best = {"kind": "shape", "ref": cs}
	return best

func _shape_set(cs: CollisionShape3D, st: Array) -> void:
	LayoutEdit.set_shape_state(cs, st)
	for cb in L.cboxes:
		if cb.cs == cs: cb.c = Vector2(st[0], st[1]); cb.size = Vector2(st[2], st[3]); cb.angle = st[4]
	var sk: String = cs.get_meta("sk", "")
	if sk != "": data.solids_changed[sk] = st.duplicate()

func _shape_undo_state(cs: CollisionShape3D) -> Callable:
	var before := LayoutEdit.shape_state(cs)
	var sk: String = cs.get_meta("sk", "")
	var had = data.solids_changed.get(sk)
	return func():
		if is_instance_valid(cs): _shape_set(cs, before)
		if sk != "":
			if had == null: data.solids_changed.erase(sk)
			else: data.solids_changed[sk] = had

func _delete_shape(cs: CollisionShape3D) -> void:
	var st := LayoutEdit.shape_state(cs)
	var sk: String = cs.get_meta("sk", "")
	var is_cbox: bool = cs.has_meta("cbox")
	var circle: bool = cs.shape is CylinderShape3D
	LayoutEdit.free_shape(L, cs)
	if sk != "": data.solids_removed.append(sk)
	undo_stack.append(func():
		if is_cbox: L.add_cbox(Vector2(st[0], st[1]), Vector2(st[2], st[3]), st[4])
		else:
			var ns: CollisionShape3D = L.solid_circle(Vector2(st[0], st[1]), st[2] * 0.5) if circle else L.solid_box(Vector2(st[0], st[1]), Vector2(st[2], st[3]), st[4])
			if sk != "": ns.set_meta("sk", sk)
		if sk != "": data.solids_removed.erase(sk))
	sel = {}; dirty = true
	_save_quiet()

# ------------------------------------------------------------------ picking

func _mouse_world() -> Vector2:
	var cam := Fx.cam
	var m := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(m); var d := cam.project_ray_normal(m)
	if absf(d.y) < 1e-4: return Vector2.ZERO
	return Fx.to2(o + d * (-o.y / d.y))

func _scr(p: Vector2) -> Vector2:
	return Fx.cam.unproject_position(Fx.to3(p))

func _snap(p: Vector2) -> Vector2:
	return p.snapped(Vector2(SNAP, SNAP)) if snap_on else p

func _over_ui() -> bool:
	var m := get_viewport().get_mouse_position()
	return top.get_global_rect().has_point(m) or left.get_global_rect().has_point(m)

## Screen rectangle of a node's drawn area.
func _node_rect(n: Node3D) -> Rect2:
	var bb := AABB()
	if n is VisualInstance3D: bb = (n as VisualInstance3D).get_aabb()
	else: return Rect2()
	var r := Rect2()
	var first := true
	for i in 8:
		var wp: Vector3 = n.global_transform * bb.get_endpoint(i)
		if Fx.cam.is_position_behind(wp): return Rect2()
		var sp := Fx.cam.unproject_position(wp)
		if first: r = Rect2(sp, Vector2.ZERO); first = false
		else: r = r.expand(sp)
	return r

func _block_nodes(b: Dictionary) -> Array:
	var out := []
	var lk: String = b.get("lk", "")
	for holder in [L.get_node_or_null("World"), L]:
		if holder == null: continue
		for c in holder.get_children():
			if c.has_meta("lk_b") and c.get_meta("lk_b") == lk: out.append(c)
	return out

func _block_corners(b: Dictionary) -> Array[Vector2]:
	var r := deg_to_rad(float(b.angle))
	var up := Vector2(-sin(r), -cos(r)); var right := Vector2(cos(r), -sin(r))
	var cen: Vector2 = b.c + up * b.size.y / 2.0
	var hx: Vector2 = right * b.size.x / 2.0; var hy: Vector2 = up * b.size.y / 2.0
	return [cen - hx - hy, cen + hx - hy, cen + hx + hy, cen - hx + hy]

func _in_block(b: Dictionary, p: Vector2) -> bool:
	var r := deg_to_rad(float(b.angle))
	var up := Vector2(-sin(r), -cos(r)); var right := Vector2(cos(r), -sin(r))
	var v: Vector2 = p - (b.c + up * b.size.y / 2.0)
	return absf(v.dot(right)) <= b.size.x / 2.0 + 20.0 and absf(v.dot(up)) <= b.size.y / 2.0 + 20.0

func _pick() -> Dictionary:
	var m := get_viewport().get_mouse_position()
	var mw := _mouse_world()
	# road points first
	var best := {}; var bd := 28.0
	for ri in L.roads.size():
		var pts: Array = L.roads[ri].pts
		for k in pts.size():
			var dd := _scr(pts[k]).distance_to(m)
			if dd < bd: bd = dd; best = {"kind": "road", "ri": ri, "i": k}
	if not best.is_empty(): return best
	# props: their drawn picture
	var bestA := INF
	for d in L.decors:
		if not is_instance_valid(d) or d.sprite == null: continue
		var r := _node_rect(d.sprite)
		r = r.grow(6.0)
		if r.has_point(m) and r.get_area() < bestA: bestA = r.get_area(); best = {"kind": "decor", "ref": d}
	if not best.is_empty(): return best
	# buildings: the picture or the footprint
	for b in L.blocks:
		if b.style in ["hidden", "model"]: continue
		var hit := _in_block(b, mw)
		var area: float = b.size.x * b.size.y * 0.001
		if not hit:
			for n in _block_nodes(b):
				if n is Sprite3D and _node_rect(n).has_point(m): hit = true; break
		if hit and area < bestA: bestA = area; best = {"kind": "block", "ref": b}
	return best

# ------------------------------------------------------------------ edits

func _shift_nodes(b: Dictionary, delta: Vector2) -> void:
	for n in _block_nodes(b):
		(n as Node3D).global_position += Fx.to3(delta)

func _is_merged(b: Dictionary) -> bool:
	return b.style in ["wall", "stone", "rock", "ruin", "pew"]

func _record_move(b_or_d, lk: String, to: Array) -> void:
	if b_or_d is Dictionary and b_or_d.get("user", false): return
	if b_or_d is Dictionary and b_or_d.style == "house" and b_or_d.has("picked"):
		if not b_or_d.has("sprite"): b_or_d["sprite"] = b_or_d.picked   # freeze the look it had before it moved
		to = to.slice(0, 3) + [b_or_d.sprite]
	if not (b_or_d is Dictionary) and b_or_d.get_meta("user", false): return
	data.moved[lk] = to

func _end_drag() -> void:
	if drag.is_empty(): return
	var d := drag; drag = {}
	if d.kind in ["shape", "shape_h"]:
		var cs: CollisionShape3D = d.ref
		if is_instance_valid(cs) and LayoutEdit.shape_state(cs) != d.state:
			var u: Callable = d.undo
			undo_stack.append(u)
			dirty = true; _save_quiet()
		return
	if d.kind == "road":
		if d.has("before"):
			_set_roads(_roads_copy())
			var before: Array[Dictionary] = d.before
			_push_roads_undo(before)
		_save_quiet(); return
	var from: Vector2 = d.from
	if d.kind == "block":
		var b: Dictionary = d.ref
		if b.c.distance_to(from) < 1.0: return
		LayoutScene._reshape(L, b); b.manual = true
		_record_move(b, b.lk, [b.c.x, b.c.y, b.angle])
		var old_mv = d.get("old_moved")
		var had_sprite: bool = d.get("had_sprite", false)
		undo_stack.append(func():
			_shift_nodes(b, from - b.c); b.c = from; LayoutScene._reshape(L, b)
			if not had_sprite: b.erase("sprite")
			if old_mv == null: data.moved.erase(b.lk)
			else: data.moved[b.lk] = old_mv
			if _is_merged(b): WorldBuilder.rebuild(L))
		if _is_merged(b): WorldBuilder.rebuild(L)
	else:
		var x: Decor = d.ref
		if x.pos.distance_to(from) < 1.0: return
		var lk: String = x.get_meta("lk", "")
		_record_move(x, lk, [x.pos.x, x.pos.y])
		var old_mv = d.get("old_moved")
		undo_stack.append(func():
			if is_instance_valid(x): x.pos = from
			if old_mv == null: data.moved.erase(lk)
			else: data.moved[lk] = old_mv)
	dirty = true
	_save_quiet()

func _new_lk() -> String:
	uid += 1
	return "u%d" % uid

func _place_at(p: Vector2) -> void:
	_stroke_begin(p)
	_stroke_end()

func _spacing() -> float:
	if place_kind == "wall": return float((WALLS[place_item] as Array)[1].x)
	if place_kind == "prop":
		for n in FENCE_PROPS:
			if FENCE_PROPS[n][0] == place_item: return FENCE_PROPS[n][2]
	return 80.0

func _brush_on() -> bool:
	if place_kind == "wall": return true
	if place_kind != "prop": return false
	for n in FENCE_PROPS:
		if FENCE_PROPS[n][0] == place_item: return true
	return Input.is_key_pressed(KEY_SHIFT)

func _stroke_begin(p: Vector2) -> void:
	p = _snap(p)
	stroke = {"pieces": [], "last": p, "spacing": _spacing(), "blocks": false, "brush": _brush_on(), "dir": Vector2.ZERO}
	_stroke_piece(p, 0.0)

## One piece of the stroke: a house or wall block, or a prop.
func _stroke_piece(p: Vector2, angle: float) -> void:
	if place_kind == "prop":
		var rad := 0.0
		for n in FENCE_PROPS:
			if FENCE_PROPS[n][0] == place_item: rad = FENCE_PROPS[n][1]
		var x := L.add_decor(p, place_item, rad, false)
		x.set_meta("lk", _new_lk()); x.set_meta("user", true)
		stroke.pieces.append(x)
		sel = {"kind": "decor", "ref": x}
	else:
		var t: Array = (HOUSES if place_kind == "house" else WALLS)[place_item]
		var style := "house" if place_kind == "house" else String(t[0])
		var sprite := String(t[0]) if place_kind == "house" else ""
		var r := deg_to_rad(angle)
		var up := Vector2(-sin(r), -cos(r))
		var b := LayoutEdit.new_block(_new_lk(), style, sprite, p - up * t[1].y / 2.0 if place_kind == "wall" else p, t[1], float(t[2]), angle)
		LayoutEdit.add_block(L, b)
		stroke.pieces.append(b); stroke.blocks = true
		sel = {"kind": "block", "ref": b}

func _stroke_move(mw: Vector2) -> void:
	if stroke.is_empty() or not stroke.brush: return
	var to := _snap(mw)
	var sp: float = stroke.spacing
	while to.distance_to(stroke.last) >= sp:
		var dir: Vector2 = (to - stroke.last).normalized()
		var nxt: Vector2 = stroke.last + dir * sp
		var ang := rad_to_deg(atan2(-dir.y, dir.x))
		if stroke.pieces.size() == 1 and place_kind == "wall":   # the first piece turns to follow the stroke
			var b0: Dictionary = stroke.pieces[0]
			var rr := deg_to_rad(ang); var up0 := Vector2(-sin(rr), -cos(rr))
			b0.c = stroke.last - up0 * b0.size.y / 2.0; b0.angle = ang; LayoutScene._reshape(L, b0)
		_stroke_piece(nxt, ang)
		stroke.last = nxt
		if stroke.pieces.size() > 400: break

func _stroke_end() -> void:
	if stroke.is_empty(): return
	var pieces: Array = stroke.pieces
	var had_blocks: bool = stroke.blocks
	stroke = {}
	if pieces.is_empty(): return
	if had_blocks: WorldBuilder.rebuild(L)
	undo_stack.append(func():
		for o in pieces:
			if o is Dictionary: L.remove_block(o)
			elif is_instance_valid(o): L.remove_decor(o)
		if had_blocks: WorldBuilder.rebuild(L))
	dirty = true
	_save_quiet()

func _delete_sel() -> void:
	if sel.is_empty(): return
	if sel.kind == "shape":
		if is_instance_valid(sel.ref): _delete_shape(sel.ref)
		return
	match sel.kind:
		"block":
			var b: Dictionary = sel.ref
			var lk: String = b.lk
			var user: bool = b.get("user", false)
			var moved_before = data.moved.get(lk)
			for n in _block_nodes(b): n.queue_free()
			L.remove_block(b)
			if not user: data.removed.append(lk)
			data.moved.erase(lk)
			if _is_merged(b): WorldBuilder.rebuild(L)
			undo_stack.append(func():
				LayoutEdit.add_block(L, b)
				if not user: data.removed.erase(lk)
				if moved_before != null: data.moved[lk] = moved_before
				WorldBuilder.rebuild(L))
		"decor":
			var x: Decor = sel.ref
			var lk: String = x.get_meta("lk", "")
			var user: bool = x.get_meta("user", false)
			var spr := x.sprite_name; var at := x.pos; var rad := x.radius / maxf(x.scale_k, 0.01); var fl: bool = x.sprite.flip_h if x.sprite else false
			var moved_before = data.moved.get(lk)
			L.remove_decor(x)
			if not user: data.removed.append(lk)
			data.moved.erase(lk)
			undo_stack.append(func():
				var y := L.add_decor(moved_before_pos(moved_before, at), spr, rad, fl)
				y.set_meta("lk", lk)
				if user: y.set_meta("user", true)
				else: data.removed.erase(lk)
				if moved_before != null: data.moved[lk] = moved_before)
		"road":
			var before := _roads_copy()
			var ri: int = sel.ri; var k: int = sel.i
			var pts: Array = L.roads[ri].pts
			if pts.size() <= 2: L.roads.remove_at(ri)
			else: pts.remove_at(k)
			_set_roads(L.roads); _push_roads_undo(before)
	sel = {}
	dirty = true
	_save_quiet()

func moved_before_pos(mv, at: Vector2) -> Vector2:
	return Vector2(mv[0], mv[1]) if mv != null else at

func _rotate_sel(deg: float) -> void:
	if not sel.is_empty() and sel.kind == "shape" and is_instance_valid(sel.ref) and sel.ref.shape is BoxShape3D:
		undo_stack.append(_shape_undo_state(sel.ref))
		var st := LayoutEdit.shape_state(sel.ref)
		st[4] = fposmod(st[4] + deg, 360.0)
		_shape_set(sel.ref, st); dirty = true; _save_quiet()
		return
	if sel.is_empty() or sel.kind != "block": return
	var b: Dictionary = sel.ref
	var from_a: float = b.angle
	var old_mv = data.moved.get(b.lk)
	var had_sprite := b.has("sprite")
	b.angle = fposmod(from_a + deg, 360.0); b.manual = true
	LayoutScene._reshape(L, b)
	_record_move(b, b.lk, [b.c.x, b.c.y, b.angle])
	undo_stack.append(func():
		b.angle = from_a; LayoutScene._reshape(L, b)
		if not had_sprite: b.erase("sprite")
		if old_mv == null: data.moved.erase(b.lk)
		else: data.moved[b.lk] = old_mv
		WorldBuilder.rebuild(L))
	WorldBuilder.rebuild(L)
	dirty = true
	_save_quiet()

func _flip_sel() -> void:
	if sel.is_empty() or sel.kind != "decor": return
	var x: Decor = sel.ref
	if x.sprite: x.sprite.flip_h = not x.sprite.flip_h
	_save_quiet()

func _finish_road() -> void:
	if road_pts.size() >= 2:
		var before := _roads_copy()
		L.roads.append({"pts": road_pts.duplicate(), "width": 130.0 if road_cobble else 110.0, "cobble": road_cobble})
		_set_roads(L.roads); _push_roads_undo(before)
		_save_quiet()
	road_pts = []

# ------------------------------------------------------------------ input

func _input(ev: InputEvent) -> void:
	if not active: return
	if ev is InputEventKey and ev.pressed:
		var typing := search.has_focus()
		if ev.keycode == KEY_ESCAPE and not typing: _exit(); get_viewport().set_input_as_handled(); return
		if typing: return
		var ctrl: bool = ev.ctrl_pressed or ev.meta_pressed
		match ev.keycode:
			KEY_DELETE, KEY_BACKSPACE, KEY_X: _delete_sel()
			KEY_Q: _rotate_sel(-15.0)
			KEY_E: _rotate_sel(15.0)
			KEY_R: _flip_sel()
			KEY_V: _set_cmode(not cmode)
			KEY_ENTER: _finish_road()
			KEY_Z: if ctrl: _undo()
			KEY_S: if ctrl: _save()
		if ev.keycode in [KEY_Q, KEY_E, KEY_R, KEY_X, KEY_Z, KEY_S, KEY_C, KEY_V]: get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton and ev.pressed:
		var z: Node = get_tree().current_scene
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and not _over_ui(): z.zoom = clampf(z.zoom * 0.9, 0.7, 4.5)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and not _over_ui(): z.zoom = clampf(z.zoom * 1.1, 0.7, 4.5)
		elif ev.button_index == MOUSE_BUTTON_RIGHT and not _over_ui():
			if tool == "road": _finish_road()
			tool = "select"; place_kind = ""; list.deselect_all(); road_pts = []; stroke = {}; cbox_on = false
			get_viewport().set_input_as_handled()
		elif ev.button_index == MOUSE_BUTTON_LEFT and not _over_ui():
			_click()
	elif ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_release()

func _click() -> void:
	var mw := _mouse_world()
	if cmode and tool == "cbox":
		cbox_from = _snap(mw); cbox_on = true
		return
	if cmode:
		var h := _pick_shape()
		sel = h
		if h.is_empty(): return
		var cs: CollisionShape3D = h.ref
		var st := LayoutEdit.shape_state(cs)
		drag = {"kind": h.kind, "ref": cs, "i": h.get("i", 0), "off": Vector2(st[0], st[1]) - mw, "state": st, "undo": _shape_undo_state(cs)}
		return
	match tool:
		"place": _stroke_begin(mw)
		"road":
			road_brush = true
			road_pts.append(_snap(mw))
		_:
			var h := _pick()
			if Input.is_key_pressed(KEY_SHIFT) and h.is_empty():
				_insert_road_point(mw)
				return
			sel = h
			if h.is_empty(): return
			match h.kind:
				"block":
					var b: Dictionary = h.ref
					drag = {"kind": "block", "ref": b, "off": b.c - mw, "from": b.c, "old_moved": data.moved.get(b.lk), "had_sprite": b.has("sprite")}
				"decor":
					var x: Decor = h.ref
					drag = {"kind": "decor", "ref": x, "off": x.pos - mw, "from": x.pos, "old_moved": data.moved.get(x.get_meta("lk", ""))}
				"road":
					drag = {"kind": "road", "ri": h.ri, "i": h.i, "before": _roads_copy()}

func _release() -> void:
	if cbox_on:
		cbox_on = false
		var to := _snap(_mouse_world())
		var r := Rect2(cbox_from, Vector2.ZERO).expand(to)
		if r.size.x >= 20.0 and r.size.y >= 20.0:
			var cb := L.add_cbox(r.get_center(), r.size, 0.0)
			undo_stack.append(func(): L.remove_cbox(cb))
			sel = {"kind": "shape", "ref": cb.cs}
			dirty = true; _save_quiet()
		return
	if not stroke.is_empty(): _stroke_end(); return
	if road_brush:
		road_brush = false
		if road_pts.size() >= 3: _finish_road()   # a dragged stroke is one road
		return
	_end_drag()

func _insert_road_point(mw: Vector2) -> void:
	var best := -1; var bi := -1; var bd := 70.0
	for ri in L.roads.size():
		var pts: Array = L.roads[ri].pts
		for k in pts.size() - 1:
			var dd := Level.dist_to_segment(mw, pts[k], pts[k + 1])
			if dd < bd: bd = dd; best = ri; bi = k
	if best < 0: return
	var before := _roads_copy()
	(L.roads[best].pts as Array).insert(bi + 1, _snap(mw))
	_set_roads(L.roads); _push_roads_undo(before)
	_save_quiet()

# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	if not active: return
	_msg_t = maxf(0.0, _msg_t - dt)
	var z: Node = get_tree().current_scene
	var mv := Vector2.ZERO
	if not search.has_focus():
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): mv.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): mv.x += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): mv.y -= 1.0
		if Input.is_key_pressed(KEY_S) and not (Input.is_key_pressed(KEY_CTRL) or Input.is_key_pressed(KEY_META)) or Input.is_key_pressed(KEY_DOWN): mv.y += 1.0
	if mv != Vector2.ZERO:
		var v: Vector2 = mv.normalized().rotated(-Fx.yaw) * 28.0 * z.zoom * Fx.S * 60.0 * dt * 8.0
		focus.global_position += Vector3(v.x, 0, v.y)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		var rel: Vector2 = Input.get_last_mouse_velocity() * dt * 0.02 * z.zoom
		var v2: Vector2 = (-rel).rotated(-Fx.yaw)
		focus.global_position += Vector3(v2.x, 0, v2.y)
	# drag
	var mw := _mouse_world()
	if not stroke.is_empty() and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): _stroke_move(mw)
	if road_brush and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not road_pts.is_empty():
		var rp: Vector2 = _snap(mw)
		if rp.distance_to(road_pts[-1]) >= 90.0: road_pts.append(rp)
	if not drag.is_empty() and drag.kind in ["shape", "shape_h"]:
		var cs: CollisionShape3D = drag.ref
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or not is_instance_valid(cs): _end_drag()
		else:
			var st: Array = LayoutEdit.shape_state(cs)
			if drag.kind == "shape":
				var nc := _snap(mw + drag.off)
				st[0] = nc.x; st[1] = nc.y
			else:   # a corner handle: the opposite corner stays where it is
				var r := deg_to_rad(float(st[4]))
				var right := Vector2(cos(r), -sin(r)); var up := Vector2(-sin(r), -cos(r))
				var ds: Array = drag.state
				var c0 := Vector2(ds[0], ds[1])
				var sx := -1.0 if (drag.i == 0 or drag.i == 3) else 1.0
				var sy := -1.0 if (drag.i == 0 or drag.i == 1) else 1.0
				var opp: Vector2 = c0 - right * sx * ds[2] / 2.0 - up * sy * ds[3] / 2.0
				var q := _snap(mw) - opp
				var w := maxf(10.0, absf(q.dot(right))); var d := maxf(10.0, absf(q.dot(up)))
				var nc2: Vector2 = opp + right * sx * w / 2.0 + up * sy * d / 2.0
				st = [nc2.x, nc2.y, w, d, ds[4]]
			_shape_set(cs, st)
	elif not drag.is_empty():
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): _end_drag()
		else:
			match drag.kind:
				"block":
					var b: Dictionary = drag.ref
					var nc := _snap(mw + drag.off)
					if nc != b.c: _shift_nodes(b, nc - b.c); b.c = nc
				"decor":
					var x: Decor = drag.ref
					if is_instance_valid(x): x.pos = _snap(mw + drag.off)
				"road":
					var pts: Array = L.roads[drag.ri].pts
					pts[drag.i] = _snap(mw)
					_road_redraw_t += dt
					if _road_redraw_t > 0.12: _road_redraw_t = 0.0; _redraw_roads()
	elif not _over_ui(): hover = {} if (cmode or tool != "select") else _pick()
	overlay.queue_redraw()

func _paint() -> void:
	if not active or Fx.cam == null: return
	var c := overlay
	var mw := _mouse_world()
	if cmode:
		for cs in _shapes():
			var cr := _shape_corners(cs)
			var pts2 := PackedVector2Array()
			for q in cr: pts2.append(_scr(q))
			var sel_this: bool = not sel.is_empty() and sel.get("ref") == cs
			var col := Color(1, 0.25, 0.2, 0.28 if not sel_this else 0.5)
			if Geometry2D.triangulate_polygon(pts2).size() >= 3: c.draw_colored_polygon(pts2, col)
			pts2.append(pts2[0])
			c.draw_polyline(pts2, Color(1, 0.35, 0.3, 0.9) if not cs.has_meta("cbox") else Color(1, 0.7, 0.2, 0.95), 1.5)
		if not sel.is_empty() and sel.kind == "shape" and is_instance_valid(sel.ref) and sel.ref.shape is BoxShape3D:
			for q in _shape_corners(sel.ref): c.draw_rect(Rect2(_scr(q) - Vector2(6, 6), Vector2(12, 12)), Color(1, 1, 1, 0.95))
		if cbox_on:
			var rr := Rect2(cbox_from, Vector2.ZERO).expand(_snap(mw))
			var cn := [rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y)]
			for i in 4: c.draw_line(_scr(cn[i]), _scr(cn[(i + 1) % 4]), Color(1, 0.8, 0.2), 2.0)
	# every road, with its points
	for r in L.roads:
		var pts: Array = r.pts
		for k in pts.size():
			var sp := _scr(pts[k])
			c.draw_circle(sp, 5.0, Color(1, 0.85, 0.3, 0.9) if r.cobble else Color(0.9, 0.7, 0.45, 0.9))
			if k + 1 < pts.size(): c.draw_line(sp, _scr(pts[k + 1]), Color(1, 0.9, 0.5, 0.35), 1.5)
	if not road_pts.is_empty():
		for k in road_pts.size():
			c.draw_circle(_scr(road_pts[k]), 6.0, Color(0.4, 1, 0.5))
			if k + 1 < road_pts.size(): c.draw_line(_scr(road_pts[k]), _scr(road_pts[k + 1]), Color(0.4, 1, 0.5), 3.0)
		c.draw_line(_scr(road_pts[-1]), _scr(_snap(mw)), Color(0.4, 1, 0.5, 0.5), 2.0)
	if hover.has("kind") and hover != sel: _outline(c, hover, Color(1, 1, 1, 0.55))
	if not sel.is_empty() and sel.kind != "shape": _outline(c, sel, Color(1, 0.8, 0.25, 1.0))
	if tool == "place" and not _over_ui():
		if place_kind == "prop":
			c.draw_circle(_scr(_snap(mw)), 8.0, Color(0.4, 1, 0.5, 0.8))
		else:
			var t: Array = (HOUSES if place_kind == "house" else WALLS)[place_item]
			var b := {"c": _snap(mw), "size": t[1], "angle": 0.0}
			_poly(c, _block_corners(b), Color(0.4, 1, 0.5, 0.9))
	var font := ThemeDB.fallback_font
	var vp := get_viewport().get_visible_rect().size
	var txt := "Tool: %s%s    %s%s" % [tool, (" - " + place_item) if tool == "place" else "", "snap on" if snap_on else "snap off", "    COLLISION VIEW" if cmode else ""]
	c.draw_string(font, Vector2(270, vp.y - 14), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.85))
	if _msg_t > 0.0: c.draw_string(font, Vector2(270, 70), _msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.9, 0.5, minf(1.0, _msg_t)))
	if not sel.is_empty() and sel.kind == "block":
		c.draw_string(font, Vector2(270, 92), "%s  (%d, %d)  %d°" % [sel.ref.get("sprite", "") if sel.ref.get("sprite", "") != "" else sel.ref.style, sel.ref.c.x, sel.ref.c.y, sel.ref.angle], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.8))

func _poly(c: Control, pts: Array[Vector2], col: Color) -> void:
	for i in pts.size(): c.draw_line(_scr(pts[i]), _scr(pts[(i + 1) % pts.size()]), col, 2.0)

func _outline(c: Control, h: Dictionary, col: Color) -> void:
	match h.kind:
		"block":
			var r := Rect2(); var any := false
			for n in _block_nodes(h.ref):
				if n is Sprite3D:
					var nr := _node_rect(n)
					if nr.size != Vector2.ZERO: r = nr if not any else r.merge(nr); any = true
			if any: c.draw_rect(r, col, false, 2.0)
			else: _poly(c, _block_corners(h.ref), col)
		"decor":
			var x: Decor = h.ref
			if is_instance_valid(x) and x.sprite: c.draw_rect(_node_rect(x.sprite), col, false, 2.0)
		"road":
			if h.ri < L.roads.size() and h.i < L.roads[h.ri].pts.size(): c.draw_arc(_scr(L.roads[h.ri].pts[h.i]), 10.0, 0.0, TAU, 20, col, 2.0)
