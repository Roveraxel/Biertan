## The end of the road, in Sighișoara: Lorena in the Tinsmiths' Tower, the baron who would very much like her
## taken off his hands, the midnight he cannot help, and the wedding of the dead he was refused in 1321,
## which does not go the way anybody planned.
class_name FinQuest
extends RefCounted

const PREP := ["fir", "priest", "table"]

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)
static func on() -> bool: return has("v3_azorel") and not has("fin_done")

static func prep() -> int:
	var n := 0
	for x in PREP:
		if has("fin_p_" + x): n += 1
	return n

func _to(id: String, label: String) -> Array:
	return [G.level.spots[id], label] if G.level.spots.has(id) else []

func _near(ids: Array) -> Array:
	var pl: Vector2 = G.player.pos
	var best := []; var bd := INF
	for it in ids:
		if G.level.spots.has(it[0]) and pl.distance_to(G.level.spots[it[0]]) < bd:
			bd = pl.distance_to(G.level.spots[it[0]]); best = [G.level.spots[it[0]], it[1]]
	return best

func target() -> Array:
	if G.current == "hillchurch": return G.level.pointer()
	if G.level.night: return _to("bell", "The Clock Tower bell") if G.level.bell_ready() else []
	if not has("fin_spirid"): return _to("captain", "The Butchers' Tower")
	if not has("fin_key"): return _to("baron", "The baron") if G.current == "draculhouse" else _to("dracul_door", "The house with the dragon")
	if not has("fin_lorena"): return _to("tower", "The Tinsmiths' Tower")
	if not has("fin_dawn"): return _to("baron", "The baron")
	if prep() < PREP.size():
		var l := []
		if not has("fin_p_fir"): l.append(["bvlad", "Laurențiu's cart"])
		if not has("fin_p_priest"): l.append(["finpriest", "A priest, asleep"])
		if not has("fin_p_table"): l.append(["butcher", "Meister Thomas"])
		return _near(l)
	return _to("stair", "The Scholars' Stair")

func objective() -> String:
	if G.current == "hillchurch": return G.level.line()
	if G.level.night: return G.level.night_line()
	if not has("fin_arrive"): return ""
	if not has("fin_spirid"): return "Sighișoara, at dusk. Somebody under the Butchers' Tower owes you a favour."
	if not has("fin_key"): return "He is in the house with the dragon on its sign. Get her back."
	if not has("fin_lorena"): return "The Tinsmiths' Tower. You have the key."
	if not has("fin_dawn"): return "Nearly midnight. He asked you to be near him when it strikes."
	if prep() < PREP.size(): return "A wedding of the dead: a fir tree, a priest, a table. (%d/%d)" % [prep(), PREP.size()]
	return "Everything is ready. Up the Scholars' Stair, to the church on the hill."

func marker(id: String) -> bool:
	match id:
		"captain": return not has("fin_spirid")
		"baron": return (has("fin_spirid") and not has("fin_key")) or (has("fin_lorena") and not has("fin_dawn"))
		"bvlad": return has("fin_dawn") and not has("fin_p_fir")
		"finpriest": return has("fin_dawn") and not has("fin_p_priest")
		"butcher": return has("fin_dawn") and not has("fin_p_table")
	return false

func pending(p: Prop) -> bool:
	match p.id:
		"tower": return has("fin_key") and not has("fin_lorena")
		"stair": return prep() == PREP.size()
		"bell": return G.current == "sighisoara" and G.level.bell_ready()
	return false

func arrive() -> void:
	if has("fin_arrive"): return
	mark("fin_arrive")
	G.start_dialogue("Sighișoara", [
		"(Every shutter on the square is shut. It was August when you came down here to look for work. It isn't even Saint Martin's.)",
		"(Azorel doesn't stop to smell anything. He goes straight for the Butchers' Tower.)"])

func talk(id: String) -> bool:
	match id:
		"azorel":
			G.start_dialogue("Azorel", ["(He leans on you. Then he remembers he's on duty.)"])
		"captain": _captain()
		"butcher": _thomas()
		"baron": _baron()
		"lorena": _lorena()
		"bvlad", "bmagda": _cart()
		"finpriest": _priest()
		_: return false
	return true

func _captain() -> void:
	if has("fin_spirid"):
		G.start_dialogue("The spiriduș captain", ["Tinsmiths' Tower. South wall. We don't go near it. She throws things."] if not has("fin_lorena") else ["A WEDDING! We're bringing the middle! We're bringing WHOLE ONES!" if has("sig_middle") else "A WEDDING! What do we do at weddings?", "(Somebody behind him: Eat.)"])
		return
	G.start_dialogue("The spiriduș captain", [
		"HALT! Who... (He's seen the button.)", "It's HIM. He KEPT it. LADS! HE KEPT IT!",
		"(The wall cheers.)",
		"We know, we know. A gentleman came in on the Viscri road, last night, over the wall. He had a lady. He wasn't holding her right. You've got to hold them by the scruff.",
		"He locked her in the Tinsmiths'. Then SHE locked it. From the inside. Then she hung garlic on it. He sat down on the steps and put his hand in the horse trough and said a word we didn't know.",
		"> Where's he now?", "In the house with the dragon. Nobody lives there. So he does.",
	], func(): mark("fin_spirid"); Hud.toast("The house with the dragon on its sign, on the square."))

