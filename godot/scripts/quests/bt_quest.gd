## Biertan. By day "The Baron's Table": a warm welcome, a supper with no salt on it, and three things in the
## three walls that add up to what the baron is. He helps the hunter, and pushes him at the baron: he wants the baron gone, who has begun to remember.
## By night "The Locked Door": the sexton empties his bags of
## grave earth into the streets, the village runs, and the hunter fights up through the three gates to the
## sacristy door of 1515. Each of the nine things carried from the road draws two of its nineteen bolts;
## the baron draws the last himself.
class_name BtQuest
extends RefCounted

## flag, what it is, the memory it carries
const TOKENS := [
	["token_tin_button", "a bent tin button", "Sighișoara: the spiriduși carrying hams up the tower stair before dawn, in step."],
	["token_cellar_key", "the cellar key", "Viscri: the dogs barking again in the yards, every one of them."],
	["token_ribbon", "the ribbon from the shrine", "Criț: Floarea's wedding, her hands healed, the whole village dancing."],
	["token_fort_stone", "a stone from the fortress", "Saschiz: three children walking down the hill behind you, all of them talking at once."],
	["token_ana_lantern", "Ana's lantern", "Șapartoc: Ana in her hammock, swinging, finally at rest."],
	["token_samedru_candle", "a candle lit from Sâmedru's fire", "Apold: the dead at their tables, grumbling about the colivă."],
	["token_muma_twig", "a twig from Muma's oak", "Criș: Muma Pădurii under her oak. \"It's the bread, boy.\""],
	["token_tower_key", "the church tower key", "Mălâncrav: your trousers, flying from the weathervane."],
	["token_flower_ring", "a ring of dried flowers", "Richiș: Toader waking beside his brother with the nai."],
]
const WALLS := ["the outer wall", "the middle wall", "the inner wall"]
const SIGNS := ["salt", "garlic", "wine", "servant", "kennel"]       # what is odd at the baron's table
const PROOFS := ["couple", "grave", "ledger"]                         # one in each wall

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func tokens_have() -> int:
	var n := 0
	for tk in TOKENS:
		if has(tk[0]): n += 1
	return n

static func bolts() -> int:
	var n := 0
	for i in 3:
		if has("bt_bolt%d" % i): n += 1
	return n

static func signs() -> int:
	var n := 0
	for s in SIGNS:
		if has("bt_s_" + s): n += 1
	return n

static func proofs() -> int:
	var n := 0
	for s in PROOFS:
		if has("bt_i_" + s): n += 1
	return n

static func night() -> bool: return has("bt_night") and not has("bt_fled")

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
	if G.current == "sacristy":
		if has("bt_fled"): return _to("trapdoor", "The stair under the altar")
		return _to("altar", "The baron at the altar") if G.level.phase == 0 else []   # up the nave to him; once he wakes the fight needs no arrow
	if has("bt_fled"): return _to("down", "The road down to the gorge")
	if has("bt_night"):
		if has("bt_bolt0") and not has("bt_vm"): return _to("prison", "The marriage prison")
		for i in 3:
			if not has("bt_bolt%d" % i): return _to("guard%d" % i, "The" + WALLS[i].substr(3))
		return _to("church", "The church door")
	if not has("bt_invited"): return _to("baron", "The baron")
	if signs() < SIGNS.size():
		var l := []
		for s in SIGNS:
			if not has("bt_s_" + s): l.append([s, "Something odd"])
		return _near(l)
	if not has("bt_supper"): return _to("baron", "The baron")
	if proofs() < PROOFS.size():
		var l := []
		if not has("bt_i_couple"): l.append(["spouse1", "The outer wall"])
		if not has("bt_i_grave"): l.append(["grave", "The middle wall"])
		if not has("bt_i_ledger"): l.append(["ledger", "The inner wall"])
		return _near(l)
	if not has("ion_key"): return _to("bsexton", "The Keeper")
	if not has("ion_home"): return _to("ioncell", "The baron's cellar")
	return _to("baron", "The baron")

