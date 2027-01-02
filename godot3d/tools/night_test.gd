# Godot --headless --fixed-fps 30 -s tools/night_test.gd      begins at the tree, lets him die once, then wins and looks whether the day came back
extends SceneTree
func wait(s: float) -> void: for i in int(s * 30): await process_frame
func _init() -> void:
	change_scene_to_file("res://main.tscn"); await process_frame; await process_frame
	var c := current_scene; var b: Battle = c.battle; c._testing = true; await wait(1.0); print("day people ", c.folk.size())
	c.man.global_position = Battle.BENCH + Vector3(0, 0.1, 1.5); await wait(0.5); print("at the tree: ", c.hud.key); b.begin(); await wait(8.0)
	print("night: wave ", b.wave, " foes ", b.foes.size(), " people ", c.folk.size(), " black ", c.hud.black, " sword ", c.man.armed)
	for i in 60: c.man.safe = 0.0; c.man.wound(30.0, c.man.global_position + Vector3(1, 0, 0)); await wait(0.1)
	await wait(12.0); print("after his death: hp ", c.man.hp, " wave ", b.wave, " foes ", b.foes.size(), " act '", c.man.act, "' black ", snappedf(c.hud.black, 0.01), " time ", Engine.time_scale)
	while not b.won:
		await wait(0.5)
		for f: Foe in b.foes.duplicate(): f.pinned = 2.0; f.wound(99.0, c.man.global_position, true)
	await wait(14.0); print("day again: people ", c.folk.size(), " life bar ", c.hud.life, " armed ", c.man.armed, " on ", b.on, " black ", snappedf(c.hud.black, 0.01), " time ", Engine.time_scale); quit()
