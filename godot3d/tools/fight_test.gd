# Godot --headless --fixed-fps 30 -s tools/fight_test.gd -- --fight      the night plays itself; prints what happened
extends SceneTree
func _init() -> void:
	change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; await process_frame
	var b: Battle = current_scene.battle; var n := 0; var t := 0.0
	while t < 300.0:
		await process_frame; t += 1.0 / 30.0
		while n < b.log_.size(): print("%5.1f  %s   hp %d foes %d" % [t, b.log_[n], b.man.hp, b.foes.size()]); n += 1
		if b.won or b.log_.count("he fell") > 2: break
	print("WON" if b.won else "NOT WON", " at ", t, " man ", b.man.global_position); quit()
