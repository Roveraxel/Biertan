## "The Silent Dogs", Viscri. Look: geese that scream at night, dogs asleep on full bellies, a trail of scraps.
## Ask: the butcher, the goose-keeper, the caretaker. Watch the old barn, take the sexton's key, go down under
## the churchyard, put the sexton down and free Matei. He says the baron of Biertan is in his head, and is let go: he is lying,
## and nobody knows it until the wedding (hillchurch.gd). Lorena's map opens the road.
class_name VisQuest
extends RefCounted

const CLUES := ["geese", "dog", "scraps"]
const WITNESSES := ["vbutcher", "goosewife", "caretaker"]
const WHO := {"vbutcher": "The butcher", "goosewife": "The goose-keeper", "caretaker": "The caretaker"}

static var crypt_door := Vector2.ZERO   # the hunter climbs back out here

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func clues_found() -> int:
	var n := 0
	for c in CLUES:
		if has("vis_c_" + c): n += 1
	return n

static func asked() -> int:
	var n := 0
	for w in WITNESSES:
		if has("vis_w_" + w): n += 1
	return n

## Act 3: he has come up the tunnel to an open gate, and has not got her back yet.
static func taken() -> bool: return G.side_has("tn_done") and not G.side_has("fin_lorena")

static func ready_to_watch() -> bool:
	return clues_found() == CLUES.size() and asked() == WITNESSES.size()

func _to(id: String, label: String) -> Array:
	return [G.level.spots[id], label] if G.level.spots.has(id) else []

func target() -> Array:
	if taken() and G.current == "viscri":
		if not has("v3_gate"): return _to("lorenagate", "Lorena's gate")
		if not has("v3_azorel"): return _to("azorel", "Azorel")
		return _to("v3road", "The road to Sighișoara")
	if has("bt_done") and not has("bt_home") and G.current == "viscri": return _to("lorena", "Home")
	if G.current == "crypt":
		if not has("vis_crypt"): return _to("sexton", "The Keeper")
		if not has("vis_matei"): return _to("matei", "Matei")
		if not has("vis_chalk"): return _to("chalk", "Chalk sign")
		if not has("vis_scrap"): return _to("mapscrap", "Torn map")
		return _to("stairs", "Stairs up")
	if not has("vis_job"): return _to("lorena", "Lorena")
	if not ready_to_watch():
		var pl: Vector2 = G.player.pos
		var best := []; var bd := INF
		var spots: Dictionary = G.level.spots
		for c in CLUES:
			if not has("vis_c_" + c) and spots.has(c) and pl.distance_to(spots[c]) < bd:
				bd = pl.distance_to(spots[c]); best = [spots[c], "Something odd"]
		for w in WITNESSES:
			if not has("vis_w_" + w) and spots.has(w) and pl.distance_to(spots[w]) < bd:
				bd = pl.distance_to(spots[w]); best = [spots[w], WHO[w]]
		return best
	if not has("vis_key"): return _to("barn", "The haystack by the barn")
	if not has("vis_crypt") or not has("vis_matei"): return _to("cryptdoor", "Churchyard cellar")
	if not has("vis_done"): return _to("lorena", "Lorena")
	return _to("road", "Road to Criț")

func objective() -> String:
	if taken() and G.current == "viscri":
		if not has("v3_gate"): return "Viscri. Lorena's gate."
		if not has("v3_azorel"): return "Lorena's gate stands open. Azorel has his nose on the step."
		return "Sighișoara. He has taken her to Sighișoara. Azorel is coming with you."
	if has("bt_done") and not has("bt_home") and G.current == "viscri": return "Home. Lorena is waiting."
	if G.current == "crypt":
		if not has("vis_crypt"): return "Find Matei in the cellars under the churchyard. Stop whoever took him."
		if not has("vis_matei"): return "Free Matei."
		if not has("vis_chalk") or not has("vis_scrap"): return "Matei says the Keeper led people down the tunnel at night. Look around it."
		return "Climb back up to the churchyard. Matei is right behind you."
	if not has("vis_job"): return "Find Lorena in the village."
	if not ready_to_watch(): return "Why are the dogs silent? Look around (%d/%d) and ask the villagers (%d/%d)." % [clues_found(), CLUES.size(), asked(), WITNESSES.size()]
	if not has("vis_key"): return "Hide in the haystack by the old barn and watch after dark."
	if not has("vis_crypt") or not has("vis_matei"): return "Open the cellar in the churchyard wall with the Keeper's key."
	if not has("vis_done"): return "Go back to Lorena."
	return "Take the road south to Criț."

