## Under Viscri's churchyard: the sexton's store with its two coffins, the bell chamber where he waits, the
## barber surgeon's room and Matei's cell under the nave, and a tunnel bricked up long ago and opened again.
## One picture built in Blender (tools/blender/town/crypt.py). Places are picture pixels.
extends PaintedLevel

const DIR := "res://sprites/Scenes/viscri/crypt/"
const K := 1.025   # map units per picture pixel (one pixel of a figure)

func build() -> void:
	title = "UNDER THE CHURCHYARD"
	subtitle = "Viscri"
	quest = VisQuest.new()
	rng = NetRandom.new(1185)
	crisp = true
	cam_size = 740.0 * Fx.S
	occ_dir = DIR
	paint_setup(DIR + "picture.png", DIR + "walk.png", 2220, 800, K)
	spawn = pp(236, 318)
	spots["stairs"] = pp(130, 318)
	add_trigger(pr(84, 270, 116, 365), func(): Loader.goto_level("viscri", load("res://scripts/levels/viscri.gd").crypt_spot()))
	add_torch(pp(243, 290), 230.0, Color(1, 0.65, 0.35), 1.1)
	add_torch(pp(615, 290), 330.0, Color(1, 0.65, 0.35), 1.2)
	add_torch(pp(967, 260), 300.0, Color(1, 0.62, 0.32), 1.1)
	add_torch(pp(1230, 260), 300.0, Color(1, 0.62, 0.32), 1.1)
	add_torch(pp(1127, 330), 300.0, Color(1, 0.75, 0.45), 1.2)   # the ring of candles
	add_torch(pp(947, 620), 300.0, Color(1, 0.65, 0.35), 1.3)
	add_torch(pp(1390, 620), 230.0, Color(1, 0.7, 0.42), 1.1)
	add_torch(pp(1590, 305), 230.0, Color(1, 0.7, 0.42), 1.0)
	add_torch(pp(1826, 290), 260.0, Color(1, 0.7, 0.42), 1.1)
	add_torch(pp(2016, 330), 220.0, Color(1, 0.7, 0.42), 1.0)
	add_prop("task", "coffin", "Coffins", pp(568, 395), "E   Look at the coffins")
	add_prop("task", "slab", "Table with straps", pp(965, 672), "E   Look at the table")
	add_prop("task", "tally", "Scratches", pp(1345, 596), "E   Look at the scratches")
	add_prop("task", "chalk", "Chalk sign", pp(1770, 300), "E   Look at the chalk sign")
	add_decor(pp(1770, 284), "chalk_sign")
	add_prop("task", "mapscrap", "Torn map", pp(1960, 325), "E   Pick up the torn map")
	add_decor(pp(1960, 318), "map_scrap")
	var matei := add_prop("npc", "matei", "Matei", pp(1385, 640), "E   Speak with Matei", Color("6a5a40"))
	if G.side_has("vis_matei") and not G.side_has("vis_done"): matei.follow(true)
	if G.side_has("vis_crypt"): return
	for p in [pp(680, 300), pp(740, 350), pp(900, 330), pp(1240, 410), pp(1140, 640)]: spawn_enemy("thrall", p)
	for p in [pp(620, 340), pp(560, 350), pp(730, 280), pp(860, 420), pp(1060, 690), pp(1330, 670)]: spawn_enemy("rat", p)
	var sexton := spawn_enemy("sexton", pp(1127, 300))
	spots["sexton"] = pp(1127, 300)
	sexton.call_thralls.connect(func(_s):
		for p in [pp(860, 250), pp(1385, 250), pp(1385, 420)]: spawn_enemy("thrall", p)
		Hud.banner("THE BELL", "The Keeper hauls on his rope. Footsteps come out of the dark."))
	sexton.died.connect(func(_s): _on_sexton())

func _on_sexton() -> void:
	G.side_add("vis_crypt")
	Audio.sfx("bell", -10.0, 0.8)
	Hud.banner("THE KEEPER FALLS", "The rope slips from his hands. He has a lot to say, all at once.")
	# the spellbound wake as themselves, dazed, and stumble back up to the village
	for e in Enemy.all.duplicate() + Enemy.fainted_ones.duplicate():
		if is_instance_valid(e) and e.kind == "thrall": e.queue_free()
	G.start_dialogue("The Keeper", [
		"(He's on his knees. He looks at your knife, then at the stairs, then at the boy's chain. Then he starts to cry.)",
		"It isn't me! It's HIM! The baron, up in Biertan! He looks at you, and after that you do what he says. I've no say in it. He's in my HEAD.",
		"> What does he want with a boy?", "What does he want with any of them? He's dead, hunter. He's been dead two hundred years and he's hungry. Bring me one, he says, and my legs go.",
		"He's got another one up there. A lad with a green hat. He's still alive. You could still get there.",
		"(His hands are soft and clean, and his boots are new. Nobody in Viscri has new boots.)",
		"> Get up. Go home.", "(He kisses your sleeve. He's picked up his keys before he's finished thanking you.)",
		"(You can hear him on the stairs. For a man with no legs of his own he's quick.)"])
