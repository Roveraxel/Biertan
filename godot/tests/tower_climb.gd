## Climbs the church tower with barrels coming down: does he get to the top, how often is he knocked back, does the bell ring.
## Godot --headless --fixed-fps 60 -s tests/tower_climb.gd
extends "res://tests/fight.gd"
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader")
	await process_frame
	G.state = G.State.PLAY
	for f in ["ml_arrive", "ml_pantsless", "ml_job"]: G.side_add(f)
	G.instant = true; Loader.enter("belltower"); G.instant = false
	for i in 60: await physics_frame
	var L = G.level; var falls := 0; var was := 0.0; var seen := 0
	for i in 60 * 240:
		await physics_frame
		if G.state == G.State.DIALOGUE: G.advance_dialogue(); continue
		if L.at_top: break
		if L.fall > 0.0 and was <= 0.0: falls += 1
		was = L.fall; seen = maxi(seen, L.barrels.size())
		Input.action_press("move_up")
		var near := false
		for b in L.barrels: if b[1] > L.climbed and b[1] - L.climbed < 80.0: near = true
		Input.action_release("dodge")
		if near and G.player.dodge_cd <= 0.0 and i % 2 == 0: Input.action_press("dodge")
		if i % 900 == 0: print(i / 60, "s climbed ", int(L.climbed), " of ", int(L.mile[-1]), " Vlad ", int(L.ahead))
	print("TOP ", L.at_top, " knocked back ", falls, " barrels at once ", seen)
	quit()
