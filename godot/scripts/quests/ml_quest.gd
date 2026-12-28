## "The Morning After", Mălâncrav. The hunter wakes without his trousers and reconstructs the night from four
## witnesses, the man who got him drunk (Vlad) and three memories (each a short playable flashback), climbs the tower for his trousers, clears
## the crypt his bell-ringing woke, and keeps a drunken oath to Muma Pădurii.
class_name MlQuest
extends RefCounted

const WITNESSES := ["msexton", "orchard", "mbaker", "mchild", "vladmarin"]
const FLASH := ["cup", "twig", "stones"]

static var crypt_door := Vector2.ZERO

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func heard() -> int:
	var n := 0
	for w in WITNESSES:
		if has("ml_c_" + w): n += 1
	return n

static func remembered() -> int:
	var n := 0
	for f in FLASH:
		if has("ml_f_" + f): n += 1
	return n

static func unlocked(f: String) -> bool:
	match f:
		"cup": return has("ml_job")
		"twig": return has("ml_c_mchild")
		"stones": return has("ml_c_orchard")
	return false

func _flashing() -> bool:
	return G.current == "malancrav" and G.level.in_flashback

func _to(id: String, label: String) -> Array:
	return [G.level.spots[id], label] if G.level.spots.has(id) else []

func target() -> Array:
	if _flashing(): return G.level.dog_target()
	if G.current == "belltower": return G.level.climb_target()
	if G.current == "malcrypt": return []
	if not has("ml_job"): return _to("petru", "Petru the farmer")
	if remembered() < FLASH.size() or heard() < WITNESSES.size():
		var l := []
		for w in WITNESSES:
			if not has("ml_c_" + w): l.append([w, "Somebody who saw you"])
		for f in FLASH:
			if not has("ml_f_" + f) and unlocked(f): l.append([f, "Something from last night"])
		var pl: Vector2 = G.player.pos
		var best := []; var bd := INF
		for it in l:
			if G.level.spots.has(it[0]) and pl.distance_to(G.level.spots[it[0]]) < bd:
				bd = pl.distance_to(G.level.spots[it[0]]); best = [G.level.spots[it[0]], it[1]]
		return best
	if not has("ml_pants"): return _to("tower", "The church tower")
	if not has("ml_crypt"): return _to("crypt", "The crypt")
	if not has("ml_moroi"): return _to("muma", "The edge of the village")
	if not has("ml_stake"): return _to("muma", "Muma Pădurii")
	if not has("ml_done"): return _to("msexton", "The bell-ringer")
	return _to("road", "The road to Richiș")

func objective() -> String:
	if _flashing(): return G.level.flash_line()
	if G.current in ["malcrypt", "belltower"]: return G.level.line()
	if not has("ml_arrive"): return ""
	if not has("ml_pants") and not has("ml_job"): return "Find my pants.  (What happened last night?)"
	if not has("ml_pants") and (heard() < WITNESSES.size() or remembered() < FLASH.size()):
		return "Find my pants.  Last night: " + _timeline()
	if not has("ml_pants"): return "Find my pants. They are flying from the church tower."
	if not has("ml_crypt"): return "Something is stirring under the church. The crypt."
	if not has("ml_moroi"): return "Dusk. Moroi are hunting at the edge of the village."
	if not has("ml_stake"): return "Muma Pădurii is waiting for you at the edge of the village."
	if not has("ml_done"): return "The bell-ringer wants a word about his bell rope."
	return "The road leads on to Richiș, and Biertan."

func _timeline() -> String:
	var parts := PackedStringArray()
	parts.append("the brawl at Criș" if has("ml_f_cup") else "? ? ?")
	parts.append(("the old woman at the forest edge" if has("ml_f_twig") else "an old woman at the forest edge? ? ?") if has("ml_c_mchild") else "? ? ?")
	parts.append(("the plum tree, the wolves, the tower" if has("ml_f_stones") else "a plum thief and wolves? ? ?") if has("ml_c_orchard") else "? ? ?")
	if has("ml_c_vladmarin"): parts.append("Vlad, filling the cup")
	if has("ml_c_mbaker"): parts.append("a bear eating a loaf")
	return " → ".join(parts) + "  (witnesses %d/%d, memories %d/%d)" % [heard(), WITNESSES.size(), remembered(), FLASH.size()]

func marker(id: String) -> bool:
	match id:
		"petru": return not has("ml_job")
		"msexton", "orchard", "mbaker", "mchild", "vladmarin":
			return (has("ml_job") and not has("ml_c_" + id)) or (id == "msexton" and has("ml_stake") and not has("ml_done"))
		"muma": return has("ml_moroi") and not has("ml_stake")
	return false

