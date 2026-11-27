## Apold: the old church. Round stone drums, round arches, small deep windows, a block of stone for an altar.
extends ChurchHall

func build() -> void:
	title = "THE CHURCH OF APOLD"
	subtitle = "Apold · Trappold"
	ext = "apold"; spawn = SPAWN_AT; ground = Color("181614"); tile = ""
	rng = NetRandom.new(1200)
	shell(Rect2(560, 520, 1280, 980), Rect2(1000, 300, 400, 220))
	add_patch(Vector2(1200, 1010), Vector2(1280, 980), "px_stone2", Color(0.42, 0.4, 0.37), 1.3, -989, false)
	add_patch(Vector2(1200, 410), Vector2(400, 220), "px_stone2", Color(0.34, 0.32, 0.3), 1.3, -989, false)
	_glb("window_round", Vector2(780, 530), 0.9); _glb("window_round", Vector2(1620, 530), 0.9)
	for y in [720.0, 1050.0, 1380.0]:
		pier("pier_round", Vector2(800, y), 48.0); pier("pier_round", Vector2(1600, y), 48.0)
	for y in [885.0, 1215.0]:
		_glb("arch_round", Vector2(800, y), 0.82, 4.8, PI / 2); _glb("arch_round", Vector2(1600, y), 0.82, 4.8, PI / 2)
	altar("altar_romanesque", Vector2(1200, 390), 1.5, 320.0)
	pews("pew_plain", [940.0, 1460.0], [830.0, 930.0, 1030.0, 1130.0])
	add_decor(Vector2(1070, 440), "candelabra"); add_decor(Vector2(1330, 440), "candelabra")
	add_torch(Vector2(1200, 470), 380.0, Color(1, 0.7, 0.4), 0.55)
	add_torch(Vector2(1200, 1000), 680.0, Color(1, 0.75, 0.5), 0.28)
	lore("drums", "Stone drums", Vector2(870, 800), ["Round pillars as thick as an ox, the stone still marked by the mason's chisel. They were here before the walls round the church, before the tower, before anyone bothered to write the village down."])
	lore("altar_stone", "Stone altar", Vector2(1200, 520), ["A block of stone and a bare cross. Whoever built this church wanted nothing between a man and the one thing he came to say."])
