## Inside Casa Vlad Dracul on the square in Sighișoara: a low vaulted front room, a stove, a long table, an old
## portrait nobody will name. In the last act the baron sits here with his bandaged hand in a bowl of water.
extends Level

const DOOR := Vector2(550, 740)
const ARMOUR := [Vector2(430, 690), Vector2(670, 690)]
var armours: Array = []
var night := false   # the quest asks the place it is in whether midnight has come; not in here

func ambient() -> Color:
	return Color(0.62, 0.52, 0.44)

func build() -> void:
	title = "CASA VLAD DRACUL"
	subtitle = "The house with the dragon on its sign"
	size = Vector2(1100, 820)
	spawn = DOOR + Vector2(0, -230)
	ground = Color("2a2420")
	tile = ""
	quest = FinQuest.new()
	rng = NetRandom.new(1431)
	# the walls of the low front room, a doorway in the south wall
	add_block(Rect2(-200, -200, 1500, 380), "stone", 80.0)
	add_block(Rect2(-200, -200, 300, 1200), "stone", 80.0)
	add_block(Rect2(1000, -200, 300, 1200), "stone", 80.0)
	add_block(Rect2(-200, DOOR.y + 20, DOOR.x + 200 - 70, 300), "stone", 80.0)
	add_block(Rect2(DOOR.x + 70, DOOR.y + 20, 1300 - DOOR.x - 70, 300), "stone", 80.0)
	add_patch(Vector2(550, 470), Vector2(900, 580), "px_planks", Color(0.7, 0.48, 0.34), 0.8, -990, false)   # dark polished oak
	add_patch(Vector2(550, 430), Vector2(440, 240), "px_plaster0", Color(0.5, 0.12, 0.12), 2.0, -989, false)   # a red carpet under the table
	add_patch(Vector2(550, DOOR.y - 105), Vector2(110, 230), "px_plaster0", Color(0.5, 0.12, 0.12), 2.0, -989, false)   # the runner from the door
	# a stove in the corner, the long table, the portrait over it, shelves and barrels
	add_decor(Vector2(880, 250), "hearth", 40.0)
	add_torch(Vector2(880, 280), 380.0, Color(1, 0.55, 0.28), 0.9)
	add_decor(Vector2(550, 182), "portrait_wall")
	add_prop("task", "portrait", "An old portrait", Vector2(550, 250), "E   Look at the portrait")
	add_torch(Vector2(550, 420), 280.0, Color(1, 0.7, 0.4), 0.7)
	add_decor(Vector2(200, 230), "bookcase", 34.0); add_decor(Vector2(290, 230), "bookcase", 34.0, true)
	add_decor(Vector2(170, 560), "barrels", 40.0)
	# a lord's hall: the Dragon's banners either side of the portrait, a hunting tapestry, armour by the door
	add_decor(Vector2(430, 182), "dragon_banner"); add_decor(Vector2(670, 182), "dragon_banner", 0.0, true)
	add_decor(Vector2(765, 182), "tapestry")
	add_decor(Vector2(550, 360), "lord_chair", 18.0)
	# the lord's writing desk, the house chronicle open on it
	add_decor(Vector2(550, 420), "writing_desk", 50.0)
	if not G.side_has("dh_book"):
		for i in 2:
			armours.append(add_decor(ARMOUR[i], "armour_stand", 18.0, i == 1))
		add_prop("task", "dh_book", "A heavy book", Vector2(550, 470), "E   Read the book")
	# a locked door in the back wall: the lord's own chamber
	add_decor(Vector2(365, 182), "locked_door")
	add_prop("task", "dh_door", "A locked door", Vector2(360, 245), "E   Try the door")
	if G.side_has("fin_spirid") and not G.side_has("fin_lorena"):
		add_prop("npc", "baron", "The baron of Biertan", Vector2(670, 490), "E   Speak with the baron", Color("5a2030"))
	add_prop("task", "dracul_out", "Out to the square", DOOR, "E   Go out to the square")
	add_trigger(Rect2(DOOR.x - 70, DOOR.y + 30, 140, 40), leave)

## The house chronicle: reading it to the end wakes the two suits of armour by the door.
func read_book(p: Prop) -> void:
	if G.side_has("dh_book"): return
	G.start_dialogue("The chronicle of the house", [
		"(Heavy boards, a brass clasp shaped like a coiled dragon. The ink is brown, the hand old and careful.)",
		"\"In the year 1431 the Emperor Sigismund girded Vlad, son of Mircea, with the Order of the Dragon, and the lord came to live in this house in Schäßburg.\"",
		"\"The people of Wallachia called him Dracul, for the dragon on his breast. The priests heard the same word and said it meant the Devil.\"",
		"\"He swore on the dragon to stand against the infidel for ever. He did not know that an oath sworn on the Dragon is heard by more than emperors.\"",
		"\"In the marshes by Bălteni his own boyars cut him down. They buried him without a candle, without a priest, and with his oath still unkept.\"",
		"\"On the fortieth night the ground at Bălteni lay open. The house in Schäßburg heard knocking on the door, and the shutters of his chamber were found unbarred.\"",
		"\"He keeps the oath now in his own fashion, and drinks for the war he never finished. His guard still stands at the door and waits for the word.\"",
		"(The last line is written in a different hand, still wet:  'Whoever reads this has said the word.')",
	], _wake_armours)

func try_door() -> void:
	G.start_dialogue("A locked door", [
		"(Oak a hand thick, iron bands, a chain through the ring and a lock the size of a fist. Cold air comes under it.)",
		"(Somewhere behind it, very faintly, something is scratching at wood.)",
	])

func _wake_armours() -> void:
	G.side_add("dh_book")
	remove_prop(prop_by_id("dh_book"))
	Audio.sfx("boss_roar", -8.0, 1.6)
	Hud.toast("Behind you, steel scrapes on stone...")
	for i in armours.size():
		var d: Decor = armours[i]
		if is_instance_valid(d): d.queue_free()
		spawn_enemy("knight", ARMOUR[i])
	armours.clear()

## Where the pointer leads when the goal lies outside the house: once the key is yours, the way out.
func exit_spot() -> Variant:
	return DOOR if G.side_has("fin_key") else null

func leave() -> void:
	var sc: GDScript = load("res://scripts/levels/sighisoara.gd")
	var d: Vector2 = sc.get("dracul_door")
	Loader.goto_level("sighisoara", d + Vector2(0, 70) if d != Vector2.ZERO else null)
