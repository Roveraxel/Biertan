## "The Missing Children", Saschiz. Three children gone in three nights; the mob blames the neighbours. Follow
## the signs (a child's footprints beside ones as long as a cart, dropped clay toys, boulders stacked like
## blocks), clear the neighbours, survive the brawl, and climb to the giants' fortress.
class_name SxQuest
extends RefCounted

const CLUES := ["tracks", "clayhorse", "stones"]
const KIDS := {"kid1": "Paul", "kid2": "Ioana", "kid3": "Andrei"}

static var hill_path := Vector2.ZERO

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func clues_found() -> int:
	var n := 0
	for c in CLUES:
		if has("sx_c_" + c): n += 1
	return n

## Where the pointer goes: the place itself, so the distance shown is the real one (the HUD's arrow follows the roads).
func _to(id: String, label: String) -> Array:
	if not G.level.spots.has(id): return []
	return [G.level.spots[id], label]

var _cur_clue := ""

func target() -> Array:
	if G.current == "uriasi": return _to("exit", "Down to Saschiz") if has("sx_giant") else _to("giant", "The giant")
	if not has("sx_job"): return _to("ilinca", "Ilinca")
	if clues_found() < CLUES.size():
		var pl: Vector2 = G.player.pos
		var best := []; var bd := INF
		var spots: Dictionary = G.level.spots
		if _cur_clue != "" and not has("sx_c_" + _cur_clue) and spots.has(_cur_clue):   # stay on one clue until it is found, so the distance only ever shrinks
			return [spots[_cur_clue], "Tracks"]
		_cur_clue = ""
		for c in CLUES:
			if not has("sx_c_" + c) and spots.has(c) and pl.distance_to(spots[c]) < bd:
				bd = pl.distance_to(spots[c]); best = [spots[c], "Tracks"]; _cur_clue = c
		return best
	if not has("sx_carts"): return _to("carts", "The neighbours' carts")
	if not has("sx_brawl"): return _to("mob", "The mob at the clock tower")
	if not has("sx_giant"): return _to("hill", "The fortress hill")
	if not has("sx_done"): return _to("ilinca", "Ilinca")
	return _to("road", "The road west")

func objective() -> String:
	if G.current == "uriasi": return "Go back down to Saschiz with the children." if has("sx_giant") else "Get the children away from the giant."
	if not has("sx_job"): return "The village is in uproar. Find out what has happened."
	if clues_found() < CLUES.size(): return "Three children are missing. Follow the signs (%d/%d)." % [clues_found(), CLUES.size()]
	if not has("sx_carts"): return "The mob blames the neighbours. Look at their carts at the edge of the village."
	if not has("sx_brawl"): return "Tell the mob at the clock tower what you found."
	if not has("sx_giant"): return "A child's voice on the wind, from the fortress on the hill. Go up."
	if not has("sx_done"): return "Go and see Ilinca."
	return "The road west leads on to Șapartoc."

func marker(id: String) -> bool:
	match id:
		"ilinca": return not has("sx_job") or (has("sx_giant") and not has("sx_done"))
		"mob": return has("sx_carts") and not has("sx_brawl")
		"giant": return has("sx_giant") and not has("sx_giant_talk")
	return false

func pending(p: Prop) -> bool:
	if p.kind == "clue": return has("sx_job") and not has("sx_c_" + p.id)
	match p.id:
		"carts": return clues_found() == CLUES.size() and not has("sx_carts")
		"hill": return has("sx_brawl") and not has("sx_giant")
	return false

func arrive() -> void:
	if has("sx_arrive"): return
	mark("sx_arrive")
	G.start_dialogue("Saschiz", [
		"(Somebody is ringing the bell. Somebody else is shouting at him to stop, because nobody can hear who's shouting.)",
		"(Every man on the square has something in his hand. One of them has a ladle.)"])

## The three of them walk behind the hunter, one after another, each a little further back.
static func at_heel(kid: Prop, i: int) -> void:
	kid.walk_path.clear()
	kid.heel = 58.0 + i * 34.0
	if kid.label: kid.label.visible = true
	kid.follow(true)

static func children_behind(level: Level, from: Vector2) -> Array:
	var out: Array = []
	for i in 3:
		var kid := level.add_prop("npc", "kid%d" % (i + 1), KIDS["kid%d" % (i + 1)], level.free_spot(from + Vector2(-40 + i * 40, 50)), "E   Speak", Color("6a5a40"))
		at_heel(kid, i); out.append(kid)
	return out