func marker(id: String) -> bool:
	if taken(): return id == "azorel" and has("v3_gate") and not has("v3_azorel")
	match id:
		"lorena": return not has("vis_job") or (has("vis_crypt") and has("vis_matei") and not has("vis_done"))
		"vbutcher", "goosewife", "caretaker": return has("vis_job") and not has("vis_w_" + id)
		"matei": return not has("vis_matei")
		"azorel": return not has("vis_azorel")
	return false

func pending(p: Prop) -> bool:
	if p.id == "lorenagate": return not has("v3_gate")
	if p.kind == "clue": return has("vis_job") and not has("vis_c_" + p.id)
	match p.id:
		"barn": return ready_to_watch() and not has("vis_key")
		"cryptdoor": return has("vis_key") and not (has("vis_crypt") and has("vis_matei"))
		"chalk": return has("vis_matei") and not has("vis_chalk")
		"mapscrap": return has("vis_matei") and not has("vis_scrap")
	return false

func arrive() -> void:
	if has("vis_arrive"): return
	mark("vis_arrive")
	G.start_dialogue("Viscri", [
		"Laurențiu: This is you. I'm going round by Bunești.", "> It's shorter through the village.", "Laurențiu: It is.",
		"(He turns the cart in the road. Azorel does not get down. You lift him off the salt.)",
		"(He walks so close that you trip over him.)",
		"(Every yard has a dog in it. Not one of them gets up.)"])

func talk(id: String) -> bool:
	match id:
		"hamkeeper": _greta()
		"storeman":
			Talk.open(id, "Georg", ["Mind the chests."], func() -> Array: return [
				["what", "What's in them?", ["Grain. Every family has one. If the Turks come we eat for a year.", "> Are they coming?", "They came in my grandfather's time. He ate for a year. He never touched porridge again."]],
				["night", "Are you up here at night?", ["Until the bell.", "> There's been no bell.", "Then I've been up here since Thursday."]],
				["walk", "Can I go up on the wall?", ["What for?", "> To look.", "At what? It's Viscri."]]])
		"fortkid":
			if has("vis_crypt"): G.start_dialogue("Children", ["The geese are asleep! We're not allowed to wake them.", "(They are on their way to wake them.)"])
			else:
				Talk.open(id, "Children", ["We're not chasing them. They're running."], func() -> Array: return [
					["geese", "What are the geese shouting at?", ["The barn. Every night. Father says geese are stupid.", "> And your mother?", "She says Father sleeps through everything."]],
					["matei", "Do you know Matei?", ["He owes me a knife.", "> Where is he?", "If I knew that I'd have a knife."]]])
		"vsmith":
			Talk.open(id, "Hannes, smith", ["Give me that.", "(He has already taken your blade. He holds it up to the light and says a short word.)"], func() -> Array: return [
				["blade", "What's wrong with it?", ["What have you been cutting?", "> Bread. Rope.", "I can see the bread."]],
				["old", "It used to be sharper.", ["When?", "> Fourteen years ago.", "(He looks at the blade again, nearer the handle, and gives it back to you by the blade.)"]],
				["stone", "Can you do something about it?", ["Toader has a stone on his cart, by the troiță. Before you need it. Everybody comes to me after."]]])
		"azorel": _azorel()
		"lorena": _lorena()
		"vbutcher":
			_witness(id, "Hans, butcher", ["You buying?"], [
				["stolen", "I heard you've been robbed.", ["Three nights. Offal, a shoulder, more offal. Who steals offal?", "> Somebody with a dog.", "I have two dogs. They were lying next to it."]],
				["lock", "Was the door broken?", ["Door's fine. Lock's fine. That's what I told the Keeper. He said to pray and gave me a candle.", "> Gave?", "Two coins."]]],
				["The scraps go up toward the church. I followed them as far as my gate.", "> And then?", "And then it was dark."])
		"goosewife":
			_witness(id, "Katharina, goose-keeper", ["Not that way, you'll have them in the lane."], [
				["dogs", "Your dog's asleep.", ["He was a good dog. On Monday he bit the priest.", "> What happened since Monday?", "He's been fed."]],
				["see", "Did you go and look?", ["At my age you hear a thing and you stay in bed.", "> And the geese?", "The geese are at my age as well. They go and look."]]],
				["Every night, when it's properly dark, they start. All together, all the same way. At the old barn.", "> Somebody walks past it.", "The same feet. Twice. Slow going up, and slower coming down."])
		"caretaker":
			_witness(id, "Michael, caretaker", ["(He is sweeping a step that is already clean.)", "The church is shut."], [
				["why", "On a weekday?", ["The Keeper has the key. The Keeper's in bed.", "> At this hour?", "He says he works nights. I said, at what?"]],
				["boots", "Does he pay you well, the Keeper?", ["Him? He had holes in his soles till Easter.", "(He sweeps the step.)", "Those are very good boots he has now."]]],
				["There was another key. The cellars, under the churchyard wall. It hung on that nail since my father's time.", "> Where is it?", "He says he lost it. I said, you don't lose a thing the size of a hammer."])
		"matei": _matei()
		_: return false
	return true

