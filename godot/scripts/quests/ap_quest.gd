## "Sâmedru's Fire", Apold. The dead have come home for Moșii and found empty tables. Look round the village,
## prepare the offerings (colivă, colaci, wine, candles on three graves), then keep the hungry dead off the
## table through the night. They cannot be killed, only knocked back; the Sâmedru fire on the hill slows them.
class_name ApQuest
extends RefCounted

const CLUES := ["chairs", "footprints", "stubs", "woodpile"]

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func clues_found() -> int:
	var n := 0
	for c in CLUES:
		if has("ap_c_" + c): n += 1
	return n

static func graves() -> int:
	var n := 0
	for i in 3:
		if has("ap_grave%d" % i): n += 1
	return n

static func offerings() -> bool:
	return has("ap_coliva") and has("ap_colaci") and has("ap_wine") and graves() == 3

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
	if has("ap_pub") and not has("ap_done"): return []
	if not has("ap_job"): return _to("dumitru", "Old Dumitru")
	if clues_found() < CLUES.size():
		var l := []
		for c in CLUES:
			if not has("ap_c_" + c): l.append([c, "Something odd"])
		return _near(l)
	if not offerings():
		var l := []
		if not has("ap_coliva"): l.append(["granny", "The grandmother"])
		if not has("ap_colaci"): l.append(["baker", "The baker's wife"])
		if not has("ap_wine"): l.append(["cellar", "The cellar"])
		else:
			for i in 3:
				if not has("ap_grave%d" % i): l.append(["grave%d" % i, "A grave"])
		return _near(l)
	if not has("ap_night"): return _to("dumitru", "Old Dumitru")
	if not has("ap_dawn"):
		return _to("table", "The table")
	if not has("ap_done"): return _to("pub", "The pub")
	return _to("road", "The road west")

func objective() -> String:
	if not has("ap_job"): return "Plates rattle in empty houses. Find somebody awake."
	if clues_found() < CLUES.size(): return "Look round the village (%d/%d)." % [clues_found(), CLUES.size()]
	if not offerings():
		var need := PackedStringArray()
		if not has("ap_coliva"): need.append("colivă")
		if not has("ap_colaci"): need.append("colaci")
		if not has("ap_wine"): need.append("wine and candles")
		elif graves() < 3: need.append("candles on the graves (%d/3)" % graves())
		return "Prepare the offerings: " + ", ".join(need) + "."
	if not has("ap_night"): return "Tell Dumitru the offerings are ready."
	if not has("ap_dawn"): return G.level.night_line() if (is_instance_valid(G.level) and G.level.has_method("night_line")) else "Hold the dead off until the ritual is done."
	if not has("ap_done"): return "Dawn. Somebody is boasting in the pub."
	return "The road west leads to Criș."

func marker(id: String) -> bool:
	match id:
		"dumitru": return not has("ap_job") or (offerings() and not has("ap_night"))
		"granny": return clues_found() == CLUES.size() and not has("ap_coliva")
		"baker": return clues_found() == CLUES.size() and not has("ap_colaci")
	return false

func pending(p: Prop) -> bool:
	if p.kind == "clue": return has("ap_job") and not has("ap_c_" + p.id)
	if p.id.begins_with("grave"): return has("ap_wine") and not has("ap_" + p.id)
	match p.id:
		"cellar": return clues_found() == CLUES.size() and not has("ap_wine")
		"fire": return has("ap_night") and not has("ap_fire")
		"pot", "candles": return G.level.get("between") == p.id
	return false

func arrive() -> void:
	if has("ap_arrive"): return
	mark("ap_arrive")
	G.start_dialogue("Apold", [
		"(Every gate is shut. It isn't dark yet.)",
		"(In the first house somebody is moving plates about. The shutters are nailed from the outside.)",
		"(Azorel wags his tail at an empty bench.)"])