func pending(p: Prop) -> bool:
	if p.kind != "task": return false
	match p.id:
		"cup", "twig", "stones": return unlocked(p.id) and not has("ml_f_" + p.id)
		"tower": return remembered() == FLASH.size() and heard() == WITNESSES.size() and not has("ml_pants")
		"crypt": return has("ml_pants") and not has("ml_crypt")
	return false

func arrive() -> void:
	if has("ml_arrive"): return
	mark("ml_arrive"); mark("ml_pantsless")
	G.start_dialogue("Mălâncrav", [
		"(Hay.)", "(Hay in your mouth. A plum stone in your ear.)", "(There's a draught.)", "(You feel around for where it's coming from.)",
		"> Where are my trousers?",
	], func(): Hud.toast("New quest: The Morning After.  Find my pants."))

func talk(id: String) -> bool:
	match id:
		"petru": _petru()
		"msexton": _msexton()
		"orchard":
			_witness("orchard", "The orchard keeper", [
				"(He looks at your legs. He looks at the sky.)", "Nice morning.", "> What happened to your tree?",
				"Somebody fell out of it. The top one. After the good plums. I give him that, he knew which ones.",
				"Then the wolves came, and he stood there with a branch and the lid off my barrel. He was singing. Your friend was up what's left of the tree. He kept shouting that you were doing very well.", "> Did he win?", "I'm not sure they were playing the same game."])
		"mbaker":
			_witness("mbaker", "The baker", [
				"Two in the morning. I open the shutter, there's a bear.", "> And?", "He was sitting. He had one of my loaves in both hands. He nodded at me.",
				"There were two men with him. One was explaining love. The good-looking one was saying it never lasts.", "> To the bear?", "The bear thought he should tell her."])
		"mchild":
			_witness("mchild", "A child", [
				"You told her she was beautiful!", "> Who?", "The old one! At the wood! With the bark! (She can hardly stand.)",
				"She went green! And then you gave her your flute, and you got down on your knee, and you fell over!"])
		"vladmarin": _vlad_marin()
		"kidsa", "kidsb": G.start_dialogue("Children", ["Your Majesty!"] if has("ml_pants") else ["(They can't speak. One of them has to be held up.)"])
		"mgranny": G.start_dialogue("A grandmother", ["Well. Now I can't see anything. (She sounds disappointed.)"] if has("ml_pants") else ["Shame on you! Next to a church!", "(She has brought a chair out.)"])
		"muma":
			if is_instance_valid(G.level) and G.level.has_method("muma_talk"): G.level.muma_talk()
		"mbear": G.start_dialogue("The bear", ["(It still has your bow on its leg. It's grey now. It shows it to you.)"])
		_: return false
	return true

## Tall, handsome, fit, and left by everybody. He filled the cup last night and thought every idea was a good one.
func _vlad_marin() -> void:
	var who := "Vlad"
	if not has("ml_job"):
		G.start_dialogue(who, ["(He lifts his cup to you. He looks at your legs.)", "You see? You left them. For me it's always the other way round."])
		return
	var first := not has("ml_c_vladmarin")
	mark("ml_c_vladmarin")
	if first: Hud.toast("Last night: %d/%d witnesses" % [heard(), WITNESSES.size()])
	if has("vm_listen"): G.start_dialogue(who, ["Say something.", "> What?", "Anything. I'm practising."]); return
	if has("vm_drink"): G.start_dialogue(who, ["(He's found another cup.) To Salma. No. To you. You didn't leave.", "> I'm leaving now.", "(He nods. He's used to it.)"]); return
	Talk.open("vladmarin", who, ["(He hasn't slept, and it suits him. He's got a cup. It's early for a cup.)", "My friend! What a night. You were magnificent."] if first else ["Sit. Everybody else is leaving me, you may as well sit."], func() -> Array:
		var list: Array = [
			["drunk", "What happened last night?", ["Everything. (He's proud of it.)", "You danced. You fell in love. You fell out of a tree. Then I went up the tower to call Salma, and you came up after me to get me down.", "> Did she answer?", "Biertan answered."]],
			["stop", "Why didn't you stop me?", ["From what? You said, I'm going to tell that old woman she's beautiful. I said, tell her. You said, I'm going up that tree. I said, look at those arms, of course you are.", "> And the trousers?", "You said a king needs a flag. I said, a king does need a flag."]],
			["salma", "Who's Salma?", ["(He puts the cup down for that one.)", "She left me. Thursday. She said, Vlad, you're very beautiful and I'm very tired.", "She took the good pan."]]]
		if Talk.asked("vladmarin", "salma"): list.append(["others", "Has this happened before?", ["Ilse. Then the other Ilse. Then Dorothea, and she'd only come about the roof.", "> What did they say?", "All the same thing. All of them. I wasn't listening."]])
		if Talk.asked("vladmarin", "others"):
			list.append(["listen", "Next time, listen to her.", ["To what?", "> To what she says.", "(He's quiet for so long that a hen comes to have a look.)", "The whole thing?"], {"end": true, "do": func(): mark("vm_listen")}])
			list.append(["better", "You're better off without them.", ["That's what I say! That's what I told you about the trousers.", "(He fills the cup.)"], {"end": true, "do": func(): mark("vm_drink")}])
		return list)