func objective() -> String:
	if G.current == "sacristy": return G.level.line()
	if not has("bt_arrive"): return ""
	if has("bt_fled"): return "He has gone down the stair under his tomb. Follow him: the stair in the sacristy, or the road down the hill to the gorge."
	if has("bt_night"):
		if has("bt_bolt0") and not has("bt_vm"): return "Laurențiu and Magda are locked in the marriage prison, by the outer wall. Get them out."
		for i in 3:
			if not has("bt_bolt%d" % i): return "Biertan by night. Fight through %s. (Gates open: %d/3)" % [WALLS[i], bolts()]
		return "The three gates stand open. He is in the church."
	if not has("bt_invited"): return "Biertan is busy and cheerful. The baron himself is coming down the stair to meet you."
	if signs() < SIGNS.size(): return "Supper at the baron's table, in the middle ring. Keep your eyes open. (%d/%d)" % [signs(), SIGNS.size()]
	if not has("bt_supper"): return "Sit down to supper with the baron."
	if proofs() < PROOFS.size(): return "Something is wrong in Biertan. Ask in each of the three walls. (%d/%d)" % [proofs(), PROOFS.size()]
	if not has("ion_key"): return "Ionuț is somewhere in this place. The Keeper has all the keys. Ask him."
	if not has("ion_home"): return "The baron's cellar, behind the kitchen. Get the boy out."
	return "You know what he is. Say it to his face."

func marker(id: String) -> bool:
	match id:
		"baron": return not night() and not has("bt_fled") and (not has("bt_invited") or (signs() == SIGNS.size() and not has("bt_supper")) or (proofs() == PROOFS.size() and has("ion_home") and not has("bt_night")))
		"spouse1", "spouse2": return has("bt_supper") and not has("bt_i_couple")
		"bsexton": return proofs() == PROOFS.size() and not has("ion_key")
		"bvlad": return has("bt_supper") and not has("bt_i_grave")
	return false

func pending(p: Prop) -> bool:
	if p.id in SIGNS: return has("bt_invited") and not has("bt_s_" + p.id)
	match p.id:
		"grave": return has("bt_supper") and not has("bt_i_grave")
		"ledger": return has("bt_supper") and not has("bt_i_ledger")
		"ioncell": return has("ion_key") and not has("ion_free")
		"church": return night() and bolts() == 3
	return false

func arrive() -> void:
	if not has("bt_arrive"):
		mark("bt_arrive")
		G.start_dialogue("Biertan", [
			"(Chestnuts. Somebody's roasting chestnuts.)",
			"(People say good day to you. All of them. A man takes his hat off to Azorel.)",
			"(You've walked up half the street before you notice that he's the only dog in it.)",
		], func(): Hud.toast("New quest: The Baron's Table"))
	elif has("bt_night") and not has("bt_night_seen"):
		mark("bt_night_seen")
		G.start_dialogue("Biertan by night", [
			"(The bell. It isn't being rung, it's being hit.)",
			"(The Keeper's running along the top of the inner wall with a sack on his shoulder, and he's shaking it out as he goes, like a man feeding hens. Where it lands, the ground gets up.)",
			"The Keeper: IT ISN'T ME! IT'S HIM! (He shakes the corners out.)",
			"(All of Biertan is coming down the stair in its nightshirts.)",
			"(Laurențiu's cart goes past, full of nightshirts. The chestnut seller has the horse by the ears. Laurențiu isn't on it. Nor is Magda.)", "The chestnut seller: They're in the little tower! They had words in the square, and he LOCKED them in!",
			"(The street's empty before you've got to the top of it. Above you three gates come down, one after the other.)",
		], func(): Hud.banner("THE LOCKED DOOR", "Three walls between you and the church, and nobody in them asleep."))

