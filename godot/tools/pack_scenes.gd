## godot --headless -s tools/pack_scenes.gd     writes build/web/scene_<name>.pck for every pack in ScenePacks.HOLDS
extends SceneTree
func _initialize() -> void:
	var holds: Dictionary = load("res://scripts/core/scene_packs.gd").HOLDS
	for pack in holds:
		var p := PCKPacker.new()
		var out := "res://build/web/scene_%s.pck" % pack
		p.pck_start(ProjectSettings.globalize_path(out))
		var n := 0
		for folder in holds[pack]: n += _add(p, "res://sprites/Scenes/" + folder, folder)
		p.flush()
		print("%s: %d files, %.1f MB" % [out.get_file(), n, FileAccess.get_file_as_bytes(out).size() / 1e6])
	quit()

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
