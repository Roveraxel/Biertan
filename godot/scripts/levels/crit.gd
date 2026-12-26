## Criț (Deutsch-Kreuz): two streets of Saxon houses under the church hill, the brook with its mill, the still, the hay
## meadow over the brook and the old Orthodox graveyard with its wooden crosses. Built in Blender, tools/blender/town/crit.py.
## Quest: The Friday Curse.
extends ModelledVillage

var poppy_at := Vector2.ZERO

func build() -> void:
	title = "CRIȚ"
	subtitle = "Deutsch-Kreuz · The Friday Curse"
	quest = CritQuest.new()
	arrive_flag = "cr_arrive"
	rng = NetRandom.new(1270)
	by_hour = true; pace = 1.15
	cam_size = 860.0 * Fx.S
	lay("crit")
	ground = Color("4a5a34")
	spawn = at(2085, 1395)   # the road from Viscri comes in from the south
	spots["shop"] = at(1124, 846); spots["shop_painted"] = true   # Veta, by the stall on the first street
	spots["cart"] = at(1425, 778)
	_lights()
	_yard()
	_village()
	_path_to_the_forest()
	_graveyard()

func _yard() -> void:   # Floarea's
	add_prop("npc", "floarea", "Floarea", at(712, 742), "E   Speak with Floarea", Color("c8b8a0"))
	add_prop("npc", "mother", "Floarea's mother", at(655, 748), "E   Speak with Floarea's mother", Color("5a3a30"))
	add_prop("clue", "laundry", "Laundry", at(592, 706), "E   Look at the laundry")
	add_prop("npc", "rada", "Baba Rada", at(478, 792), "E   Speak with Baba Rada", Color("3a3430"))
	add_prop("task", "windlass", "Well windlass", at(520, 780), "E   Tie a red knot")
	add_prop("clue", "lye", "Lye bucket", at(588, 794), "E   Look at the bucket")
	add_decor(at(548, 596), "plums"); add_decor(at(520, 604), "apple_basket")
	add_prop("task", "apples", "Garden", at(545, 612), "E   Pick fruit")

func _village() -> void:
	add_prop("npc", "baba_ana", "Baba Ana", at(1222, 748), "E   Speak with Baba Ana", Color("3a3430"))
	add_prop("npc", "baba_safta", "Baba Safta", at(2000, 722), "E   Speak with Baba Safta", Color("3a3430"))
	add_prop("npc", "baba_veta", "Baba Veta", at(1204, 1080), "E   Speak with Baba Veta", Color("3a3430"))
	add_prop("npc", "distiller", "Nea Toma", at(1482, 1306), "E   Speak with Nea Toma", Color("5a4a3a"))
	add_decor(at(1420, 1300), "tuica")
	add_prop("npc", "millwife", "The miller's wife", at(950, 1300), "E   Speak with the miller's wife", Color("5a3a30"))
	add_prop("npc", "gerda", "Gerda · Miller's apprentice", at(1160, 1318), "E   Speak with Gerda", Color("6a5a4a"))
	if not G.side_has("cr_sub_found"): add_prop("task", "distaff", "Millrace", at(1135, 1334), "E   Look into the millrace")
	add_prop("troita", "troita", "Troiță", at(598, 1112), "E   Pray at the troiță")
	add_decor(at(318, 1186), "shrine", 14.0); add_decor(at(335, 1192), "candle")
	add_prop("task", "crossroads", "Wayside shrine", at(318, 1200), "E   Look at the shrine")
	var ch := add_prop("task", "church_door", "The church door", at(1328, 428), "E   Go into the church")
	ch.set_meta("goto", "crit_church"); ch.set_meta("back", at(1328, 446))
	var road := add_prop("task", "road", "Road to Saschiz", at(884, 60), "E   Take the road north")
	add_trigger(area(840, 0, 930, 22), func(): quest.use(road))

func _path_to_the_forest() -> void:   # ribbons on the trees, stubs, and the old path
	add_decor(at(2262, 590), "ribbons"); add_decor(at(2330, 585), "ribbons", 0.0, true); add_decor(at(2520, 540), "ribbons")
	add_prop("clue", "ribbons", "Ribbons", at(2268, 612), "E   Look at the ribbons")
	add_decor(at(2415, 632), "stubs")
	add_prop("clue", "path", "Old path", at(2432, 652), "E   Look at the path")
	CritQuest.forest_gate = at(2530, 600)
	add_prop("task", "forest", "Forest path", at(2530, 600), "E   Follow the path into the forest")
	add_trigger(area(2560, 520, 2576, 660), func(): Loader.goto_level("critforest"))

func _graveyard() -> void:
	poppy_at = at(440, 1385)
	if not G.side_has("cr_poppy"):
		add_decor(poppy_at, "poppies"); add_decor(poppy_at + Vector2(50, 20), "poppies", 0.0, true); add_decor(poppy_at + Vector2(-46, 26), "poppies")
	else: add_decor(poppy_at, "petals")
	add_prop("task", "poppies", "Poppies", poppy_at + Vector2(20, 40), "E   Pick the poppies")

func _lights() -> void:
	smoking([Vector2(704, 487), Vector2(888, 482), Vector2(2124, 474), Vector2(772, 850), Vector2(1441, 855), Vector2(2133, 813), Vector2(1013, 1118), Vector2(1866, 1205)])
	lit([Vector2(668, 682), Vector2(722, 678), Vector2(850, 672), Vector2(909, 671), Vector2(1668, 682), Vector2(1725, 680), Vector2(1871, 675), Vector2(1909, 672), Vector2(1945, 671), Vector2(2087, 668), Vector2(2145, 658), Vector2(725, 1039), Vector2(782, 1038), Vector2(929, 1034), Vector2(989, 1033), Vector2(1132, 1039), Vector2(1168, 1038), Vector2(1209, 1036), Vector2(1397, 1039), Vector2(1454, 1038), Vector2(1611, 1033), Vector2(1668, 1030), Vector2(1817, 1021), Vector2(1876, 1020), Vector2(2088, 1011), Vector2(2147, 1007), Vector2(2283, 1004), Vector2(2321, 1001), Vector2(2359, 999), Vector2(2226, 1375), Vector2(2287, 1367), Vector2(1854, 1384), Vector2(1900, 1383), Vector2(1943, 1382), Vector2(1016, 1276), Vector2(1089, 1275), Vector2(1453, 1266)])

## A small bag of earth somebody left behind the hay (Road.BAGS is in the old survey's coordinates).
func place(_p: Vector2) -> Vector2: return at(205, 925)

func raise_the_dead() -> void:
	Audio.sfx("shriek", -6.0, 0.85)
	Hud.banner("THE DEAD RISE", "Something has been sleeping under the poppies.")
	add_decor(poppy_at + Vector2(-90, -60), "open_grave")
	var left := [3]
	var down := func(_e):
		left[0] -= 1
		if left[0] == 0:
			Hud.toast("The graveyard is quiet again.")
			G.side_add("cr_dead_rest")
	var s := spawn_enemy("strigoi", poppy_at + Vector2(-90, -60))
	s.state = "chase"
	s.died.connect(down)
	for o in [Vector2(160, 60), Vector2(-200, 120)]:
		var mo := spawn_enemy("moroi", poppy_at + o)
		mo.aggro = 600.0
		mo.died.connect(down)