func talk(id: String) -> bool:
	match id:
		"dumitru": _dumitru()
		"granny": _granny()
		"baker": _baker()
		"costache": G.start_dialogue("Moș Costache", ["I've got a bump. Feel that. That's a cucui.", "> You were dressed as a ghost.", "I was cold. Țuică's good for bumps."])
		"pubcostache", "pubghost": pass
		_: return false
	return true

func _dumitru() -> void:
	if not has("ap_job"):
		Talk.open("dumitru", "Old Dumitru", ["(An old man with a crook. He looks at your hat, then at your face, and then for quite a long time at your face.)", "You came down with the sheep."] if not Talk.asked("dumitru", "gates") else ["(He's still looking.)"], func() -> Array:
			var t: Array = [
				["gates", "Why are the gates shut?", ["It's the end of October.", "> It's four in the afternoon.", "They come early. They haven't eaten."]],
				["know", "Do we know each other?", ["(He takes his time.)", "No. I'd have remembered."]]]
			if Talk.asked("dumitru", "gates"):
				t.append(["who", "Who hasn't eaten?", ["Ours. You know what Moșii is. You lay the table, wheat, bread, a drop of wine, you say the names. They sit down, they complain, they go back.", "> And here?", "The young went to the towns. The rest of us got tired. Four years. This year they came home and there was nothing on the table."]])
				t.append(["yes", "Then lay it.", ["I'm eighty-one. I can say the names. I can't carry a bench.", "Look at the village first. I don't want you to do it because an old man said so."], {"end": true, "do": func(): mark("ap_job"); Hud.toast("New quest: Sâmedru's Fire")}])
			return t)
	elif offerings() and not has("ap_night"):
		Talk.open("dumitru2", "Old Dumitru", ["Wheat, bread, wine, candles. (He counts it on his fingers and is one finger short and doesn't say what it is.)"], func() -> Array:
			var t: Array = [
				["how", "How does it go?", ["In the old church. They're under the floor there, so it's not far. I read, you stand by the table. They'll want to start before I've finished. Everybody's grandfather was like that."]],
				["hit", "What do I do with them?", ["Push. They don't mind. They've had worse from their wives."]],
				["fire", "And the woodpile on the hill?", ["That's Sâmedru's. If it burns, they go slower. They stop to look at it."]]]
			if has("ap_saw_noname"): t.append(["noname", "There's a grave at the end with no name on it.", ["There is.", "> You won't be reading it, then.", "I've got a paper with sixty-three names. (He folds it.) She was nineteen. I'll leave a gap."]])
			t.append(["go", "Ready.", ["(He looks at your face again.)", "Come on, then."], {"end": true, "do": func():
				mark("ap_night")
				if is_instance_valid(G.level) and G.level.has_method("begin_night"): G.level.begin_night()}])
			return t)
	elif has("ap_dawn"): G.start_dialogue("Old Dumitru", ["(He's asleep on the bench with the paper on his knee.)", "...You did it right, this time." if has("ap_plate") else "...That's them fed."])
	else: G.start_dialogue("Old Dumitru", ["Wheat's with the grandmother. Bread's with the baker's wife. Wine's in the cellar, if nobody's been. Somebody's always been."])

func _granny() -> void:
	if has("ap_coliva"): G.start_dialogue("The grandmother", ["Hands off. It isn't yours yet."])
	elif clues_found() < CLUES.size(): G.start_dialogue("The grandmother", ["What do you want with me? Go and look. Then come and tell me I was right."])
	else:
		G.start_dialogue("The grandmother", [
			"> You were right.", "I know. Stir.",
			"(You stir. She cracks walnuts and goes through the dead, house by house. Who was mean. Who wasn't. Who owes her a sieve.)",
			"(At the end of the street she stops, and cracks three walnuts without saying anything.)",
			"Sugar. Now the cross. No, give it here. They'll say my mother's was better. It was. She put less in and told people there was more."],
			func(): mark("ap_coliva"); Hud.toast("Colivă"))

