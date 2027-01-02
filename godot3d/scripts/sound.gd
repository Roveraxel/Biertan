## One of several takes of a sound, from a place in the town.
class_name Sound
static var _c := {}
static func at(n: Node3D, name: String, db := 0.0, pitch := 1.0) -> void:
	if not _c.has(name):
		_c[name] = []
		for s: String in ["", "_2", "_3", "_4"]: if ResourceLoader.exists("res://assets/audio/%s%s.ogg" % [name, s]): _c[name].append(load("res://assets/audio/%s%s.ogg" % [name, s]))
	var p := AudioStreamPlayer3D.new(); p.stream = _c[name].pick_random(); p.volume_db = db; p.pitch_scale = pitch * randf_range(0.94, 1.06); p.unit_size = 9.0; n.add_child(p); p.finished.connect(p.queue_free); p.play()
