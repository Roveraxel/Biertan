## Saschiz: a tall hall church; one row of slender piers down the middle, stone floor, a late Gothic triptych.
extends ChurchHall

func build() -> void:
	title = "THE CHURCH OF SASCHIZ"
	subtitle = "Saschiz · Keisd"
	ext = "saschiz"; spawn = SPAWN_AT; ground = Color("181614"); tile = ""
	rng = NetRandom.new(1493)
	shell(Rect2(520, 560, 1360, 940), Rect2(850, 320, 700, 240))
	add_patch(Vector2(1200, 1030), Vector2(1360, 940), "px_flag", Color(0.62, 0.6, 0.56), 1.4, -989, false)
	add_patch(Vector2(1200, 440), Vector2(700, 240), "px_flag", Color(0.5, 0.48, 0.44), 1.4, -989, false)
	_glb("window", Vector2(700, 570), 0.9); _glb("window", Vector2(1700, 570), 0.9)
	pier("pier", Vector2(1200, 700)); pier("pier", Vector2(1200, 1000))
	_glb("arch_y", Vector2(1200, 850), 1.0, 6.95, PI / 2)
	# the late Gothic winged altar (Meshy model, 2026-11-30): ~0.95 x 0.93 units, centred on its own middle
	_glb("altar_saschiz", Vector2(1200, 400), 6.5, 0.462 * 6.5)
	add_block(Rect2(1200 - 190.0, 400 - 90.0, 380.0, 150.0), "hidden", 0.0)
	pews("pew_plain", [680.0, 830.0, 980.0], [800.0, 900.0, 1000.0, 1100.0, 1200.0, 1300.0])
	pews("pew_plain", [1420.0, 1570.0, 1720.0], [800.0, 900.0, 1000.0, 1100.0, 1200.0, 1300.0])
	_glb("font", Vector2(1050, 1390)); add_block(Rect2(1020, 1360, 60, 60), "hidden", 0.0)
	add_decor(Vector2(1030, 450), "candelabra"); add_decor(Vector2(1370, 450), "candelabra")
	add_torch(Vector2(1200, 480), 440.0, Color(1, 0.8, 0.55), 0.7)
	add_torch(Vector2(1200, 900), 740.0, Color(0.9, 0.85, 0.7), 0.4)
	lore("triptych", "Winged altar", Vector2(1200, 540), ["Three gilded panels, the wings half open, as they were left on the last feast day. The paint under the gold is older than the village charter.",
		"The faces on the saints are Saxon faces: broad, careful, a little tired."])
	lore("piers", "Slender pier", Vector2(1285, 960), ["One row of tall piers holds the vault up, like a line of men carrying a roof across a river. The ribs meet overhead in a net, thin as a spider's."])