func talk(id: String) -> bool:
	match id:
		"baron": _baron()
		"ionut": _ionut()
		"servant": G.start_dialogue("A servant", ["(He bows. After a while he's still bowing. You have to tell him.)"])
		"bsexton":
			Talk.open(id, "The Keeper", ["(He comes out of the shade with his hat in his hands. He looks round for the baron first.) You came. God bless you. Quietly.", "(Azorel growls. He doesn't usually growl at hats.)"], func() -> Array: return [
				["viscri", "Is he in your head now?", ["Not by day. By day he's a lamb. It's after twelve.", "(He lowers his voice.) You've done this work, hunter. I can see it on you. You'd know how to put an end to it."]],
				(["hat", "Where's the lad with the green hat?", ["In the cellar, behind the kitchen. He keeps them there till he wants them. (He takes a key off the ring. He doesn't have to look for it.)", "Take it. If he asks, I never. You see I'm on your side."], {"do": func(): mark("ion_key"); Audio.sfx("coin", -4.0); Hud.toast("The key to the baron's cellar, behind the kitchen.")}] if not has("ion_key") else ["two", "Two churches?", ["Two parishes, two bells, two salaries. It's all entered. I'm a careful man."]]),
				["boots", "New boots.", ["(He looks at them with real affection.)", "I'm on my feet all day."]],
				["repairs", "What's being repaired? It's a new church.", ["The rope.", "> For how long?", "It's a very long rope."]]])
		"spouse1", "spouse2": _couple()
		"bvlad", "bmagda": _cart()
		"market1":
			Talk.open(id, "A woman with a basket", ["Welcome! Welcome. His lordship said you'd have a dog."], func() -> Array: return [
				["how", "How did he know?", ["(She smiles. It gets there in the end.)", "He hears everything, his lordship."]],
				["lord", "Since when do Saxons have a lord?", ["Since... (She stops with her mouth open. You can see her going back through it, room by room.)", "Would you like an apple?"], {"do": func(): mark("bt_nolord")}]])
		"market2":
			Talk.open(id, "The chestnut seller", ["Hot! Mind."], func() -> Array: return [
				["dogs", "Where are the dogs?", ["They don't stay.", "> Where do they go?", "Copșa. Copșa's full of our dogs."]],
				["buy", "Give me some chestnuts.", ["One coin.", "(They're good. It's the first thing in this street that has a taste.)"], {"do": func():
					if Events.pay(1, "You need a coin."): G.player.hp = minf(G.player.max_hp, G.player.hp + 15.0)}],
				["bell", "Doesn't the bell ring here?", ["(He looks up. He looks at his chestnuts.)", "These want turning."]]])
		"market3":
			Talk.open(id, "An old man", ["Sit down. Nobody else does."], func() -> Array: return [
				["bell", "When did you last hear the bell?", ["The old one. When I was married. I went to Mediaș for it, mind. I was married in Mediaș."]],
				["baron", "Who's the baron?", ["We're King's people here. King Andrew's charter. No lords, no barons, a judge and that's all. I used to know it by heart, they made us.", "> But there's a baron.", "But there's a baron. (He frowns.) I had a good bit about that yesterday."], {"do": func(): mark("bt_nolord")}],
				["door", "What about the door up there?", ["The sacristy? Six years old. Master Johannes from Sighișoara made the wood and I don't know who made the lock. Nineteen bolts. We've got two chalices."]]])
		_: return id in ["ally_fox", "ally_deer", "ally_owl", "mbear"]
	return true

func _cart() -> void:
	if not has("bt_supper"):
		Talk.open("bcart", "Laurențiu and Magda", ["Laurențiu: They pay. They don't haggle.", "Magda: I asked for double. She gave me double. I gave it BACK, it was horrible."], func() -> Array: return [
			["horse", "How's the horse?", ["Laurențiu: He won't go up the hill.", "Magda: He's got more sense than some."]],
			["woman", "Have you spoken to anyone?", ["Magda: I said good morning to a woman and she thought about it."]]])
	elif not has("bt_i_grave"): G.start_dialogue("Laurențiu", ["There's a grave up there I want you to look at. I don't know why. I put my hand on it and I wiped my hand."])
	else: G.start_dialogue("Laurențiu and Magda", ["Magda: We're sleeping on the cart. With the horse in.", "Laurențiu: She's right.", "Magda: Say that again."])

