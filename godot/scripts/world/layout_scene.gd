## Hand-arranged towns. A level's generated layout can be baked once into res://levels/layout/<id>.scn, a plain
## Godot scene of markers you drag about in the editor: Houses (every building), Props (decor) and Roads (a marker
## per road point). On every load the generator still runs, then the scene's positions overrule it: moved things
## move, deleted ones go, duplicated ones are added. "Reference" holds the walls and ground, locked, to arrange
## against. Re-bake (it keeps your edits): godot --headless --path godot -- --bake-layout=sighisoara
class_name LayoutScene
extends RefCounted

const DIR := "res://levels/layout/"
const FIXED := ["hidden", "wall", "stone", "rock", "ruin", "pew", "vine", "model", "cellartower", "cellarhatch"]   # not draggable buildings
const S := Fx.S

static func path(id: String) -> String: return DIR + id + ".scn"

static func _w(p: Vector2) -> Vector3: return Vector3(p.x * S, 0.0, p.y * S)
static func _m(v: Vector3) -> Vector2: return Vector2(v.x / S, v.z / S)

## Give every generated building and prop a key from where the generator put it, before anything moves.
static func stamp(L: Level) -> void:
	for b in L.blocks:
		if not b.has("lk"): b.lk = "%s_%d_%d" % [b.style, roundi(b.c.x), roundi(b.c.y)]
	for d in L.decors:
		if is_instance_valid(d) and not d.has_meta("lk"): d.set_meta("lk", "%s_%d_%d" % [d.sprite_name, roundi(d.pos.x), roundi(d.pos.y)])

## Apply the hand layout (if there is one) to the level's data, before WorldBuilder draws it.
static func apply(L: Level) -> void:
	stamp(L)
	if not ResourceLoader.exists(path(L.id)): return
	var scene := load(path(L.id)) as PackedScene
	if scene == null: return
	var root := scene.instantiate()
	# buildings
	var by_key := {}
	for b in L.blocks:
		if not b.style in FIXED: by_key[b.lk] = b
	var used := {}
	var hs := root.get_node_or_null("Houses")
	for mk in (hs.get_children() if hs else []):
		if not mk is Node3D or not mk.has_meta("lk"): continue
		var lk: String = mk.get_meta("lk")
		var b: Dictionary
		if by_key.has(lk) and not used.has(lk):
			b = by_key[lk]; used[lk] = true
		elif mk.has_meta("block") and not str((mk.get_meta("block") as Dictionary).get("style", "")) in ["cellartower", "cellarhatch"]:   # the cellar is placed by code, never from an old bake
			b = (mk.get_meta("block") as Dictionary).duplicate(true)
			b.lk = lk + "+%d" % L.blocks.size()
			L.blocks.append(b)
		else: continue
		b.c = _m(mk.position)
		b.layout_yaw = mk.rotation.y
		_reshape(L, b)
	for lk in by_key:
		if not used.has(lk): L.remove_block(by_key[lk])
	# props
	var dk := {}
	for d in L.decors:
		if is_instance_valid(d): dk[d.get_meta("lk", "")] = d
	var dused := {}
	var ps := root.get_node_or_null("Props")
	for mk in (ps.get_children() if ps else []):
		if not mk is Node3D or not mk.has_meta("lk"): continue
		var lk: String = mk.get_meta("lk")
		if dk.has(lk) and not dused.has(lk):
			dk[lk].pos = _m(mk.position); dused[lk] = true
		else:
			var d := L.add_decor(_m(mk.position), mk.get_meta("sprite", "crate"), mk.get_meta("radius", 0.0), mk.get_meta("flip", false))
			d.set_meta("lk", lk + "+%d" % L.decors.size())
	for lk in dk:
		if not dused.has(lk) and lk != "":
			var d: Decor = dk[lk]
			L.decors.erase(d); d.queue_free()
	# roads
	var rs := root.get_node_or_null("Roads")
	if rs:
		var roads: Array[Dictionary] = []
		for r in rs.get_children():
			var pts := []
			for p in r.get_children():
				if p is Marker3D: pts.append(_m(p.position + r.position))
			if pts.size() >= 2: roads.append({"pts": pts, "width": float(r.get_meta("width", 110.0)), "cobble": bool(r.get_meta("cobble", true))})
		L.roads = roads
	root.free()

