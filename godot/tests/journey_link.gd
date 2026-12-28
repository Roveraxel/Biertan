## A journey goes into a link and comes back out of it on a "new" device; damaged and foreign links are turned away.
## Godot --headless --fixed-fps 30 -s tests/journey_link.gd
extends "res://tests/fight.gd"
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader"); G.instant = true
	var P = root.get_node("Pause"); var J = load("res://scripts/core/journey_link.gd")
	await process_frame
	G.state = G.State.PLAY
	Loader.enter("crit")
	for i in 10: await physics_frame
	for i in 180: G.side_add("some_flag_%d" % i)
	G.side_add("cr_basket"); G.player.coins = 77
	G.player.pos += Vector2(60, 0)
	for i in 3: await physics_frame
	var spot: Vector2 = G.player.pos
	var link: String = J.link(G.journey())
	print("link of ", link.length(), " letters: ", link.left(70))
	var code: String = link.get_slice("#journey=", 1)
	var bad := 0
	for s in ["", "#journey=", "#journey=abc", link.left(link.length() - 40), link.replace(code.substr(60, 12), "AAAAAAAAAAAA"), "#journey=" + "A".repeat(4000), "#journey=<script>" + code, J.link({"v": 1.0}), J.link({"v": 2.0, "side": "x"})]:
		if J.unpack(s).is_empty(): bad += 1
	var odd: Dictionary = J.unpack(J.link({"v": 2.0, "side": ["ok", 5, {}], "road": "../../x", "at": ["a", 1], "coins": 1.0e30, "extra": {"a": 1}}))
	print("turned away ", bad, " of 9; a strange one becomes ", odd)
	for i in range(-1, 3): DirAccess.remove_absolute(ProjectSettings.globalize_path(G.slot_path(i)))
	G.player.coins = 5; G.side.clear(); G.save_game()   # the other device already has a hunt of its own
	J.brought = J.unpack(link)
	G.state = G.State.TITLE; P.open_title()
	print("on top: ", P._leaves[0].get("road"), " ", P._leaves[0].get("coins"), " below: ", P._leaves[1].get("coins"))
	P.key(KEY_E, true)
	for i in 300: await process_frame
	var ok: bool = G.current == "crit" and G.player.coins == 77 and G.side_has("cr_basket") and G.side.size() >= 181 and G.player.pos.distance_to(spot) < 40.0 and G.read_save(0).get("coins") == 5.0 and bad == 9 and odd.get("road") == "" and not odd.has("at") and not odd.has("extra")
	print("LINK ", "PASS" if ok else "FAIL", " ", G.current, " ", G.player.coins, " known ", G.side.size(), " old hunt on leaf I ", G.read_save(0).get("coins"))
	quit()
