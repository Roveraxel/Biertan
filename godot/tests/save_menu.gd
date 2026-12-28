## Writes a journey on a leaf, goes to the title, opens it again: the place, the coins and what he knows must come back.
## Godot --headless --fixed-fps 30 -s tests/save_menu.gd
extends "res://tests/fight.gd"
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader"); G.instant = true
	var P = root.get_node("Pause")
	await process_frame
	G.state = G.State.PLAY
	Loader.enter("crit")
	for i in 10: await physics_frame
	G.side_add("cr_basket"); G.player.coins = 77
	var spot: Vector2 = G.player.pos + Vector2(60, 0); G.player.pos = spot
	for i in 3: await physics_frame
	spot = G.player.pos
	P.key(KEY_ESCAPE, false)
	print("paused ", G.state == G.State.PAUSE)
	P.key(KEY_S, false); P.key(KEY_E, true)
	P.key(KEY_E, true)
	if P.sure == 0: P.key(KEY_E, true)
	print("note ", P.note, " leaf ", G.read_save(0).get("road"), " ", G.read_save(0).get("at"))
	P.key(KEY_ESCAPE, false); P.key(KEY_W, false); P.key(KEY_E, true)
	for i in 200: await process_frame
	print("title ", G.state == G.State.TITLE)
	G.player.coins = 1; G.side.clear()
	P.open_title(); P.key(KEY_S, false); P.key(KEY_E, true)
	for i in 300: await process_frame
	var ok: bool = G.current == "crit" and G.player.coins == 77 and G.side_has("cr_basket") and G.player.pos.distance_to(spot) < 40.0
	print("SAVE ", "PASS" if ok else "FAIL", " ", G.current, " ", G.player.coins, " ", G.player.pos, " wanted ", spot, " state ", G.state)
	quit()
