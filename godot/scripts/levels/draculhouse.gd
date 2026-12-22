## Inside Casa Vlad Dracul on the square in Sighișoara, one painted map (sprites/Scenes/draculhouse/, art, walk mask and
## cut-outs by tools/draculhouse_art.py.txt): entrance hall, great hall with the portrait nobody will name and a door
## chained shut, library with the open chronicle, kitchen. In the last act the baron sits here with his bandaged hand in
## a bowl of water. Positions are px of the 2336x1752 picture. The room built from boxes is kept in tools/old_levels/.
extends PaintedLevel

const DOOR := Vector2(1168, 1322)
const ARMOUR := [Vector2(985, 1330), Vector2(1352, 1330)]
var armours: Array = []
var night := false   # the quest asks the place it is in whether midnight has come; not in here

func ambient() -> Color:
	return Color(0.62, 0.52, 0.44)

func build() -> void:
	title = "CASA VLAD DRACUL"
	subtitle = "The house with the dragon on its sign"
	quest = FinQuest.new()
	rng = NetRandom.new(1431)
	paint_setup("res://sprites/Scenes/draculhouse/house.png", "res://sprites/Scenes/draculhouse/walk.png", 2336, 1752, 0.6)
	cam_size = 760.0 * Fx.S
	occ_dir = "res://sprites/Scenes/draculhouse/occ/"
	occ_alpha = 0.6
	tint = Color(0.88, 0.87, 0.88)
	ground = Color("141112")
	spawn = pp(1168, 1270)
	for l in [[1168, 770, 420.0, Color(1, 0.7, 0.4), 0.9], [1575, 540, 330.0, Color(1, 0.55, 0.28), 1.0], [2090, 700, 330.0, Color(1, 0.55, 0.28), 1.0], [440, 790, 280.0, Color(1, 0.75, 0.45), 0.9], [1168, 1330, 300.0, Color(0.8, 0.8, 0.95), 0.5]]:
		add_torch(pp(l[0], l[1]), l[2], l[3], l[4])
	add_prop("task", "portrait", "An old portrait", pp(1168, 545), "E   Look at the portrait")
	add_prop("task", "dh_door", "A locked door", pp(772, 545), "E   Try the door")
	if not G.side_has("dh_book"):
		for i in 2:
			armours.append(add_decor(pv(ARMOUR[i]), "armour_stand", 18.0, i == 1))
		add_prop("task", "dh_book", "A heavy book", pp(400, 1002), "E   Read the book")
	if G.side_has("fin_spirid") and not G.side_has("fin_lorena"):
		add_prop("npc", "baron", "The baron of Biertan", pp(1500, 860), "E   Speak with the baron", Color("5a2030"))
	add_prop("task", "dracul_out", "Out to the square", pv(DOOR), "E   Go out to the square")
	add_trigger(pr(1100, 1366, 1238, 1388), leave)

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
		spawn_enemy("knight", pv(ARMOUR[i]))
	armours.clear()

## Where the pointer leads when the goal lies outside the house: once the key is yours, the way out.
func exit_spot() -> Variant:
	return pv(DOOR) if G.side_has("fin_key") else null

func leave() -> void:
	var sc: GDScript = load("res://scripts/levels/sighisoara.gd")
	var d: Vector2 = sc.get("dracul_door")
	Loader.goto_level("sighisoara", d + Vector2(0, 70) if d != Vector2.ZERO else null)
