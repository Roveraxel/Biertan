## Criț: a wide nave of painted benches, a gilt Baroque altar and carpets hung on the walls.
extends ChurchHall

func build() -> void:
	title = "THE CHURCH OF CRIȚ"
	subtitle = "Criț · Deutsch-Kreuz"
	ext = "crit"; spawn = SPAWN_AT; ground = Color("181614"); tile = ""
	rng = NetRandom.new(1270)
	shell(Rect2(630, 600, 1140, 900), Rect2(900, 360, 600, 240))
	add_patch(Vector2(1200, 1050), Vector2(1140, 900), "px_flag", Color(0.55, 0.5, 0.44), 1.6, -989, false)
	add_patch(Vector2(1200, 480), Vector2(600, 240), "px_flag", Color(0.42, 0.38, 0.34), 1.6, -989, false)
	add_patch(Vector2(1200, 1000), Vector2(120, 1000), "px_plaster0", Color(0.5, 0.1, 0.1), 2.0, -988, false)
	_glb("window", Vector2(790, 610), 0.85); _glb("window", Vector2(1610, 610), 0.85)
	pier("pier", Vector2(985, 615), 28.0); pier("pier", Vector2(1415, 615), 28.0)
	_glb("arch_x", Vector2(1200, 615), 1.0, 6.95)
	altar("altar_baroque", Vector2(1200, 450), 1.15, 420.0)
	pews("pew_blue", [720.0, 870.0, 1020.0], [820.0, 920.0, 1020.0, 1120.0, 1220.0])
	pews("pew_green", [1380.0, 1530.0, 1680.0], [820.0, 920.0, 1020.0, 1120.0, 1220.0])
	_glb("pulpit", Vector2(1715, 725), 1.1); add_block(Rect2(1685, 695, 60, 60), "hidden", 0.0)
	_glb("font", Vector2(780, 700))
	add_decor(Vector2(1060, 480), "candelabra"); add_decor(Vector2(1340, 480), "candelabra")
	add_torch(Vector2(1200, 520), 420.0, Color(1, 0.72, 0.4), 0.75)
	add_torch(Vector2(1200, 1100), 700.0, Color(1, 0.8, 0.55), 0.35)
	lore("carpets", "Carpets", Vector2(1000, 680), ["Anatolian carpets hang over the galleries and the pew-ends, red and blue, gifts from men who traded east and came home with more than they took.",
		"Each family knows its own. A stranger who sits on the wrong one is told so, kindly, at length."])
	lore("benches", "Painted benches", Vector2(1200, 1290), ["Blue on the left, green on the right, flowers painted on the panels in a hand that was fond of tulips. Initials and years are cut into the backs."])