## Rozalia's son, who came here with a load of tiles and was kept for the baron. The Keeper himself hands over the key.
func _ionut() -> void:
	G.start_dialogue("Ionuț", ["I've got a headache like a church. Has she really been standing there since Sunday?"])

func _cell() -> void:
	mark("ion_seen")
	if has("ion_free"):
		G.start_dialogue("The cellar", ["(Empty. A bench, a blanket, a bowl. Somebody has washed the bowl.)"])
		return
	if not has("ion_key"):
		G.start_dialogue("The cellar", ["(Locked. Somebody on the other side is counting tiles under his breath. He gets to forty and starts again.)", "> Who's there?", "(He stops counting. He doesn't answer.)"],
			func(): Hud.toast("Somebody here must have the key."))
		return
	mark("ion_free")
	Audio.sfx("coin", -4.0)
	G.level.ionut_out()
	G.start_choice("Ionuț", [
		"(A boy in a green hat, with his arm up against the light. He's as white as a candle.)", "Is it him?", "> It's nobody. It's me. Are you Ionuț?", "Ionuț. Yes. (He seems glad to hear it.) What day is it?", "> Not Sunday.",
		"She said be back Sunday."],
		["Go home. Now. There's a cart at the wall.", "Who put you in there?"], func(pick: int):
			if pick == 0: _ionut_home([])
			else:
				mark("ion_told")
				_ionut_home(["The one with the keys. He said there was a roof wanted doing. He bought me supper all the way from Cloașterf.",
					"He came down every night with soup. He'd feel my arm. Like you do a goose.", "> He can't help it. There's somebody in his head.", "(Ionuț thinks about that.) He whistles, though."]))

func _ionut_home(told: Array) -> void:
	G.start_dialogue("Ionuț", told + ["The tiles aren't paid for.", "> Go.", "(He goes. At the gate he comes back for his hat, and goes.)"], func():
		mark("ion_home")
		G.player.coins += 5
		Hud.toast("Ionuț is on his way home to Sighișoara.")
		if is_instance_valid(G.level): G.level.ionut_leaves())

func _baron() -> void:
	var who := "The baron of Biertan"
	if not has("bt_invited"):
		G.start_dialogue(who, [
			"(A tall man in a very old coat, perfectly brushed. He comes down the last three steps with his hand already out.)",
			"The hunter. Forgive me. I've been hearing about you since Saschiz, and I imagined you taller.",
			"> Who from?", "Oh, one hears.", "(His hand's cold. It's a warm evening.)",
			"You'll have supper with me. I won't hear no, I've had the table laid since yesterday. In the middle ring, under the church. We eat late. I'm not good in the mornings.",
		], func():
			mark("bt_invited")
			G.level.seat_baron()
			Hud.toast("Supper with the baron, in the middle ring under the church."))
	elif signs() < SIGNS.size(): G.start_dialogue(who, ["Do look round. Please. Everyone does, and they're so shy about it."])
	elif not has("bt_supper"): _supper(who)
	elif proofs() < PROOFS.size(): G.start_dialogue(who, ["You didn't sleep. No. Nobody does, the first night."])
	elif not has("ion_home"): G.start_dialogue(who, ["You're looking for somebody. (He's gone rather still.) If you find him, don't tell me where he was."])
	elif not has("bt_night"):
		var l: Array = ["(He's at the church door. He's standing the way you stand when you've heard somebody on the stairs and you know who.)",
			"> You don't eat.", "No.", "> There's no garlic in the house.", "No. It's... no.", "> You haven't got a dog. You haven't got a bell. Nobody's got married here since anybody can remember."]
		if has("bt_nolord"): l += ["> And there are no barons on the King's Land. There never were.", "(That one surprises him.) My father was the judge. The gräf. It was somebody's kindness, I think, to round it up."]
		l += ["> It says 1321.", "(He nods. He looks like a man who has been standing for a long time and has just been offered a chair.)", "> And you send him round with the bags.", "Send whom? What bags?",
			"(You look at each other.)", "(Behind him the Keeper has stopped sweeping. Then there's only the broom.)",
			"Hunter. What time is it?", "> Nearly twelve.", "Then go down the hill. Please. Quickly. Forgive me, I'm not..."]
		G.start_dialogue(who, l, func():
			mark("bt_night")
			Loader.goto_level("biertanfort"))

