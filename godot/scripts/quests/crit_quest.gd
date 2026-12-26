## "The Friday Curse", Criț. Floarea washed her trousseau on Saint Friday's day and her hands will not heal.
## Look: the laundry, the lye, the ribbons, the old path. Ask the three old women. Fill the offering basket
## (fruit, poppies from the old graveyard, wild roses), lay it at Sfânta Vineri's shrine, and talk the mother round.
class_name CritQuest
extends RefCounted

const CLUES := ["laundry", "lye", "ribbons", "path"]
const WOMEN := ["baba_ana", "baba_safta", "baba_veta"]

static var forest_gate := Vector2.ZERO   # the hunter comes back out of the forest here

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func clues_found() -> int:
	var n := 0
	for c in CLUES:
		if has("cr_c_" + c): n += 1
	return n

static func knots() -> int:
	return int(has("cr_knot1")) + int(has("cr_knot2")) + int(has("cr_knot3"))

static func asked() -> int:
	var n := 0
	for w in WOMEN:
		if has("cr_b_" + w): n += 1
	return n

static func gathered() -> bool:
	return has("cr_fruit") and has("cr_poppy") and has("cr_roses")

func _to(id: String, label: String) -> Array:
	return [G.level.spots[id], label] if G.level.spots.has(id) else []

func target() -> Array:
	var forest: bool = G.current == "critforest"
	if not has("cr_job"): return _to("exit", "Back to Criț") if forest else _to("floarea", "Floarea")
	if not has("cr_basket"):
		if forest: return _to("exit", "Back to Criț")
		var pl: Vector2 = G.player.pos
		var best := []; var bd := INF
		var spots: Dictionary = G.level.spots
		for c in CLUES:
			if not has("cr_c_" + c) and spots.has(c) and pl.distance_to(spots[c]) < bd:
				bd = pl.distance_to(spots[c]); best = [spots[c], "Something odd"]
		for w in WOMEN:
			if not has("cr_b_" + w) and spots.has(w) and pl.distance_to(spots[w]) < bd:
				bd = pl.distance_to(spots[w]); best = [spots[w], "An old woman"]
		return best
	if not has("cr_shrine"):
		if forest:
			if not has("cr_roses"): return _to("roses", "Wild roses")
			return _to("shrine", "The shrine") if gathered() else _to("exit", "Back to Criț")
		if not has("cr_fruit"): return _to("apples", "The mother's garden")
		if not has("cr_poppy"): return _to("poppies", "The old cemetery")
		return _to("forest", "The forest path")
	if forest: return _to("exit", "Back to Criț")
	if not has("cr_mother"): return _to("mother", "Floarea's mother")
	return _to("road", "Road to Saschiz")

func objective() -> String:
	if not has("cr_job"): return "Neighbours cross the street to avoid one house. Find out why."
	if not has("cr_basket"): return "Floarea's hands will not heal. Look around (%d/%d) and ask the old women (%d/%d)." % [clues_found(), CLUES.size(), asked(), WOMEN.size()]
	if not has("cr_shrine"):
		var need := PackedStringArray()
		if not has("cr_fruit"): need.append("fruit from the mother's garden")
		if not has("cr_poppy"): need.append("poppies from the old cemetery")
		if not has("cr_roses"): need.append("wild roses from the forest trail")
		return "Fill the offering basket: " + ", ".join(need) + "." if need.size() > 0 else "Take the basket to Sfânta Vineri's shrine, deep in the forest."
	if not has("cr_mother"): return "Go back and talk to Floarea's mother."
	if has("cr_sub_found") and not has("cr_sub_done"): return "Take the distaff to Nea Toma at the still."
	return "The road north goes to Saschiz."

func marker(id: String) -> bool:
	match id:
		"floarea": return not has("cr_job")
		"baba_ana", "baba_safta", "baba_veta": return has("cr_job") and not has("cr_b_" + id)
		"mother": return has("cr_shrine") and not has("cr_mother")
		"gerda": return not has("cr_sub_job")
		"rada": return not has("cr_rada_job") or (knots() >= 3 and not has("cr_rada_done"))
		"distiller": return has("cr_sub_found") and not has("cr_sub_done")
		"vineri": return not has("cr_shrine")
	return false

