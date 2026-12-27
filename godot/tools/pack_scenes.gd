## godot --headless -s tools/pack_scenes.gd     writes build/web/scene_<name>.pck for every pack in ScenePacks.HOLDS
extends SceneTree
func _initialize() -> void:
	var sizes := {}
	var holds: Dictionary = load("res://scripts/core/scene_packs.gd").HOLDS
	for pack in holds:
		var p := PCKPacker.new()
		var out := "res://build/web/scene_%s.pck" % pack
		p.pck_start(ProjectSettings.globalize_path(out))
		var n := 0
		for folder in holds[pack]: n += _add(p, "res://sprites/Scenes/" + folder, folder)
		p.flush()
		sizes[pack] = FileAccess.get_file_as_bytes(out).size()
		print("%s: %d files, %.1f MB" % [out.get_file(), n, FileAccess.get_file_as_bytes(out).size() / 1e6])
	_sound()
	var f := FileAccess.open("res://data/build.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"v": Time.get_datetime_string_from_system().replace(":", "").replace("-", ""), "sizes": sizes}))
	f.close()
	quit()

## The sound that stays out of index.pck; the same list is in exclude_filter of export_presets.cfg.
func _sound() -> void:
	var p := PCKPacker.new()
	var out := "res://build/web/scene_sound.pck"
	p.pck_start(ProjectSettings.globalize_path(out))
	var files := []
	for f in DirAccess.get_files_at("res://audio"):
		if f.ends_with(".import") and (f.begins_with("music_") or f.begins_with("amb_")) and f != "music_doina.ogg.import": files.append("res://audio/" + f)
	for f in DirAccess.get_files_at("res://audio/voice"):
		if f.ends_with(".import"): files.append("res://audio/voice/" + f)
	for path: String in files:
		p.add_file(path, ProjectSettings.globalize_path(path))
		var c := ConfigFile.new(); c.load(path)
		var made: String = c.get_value("remap", "path", "")
		p.add_file(made, ProjectSettings.globalize_path(made))
	p.flush()
	print("scene_sound.pck: %d files, %.1f MB" % [files.size(), FileAccess.get_file_as_bytes(out).size() / 1e6])

func _add(p: PCKPacker, dir: String, whole: String) -> int:
	var n := 0
	if FileAccess.file_exists(dir + "/.gdignore"): return 0
	for d in DirAccess.get_directories_at(dir): n += _add(p, dir + "/" + d, whole)
	for f in DirAccess.get_files_at(dir):
		var path := dir + "/" + f
		if f == whole + ".png.import": continue   # the whole picture is only for the engravings
		if f.ends_with(".import"):
			p.add_file(path, ProjectSettings.globalize_path(path)); n += 1
			var c := ConfigFile.new(); c.load(path)
			var made: String = c.get_value("remap", "path", "")
			if made != "": p.add_file(made, ProjectSettings.globalize_path(made)); n += 1
		elif f.ends_with(".json"): p.add_file(path, ProjectSettings.globalize_path(path)); n += 1
	return n
