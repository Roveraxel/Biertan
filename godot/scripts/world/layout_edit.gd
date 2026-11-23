## The hand layout a player makes with the in-game editor (F4): one JSON file per level,
## res://levels/layout/<id>.json. On every load the generator still runs, then these edits are applied on top:
## things moved, things removed, houses / walls / fences / props added, and the road network if it was edited.
## In the browser the layout also lives in localStorage (key biertan_layout_<id>) until it is exported.
## {"moved": {lk: [x, y, angle]}, "removed": [lk], "blocks": [{lk, style, sprite, x, y, w, d, tall, angle}],
##  "props": [{lk, sprite, x, y, flip}], "roads": [{pts: [[x, y]], width, cobble}]}
class_name LayoutEdit
extends RefCounted

const DIR := "res://levels/layout/"

static func path(id: String) -> String: return DIR + id + ".json"
static func key(id: String) -> String: return "biertan_layout_" + id

static func load_data(id: String) -> Dictionary:
	if OS.has_feature("web"):
		var s = JavaScriptBridge.eval("localStorage.getItem('%s')" % key(id))
		if s is String and s != "":
			var j = JSON.parse_string(s)
			if j is Dictionary: return j
	if FileAccess.file_exists(path(id)):
		var j = JSON.parse_string(FileAccess.get_file_as_string(path(id)))
		if j is Dictionary: return j
	return {}

## Save: the project file when running from the Godot editor, browser storage on the web.
static func save_data(id: String, data: Dictionary) -> String:
	var txt := JSON.stringify(data, "\t")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("localStorage.setItem('%s', %s)" % [key(id), JSON.stringify(txt)])
		return "Saved in this browser. Use Export to get the file."
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var f := FileAccess.open(path(id), FileAccess.WRITE)
	if f == null: return "Could not write " + path(id)
	f.store_string(txt)
	return "Saved " + path(id)

static func export_file(id: String, data: Dictionary) -> void:
	var txt := JSON.stringify(data, "\t")
	if OS.has_feature("web"): JavaScriptBridge.download_buffer(txt.to_utf8_buffer(), id + ".json", "application/json")
	else: save_data(id, data)

static func reset(id: String) -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("localStorage.removeItem('%s')" % key(id))
	if FileAccess.file_exists(path(id)) and not OS.has_feature("web"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path(id)))

static func v2(a) -> Vector2: return Vector2(float(a[0]), float(a[1]))

## A block the editor adds. c is where the block stands (the same point the generator uses).
static func new_block(lk: String, style: String, sprite: String, c: Vector2, sz: Vector2, h: float, angle: float) -> Dictionary:
	return {"c": c, "size": sz, "h": h, "style": style, "angle": angle, "solid": true, "lk": lk, "sprite": sprite, "manual": true, "user": true}

static func add_block(L: Level, b: Dictionary) -> void:
	L.blocks.append(b)
	LayoutScene._reshape(L, b)

## Apply the saved layout to a level, before WorldBuilder draws it (LayoutScene.stamp has already keyed everything).
static func apply(L: Level) -> void:
	var d := load_data(L.id)
	if d.is_empty(): return
	var by := {}
	for b in L.blocks: by[b.lk] = b
	var dk := {}
	for x in L.decors:
		if is_instance_valid(x): dk[x.get_meta("lk", "")] = x
	for lk in d.get("removed", []):
		if by.has(lk): L.remove_block(by[lk])
		elif dk.has(lk): L.remove_decor(dk[lk])
	var moved: Dictionary = d.get("moved", {})
	for lk in moved:
		var v: Array = moved[lk]
		if by.has(lk) and by[lk] in L.blocks:
			var b: Dictionary = by[lk]
			b.c = v2(v); b.manual = true
			if v.size() > 3 and String(v[3]) != "": b.sprite = String(v[3])
			if v.size() > 2: b.angle = float(v[2])
			LayoutScene._reshape(L, b)
		elif dk.has(lk) and is_instance_valid(dk[lk]): dk[lk].pos = v2(v)
	for a in d.get("blocks", []):
		var b := new_block(a.lk, a.style, a.get("sprite", ""), Vector2(a.x, a.y), Vector2(a.w, a.d), float(a.get("tall", 40.0)), float(a.get("angle", 0.0)))
		add_block(L, b)
	for a in d.get("props", []):
		var p := L.add_decor(Vector2(a.x, a.y), a.sprite, float(a.get("radius", 0.0)), bool(a.get("flip", false)))
		p.set_meta("lk", a.lk); p.set_meta("user", true)
	if d.has("roads"):
		var roads: Array[Dictionary] = []
		for r in d.roads:
			var pts := []
			for q in r.pts: pts.append(v2(q))
			if pts.size() >= 2: roads.append({"pts": pts, "width": float(r.width), "cobble": bool(r.cobble)})
		L.roads = roads
