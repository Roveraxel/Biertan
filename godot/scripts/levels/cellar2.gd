## The spiriduși's burrows under the butchers' cellar, Sighișoara: the second cellar floor, one painted picture
## (sprites/Scenes/cellar/cellar2.png). A forgotten Saxon wine cellar, a maze of earth tunnels with their little doors
## and stolen goods, and a cistern crossed by a rope bridge. The big fight: the whole band is down here.
extends PaintedLevel

func build() -> void:
	title = "THE BURROWS"
	subtitle = "Under the smoke-cellar"
	quest = SigQuest.new()
	rng = NetRandom.new(1522)
	paint_setup("res://sprites/Scenes/cellar/cellar2.png", "res://sprites/Scenes/cellar/walk2.png", 2576, 1449, 0.7)
	art = Rect2(-224.2, -132.1, 2994.1, 1782.1)   # where the pixel-art picture lies, measured against the first painting (tools/cellar_pixel_art.md)
	tint = Color(0.86, 0.85, 0.86)
	spawn = pp(230, 800)
	spots["up"] = pp(165, 715); spots["down"] = pp(2215, 810); spots["out"] = spots["up"]
	add_torch(pp(170, 640), 251.0, Color(0.85, 0.82, 0.92), 1.2)   # grey light down the hole
	add_torch(pp(560, 800), 294.0, Color(1, 0.6, 0.35), 0.9)
	add_torch(pp(1170, 1010), 266.0, Color(1, 0.75, 0.45), 1.0)
	add_torch(pp(1640, 840), 266.0, Color(1, 0.75, 0.45), 1.1)
	add_torch(pp(1960, 550), 266.0, Color(1, 0.75, 0.45), 1.1)
	add_torch(pp(1960, 1050), 251.0, Color(1, 0.75, 0.45), 1.1)
	add_torch(pp(2410, 640), 266.0, Color(1, 0.7, 0.4), 1.3)
	if not G.side_has("sig_cellar"):
		for p in [Vector2(660, 770), Vector2(580, 900), Vector2(720, 840)]: spawn_enemy("spiridus", pv(p)).aggro = 160.0   # the wine cellar: lookouts
		for p in [Vector2(1020, 640), Vector2(990, 850), Vector2(1150, 560), Vector2(1020, 980), Vector2(1260, 790), Vector2(1360, 620),   # the tunnels
				Vector2(1080, 370), Vector2(1350, 430), Vector2(960, 1200), Vector2(1290, 1120),   # the little chambers
				Vector2(1640, 700), Vector2(1650, 900), Vector2(1850, 1115), Vector2(2060, 760), Vector2(2090, 960), Vector2(2080, 830)]:   # the cistern
			spawn_enemy("spiridus", pv(p))
	if not G.side_has("sig_stash"):   # what the band hoarded by the cistern: buttons, coins, keys, and a tincture
		add_prop("task", "stash", "Stolen goods", pp(1230, 795), "E   Search the stolen goods")
	add_trigger(pr(110, 690, 220, 760), func(): Loader.goto_level("cellar", PaintedLevel.spot(2300, 790, 0.7)))
	add_trigger(pr(2195, 730, 2410, 890), func(): Loader.goto_level("cellar3"))