func pending(p: Prop) -> bool:
	if p.kind == "clue": return has("cr_job") and not has("cr_c_" + p.id)
	match p.id:
		"windlass": return has("cr_rada_job") and knots() < 3
		"distaff": return has("cr_sub_job") and not has("cr_sub_found")
		"apples": return has("cr_basket") and not has("cr_fruit")
		"poppies": return has("cr_basket") and not has("cr_poppy")
		"roses": return has("cr_basket") and not has("cr_roses")
		"shrine": return gathered() and not has("cr_shrine")
	return false

func arrive() -> void:
	if has("cr_arrive"): return
	mark("cr_arrive")
	G.start_dialogue("Criț", [
		"(A woman with a basket is coming up the street. At the third house she crosses over, passes it, and crosses back.)",
		"> What's wrong with that side?", "The woman: Nothing. (She crosses herself.) Good day."])

func talk(id: String) -> bool:
	match id:
		"gerda": _gerda()
		"rada": _rada()
		"distiller": _toma()
		"millwife":
			Talk.open(id, "The miller's wife", ["It's Thursday's.", "> What is?", "The washing. Before you ask."], func() -> Array: return [
				["who", "Who asked?", ["Everybody. All week. They stand there and look at my sheets."]],
				["poppies", "Where do poppies grow here?", ["Now? In October?", "The old graveyard. Down the road. Nobody mows there, so nobody's told them.", "Use your left hand."]],
				["left", "Why my left hand?", ["(She looks at you as if you had asked why it's down there.)"]]])
		"floarea": _floarea()
		"baba_ana":
			_woman(id, "Baba Ana", [
				"On Friday. She washed on Friday.", "> Is that bad?", "(To the others:) He asks if it's bad.",
				"My mother didn't comb her hair on a Friday. We could tell what day it was by looking at her."])
		"baba_safta":
			_woman(id, "Baba Safta", [
				"She's good to girls, Sfânta Vineri. Skin like milk, husbands with land. Six days a week.", "> And on the seventh?",
				"On hers you leave her alone. You don't put your hands in water, you don't put them on a needle.", "The girl put them in lye. Up to here."])
		"baba_veta":
			_woman(id, "Baba Veta", [
				"There's a shrine. In the wood, past the ribbons. We used to go every spring.", "> And now?", "Now we have knees.",
				"Fruit from a garden that's looked after. Poppies from where nobody looks after them. And roses from her own hedge. She likes to see that you walked."])
		"mother": _mother()
		"vineri": pass
		_: return false
	return true

func _floarea() -> void:
	if not has("cr_job"):
		Talk.open("floarea", "Floarea", ["(She puts her hands under her apron. It takes her a while.)", "We're not buying."] if not Talk.asked("floarea", "hands") else ["(She has given up on the apron.)"], func() -> Array:
			if not Talk.asked("floarea", "hands"): return [
				["hands", "What did you do to your hands?", ["Nothing. Washing.", "> Show me.", "(She shows you. You've seen a man pulled out of a lime pit who looked better.)", "I've tried goose fat. I've tried plantain. The priest said to offer it up. I said, to whom?"]],
				["selling", "I'm not selling.", ["Then you're the first."]]]
			return [
				["wed", "Whose is all the linen?", ["Mine. I'm getting married on Sunday. Twelve sheets, six shirts. Mother's been counting."]],
				["when", "When did it start?", ["Friday night. I'd done the whole trousseau in one go. Mother said, why wait till Saturday, there's sun."]],
				["ask", "Who would know what it is?", ["The old women. At the well. They stopped talking when I came for water, so they know.", "Would you ask? They won't cross the street for me. They'll cross it the other way."],
					{"end": true, "do": func(): mark("cr_job"); Hud.toast("New quest: The Friday Curse")}]])
	elif has("cr_mother"): G.start_dialogue("Floarea", ["Look. (She picks up a pin. She puts it down. She picks it up again.)", "You're coming on Sunday. Stand at the back, nobody will see over that hat."])
	elif has("cr_shrine"):
		Talk.open("floarea2", "Floarea", ["They stopped hurting. Just now. I was peeling an onion and I noticed I was peeling an onion.", "Mother's inside."], func() -> Array: return [
			["truth", "It was because of the Friday.", ["I know. I knew on Friday night.", "> Why didn't you say?", "She was so pleased with the sheets."], {"do": func(): mark("cr_told_floarea")}],
			["warn", "How is she?", ["She has never been wrong. Not once. Ask her."]]])
	else: G.start_dialogue("Floarea", ["Did they say anything?", "> They're working up to it.", "I can't do the buttons on my own dress. Could you tell them that?"])