func _greta() -> void:
	if has("vis_crypt"):
		G.start_dialogue("Old Greta", ["Sixty-one.", "> Is that all of them?", "It's all of them. (She counts them again.)"])
		return
	Talk.open("hamkeeper", "Old Greta", ["Fifty-eight. Don't talk to me. Fifty-nine."], func() -> Array: return [
		["what", "What are you counting?", ["Bacon. The whole village hangs here, every side with the house on it. Sunday after church you cut your slice. Sunday. Not before.", "> And how many should there be?", "Sixty-one."]],
		["who", "Who has a key?", ["I do.", "> And?", "And the Keeper, for the bell.", "(She stops counting.)", "Now I have to start again."]]])

func _azorel() -> void:
	if taken():
		if not has("v3_gate"): G.start_dialogue("Azorel", ["(He is standing in the lane with his back up. He won't look at you. He is looking at her gate.)"])
		else:
			G.start_dialogue("Azorel", [
				"(He has a piece of black cloth in his teeth. Good cloth. A neighbour reaches for it and thinks better of it.)",
				"(He gives it to you.)",
				"(Nose on the step. Nose on the lane. Then he looks west, then at you, then west.)",
				"> I know. I'm coming.",
				"(He is already past the last house.)",
			], func():
				mark("v3_azorel"); Hud.toast("Azorel is coming with you.")
				var az = G.level.prop_by_id("azorel")
				if az: az.follow(true))
		return
	mark("vis_azorel")
	G.start_dialogue("Azorel", ["(He leans on Lorena until she has to move her foot. Then he comes back and leans on you.)"] if has("vis_done")
		else ["> What is it?", "(He puts his head under your hand and keeps it there. He's looking at the other dogs.)"])