func _couple() -> void:
	if has("bt_prison"):
		if has("bt_supper") and not has("bt_i_couple"): _couple_proof()
		else: G.start_dialogue("The couple", ["(They're holding hands behind her basket, so that nobody can see.)"])
		return
	mark("bt_talked")
	G.start_dialogue("A couple", [
		"He: She puts her feet on me. In October.", "She: He snores like something in a barrel.", "He: Thirty years!", "She: Thirty-one! He can't even count!",
		"> So go to the priest.",
		"She: We've been. It's two weeks in there. (A tower the size of a cupboard.) One bed, one plate, one spoon. After that you can ask again.",
		"He: Nobody's ever asked again.",
	], func():
		if has("bt_supper") and not has("bt_i_couple"): _couple_proof()
		else: Hud.toast("The marriage prison is the little tower by the wall."))

func _couple_proof() -> void:
	mark("bt_i_couple")
	G.start_dialogue("The couple", [
		"> When was the last wedding here?", "She: Here? (They look at each other. It's the first time you've seen them do it.)", "He: Hans and... no. That was in Mediaș.",
		"She: Ours was in Mediaș. Why was ours in Mediaș? I wanted it here.", "He: It got put off.", "She: It got put off. Every year it got put off.",
		"He: His lordship sent a gift. Silver. Two spoons.", "She: One.", "He: ...One spoon. That's right. There was no card.",
	], func(): Hud.toast("Biertan: %d/%d" % [proofs(), PROOFS.size()]))

