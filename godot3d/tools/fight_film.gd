# xvfb-run Godot --rendering-driver opengl3 --write-movie out.avi --fixed-fps 24 -s tools/fight_film.gd -- --fight       films the night; draws only the parts worth seeing
extends SceneTree
func _init() -> void:
	seed(11); change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; await process_frame
	var c := current_scene; c.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; c.sun.directional_shadow_max_distance = 24.0; root.mesh_lod_threshold = 5.0
	for m in c.find_children("*", "MultiMeshInstance3D", true, false): m.visible = m.multimesh.instance_count < 1500; m.cast_shadow = 0
	for m in c.get_children(): if m is MeshInstance3D and m.position.length() > 1.0: m.cast_shadow = 0; m.visible = m.position.length() < 34.0
	var b: Battle = current_scene.battle; var n := 0; var t := 0.0; var on := true; var part := 0; var after := -1.0; var start := n; var drawn := 0; var mark := -1.0; var t0 := Time.get_ticks_msec()
	while t < 150.0:
		await process_frame; n += 1; t += 1.0 / 20.0
		for f: OmniLight3D in b.fires: f.shadow_enabled = false
		var k: bool = b.lord != null and is_instance_valid(b.lord)
		if k and b.lord.state == "fade" and mark < 0.0: mark = t
		var want: bool = (t > 2.8 and t < 11.4) or (mark > 0.0 and t - mark < 5.5)
		if mark > 0.0 and t - mark > 5.6: break
		if want != on:
			if on: print("CUT %d %d" % [start, n])
			else: start = n
			on = want; RenderingServer.render_loop_enabled = on
		if on: drawn += 1; if drawn % 48 == 0: print("drawn ", drawn, " t ", snappedf(t, 0.1), " s/frame ", snappedf((Time.get_ticks_msec() - t0) / 1000.0 / drawn, 0.01), " ", b.log_.back() if b.log_ else "")
		if b.won: part += 1; if part > 70: break
		if b.log_.has("he fell"): print("FELL"); break
	print("CUT %d %d" % [start, n]); print("END ", b.log_.count("blow"), " won ", b.won); quit()