func _matei() -> void:
	if has("vis_matei"):
		G.start_dialogue("Matei", ["Is there more bread?" if has("vis_bread") else "Can we go now?"] if has("vis_crypt") else ["Not till he's gone. (He's listening to the wall.)"])
		return
	var free := func():
		mark("vis_matei"); Hud.toast("Matei is free. He is right behind you.")
		var m = G.level.prop_by_id("matei")
		if m: m.follow(true)
	Talk.open("matei", "Matei", ["(A boy on a chain. He has his back in the corner and a stone in his hand.)"] if not Talk.asked("matei", "who") else ["(He hasn't put the stone down.)"], func() -> Array:
		var t: Array = []
		if not Talk.asked("matei", "who"):
			t.append(["who", "Your mother's looking for you.", ["Which one's my mother?", "> The one who's been to the church every hour since Sunday.", "(He lowers the stone.)"]])
			t.append(["stone", "Are you going to throw that?", ["I'm thinking."]])
		else:
			t.append(["bread", "Are you hungry?", ["(You give him the bread. It is gone before you've let go of it.)", "He gave the dogs meat. He gave me the soup."], {"do": func(): mark("vis_bread")}])
			t.append(["why", "Why did he take you?", ["I saw him feed the dogs. I said, those aren't your dogs."]])
			t.append(["others", "Were there others?", ["Grown men. They walked in by themselves. They had their eyes shut. He goes in front with the lantern and they go down there, that way.", "> And come back?", "He comes back."]])
			t.append(["asleep", "He says the baron makes him do it.", ["He sits there and counts little bags. Then he writes it down. Then he blows on it.", "(He thinks.) Does the baron make him blow on it?"], {"do": func(): mark("vis_heard_bags")}])
			t.append(["free", "Turn your face away.", ["(The ring comes out of the wall at the third blow.)", "Can I keep the chain?"], {"end": true, "do": free}])
		return t)

func _lorena() -> void:
	if has("bt_done") and not has("bt_home"):
		G.start_dialogue("Lorena", [
			"(Azorel gets to her first.)",
			"You smell of plums. And smoke. And... is that a church?",
			"> Three churches.",
			"They rang here too. In the middle of the night, by themselves. Greta lost count.",
			"(You tell her. You leave out the trousers.)",
			"There's soup. Sit down. You're leaving something out.",
		], func(): mark("bt_home"); G.ending_t = 0.0; G.state = G.State.ENDING)
	elif not has("vis_job"): _lorena_first()
	elif has("vis_crypt") and has("vis_matei") and not has("vis_done"): _lorena_thanks()
	elif has("vis_done"):
		Talk.open("lorena_road", "Lorena", ["You're still here."], func() -> Array: return [
			["read", "I can't read your map.", ["Nobody can. The road's the line. The crosses are the troițe. That's a cow.", "> Why is there a cow?", "She was there."]],
			["come", "Come with me.", ["And who feeds the hens?", "> The neighbour.", "The neighbour's why I have a lock on the hens. Go."]]])
	else:
		Talk.open("lorena_mid", "Lorena", ["Well?"], func() -> Array:
			var t: Array = []
			if has("vis_key"): t.append(["key", "I have the Keeper's key.", ["Michael's nail? He cried about that nail.", "> It's for the cellars.", "Take the dog. No. Leave him by the door, he'll tell you if somebody shuts it."]])
			t.append(["who", "Who should I ask?", ["Hans the butcher. Katharina with the geese, not Katharina with the leg. And Michael at the church, but let him finish sweeping."], {"keep": true, "end": true}])
			t.append(["old", "This is like the old work.", ["Is it?", "> They're frightened and nobody will say what of.", "Then don't do it like the old work."]])
			return t)

func _lorena_first() -> void:
	Talk.open("lorena", "Lorena", ["(She holds you at arm's length, looks, and then doesn't.)", "You've got thin. Did they not feed you up there?"] if not Talk.asked("lorena", "dogs") else ["Will you look?"], func() -> Array:
		var t: Array = [
			["cheese", "Cheese.", ["For five months.", "> There were different cheeses."]],
			["dogs", "Your dogs are quiet.", ["You noticed. Three nights now. They eat, they sleep. Nobody's fed them.", "> Somebody's fed them.", "That's what I said. They said, Lorena, you live alone, you hear things."]]]
		if Talk.asked("lorena", "dogs"):
			t.append(["matei", "What else?", ["There's a boy gone. Matei, from the stables. Everybody knows, and everybody told me separately and asked me not to pass it on."]])
			t.append(["azorel", "Azorel won't leave my leg.", ["(She crouches down and talks to him for a while. You are not told what about.)"]])
			t.append(["yes", "I'll look.", ["I know you will. I put soup on.", "> When?", "When I heard the cart."], {"end": true, "do": func(): mark("vis_job"); Hud.toast("New quest: The Silent Dogs")}])
		return t)