func _toma() -> void:
	if has("cr_sub_found") and not has("cr_sub_done"):
		_distaff_home()
		return
	Talk.open("distiller", "Nea Toma", ["Ssh.", "(He's listening to the still.)"], func() -> Array: return [
		["what", "What does it say?", ["Not yet."]],
		["try", "Can I try it?", ["Did you help pick?", "> No.", "(He gives you some anyway. For a moment you can hear the still too.)"], {"do": func(): G.player.hp = minf(G.player.max_hp, G.player.hp + 20.0)}],
		["friday", "Does anybody here work on a Friday?", ["I don't. The still doesn't either. I put a cloth over it so it can't see.", "> Everybody knows this but the mother?", "She knows. She's from here."]],
		["cross", "What's down the road?", ["Mill, graveyard, crossroads. At the crossroads somebody keeps a candle going. If it's out, light it. Don't stand there and wonder."]]])

## Side quest: Gerda, the miller's apprentice, dropped her carved distaff in the millrace.
func _gerda() -> void:
	if has("cr_sub_done"): G.start_dialogue("Gerda", ["Look at that. Even. (It is not very even.)"])
	elif has("cr_sub_found"): G.start_dialogue("Gerda", ["Don't give it to me! It's been under. Take it to Nea Toma, he'll smoke it."])
	elif has("cr_sub_job"): G.start_dialogue("Gerda", ["It's still down there.", "> It's cold.", "You've got boots."])
	else:
		Talk.open("gerda", "Gerda", ["(She is wringing out a bundle of flax and crying at it.)"], func() -> Array:
			var t: Array = [
				["what", "What happened?", ["My distaff. It jumped out of my apron, right under the wheel. Walnut. He carved it himself. There's a bird on it.", "> Who did?", "Nobody. It has a bird on it."]],
				["flax", "It's only flax.", ["In running water? With tomorrow a Friday?", "She'll have it. The one in the mill pond. She'll spin it, and it comes out as long as somebody, and then somebody has to go and get into it."]]]
			if Talk.asked("gerda", "what"): t.append(["yes", "Under the wheel?", ["Right under it. You just have to go when the paddle's gone past. Not when it's coming."], {"end": true, "do": func(): mark("cr_sub_job"); Hud.toast("New quest: The Distaff in the Millrace")}])
			return t)

## Side quest: Baba Rada's well has gone cloudy; three red knots on the windlass beam clear it.
func _rada() -> void:
	if has("cr_rada_done"): G.start_dialogue("Baba Rada", ["You can drink. You've got a face like a bucket, though. Don't look in for long."])
	elif knots() >= 3:
		mark("cr_rada_done")
		G.start_dialogue("Baba Rada", [
			"(She inspects the first knot. She inspects the second. She sighs at the third.)", "(Then she drops a pebble in, and listens until it lands.)", "There.",
			"> That's it?", "What did you want, a choir? Take this. St. John's wort. And ten for the knots. It was going to be fifteen."],
			func():
				G.player.coins += 10; G.player.potions += 1
				Audio.sfx("coin", -4.0)
				Hud.toast("Quest complete: The Red Thread.  +10 coins, +1 flask"))
	elif has("cr_rada_job"): G.start_dialogue("Baba Rada", ["Three. Left over right. Pull from the thumb.  (%d/3)" % knots(), "My goat ties better."])
	else:
		Talk.open("rada", "Baba Rada", ["You! Did you look into this well?"], func() -> Array:
			var t: Array = [
				["no", "I just got here.", ["That's what he said."]],
				["who", "Who did?", ["A man with yellow eyes. Leaned right over. Didn't spit, didn't cross himself, said it was a nice deep one.", "Now it comes up like dishwater."]],
				["yes", "What do you need?", ["Red wool, round the beam. Three knots. I can't, my hands are for cursing now."], {"end": true, "do": func(): mark("cr_rada_job"); Hud.toast("New quest: The Red Thread")}]]
			return t)

