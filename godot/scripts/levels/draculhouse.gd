## Inside Casa Vlad Dracul on the square in Sighișoara: the entry, the great hall with four people painted on the wall
## (they are really there; they came out from under the whitewash in 1976), the counting room with the house book, the
## kitchen. In the last act the baron sits here with his hand in a towel. Built in Blender, tools/blender/town/dracul.py.
extends ChurchHall

const DOOR := Vector2(0, -11.7)
const ARMOUR := [Vector2(-2.3, -8.4), Vector2(2.3, -8.4)]
var armours: Array = []
var night := false   # the quest asks the place it is in whether midnight has come; not in here

func ambient() -> Color:
	return Color(0.62, 0.52, 0.44)

func build() -> void:
	title = "CASA VLAD DRACUL"
	subtitle = "The house with the dragon on its sign"
	quest = FinQuest.new()
	rng = NetRandom.new(1431)
	hall("dracul", 1310.0, 566.0, -0.1, -12.4)
	add_prop("task", "portrait", "An old portrait", m(0, 4.9), "E   Look at the wall")
	add_prop("task", "dh_door", "A locked door", m(-5.1, 5.0), "E   Try the door")
	if not G.side_has("dh_book"):
		for i in 2:
			armours.append(add_decor(m(ARMOUR[i].x, ARMOUR[i].y), "armour_stand", 18.0, i == 1))
		add_prop("task", "dh_book", "The house book", m(-11.4, -0.6), "E   Read the house book")
	if G.side_has("fin_spirid") and not G.side_has("fin_lorena"):
		add_prop("npc", "baron", "The baron of Biertan", m(5.4, -1.2), "E   Speak with the baron", Color("5a2030"))
	add_prop("task", "dracul_out", "Out to the square", m(DOOR.x, DOOR.y), "E   Go out to the square")

## The house chronicle: reading it to the end wakes the two suits of armour by the door.
func read_book(p: Prop) -> void:
	if G.side_has("dh_book"): return
	G.start_dialogue("The chronicle of the house", [
		"(It isn't a chronicle. It's what the steward spent.)",
		"\"1431. Item, for one dragon, of gilt, from the hand of the Emperor Sigismund at Nuremberg: nothing. Item, to the man who carried the box: one florin.\"",
		"\"Item, the master wears the dragon at table. The master wears the dragon to bed. Item, for salve.\"",
		"\"1435. The master is gone over the mountains to be prince. He has taken the beds. Item, dust sheets.\"",
		"\"1447, at Christmas. The master is dead at Bălteni, in a marsh. It was his own people. Nobody has said what to do about the dragon.\"",
		"\"1448. Item, candles. Item, candles. Item, new bolts for the upstairs shutters, on the OUTSIDE. Item, wages to nobody, as nobody will stay.\"",
		"\"The two by the door I leave standing. He told them to let nobody read his accounts, and I have not the heart to tell them he is\"",
		"(That's all of it. Something creaks, out in the entry. Then the other one.)",
	], _wake_armours)

func try_door() -> void:
	G.start_dialogue("A locked door", [
		"(Three iron bands and a chain. The padlock's as big as your fist. There's a cold draught under it.)",
		"(You put your ear on it. Somebody's scratching the wood, on the other side, down low. Then he stops, because you've stopped.)",
	])

func _wake_armours() -> void:
	G.side_add("dh_book")
	remove_prop(prop_by_id("dh_book"))
	Audio.sfx("boss_roar", -8.0, 1.6)
	Hud.toast("They've come down off their stands.")
	for i in armours.size():
		var d: Decor = armours[i]
		if is_instance_valid(d): d.queue_free()
		spawn_enemy("knight", m(ARMOUR[i].x, ARMOUR[i].y))
	armours.clear()

## Where the pointer leads when the goal lies outside the house: once the key is yours, the way out.
func exit_spot() -> Variant:
	return m(DOOR.x, DOOR.y) if G.side_has("fin_key") else null

func _leave() -> void: leave()
func leave() -> void:
	var sc: GDScript = load("res://scripts/levels/sighisoara.gd")
	var d: Vector2 = sc.get("dracul_door")
	Loader.goto_level("sighisoara", d + Vector2(0, 70) if d != Vector2.ZERO else null)
