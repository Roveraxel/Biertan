## Viscri: the white church. Whitewashed walls, a plain single nave, scrubbed plank floor and a painted pulpit.
extends ChurchHall

func build() -> void:
	title = "THE WHITE CHURCH"
	subtitle = "Viscri · Deutsch-Weißkirch"
	ext = "viscri"; spawn = SPAWN_AT; ground = Color("181614"); tile = ""
	rng = NetRandom.new(1190)
	shell(Rect2(700, 640, 1000, 860), Rect2(980, 340, 440, 300))
	add_patch(Vector2(1200, 1070), Vector2(1000, 860), "px_planks", Color(0.62, 0.5, 0.36), 1.6, -989, false)
	add_patch(Vector2(1200, 490), Vector2(440, 300), "px_planks", Color(0.5, 0.4, 0.28), 1.6, -989, false)
	_glb("window_white", Vector2(840, 650), 0.8); _glb("window_white", Vector2(1560, 650), 0.8)
	_glb("window_white", Vector2(1200, 350), 0.8)
	altar("altar_plain", Vector2(1200, 445), 1.5, 280.0)
	pews("pew_plain", [850.0, 1000.0, 1400.0, 1550.0], [820.0, 920.0, 1020.0, 1120.0, 1220.0])
	_glb("pulpit", Vector2(765, 735), 1.1); add_block(Rect2(735, 705, 60, 60), "hidden", 0.0)
	add_decor(Vector2(1050, 470), "candelabra"); add_decor(Vector2(1350, 470), "candelabra")
	add_torch(Vector2(1200, 500), 420.0, Color(1, 0.86, 0.66), 0.8)
	add_torch(Vector2(1200, 1000), 760.0, Color(1, 0.92, 0.78), 0.5)
	lore("pulpit", "Pulpit", Vector2(830, 790), ["A wooden pulpit with a roof like a hat. Painted panels, red and blue, rubbed pale where preachers' hands held on.",
		"Behind it the wall is whitewashed so many times it has gone soft at the corners, like a loaf."])
	lore("bench", "Benches", Vector2(1200, 1180), ["Scrubbed plain benches. The men sat on the left, the women on the right, and in winter the whole village breathed on the same candle."])