func _distaff_home() -> void:
	mark("cr_sub_done")
	Audio.sfx("hunter_hm", -2.0)
	G.start_dialogue("Nea Toma", [
		"(He smells it, turns it over, and finds the bird.)", "Hm. I wondered who that was for.",
		"(He lays it across the still, on the hot copper, and throws salt on it. It hisses at him. He hisses back.)",
		"That's her out. Here. For the cold. And give the girl's fifteen coins back to yourself, she'll never think of it."],
		func():
			G.player.coins += 15; G.player.potions += 1
			Audio.sfx("coin", -4.0)
			Hud.toast("Quest complete: The Distaff in the Millrace.  +15 coins, +1 flask"))

func _mother() -> void:
	if not has("cr_shrine"):
		G.start_dialogue("Floarea's mother", ["It's a rash.", "> It's to the bone.", "It's a deep rash. Get off my step, I've just done it."])
		return
	if has("cr_mother"):
		G.start_dialogue("Floarea's mother", ["Not on the step."])
		return
	G.start_choice("Floarea's mother", [
		"They tell me you've been to the forest. With my plums.",
		"And now you've come to tell me something.",
	], ["Your sheets are very white.", "You sent her to the tub on a Friday.", "What's wrong with Thursday?"], func(pick: int):
		var reply: Array = [
			["(She looks at the line for a long time.)", "I was married in a borrowed shirt. It had somebody else's letters on it.", "> She'd have married in a sack.", "I know she would. That's what she's like.", "...Fridays. All right."],
			["(She slaps you. It's a good one. She looks at her hand.)", "It was sunny.", "> I know.", "I said, why wait. I said it. (She sits down on the step she has just done.) No more Fridays."],
			["Thursday the wind's from the hill.", "> That dries better.", "It does dry better.", "(She thinks it over as if somebody had offered her a cow.)", "Then Thursday. And on Friday I'll sit. But I won't enjoy it."],
		][clampi(pick, 0, 2)]
		mark("cr_said_%d" % clampi(pick, 0, 2))
		G.start_dialogue("Floarea's mother", reply, _wedding))

func _wedding() -> void:
	mark("cr_mother")
	G.start_dialogue("Sunday", [
		"(The bells. Twelve sheets' worth of girl, coming up the aisle.)",
		"(She carries the candle in her bare hands so that everybody has to look at them.)",
		"(Her mother is not crying. She has told four people so.)",
		"(At the back, somebody says \"hat\". You take it off, and go out before the fiddles.)",
	], func():
		mark("cr_done"); mark("token_ribbon")
		G.player.coins += 20
		Audio.sfx("bell", -8.0)
		Hud.toast("Quest complete: The Friday Curse.  Token: the ribbon from the shrine"))

func _woman(id: String, who: String, lines: Array) -> void:
	if not has("cr_job"):
		G.start_dialogue(who, ["Whose are you?", "> Nobody's.", "Hm. (They all look at the third house and then not at it.)"])
		return
	var first := not has("cr_b_" + id)
	G.start_dialogue(who, lines, func():
		mark("cr_b_" + id)
		if first: Hud.toast("Old women asked %d/%d" % [asked(), WOMEN.size()])
		_check_basket())

func _check_basket() -> void:
	if has("cr_basket") or asked() < WOMEN.size() or clues_found() < CLUES.size(): return
	mark("cr_basket")
	G.start_dialogue("Baba Veta", [
		"(A basket is put into your hands. You didn't see who by. All three of them are looking somewhere else.)",
		"Fruit, poppies, roses. And don't ask her for the girl. Everybody asks for the girl.",
		"> Who for, then?", "For the mother. Nobody's asked for that one since she was six.",
	], func(): Hud.toast("Offering basket. Fill it: fruit, poppies, wild roses."))