func _baron() -> void:
	var who := "The baron of Biertan"
	if not has("fin_spirid"):
		G.start_dialogue(who, ["(There's somebody at the upstairs window. Then there's only the curtain.)"])
	elif not has("fin_key"):
		G.start_dialogue(who, [
			"(He's sitting at the end of a very long table with his hand in a towel. He doesn't get up. He looks as if he'd like to, and has thought about it.)",
			"> Let her go. Now. And if there's a scratch on her, there won't be one stone of your family left on another.",
			"Who, that girl?", "(He unwraps the towel. You count. Four.)",
			"She's wild. She bit it off. I said, madam, I regret the necessity, and she bit it off. She tried to put garlic in my mouth. The whole head. With the skin on.",
			"I had to lock her in the tower. She's made it worse in there. I can smell it from here.",
			"(He slides a key down the table, as far as his arm will go.)", "Here. Take it. Just keep her away from me.",
			"Two hundred years I waited, hunter. I had the shirt ordered. (He looks at his hand.) I thought it would be somebody who liked soup.",
		], func(): mark("fin_key"); Audio.sfx("coin", -4.0); Hud.toast("The key to the Tinsmiths' Tower."))
	elif not has("fin_lorena"):
		G.start_dialogue(who, ["South wall. Follow your nose. Forgive me if I don't come."])
	elif not has("fin_dawn"):
		G.start_choice(who, [
			"(He has come out on the square. He's standing exactly in the middle of it, as far as he can get from every door.)",
			"It's nearly twelve. I have to tell you something and I'd be obliged if you'd believe it. After twelve that won't be me.",
			"I hear it afterwards from other people. In Biertan they'd stopped telling me.",
			"There's the bell, in the Clock Tower. It holds me. Not for long. Hit me then. If I say please, hit me harder, I never say please to people I mean to spare.",
		], ["Give me a moment.", "I'm ready. Let it strike."], func(pick: int):
			if pick == 1: G.level.midnight())
	elif prep() < PREP.size():
		G.start_dialogue(who, ["(He's walking round the square, doing his cuffs.)", "Is it a tall one? The fir? She'd have been tall. I always thought she'd be tall.", "> What was she called?", "They hadn't told me yet.", "(He gets as far as the well and comes back.)", "I don't suppose a fir keeps? If one put it off a week. I only ask."])
	else:
		G.start_dialogue(who, ["(He's got the shirt on. It fits. He can't find anything to do with his hands.)", "Is it time?", "> It's time.", "And after that, nothing. For good. (He looks across the square. She's telling a grown man how to carry a bench.) Yes. Well. One said one would."])

func _lorena() -> void:
	if not has("fin_dawn"):
		G.start_dialogue("Lorena", ["I'm fine. Stop feeling my arms.", "Go and stand by him. Somebody should. It isn't going to be me, he flinches."])
	elif prep() < PREP.size():
		G.start_dialogue("Lorena", ["Tree, priest, table. I'll do candles.", "Have you noticed that girl with the flowers?", "> What about her?", "No. All right. Go and get your tree."])
	else:
		G.start_dialogue("Lorena", ["Up. And then you're telling me about the trousers.", "> Who told you?", "Magda. She did the weathervane as well. With gestures."])

func _thomas() -> void:
	if not has("fin_dawn"):
		G.start_dialogue("Meister Thomas", ["Not one ham. Not ONE. They carry it up for me before I'm awake. They're in step.", "I put the milk out. Don't tell Gertrud. She puts it out as well."])
	elif has("fin_p_table"):
		G.start_dialogue("Meister Thomas", ["They've folded the napkins. Into hats. I didn't ask for that."])
	else:
		G.start_dialogue("Meister Thomas", [
			"For a funeral.", "> And a wedding.", "Which?", "> Both. Same man.", "(He thinks about it professionally.) They eat more at the funerals.",
			"LADS!", "(The wall: AYE!)", "The long table. Up the hill. Everything that's smoked. And no garlic in the sausage, the groom's particular.",
			"(The table gets up and goes across the square by itself. If you bend down you can see the feet.)",
			"(Behind you: \"That coat's two hundred years old.\" \"Madam, it was new when I died in it.\" \"Who wove this?\" \"I'm afraid I never asked.\" \"No. They never do.\")",
		], func(): mark("fin_p_table"); Hud.toast("The table (%d/%d)" % [prep(), PREP.size()]))