## A moved building: its solid box follows it.
static func _reshape(L: Level, b: Dictionary) -> void:
	if b.has("shape") and is_instance_valid(b.shape): b.shape.queue_free()
	b.erase("shape")
	if b.get("solid", true):
		var r := deg_to_rad(float(b.angle))
		var up := Vector2(-sin(r), -cos(r))
		b.shape = L.solid_box(b.c + up * b.size.y / 2.0, b.size, b.angle)

## Write the level as it stands (generated, with any layout already applied) to the layout scene.
static func bake(L: Level) -> void:
	var out := Node3D.new(); out.name = "Layout_" + L.id
	var world: Node3D = L.get_node_or_null("World")
	var houses := Node3D.new(); houses.name = "Houses"; out.add_child(houses)
	var props := Node3D.new(); props.name = "Props"; out.add_child(props)
	var roads := Node3D.new(); roads.name = "Roads"; out.add_child(roads)
	var ref := Node3D.new(); ref.name = "Reference"; out.add_child(ref)
	ref.set_meta("_edit_lock_", true)
	var tagged := {}
	for n in (world.get_children() if world else []) + L.get_children():
		if n.has_meta("lk_block"): tagged[n] = n.get_meta("lk_block")
	for i in L.blocks.size():
		var b: Dictionary = L.blocks[i]
		if b.style in FIXED: continue
		var mk := Node3D.new(); mk.name = "%s_%d" % [b.style, i]
		mk.position = _w(b.c)
		mk.set_meta("lk", b.lk)
		mk.set_meta("block", _plain(b))
		mk.set_meta("_edit_group_", true)
		houses.add_child(mk)
		for n in tagged:
			if tagged[n] == i: _copy_into(n, mk)
	for d in L.decors:
		if not is_instance_valid(d) or d.sprite == null: continue
		var mk := Node3D.new(); mk.name = "%s_%d" % [d.sprite_name, props.get_child_count()]
		mk.position = _w(d.pos)
		mk.set_meta("lk", d.get_meta("lk", ""))
		mk.set_meta("sprite", d.sprite_name); mk.set_meta("radius", d.radius); mk.set_meta("flip", d.sprite.flip_h)
		mk.set_meta("_edit_group_", true)
		props.add_child(mk)
		_copy_into(d.sprite, mk)
	for i in L.roads.size():
		var r: Dictionary = L.roads[i]
		var rn := LayoutRoad.new(); rn.name = "Road_%d" % i
		rn.width = float(r.width); rn.cobble = bool(r.cobble)
		rn.set_meta("width", float(r.width)); rn.set_meta("cobble", bool(r.cobble))
		roads.add_child(rn)
		for k in r.pts.size():
			var p := Marker3D.new(); p.name = "P%d" % k
			p.position = _w(r.pts[k]); p.gizmo_extents = 0.6
			rn.add_child(p)
	for n in (world.get_children() if world else []):
		if tagged.has(n) or not (n is MeshInstance3D or n is Sprite3D): continue
		if String(n.name).begins_with("Cobbles") or String(n.name).begins_with("Road") or String(n.name).begins_with("Wilds"): continue
		_copy_into(n, ref)
	_own(out, out)
	var ps := PackedScene.new()
	ps.pack(out)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var err := ResourceSaver.save(ps, path(L.id))
	print("LayoutScene: baked ", path(L.id), " err ", err, " houses ", houses.get_child_count(), " props ", props.get_child_count(), " roads ", roads.get_child_count())
	out.free()

static func _copy_into(n: Node, parent: Node3D) -> void:
	var c := n.duplicate()
	c.scene_file_path = ""
	for g in c.get_groups(): c.remove_from_group(g)
	if c is Node3D: (c as Node3D).transform = Transform3D(Basis(), -parent.position) * (n as Node3D).global_transform   # markers only ever move, never turn, at bake
	parent.add_child(c)

static func _own(n: Node, owner: Node) -> void:
	for c in n.get_children():
		c.owner = owner
		_own(c, owner)

static func _plain(b: Dictionary) -> Dictionary:
	var o := {}
	for k in b:
		var t := typeof(b[k])
		if t in [TYPE_OBJECT, TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID]: continue
		o[k] = b[k]
	return o