func use(p: Prop) -> void:
	if p.id in SIGNS:
		if not has("bt_invited"):
			G.start_dialogue(p.display, ["(It's somebody's table. You haven't been asked.)"])
			return
		var first := not has("bt_s_" + p.id)
		mark("bt_s_" + p.id)
		var after := func():
			if first: Hud.toast("Odd %d/%d" % [signs(), SIGNS.size()] + (". Sit down to supper." if signs() == SIGNS.size() else ""))
		match p.id:
			"salt": G.start_dialogue("The baron's table", ["(Pork, dumplings, three kinds of bread. It would do for twenty. It's laid for two.)", "(You look for the salt. You look again. A Saxon would sooner leave out the chairs.)"], after)
			"garlic": G.start_dialogue("The kitchen", ["(Onions, dill, horseradish, a ham as big as Matei.)", "(There's an empty nail over the stove, with a clean patch on the wall behind it, in the shape of a plait.)"], after)
			"wine": G.start_dialogue("The baron's cup", ["(Full. It was full when you came.)", "(There's a fly in it. The fly isn't new either.)"], after)
			"servant": G.start_dialogue("The servants", ["(Six, in a row along the wall. When the wind blows they all lean a little.)", "(One of them has a scarf on, right up to the ears. It isn't cold.)"], after)
			_: G.start_dialogue("A kennel", ["(Good oak. A chain, a bowl.)", "(There's a wren's nest in the bowl.)"], after)
		return
	match p.id:
		"prison":
			if night():
				if has("bt_vm"): G.start_dialogue("The marriage prison", ["Magda: (through the door) TOMORROW, I said!"])
				else:
					G.start_dialogue("The marriage prison", [
						"(You've got your shoulder to the door before you hear it. Nobody's shouting.)",
						"Laurențiu: Is that you? Good. Don't open it.", "Magda: We're talking.",
						"> There are dead people in the yard.", "Magda: In here?", "> No.", "Magda: Well, then.",
						"Laurențiu: Nineteen years ago I told her the horse was lame. So I could stay another day. It wasn't lame.",
						"Magda: He's only NOW telling me. There's nothing wrong with this spoon, by the way. You can both use it.",
						"> I'll leave it unlocked.", "Magda: Leave it shut, there's a draught. We'll come in the morning.",
					], func(): mark("bt_vm"); Hud.toast("Laurențiu and Magda will come in the morning."))
			elif has("bt_vm"): G.start_dialogue("The marriage prison", ["(Empty. The bed's made. They've taken the spoon.)"])
			elif has("bt_prison"): G.start_dialogue("The marriage prison", ["(One bed, one plate. The spoon's gone. They've taken it with them.)"])
			elif not has("bt_talked"): G.start_dialogue("The marriage prison", ["(A tower the size of a cupboard. One bed, one plate, one spoon.)"])
			else:
				G.start_dialogue("The marriage prison", [
					"(You hold the door open for them. She goes first, because he says after you, and she says don't you start.)", "(You turn the key.)",
					"(An hour of shouting. Then a plate. Then nothing.)", "(Then somebody laughs.)", "(When you come back with the key they've finished the soup and they'd like another hour.)",
				], func():
					mark("bt_prison")
					G.level.reconciled()
					G.player.coins += 10
					Hud.toast("The couple reconciled. +10 coins"))
		"tilecart":
			if has("ion_cart"): G.start_dialogue("A cart of tiles", ["(Two hundred roof tiles, a good job. Somebody ought to pay for them.)"])
			else:
				mark("ion_cart")
				G.start_dialogue("A cart of tiles", [
					"(Two hundred roof tiles, from Sighișoara, by the mark. The donkey's been let go. The brake's still on.)",
					"(On the seat there's a cloth with a cross-stitched I on it, folded in four. Somebody's mother ironed that.)",
					"> He got here, then."], func(): Hud.toast("Somebody brought these tiles to Biertan, and never went home."))
		"ioncell": _cell()
		"grave":
			if not has("bt_supper"): G.start_dialogue("A grave", ["(An old stone, worn as smooth as soap. Somebody rakes the earth.)"])
			else:
				var first := not has("bt_i_grave")
				mark("bt_i_grave")
				G.start_dialogue("The dug-over grave", [
					"(You can only read the year. 1321.)", "(It's been dug this week. Under that it's been dug last month. Under that it's been dug.)",
					"Laurențiu: (He's rubbing a bit of it between his fingers.) I know this.", "Magda: It's earth, Laurențiu.",
					"Laurențiu: Linen bags. This big, tied with candle wick. A crate every month. \"Church goods.\" Viscri, Criș, Mălâncrav, Richiș. He pays in advance.",
					"Magda: And you never LOOKED?", "Laurențiu: They were tied up so nicely.", "(She's gone white. She hits him on the arm, and then keeps hold of it.)",
				], func():
					if first: Hud.toast("Biertan: %d/%d" % [proofs(), PROOFS.size()]))
		"ledger":
			if not has("bt_supper"): G.start_dialogue("The Keeper's house", ["(New shingles. Glass, in every window, on a church keeper's pay.)"])
			else:
				var first := not has("bt_i_ledger")
				mark("bt_i_ledger")
				G.start_dialogue("The Keeper's house", [
					"(Bags, up to the rafters, by size. It smells like a cellar that's been shut since your grandfather.)",
					"The Keeper: You weren't to see that. (He has come in behind you. He's wiped his feet.) It's his own earth. Out of his own grave. He makes me put it by the villages, and where it is, he can come in the night.",
					"> Viscri.", "The Keeper: Criș. Mălâncrav. The ridge. My legs go, hunter. I wake up and there's mud on them.",
					"(They're very good boots. There isn't any mud on them.)" if has("vis_heard_bags") else "(He looks at his boots. So do you. They're very good boots.)",
					"The Keeper: You can't talk to a thing like that. You know what they're like. You've done one before, I dare say.",
					"(You haven't said so to anybody here.)",
				], func():
					if first: Hud.toast("Biertan: %d/%d" % [proofs(), PROOFS.size()]))
		"church":
			if has("bt_fled"): G.start_dialogue("The church door", ["(Open. Somebody's found the rope. It wasn't broken.)"])
			elif not has("bt_night"): G.start_dialogue("The church door", ["(\"Repairs.\" A beautiful hand. Somebody has dusted the card.)"])
			elif bolts() < 3: G.start_dialogue("The church door", ["(Three walls first. %d/3.)" % bolts()])
			elif has("bt_open"): Loader.goto_level("sacristy")
			else: _locks()
		"down":
			if has("bt_fled"): Loader.goto_level("gorge")
			elif night() and tokens_have() >= TOKENS.size(): G.start_dialogue("The road down", ["> Not while he's still up there."])
			else: Loader.goto_level("richisvillage", ModelledVillage.plan_spot(2560, 345))
		"trapdoor":
			G.start_dialogue("The stair under the tomb", [
				"(Down. The steps are worn in the middle, by one pair of feet.)", "(Along. Up. Wind, and wet stone.)",
				"(You come out in the side of the old quarry, east of Biertan. His prints go on along the gorge. They're very neat. He's trying not to run.)",
			], func(): Loader.goto_level("gorge"))
		"out": G.level.leave()

