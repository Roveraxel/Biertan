## godot --headless -s tools/pack_scenes.gd     writes build/web/scene_<name>.pck for every pack in ScenePacks.HOLDS
extends SceneTree
func _initialize() -> void:
	var sizes := _sizes
	var holds: Array = load("res://scripts/core/scene_packs.gd").HOLDS
	for pack: String in holds:
		var p := PCKPacker.new()
		var out := "res://build/web/scene_%s.pck" % pack
		p.pck_start(ProjectSettings.globalize_path(out))
		var n := 0
		n += _add(p, "res://sprites/Scenes/" + pack, pack)
		var pieces := "res://.godot/webp/sprites/Scenes/%s/pieces/" % pack   # the big picture, cut small
		for f in DirAccess.get_files_at(pieces):
			p.add_file("res://sprites/Scenes/%s/pieces/%s" % [pack, f], ProjectSettings.globalize_path(pieces + f)); n += 1
		p.flush()
		sizes[out.get_file()] = FileAccess.get_file_as_bytes(out).size()
		print("%s: %d files, %.1f MB" % [out.get_file(), n, FileAccess.get_file_as_bytes(out).size() / 1e6])
	_book()
	var f := FileAccess.open("res://data/build.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"v": Time.get_datetime_string_from_system().replace(":", "").replace("-", ""), "sizes": sizes, "sound": _sound()}))
	f.close()
	quit()

## The long recordings, played by the page itself (Tape): the names, for build.json. tools/export_web.sh lays the files in
## build/web/sound; the same list is in exclude_filter of export_presets.cfg.
func _sound() -> Array:
	var names := []
	for f in DirAccess.get_files_at("res://audio"):
		if f.ends_with(".import") and (f.begins_with("music_") or f.begins_with("amb_")): names.append(f.get_slice(".", 0))
	for f in DirAccess.get_files_at("res://audio/voice"):
		if f.ends_with(".import"): names.append("voice/" + f.get_slice(".", 0))
	return names

## The drawings that stay out of index.pck: the map, the loading screens, the bestiary, the old photographs.
func _book() -> void:
	var p := PCKPacker.new()
	var out := "res://build/web/scene_book.pck"
	p.pck_start(ProjectSettings.globalize_path(out))
	for dir: String in ["res://sprites/UI/print", "res://photos"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".import") and (dir.ends_with("photos") or f.get_slice("_", 0) in ["fig", "place", "view"]) and f != "title_biertan.jpg.import": _made(p, dir + "/" + f)
	p.flush()
	_sizes[out.get_file()] = FileAccess.get_file_as_bytes(out).size()
	print("scene_book.pck: %.1f MB" % (FileAccess.get_file_as_bytes(out).size() / 1e6))

func _made(p: PCKPacker, path: String) -> void:
	p.add_file(path, ProjectSettings.globalize_path(path))
	var c := ConfigFile.new(); c.load(path)
	var made: String = c.get_value("remap", "path", "")
	if made != "": p.add_file(made, ProjectSettings.globalize_path(made))

var _sizes := {}

func _add(p: PCKPacker, dir: String, whole: String) -> int:
	var n := 0
	if FileAccess.file_exists(dir + "/.gdignore"): return 0
	for d in DirAccess.get_directories_at(dir):
		if d == "tiles": continue   # they travel as pieces
		n += _add(p, dir + "/" + d, whole)
	for f in DirAccess.get_files_at(dir):
		var path := dir + "/" + f
		if f == whole + ".png.import": continue   # the whole picture is only for the engravings
		if f.ends_with(".import"):
			var lean := path.trim_prefix("res://").trim_suffix(".import").get_basename() + ".webp"   # made by tools/scene_webp.py.txt
			var at := ProjectSettings.globalize_path("res://.godot/webp/%s" % lean)
			if FileAccess.file_exists(at): p.add_file("res://" + lean, at)
			else: _made(p, path)
			n += 1
		elif f.ends_with(".json"): p.add_file(path, ProjectSettings.globalize_path(path)); n += 1
	return n