func _baker() -> void:
	if has("ap_colaci"): G.start_dialogue("The baker's wife", ["That basket's theirs. That basket's ours. If you mix them up I'll know."])
	elif clues_found() < CLUES.size(): G.start_dialogue("The baker's wife", ["Oven's cold. I'm not lighting it for a stranger with a dog."])
	else:
		G.start_dialogue("The baker's wife", [
			"Round. Plaited. Three strands. I haven't done one since my father.",
			"(She doesn't look at her hands. They do it by themselves.)", "(She starts on another one, and another, and you carry.)",
			"How many are there?", "> Sixty-three.", "(You think about it.)", "> Sixty-four."],
			func(): mark("ap_colaci"); Hud.toast("Colaci"))

func use(p: Prop) -> void:
	var L = G.level
	if p.kind == "clue":
		if not has("ap_job"):
			G.start_dialogue("Apold", ["(Shut. There must be somebody who isn't.)"])
			return
		var first := not has("ap_c_" + p.id)
		mark("ap_c_" + p.id)
		var after := func():
			if first: Hud.toast("Clue %d/%d" % [clues_found(), CLUES.size()] + (". Prepare the offerings." if clues_found() == CLUES.size() else ""))
		match p.id:
			"chairs": G.start_dialogue("Empty chairs", ["(A table in a yard, six chairs, all pulled out. Six plates, licked.)", "(The house has two people in it. They're behind the shutter, looking at you look.)"], after)
			"footprints": G.start_dialogue("Footprints", ["(Bare feet, wet, over a dry step. In. Not out.)", "(They wiped them first. Somebody brought that one up well.)"], after)
			"stubs": G.start_dialogue("Candle stubs", ["(Stubs. You scrape one with your nail. Four years of dust, and under it a fingerprint.)"], after)
			_: G.start_dialogue("The woodpile", ["(Wood for the Sâmedru fire. Somebody stacked it properly, bark side up, and then nobody came.)", "(There are mushrooms on it.)"], after)
		return
	if p.id.begins_with("grave"):
		if not has("ap_wine"): G.start_dialogue("A grave", ["(The name's gone. The stubs are still there.)"])
		elif not has("ap_" + p.id):
			mark("ap_" + p.id); p.used = true
			L.candles_on(int(p.id.substr(5)))
			Audio.sfx("blip", -6.0, 1.1)
			Hud.toast("Two candles on the grave (%d/3)" % graves())
		return
	match p.id:
		"cellar":
			if clues_found() < CLUES.size(): G.start_dialogue("The cellar", ["(A cellar under the church hill.)"])
			elif not has("ap_wine"):
				mark("ap_wine")
				G.start_dialogue("The cellar", ["(Eleven empty bottles, neatly put back. One full one, behind the vinegar.)", "(And a box of wax candles. You take six. Then you take two more.)"], func(): Hud.toast("Wine and candles. Two candles on each of three graves."))
		"fire":
			if not has("ap_night"): G.start_dialogue("The woodpile", ["> Not till tonight."])
			elif not has("ap_fire"): L.light_fire()
		"pot", "candles": L.help(p.id)
		"noname":
			var again := has("ap_saw_noname")
			mark("ap_saw_noname")
			if has("ap_plate"): G.start_dialogue("A grave with no name", ["(Somebody has put a plate on it, upside down, so that the rain runs off. It's clean.)"])
			elif again: G.start_dialogue("A grave with no name", ["(You take your hat off. After a while Azorel lies down on your feet.)"])
			else: G.start_dialogue("A grave with no name", ["(The last one in the row. No stubs. Nobody has ever put one here.)", "(The earth has sunk in the middle, the way it does when it's been opened a second time.)", "(You knew where it was. You'd have found it in the dark.)"])
		"road":
			if not has("ap_done"): G.start_dialogue("The road west", ["> They haven't eaten yet."])
			else: Loader.goto_level("cris")