func _cart() -> void:
	if not has("fin_dawn"):
		G.start_dialogue("Laurențiu and Magda", ["(Not here yet. It's a long road, and he won't have hurried the horse.)"])
	elif has("fin_p_fir"):
		G.start_dialogue("Magda and Laurențiu", ["Laurențiu: I cried at ours.", "Magda: You had hay fever.", "Laurențiu: It was January."])
	else:
		G.start_dialogue("Laurențiu and Magda", [
			"Magda: ALL NIGHT! We drove all night! He stopped twice to ask the horse how it was!", "Laurențiu: He was tired.", "Magda: I was tired! Did you ask ME?", "Laurențiu: I asked you. You said HAIDA.",
			"> I need a fir tree.", "(Laurențiu looks at the back of the cart. Then at Magda. Magda looks at the clock.)",
			"Magda: I made him cut one. On the way. I had a feeling.", "Laurențiu: She stood under it and told me which way it would fall.", "Magda: And?", "Laurențiu: And then I pulled her out.",
			"(It has ribbons on it already. They're hers. He carries it up the hill, and she goes behind telling him he's holding it wrong, with her hand flat on his back.)",
			"(As it goes past: \"You may hold my distaff.\" \"Madam, my father fought at Rozgony.\" \"And you?\" \"I held the horse.\" \"Good. Then you know how to hold something.\")",
		], func(): mark("fin_p_fir"); Hud.toast("The fir tree (%d/%d)" % [prep(), PREP.size()]))

func _priest() -> void:
	if has("fin_p_priest"):
		G.start_dialogue("Father Bálint", ["I've buried them and I've married them. Never before lunch, and never the same one."])
		return
	G.start_dialogue("Father Bálint", [
		"(Asleep on a bench with his hat on his face. The small sheep's under the bench.)", "Radu sent me. For emergencies. With a bottle. The bottle's been.",
		"> There's a man who needs burying.", "Is he dead?", "> Yes. He'd also like to get married first.", "(From under the hat:) Is he baptised?",
		"(The baron, from the other side of the square: In 1297. In Biertan. By Father Johannes. It was raining.)",
		"Then I don't see the difficulty.", "(He sits up. He looks across the square for a while.)", "Who's the young woman with the pot of coals? She's just told the deceased his collar's crooked. He's letting her.",
	], func(): mark("fin_p_priest"); Hud.toast("The priest (%d/%d)" % [prep(), PREP.size()]))

static var tower_step := Vector2.ZERO   # where he stood when he put the key in

## The key turns, and Lorena is behind the door. Played by itself when her night in the tower is over (sighisoara.gd).
func _tower_door() -> void:
	G.start_dialogue("The Tinsmiths' Tower", [
		"(You turn the key. The door comes open at you, with somebody behind it.)",
		"(She's got a rope made of bedsheets over her shoulder and a candlestick in her hand. She smells of sheep.)",
		"Lorena: You're EARLY. I'd nearly done it.", "> It's been one night.", "Lorena: It's been a very LONG night!",
		"I bit him. Did he tell you? He fainted. Twice. I had to step over him.",
		"(Azorel gets past you. She goes down on her knees in the garlic and gets hold of him, all of him, and nobody says anything for a while.)",
		"Lorena: (into the dog) You came all this way.", "> So did I.", "Lorena: I was coming to you.",
		"Somebody told him I was his bride. He can't say who. He tries, and it won't come out.", "> He's not right in the head, at night.", "Lorena: No. He's like somebody on a string.",
		"(She looks up.) Is that a patch? On your trousers?", "> It's a long story.",
	], func():
		mark("fin_lorena")
		Hud.toast("Lorena is free. The baron wants a word before midnight.")
		Loader.goto_level("sighisoara", G.player.pos))

func use(p: Prop) -> void:
	match p.id:
		"tower":
			if not has("fin_key"): G.start_dialogue("The Tinsmiths' Tower", ["(Locked from the outside. Then locked from the inside. Garlic on the latch, on the hinges, in the keyhole. Somebody's singing in there, not happily.)"])
			elif has("fin_lorena"): G.start_dialogue("The Tinsmiths' Tower", ["(Empty. It'll be a hundred years before anybody keeps milk in it.)"])
			else:
				if not has("fin_tower_open"):   # first, her night
					tower_step = G.player.pos
					Loader.card = "The night before."
					Loader.goto_level("tintower")
				else: _tower_door()
		"bell": G.level.ring_bell()
		"joimarita":
			G.start_dialogue("Joimărița", ["(She's sewing a button on a cuff. The cuff's still on him. He's standing very still.)", "Look at that thumb. He held a plough, that one. Not for long. Somebody told him it wasn't for the likes of him.", "It's a pity to put that in a box."])
		"stair":
			if prep() < PREP.size(): G.start_dialogue("The Scholars' Stair", ["(The stair up to the Church on the Hill. Tree, priest, table, and then.)"] if has("fin_dawn") else ["(The stair up to the Church on the Hill. Not in the dark.)"])
			else: Loader.goto_level("hillchurch")
		"dracul_door":
			if not has("fin_spirid"): G.start_dialogue("The house with the dragon", ["(Bolted. The curtain upstairs moves, and then is very careful not to.)"])
			else: Loader.goto_level("draculhouse")
		"dracul_out": G.level.leave()
		"dh_book": G.level.read_book(p)
		"dh_door": G.level.try_door()
		"portrait":
			G.start_dialogue("The house with the dragon", ["(Four people at a table, painted straight on the wall. One of them's got a moustache. He looks as if you'd come in without knocking.)", "(Somebody was born in this house, they say in the square, and then they talk about something else. The baron says he never met him, and that one heard things.)"])