func _lorena_thanks() -> void:
	var lines: Array = [
		"(A dog barks. Then the one next to it. Then all of Viscri, and somebody shouting at them to be quiet, happily.)",
		"(Matei is already running. Eleven dogs run with him.)"]
	if has("vis_bread"): lines.append("(He comes back, out of breath, and puts a bottle in your hand.) Mother says it's for coughs. I said you don't have one. She said wait.")
	lines += [
		"The Keeper?",
		"> I let him go. It's the baron of Biertan. He gets into people's heads. He's got a lad up there.",
		"And he left him his keys? The baron?",
		"> The boy says he was counting." if has("vis_heard_bags") else "> He was crying.",
		"(She thinks about that and doesn't say what she thinks.)",
		"I made you something. It's the whole road, down to Biertan. I drew it from what people told me, so half of it's wrong.",
		"If you're lost, find a troiță and stand there until you're not. It works. I don't know why.",
		"I wanted to keep the dog.", "(Azorel sits down on your boot.)", "Yes, I see that. Then you mind each other.",
		"Michael brought this. He says it can't hang on that nail any more."]
	G.start_dialogue("Lorena", lines, func():
		mark("vis_done"); mark("map_unlocked"); mark("token_cellar_key")
		var m = G.level.prop_by_id("matei")
		if m:
			m.follow(false)
			var home: Vector2 = G.level.church_lane() if (is_instance_valid(G.level) and G.level.has_method("church_lane")) else m.pos + Vector2(-500, 300)
			m.walk(G.level.find_path(m.pos, home, 8.0, m), 150.0, func(): m.retire())
		G.player.coins += 20
		if has("vis_bread"): G.player.potions += 1
		Audio.sfx("coin", -4.0)
		Hud.toast("Quest complete: The Silent Dogs.  Map unlocked.  Token: the cellar key" + (".  +1 tincture" if has("vis_bread") else "")))

## Somebody who saw a part of it: two things he can be asked about, and what he only says when asked straight.
func _witness(id: String, who: String, greet: Array, small: Array, tells: Array) -> void:
	if not has("vis_job"):
		G.start_dialogue(who, greet)
		return
	Talk.open(id, who, greet, func() -> Array: return small + [["night", "What did you see at night?" if id != "goosewife" else "What did you hear at night?", tells, {"do": func():
		mark("vis_w_" + id)
		Hud.toast("Villagers asked %d/%d" % [asked(), WITNESSES.size()] + (". Watch the old barn after dark." if ready_to_watch() else ""))}]])