func _petru() -> void:
	if not has("ml_job"):
		Talk.open("petru", "Petru, farmer", ["(He's leaning on a pitchfork, and he has been waiting for this since five o'clock.)", "Good morning, Your Majesty."], func() -> Array: return [
			["why", "Why Majesty?", ["You said so. From my gate. \"I AM THE KING OF MĂLÂNCRAV.\" Three in the morning. The dog stood up.", "> And?", "We've already got Apafi. We thought, why not."]],
			["trousers", "Did I have trousers?", ["At the gate, yes. In the hay, no.", "> And in between?", "In between there was a bell."], {"do": func(): mark("ml_petru_bell")}],
			["lend", "Could you lend me a pair?", ["I could.", "(He goes on leaning on the pitchfork.)"]],
			["go", "Who else was awake?", ["Who wasn't? Ask the bell-ringer. Ask the baker. Ask the man with the plums. Walk slowly, there's people who've only just heard."], {"end": true, "do": func(): mark("ml_job"); Hud.toast("What happened last night? Ask around.")}]])
	else: G.start_dialogue("Petru, farmer", ["Sire." if has("ml_pants") else "Mind the nettles."])

func _msexton() -> void:
	if has("ml_stake") and not has("ml_done"):
		G.start_dialogue("The bell-ringer", [
			"You spliced my rope.", "> I broke it.", "You did. (He pulls it. It holds.) People don't usually come back for that part.",
			"That thing your dog dug out, there's more down there. In the crypt. Little ones, linen. Somebody put them between the stones. I thought they were yours.",
			"> Who's been down there?", "His lordship's grandfathers. And the Keeper, the one from Biertan. He came to bless it in spring. Took thirty-five florins.",
			"> He can't help it. There's somebody in his head.", "Then there's somebody in his head who can count.",
			"Here. If the king wants to go up again he can use the door.",
			"Biertan answered, you know. When you rang. That bell's been dumb for fifteen years. I sat up in bed.",
		], func():
			mark("ml_done"); mark("token_tower_key")
			G.player.coins += 25
			Audio.sfx("coin", -4.0)
			Hud.toast("Quest complete: The Morning After.  Token: the church tower key"))
	else:
		_witness("msexton", "The bell-ringer", [
			"Three in the morning. My bell.", "> How was it?", "...Not bad. You've got no left hand, but you've got feeling.",
			"I didn't go up. There was a man up there shouting for a Salma. And another one shouting that he had no flag, and then he had one. (He looks up. You look up. You both look down again.)"])

func _witness(id: String, who: String, lines: Array) -> void:
	if not has("ml_job"):
		G.start_dialogue(who, ["(They look at your face. It's a great effort.)", "Petru's looking for you."])
		return
	var first := not has("ml_c_" + id)
	mark("ml_c_" + id)
	G.start_dialogue(who, lines, func():
		if first: Hud.toast("Last night: %d/%d witnesses" % [heard(), WITNESSES.size()]))

func use(p: Prop) -> void:
	match p.id:
		"cup", "twig", "stones":
			if has("ml_f_" + p.id): return
			if not unlocked(p.id): G.start_dialogue(p.display, ["(It seems to know you. You don't know it.)"])
			else: G.level.flashback(p.id)
		"rope": G.level.use_rope()
		"tower":
			if has("ml_pants"): G.start_dialogue("The church tower", ["(The weathervane looks cold.)"])
			elif remembered() < FLASH.size() or heard() < WITNESSES.size(): G.start_dialogue("The church tower", ["(There's something on the weathervane. It's brown. It has two legs.)", "> Later."])
			else: G.level.climb_tower()
		"crypt":
			if not has("ml_pants"): G.start_dialogue("The crypt stairs", ["> Not like this."])
			elif has("ml_crypt"): G.start_dialogue("The crypt stairs", ["(Quiet.)"])
			elif not has("ml_f_dog"):   # he was sober
				G.start_dialogue("The crypt stairs", ["(Azorel's sitting on the top step. He won't get off it. He looks at the stairs, and at you, and at the stairs.)", "> You were here last night.", "(He was. All of it. He hasn't had a drink in his life.)"], func(): G.level.flashback("dog"))
			else: Loader.goto_level("malcrypt")
		"road":
			if not has("ml_done"): G.start_dialogue("The road", ["> The bell-ringer wants a word. He's earned it."])
			else: Loader.goto_level("richisvillage")
