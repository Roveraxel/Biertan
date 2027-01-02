# xvfb-run Godot --rendering-driver opengl3 --fixed-fps 30 -s tools/fight_shots.gd -- --fight OUTDIR moment,moment...
# the night plays itself unseen and is drawn only at the moments asked for: "2:tell:0.3" = second foe to draw back a blow, 0.3 s into it; or a plain time in seconds
extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var want := Array(a[2].split(",")); var close := a.size() > 3
	change_scene_to_file("res://main.tscn"); await process_frame; await process_frame; RenderingServer.render_loop_enabled = false; await process_frame
	var s := current_scene; var b: Battle = s.battle; seed(7); var t := 0.0; var seen := {}; var last := {}; var acts := {}; var la := ""; var wave_t := {}
	while t < 200.0 and not want.is_empty():
		await process_frame; t += 1.0 / 30.0; var now := []
		if b.man.act != la: la = b.man.act; acts[la] = acts.get(la, 0) + 1
		now.append(["man" + str(acts.get(la, 0)), la, b.man.act_t])
		if not wave_t.has(b.wave): wave_t[b.wave] = t
		now.append(["w" + str(b.wave), "", t - wave_t[b.wave]])
		for f: Foe in b.get_children().filter(func(c): return c is Foe):
			if last.get(f, "") != f.state: last[f] = f.state; var k: String = ("lord" if f.lord else "foe") + f.state; seen[k] = seen.get(k, 0) + 1; f.set_meta("n", seen[k])
			now.append([("lord" if f.lord else "foe") + str(f.get_meta("n", 0)), f.state, f.t])
		for w: String in want.duplicate():
			var p := w.split(":"); var hit := false
			for q in now: if q[0] == p[0] and q[1] == p[1] and q[2] >= float(p[2]): hit = true
			if not hit: continue
			want.erase(w)
			if p.size() > 3: b.man._dist = float(p[3]); b.man.yaw += deg_to_rad(float(p[4])); for i in 12: b.man._camera(0.1)
			RenderingServer.render_loop_enabled = true; await process_frame; await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image(); im.save_png(a[1] + "/" + w.replace(":", "_") + ".png"); print("shot ", w, " at ", snappedf(t, 0.1)); RenderingServer.render_loop_enabled = false
			if p.size() > 3: b.man._dist = 3.1; b.man.yaw -= deg_to_rad(float(p[4]))
	print("missed ", want); quit()