func use(p: Prop) -> void:
	if p.id == "lorenagate":
		mark("v3_gate")
		G.start_dialogue("Lorena's gate", [
			"(The gate is open. She doesn't leave it open. The hens are in the road.)",
			"(Under the window somebody has dug a hole and filled it in again. A bit of white linen is sticking out. You pull. It's a little bag, full of earth, from a grave a long way from here.)", "> That's how he found the house.",
			"(A chair on its back. The washing in the mud. On the step, half a head of garlic with teeth marks in it. They aren't hers.)",
			"(The house door has been shut again. Quietly, by somebody who was brought up to shut doors.)",
			"The neighbour: A gentleman. Middle of the night. Beautiful manners.",
			"> Where is she?",
			"The neighbour: He was carrying her. Well. He was trying. He'd lost a finger and he kept saying \"Madam, please.\"",
			"The neighbour: What she called him I haven't heard since my father dropped the anvil.",
			"> Which way?",
			"The neighbour: Sighișoara. He looked sorry already."])
		return
	if p.id == "v3road":
		if not has("v3_azorel"): G.start_dialogue("The road to Sighișoara", ["> Not without the dog."])
		else: Loader.goto_level("sighisoara")
		return
	if p.kind == "clue":
		_clue(p)
		return
	match p.id:
		"barn":
			if G.level.get("watching") == true: return
			if not ready_to_watch(): G.start_dialogue("Haystack", ["(Hay, by the old barn. Dry. A man would fit.)"])
			elif has("vis_key"): G.start_dialogue("Haystack", ["(There's still a you-shaped hole in it.)"])
			else:
				var after := func():
					G.start_dialogue("The old barn", [
						"(He shook the sack out for the dogs, folded it in four, and wiped his hands on it.)",
						"(Then he went home, humming.)",
						"(You count to a hundred. In the mud by the geese there's a key the size of a hammer.)",
					], func(): mark("vis_key"); Hud.toast("The Keeper's key. The cellar door is in the churchyard wall."))
				G.start_dialogue("The old barn", ["(You get in. It itches.)", "(One window after another goes out. Then somebody comes down the lane with a sack.)"], func():
					if is_instance_valid(G.level) and G.level.has_method("watch_barn"): G.level.watch_barn(after)
					else: after.call())
		"cryptdoor":
			if not has("vis_key"): G.start_dialogue("Cellar door", ["(Oak, iron, locked. The hinges have been oiled.)"])
			elif has("vis_crypt") and has("vis_matei"): G.start_dialogue("Cellar door", ["(Nobody's down there. You listen anyway.)"])
			else: Loader.goto_level("crypt")
		"coffin": G.start_dialogue("Coffins", ["(Two of them, new boards. The nailed one is empty. You knock to be sure.)", "(The open one is five spans long.)", "(Matei is five spans long.)"])
		"slab": G.start_dialogue("The barber surgeon's room", ["(A table with three straps. The leather is worn smooth on the inside.)", "(Tongs, a saw, two lancets, a basin. All of it washed.)", "(A barber bleeds a man for a fever. Nobody in Viscri had the fever.)"])
		"tally": G.start_dialogue("Scratches", ["(Eleven of them in the plaster. Five and five and one.)", "(Only the last one is fresh.)"])
		"chalk":
			mark("vis_chalk")
			G.start_dialogue("Chalk sign", ["(An arrow, pointing west. The cross next to it is upside down.)", "(The tunnel was bricked up. The bricks are stacked to one side, by size.)"])
		"mapscrap":
			mark("vis_scrap")
			G.start_dialogue("Torn map", ["(A road, a ring of walls, and the word BIRTHÄLM.)", "> Biertan."], func(): Hud.toast("Whatever this is, it goes to Biertan."))
		"road":
			if not has("vis_done"): G.start_dialogue("The road south", ["> Lorena first. Or there'll be no soup."])
			else: Loader.goto_level("crit")

func _clue(p: Prop) -> void:
	if not has("vis_job"):
		G.start_dialogue("Viscri", ["> Lorena first."])
		return
	if has("vis_crypt"):   # after the sexton
		match p.id:
			"geese": G.start_dialogue("Geese", ["(Asleep. One of them opens an eye at you and lets it go.)"])
			"dog": G.start_dialogue("Yard dog", ["(It gets up, growls at the church, and then remembers its tail.)"])
			_: G.start_dialogue("Meat scraps", ["(Somebody has raked them up and thrown ash on them.)"])
		return
	var first := not has("vis_c_" + p.id)
	mark("vis_c_" + p.id)
	var after := func():
		if first: Hud.toast("Clue %d/%d" % [clues_found(), CLUES.size()] + (". Watch the old barn after dark." if ready_to_watch() else ""))
	match p.id:
		"geese": Audio.sfx("goose", -6.0, 1.1); G.start_dialogue("Geese", ["(All of them have their necks out toward the old barn. You look. It's a barn.)", "(The dog next to them hasn't moved.)"], after)
		"dog": G.start_dialogue("Sleeping dog", ["(It's warm, it's breathing, and it's twice as wide as it should be.)", "(There's blood on its chin. Pork.)"], after)
		_: G.start_dialogue("Meat scraps", ["(One every four steps. A dog drags. This was dropped.)", "(They go from yard to yard and then up the lane to the church.)"], after)