## Supper at the baron's table: the picture first, then the talk.
func _supper(who: String) -> void:
	await G.show_story("supper_biertan")
	Hud.fade_to(0.0, 0.6)
	G.start_dialogue(who, [
		"(You eat. He talks. The walls, the vines, how you get a cart up that hill in February. He's good company. You catch yourself laughing.)",
		"(He carves for you. He pours for you. He passes you the horseradish. He tells you about a summer when they cooked for a wedding here, for three hundred, and what the pastry looked like.)",
		"> What happened?", "Oh. (He moves a knife until it's straight.) It was put off.",
		"And the lady in Viscri? The one who draws the maps?", "(You haven't said anything about a lady in Viscri.)", "Forgive me. I've a great deal of time, and people talk.",
		"(You've finished. His plate's as clean as it was when you sat down.)",
		"Stay as long as you like. Walk the walls. You'll find we've nothing to hide. (He believes it. That's what keeps you awake.)",
	], func():
		mark("bt_supper")
		Hud.toast("Something is wrong in Biertan. Ask in each of the three walls.")
		Loader.goto_level("biertanfort", G.player.pos))   # morning: the baron has gone, the table is as it was


## The nineteen bolts of the church door, drawn from outside. Each thing carried from the road fits two of them; the baron draws the last.
static func _locks() -> void:
	if tokens_have() < TOKENS.size():
		var missing := PackedStringArray()
		for tk in TOKENS:
			if not G.side_has(tk[0]): missing.append(tk[1])
		G.start_dialogue("The church door", [
			"(Oak, inlaid, 1515. Nineteen bolts, all of them shot from the inside. You could draw %d.)" % (2 * tokens_have()),
			"(It wants what you've been given on the road. You haven't got: " + ", ".join(missing) + ".)"])
		return
	var lines := ["(Oak, inlaid, 1515. Nineteen bolts, all of them shot from the inside. They've got two chalices in there. Nobody ever asked what the other seventeen were for.)"]
	var n := 0
	for tk in TOKENS:
		n += 2
		lines.append("(%s: two bolts slide back. %d of 19.)  %s" % [tk[1].substr(0, 1).to_upper() + tk[1].substr(1), n, tk[2]])
	lines.append("(Eighteen. You turn out your pockets. A plum stone.)")
	lines.append("(The last one goes back by itself. Slowly, like somebody who has thought it over.)")
	lines.append("From inside: It's open. Forgive me. It's nearly time.")
	G.start_dialogue("The church door", lines, func():
		G.side_add("bt_open")
		Audio.sfx("shriek", -2.0, 0.5)
		Loader.goto_level("sacristy"))