func use(p: Prop) -> void:
	if p.id == "crossroads":
		G.start_dialogue("Wayside shrine", ["(A little roof, a saint with no face left, a candle.)", "(It's burning. The wax underneath is as thick as your arm.)"])
		return
	if p.kind == "clue":
		if not has("cr_job"):
			G.start_dialogue("Criț", ["> Not my washing."])
			return
		var first := not has("cr_c_" + p.id)
		mark("cr_c_" + p.id)
		var after := func():
			if first: Hud.toast("Clue %d/%d" % [clues_found(), CLUES.size()])
			_check_basket()
		match p.id:
			"laundry": G.start_dialogue("Laundry", ["(Twelve sheets, six shirts, dry as bone. They've been out for days.)", "(A crow has sat on the fence and on the post. It hasn't sat on the line.)"], after)
			"lye": G.start_dialogue("Lye bucket", ["(It still bites your nose.)", "(Ash from a week ago. That would be Friday.)"], after)
			"ribbons": G.start_dialogue("Ribbons", ["(Red and white, tied to the trees. Some of them have gone grey. One of them has grown into the bark.)", "(The newest is from before the last bishop.)"], after)
			_: G.start_dialogue("Old path", ["(Ferns. But they lean both ways from the middle, like hair.)", "(People used to walk here a lot.)"], after)
		return
	match p.id:
		"windlass":
			if not has("cr_rada_job"): G.start_dialogue("Well", ["(The water's the colour of dishwater.)"])
			elif knots() < 3:
				var k := knots() + 1
				mark("cr_knot%d" % k)
				Audio.sfx("blip", -4.0, 1.0 + 0.1 * k)
				G.start_dialogue("Well", [["(One. From the bench: \"Ha.\")", "(Two. From the bench: nothing. That's worse.)", "(Three. It holds.)"][k - 1]],
					func(): if k == 3: Hud.toast("Three knots. Tell Baba Rada."))
			else: G.start_dialogue("Well", ["(You can see the bottom. You don't look for long.)"])
		"distaff":
			if not has("cr_sub_job"): G.start_dialogue("Millrace", ["(Black water, and a wheel that doesn't stop for anybody.)"])
			elif not has("cr_sub_found"):
				mark("cr_sub_found"); p.used = true
				Audio.sfx("hunter_hm", -2.0)
				Audio.sfx("blip", -4.0, 0.9)
				G.start_dialogue("Millrace", ["(You go when the paddle has gone past. The next one was closer than she said.)", "(Mud. Mud. A bird.)", "(When you pull, something down there pulls back. Not hard. Just to see.)"])
		"apples":
			if not has("cr_basket"): G.start_dialogue("Garden", ["(Apples and plums, and not one on the ground. She picks them up.)"])
			elif not has("cr_fruit"):
				mark("cr_fruit"); p.used = true
				Audio.sfx("blip", -4.0, 1.1)
				G.start_dialogue("Garden", ["(You fill the bottom of the basket. The curtain moves. Nobody shouts.)"])
		"poppies":
			if not has("cr_basket"): G.start_dialogue("Old cemetery", ["(Poppies. In October. You leave them.)"])
			elif not has("cr_poppy"):
				mark("cr_poppy"); p.used = true
				G.start_dialogue("Old cemetery", ["(Left hand. One, two, three... the last one doesn't want to come.)", "(It isn't the root that's holding it.)"],
					func(): if (is_instance_valid(G.level) and G.level.has_method("raise_the_dead")): G.level.raise_the_dead())
		"forest": Loader.goto_level("critforest")
		"road":
			if not has("cr_done"): G.start_dialogue("The road north", ["> Not before Sunday."])
			else: Loader.goto_level("saschiz")
		"roses":
			if not has("cr_basket"): G.start_dialogue("Wild roses", ["(Rosehips, and in between them four roses that are late.)"])
			elif not has("cr_roses"):
				mark("cr_roses"); p.used = true
				Audio.sfx("blip", -4.0, 1.2)
				G.start_dialogue("Wild roses", ["(You take three and leave one. It scratches you anyway.)"])
		"shrine":
			if has("cr_shrine"): G.start_dialogue("The shrine", ["(Your candle is still burning. There's a new ribbon next to it. You didn't bring one.)"])
			elif not gathered(): G.start_dialogue("The shrine", ["(A box on a post, a woman in red with the paint gone from her face. The basket isn't full yet.)"])
			elif (is_instance_valid(G.level) and G.level.has_method("offering")): G.level.offering()