func talk(id: String) -> bool:
	match id:
		"ilinca": _ilinca()
		"mob": _hannes()
		"giant":
			mark("sx_giant_talk")
			Talk.open("giant", "Uriașul", ["(He's sitting in the grass with his knees up. He has a clay horse between two fingers and is trying to work out which end is the front.)"] if not Talk.asked("giant", "back") else ["(He looks at you, to see if you're still there. You are.)"], func() -> Array: return [
				["back", "How's your back?", ["(He feels the back of his neck for a while.)", "Was hot. Now not hot."]],
				["why", "Why did you take them?", ["Laughing. Down there. Every day, laughing.", "Up here not laughing.", "> You could have asked.", "(He thinks about it. It has plainly never come up.)"]],
				["alone", "Are there any more of you?", ["Was mother. Was brother. Brother is hill now.", "> Which hill?", "(He pats the one you are standing on.)"]],
				["bye", "They have to go home.", ["Now?", "> Their mothers are shouting.", "Mine also shouted."], ],
				["let", "Say goodbye to them first.", ["(He holds out one finger. All three of them shake it.)", "(Ioana looks at the horse, and at him, and puts it back in his hand and closes the fingers, one by one. It takes her both arms.)"], {"do": func(): mark("sx_goodbye")}]])
		"kid1", "kid2", "kid3":
			if has("sx_giant") and not has("sx_done"):
				G.start_dialogue(KIDS[id], [{"kid1": "He can stack nine. Nine! Father can't even lift one.", "kid2": "He's got my horse. He's only borrowing it.", "kid3": "Is it far? Will you carry me?"}[id]])
				return true
			if has("sx_done") and not has("sx_sing"): _song()
			else: G.start_dialogue(KIDS[id], ["He can stack nine. Nine! Father can't even lift one." if has("sx_giant") else "He won't put us down! He says one more!"])
		_: return false
	return true

func _ilinca() -> void:
	if not has("sx_job") and not has("sx_giant"):
		Talk.open("ilinca", "Ilinca, potter", ["Not today, I've got a kiln going. Are you with them?"] if not Talk.asked("ilinca", "whom") else ["Well? You've got eyes."], func() -> Array:
			var t: Array = []
			if not Talk.asked("ilinca", "whom"):
				t.append(["whom", "With whom?", ["(She points her chin at the square.) The brains.", "Three children in three nights. Paul, then my neighbour's Ioana, then Andrei. Out of bed, no noise. And they've decided it's Bunești."]])
				t.append(["pot", "What are you making?", ["A pot."]])
				return t
			t.append(["bunesti", "Why Bunești?", ["Because it isn't Saschiz."]])
			t.append(["ioana", "What was the girl wearing?", ["A shirt. And she had my horse. Blue, white flowers, this big. She sleeps with it. If she dropped it, she was running.", "> Or she put it down.", "Ioana doesn't put it down."]])
			t.append(["yes", "I'll look at the ground.", ["Do. Nobody has. They're all looking at each other."], {"end": true, "do": func(): mark("sx_job"); Hud.toast("New quest: The Missing Children")}])
			return t)
	elif has("sx_giant") and not has("sx_done"):
		G.start_dialogue("Ilinca, potter", [
			"(She counts them. Three. She counts them again.)",
			"Where were they?", "> Up at the fortress. A giant took them. He wanted to play with somebody.",
			"And he let you take them?", "> We talked about it.",
			("Ioana, where's your horse?" if has("sx_goodbye") else "Ioana, what are you crying for?"),
			("(Ioana says the giant is looking after it. Ilinca says she'll make her another one. Ioana says she doesn't want another one.)" if has("sx_goodbye") else "(Ioana has left her horse up there. She says he'll be careful with it.)"),
			"Andrei brought a stone. He says it's a present from him. Take it, I've got enough stones in my clay.",
		], func():
			mark("sx_done"); mark("token_fort_stone")
			G.player.coins += 25
			Audio.sfx("coin", -4.0)
			Hud.toast("Quest complete: The Missing Children.  Token: a stone from the fortress"))
	else: G.start_dialogue("Ilinca, potter", ["Past the old well and up through the wood. You'll hear them." if has("sx_brawl") else "Down. Look down."])

