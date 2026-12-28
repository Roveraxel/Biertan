## Criș (Keresd): the castle village where half the street has gone soft in the head on this year's rye.
## Quest: Muma Pădurii and the Feast. The forest lies west, past the last houses. Built in Blender,
## tools/blender/town/cris.py.
extends ModelledVillage

func build() -> void:
	title = "CRIȘ"
	subtitle = "Keresd · Muma Pădurii and the Feast"
	quest = CsQuest.new()
	arrive_flag = "cs_arrive"
	rng = NetRandom.new(1452)
	by_hour = true; pace = 1.15
	cam_size = 860.0 * Fx.S
	lay("cris")
	ground = Color("4a5a34")
	spawn = at(2520, 835)   # the road from Apold comes in from the east
	spots["shop"] = at(1246, 792); spots["shop_painted"] = true
	add_prop("npc", "gheorghe", "Gheorghe · Forester", at(1330, 812), "E   Speak with Gheorghe", Color("4a5a3a"))
	add_torch(at(1330, 780), 260.0, Color(1, 0.65, 0.35), 0.6)
	add_prop("npc", "denisa", "Denisa · Herbalist", at(2250, 684), "E   Speak with Denisa", Color("5a4a5a"))
	add_decor(at(2300, 676), "herb_string")
	add_torch(at(2250, 664), 200.0, Color(1, 0.7, 0.4), 0.5)
	if G.side_has("cs_wolves"): _feast_table()
	else: _madness()
	# the way to the forest: the west road, where the beeches begin
	add_prop("task", "forest", "The forest", at(62, 612), "E   Go into the forest")
	add_prop("troita", "troita", "Troiță", at(168, 662), "E   Pray at the troiță")
	add_prop("task", "road", "The road south", at(1400, 1405), "E   Take the road to Mălâncrav")

## What this year's rye has done to the street.
func _madness() -> void:
	add_prop("npc", "magda", "Magda", at(2430, 850), "E   Speak with Magda", Color("8a3a4a"))
	add_prop("npc", "oakman", "A man hugging an oak", at(578, 996), "E   Watch him")
	add_prop("npc", "henwoman", "Gheorghe's cousin", at(860, 860), "E   Watch her")
	add_decor(at(885, 915), "hat_egg")
	add_prop("npc", "goose1", "A neighbour", at(1930, 705), "E   Listen")
	add_prop("npc", "goose2", "Another neighbour", at(1995, 705), "E   Listen")
	add_decor(at(1962, 724), "goose_honk")
	add_prop("npc", "farmer", "A farmer", at(300, 1250), "E   Watch him")
	add_decor(at(345, 1240), "scarecrow", 14.0)
	add_prop("npc", "towerkid", "A small boy", at(1890, 610), "E   Ask him what he sees")
	add_decor(at(1480, 786), "rye_sheaf"); add_decor(at(1515, 790), "rye_sheaf", 0.0, true)
	add_prop("task", "rye", "This year's rye", at(1498, 806), "E   Look at the rye")

## The feast: the bad rye burns and the whole street sits down to eat.
func _feast_table() -> void:
	var rye := at(1490, 790)
	add_decor(rye, "rye_fire", 30.0)
	add_torch(rye, 420.0, Color(1, 0.55, 0.25), 1.0)
	var tb := at(1330, 890)
	add_decor(tb, "long_feast", 50.0)
	add_decor(tb + Vector2(-90, -10), "wine_mug"); add_decor(tb + Vector2(110, 0), "wine_mug")
	var guests := ["oakman", "henwoman", "goose1", "goose2", "farmer", "towerkid"]
	for i in guests.size():
		add_prop("npc", guests[i], "A villager", tb + Vector2(-300 + i * 100, -90 if i % 2 == 0 else 90), "E   Talk")
	add_prop("npc", "vladmarin", "Vlad Marin", tb + Vector2(-400, 40), "E   Sit down next to him")
	add_prop("npc", "feaster", "A villager", tb + Vector2(360, 20), "E   Talk")

func feast() -> void:
	G.side_add("cs_done"); G.side_add("token_muma_twig")
	G.player.coins += 25
	Audio.sfx("coin", -4.0)
	Hud.toast("Quest complete: Muma Pădurii and the Feast.  Token: a twig from Muma's oak")
	Loader.goto_level("malancrav")   # the feast cuts to black, straight into the haystack morning