func _hannes() -> void:
	if has("sx_brawl"):
		G.start_dialogue("Hannes, smith", ["(He's holding a piece of raw meat to his eye.)", "It was dark.", "> It was noon."])
	elif not has("sx_carts"):
		Talk.open("mob", "Hannes, smith", ["Bunești! They've wanted our tower since my grandfather. First the children, then the bells!"], func() -> Array: return [
			["tower", "What would they do with a tower?", ["Look at it! From up close!"]],
			["church", "Is the church finished?", ["Twenty-eight years. My father started paying for it. It wants a roof on the south side and it'll get it when Hans finds the money, and Hans says he's looked."]],
			["proof", "Did anybody see them?", ["You don't see them. That's how you know."]],
			["ladle", "Whose is the ladle?", ["(He looks at his hand.)", "My wife's."]]])
	else:
		G.start_choice("Hannes, smith", ["You again. Found them, did you?"], [
			"The carts haven't moved since yesterday.", "It has feet as long as a cart.", "Go home, all of you."], func(pick: int):
			var said: Array = [
				["Then they carried them!", "> Carried by what? There's one footprint by the yards that isn't a child's. You could sleep in it.", "In a... he's with them! He's been paid!"],
				["What has?", "> Whatever walked next to the children. Barefoot. You could lie down in the print.", "(A silence. Then, from the back: \"He's from Bunești!\")"],
				["Who says so?", "> Somebody with a dog.", "(Azorel yawns.)", "He's laughing at us! The dog's laughing!"]][clampi(pick, 0, 2)]
			G.start_dialogue("Hannes, smith", said + ["(Somebody throws a turnip. It hits Hannes. After that it's hard to say who's from where.)"],
				func(): if is_instance_valid(G.level) and G.level.has_method("brawl"): G.level.brawl()))

## The children on the church steps sing the sun-calling rhyme and make up verses about the hunter.
func _song() -> void:
	mark("sx_sing")
	Audio.sfx("kids_song", -10.0)
	G.start_dialogue("The children", [
		"(They line up on the steps. The smallest one counts them in and starts before she's finished counting.)",
		"\"Ieși, soare, din închisoare, / Că te caută o căprioară, / Cu cercei de aur mare! / Vino, soare, pe pământ, / Că la noi e numai vânt!\"",
		"Ioana: Now the one about him.",
		"Paul: \"Big boots, long knife, afraid of his own wife! Came down from the mountain, slept in the hay, frightened all the giant's sheep away!\"",
		"> He hasn't got any sheep.",
		"Paul: It has to rhyme.",
		"(You find three dried plums in your pocket. Andrei holds his up to the light, wipes it on his knee, and eats it.)",
		"Andrei: He can stay."],
		func():
			G.player.coins += 10
			Audio.sfx("coin", -4.0)
			Hud.toast("The children plait you a ring of sweetgrass.  +10 coins"))

func after_brawl() -> void:
	mark("sx_brawl")
	G.start_dialogue("The square", [
		"(They sit up one after another and feel whether everything's there.)",
		"Hannes: How long, did you say?", "> You could sleep in it.", "Hannes: Hm.",
		"(Nobody goes home. It has gone quiet enough to hear the hill.)",
		"(A child is counting up there. Something very big is laughing, a little behind the joke.)"])

func use(p: Prop) -> void:
	if p.kind == "clue":
		if not has("sx_job"):
			G.start_dialogue("Saschiz", ["(You say good day. Nobody hears it.)"])
			return
		var first := not has("sx_c_" + p.id)
		mark("sx_c_" + p.id)
		var after := func():
			if first: Hud.toast("Clue %d/%d" % [clues_found(), CLUES.size()])
		match p.id:
			"tracks": G.start_dialogue("Footprints", ["(A child's foot, bare, going out to the pasture. Not running.)", "(And next to it a hole in the mud. You step back. It has toes.)"], after)
			"clayhorse": G.start_dialogue("Clay horse", ["(A clay lamb. Ten steps on, a clay cockerel. No horse.)", "(They're standing up. All of them are looking the same way.)"], after)
			_: G.start_dialogue("Stacked stones", ["(Boulders. Seven of them, one on top of the other, at the edge of the field. The top one is a small one.)", "(You push it. It doesn't mind.)"], after)
		return
	match p.id:
		"carts":
			if clues_found() < CLUES.size():
				G.start_dialogue("The neighbours' carts", ["(The Bunești carts. An ox looks at you as if you owed it something.)"])
			else:
				mark("sx_carts")
				G.start_dialogue("The neighbours' carts", [
					"(The ruts come in off the road and stop. There's a day's worth of dung behind every ox.)",
					"(Boots go to the tavern. Fewer boots come back.)",
				], func(): Hud.toast("The neighbours are innocent. Tell the mob at the clock tower."))
		"hill":
			if not has("sx_brawl"): G.start_dialogue("The fortress hill", ["(A path, going up into the trees. Somebody has moved the boulders off it and put them in a row.)"])
			else: Loader.goto_level("uriasi")
		"road":
			if not has("sx_done"): G.start_dialogue("The road west", ["> Not without the three of them."])
			else: Loader.goto_level("sapartoc")
		"exit": Loader.goto_level("saschiz", hill_path + Vector2(0, 120))
