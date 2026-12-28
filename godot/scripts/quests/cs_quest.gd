## "Muma Pădurii and the Feast", Criș. The village has gone mad (on ergot in the rye, as Denisa says and
## nobody believes); the forester blames the strigoi's rot and sends the hunter into Muma Pădurii's wood,
## where he frees her animals from the village's snares and breaks the rot mark on a wolf pack's alpha.
class_name CsQuest
extends RefCounted

const MAD := ["oakman", "henwoman", "goose1", "farmer", "towerkid"]
const SNARES := ["fox", "deer", "owl"]

static var forest_gate := Vector2.ZERO

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func mad_seen() -> int:
	var n := 0
	for x in MAD:
		if has("cs_m_" + x): n += 1
	return n

static func freed() -> int:
	var n := 0
	for a in SNARES:
		if has("cs_" + a): n += 1
	return n

static func all_freed() -> bool: return freed() == SNARES.size() and has("cs_bear")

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
	var forest: bool = G.current == "crisforest"
	if not has("cs_job"): return _to("gheorghe", "Gheorghe the forester")
	if mad_seen() < MAD.size():
		var l := []
		for x in MAD:
			if not has("cs_m_" + x): l.append([x, "Somebody acting strangely"])
		return _near(l)
	if not has("cs_denisa"): return _to("denisa", "Denisa the herbalist")
	if not has("cs_wolves"):
		if not forest: return _to("forest", "The forest")
		if not all_freed():
			var l := []
			for a in SNARES:
				if not has("cs_" + a): l.append([a, "A snare"])
			if not has("cs_bear"): l.append(["bandage" if has("cs_bear_down") else "bear", "A snare"])
			return _near(l)
		if not has("cs_muma"): return _to("muma", "The old oak")
		var ap = G.level.alpha_pos()
		if ap != null: return [ap, "The marked alpha"]
		return _to("exit", "The way back to Criș")
	if forest: return _to("exit", "The way back to Criș")
	if not has("cs_done"): return _to("gheorghe", "The feast")
	return _to("road", "The road to Mălâncrav")

func objective() -> String:
	if not has("cs_job"): return "Half the village is acting strangely. Find whoever is in charge."
	if mad_seen() < MAD.size(): return "See what has got into the village (%d/%d)." % [mad_seen(), MAD.size()]
	if not has("cs_denisa"): return "Denisa the herbalist wants a look at it."
	if not has("cs_wolves"):
		if G.current != "crisforest": return "The rot is in the forest, Gheorghe says. Go and find it."
		if not all_freed(): return "Free the forest's animals from the snares (%d/%d)." % [freed() + (1 if has("cs_bear") else 0), SNARES.size() + 1]
		if not has("cs_muma"): return "Somebody is watching you from under the old oak."
		return G.level.hunt_line() if G.level.hunting else "Get back to Criș."
	if not has("cs_done"): return "The rye is burning in the square. There is a feast."
	return "The road leads on to Mălâncrav."

func marker(id: String) -> bool:
	match id:
		"gheorghe": return not has("cs_job") or (has("cs_wolves") and not has("cs_done"))
		"denisa": return mad_seen() == MAD.size() and not has("cs_denisa")
		"muma": return all_freed() and not has("cs_muma")
	return id in MAD and has("cs_job") and not has("cs_m_" + id)

func pending(p: Prop) -> bool:
	if p.kind != "task": return false
	match p.id:
		"fox", "deer", "owl": return not has("cs_" + p.id)
		"bandage": return has("cs_bear_down") and not has("cs_bear")
		"forest": return has("cs_denisa") and not has("cs_wolves")
	return false

func arrive() -> void:
	if has("cs_arrive"): return
	mark("cs_arrive")
	G.start_dialogue("Magda", [
		"(She's been standing in the road for some time. There's a track where her foot goes.)",
		"NOW he comes.", "> Where's Vlad?", "Slow. Like you. You'd get on, you could be slow together.",
		"There's a man in there talking to a goose, and nobody's selling, so I've had enough. The forester's on the square. HAIDA!"])

func talk(id: String) -> bool:
	match id:
		"magda":
			Talk.open(id, "Magda", ["HAIDA!"], func() -> Array: return [
				["vlad", "Vlad says he's not in a hurry.", ["He said that? (She turns round to look down the road.)", "He said that at the wedding. In the church. The priest had to wait."]],
				["mad", "What's wrong with them?", ["They bowed to me. (She thinks about it.) That part was all right."]],
				["eat", "Have you eaten here?", ["Their bread? It's black. I've got my own bread."], {"do": func(): mark("cs_hint_bread")}]])
		"gheorghe": _gheorghe()
		"denisa": _denisa()
		"oakman": _mad("oakman", "A man and an oak", ["(He has both arms round it. His cheek's on the bark.)", "...and I told her it was the goat.", "(He listens.)", "That's what I said."])
		"henwoman": _mad("henwoman", "Gheorghe's cousin", ["(She's sitting on a hat.)", "Bok.", "> Good day.", "Turn round, please.", "(You turn round. When you're allowed to look, there's an egg in the hat.)"])
		"goose1", "goose2": _mad("goose1", "Two neighbours and a goose", ["And who's going to pay for the bridge?", "(HONK.)", "...No, let him finish."])
		"farmer": _mad("farmer", "A farmer and a scarecrow", ["Your Excellency. It'll be late again. The tithe.", "(To you, through his teeth:) Hat!", "(You take your hat off.)", "He likes you. He doesn't usually say anything."])
		"towerkid": _mad("towerkid", "A boy by the church", ["In... and out. In... and out.", "> What is?", "The tower. It's got a cold."])
		"muma":
			if is_instance_valid(G.level) and G.level.has_method("meet_muma"): G.level.meet_muma()
		"vladmarin":
			Talk.open("vmfeast", "Vlad Marin", ["(He's the best-looking man at the table, and he's looking at the table.)", "Sit. There's room. There's always room next to me."], func() -> Array: return [
				["who", "Who are you?", ["Vlad Marin. I mow. I lift things. I ran to Mălâncrav once for a bet.", "> Did you win?", "There was a girl at the other end. She'd moved."]],
				["salma", "What's the matter?", ["Salma's left me. On Thursday. I'd just done my hair.", "> Why did she go?", "She said I only talk about myself. I said, me?"]],
				["drink", "How many have you had?", ["Not enough to forget her name.", "It's Salma."]],
				["later", "Gheorghe's waiting for me.", ["Go, go. Everybody goes. I'll keep you a cup."], {"end": true, "keep": true}]])
		"feaster": G.start_dialogue("A villager", ["I bowed to a scarecrow. For three days. (He looks over his shoulder.) Don't tell my wife.", "> The hen?", "She doesn't know I know."])
		_: return false
	return true

func _gheorghe() -> void:
	var who := "Gheorghe, forester"
	if not has("cs_job"):
		Talk.open("gheorghe", who, ["You the hunter?"], func() -> Array: return [
			["was", "I was.", ["That'll do."]],
			["what", "What's going on here?", ["His lordship's building. The Bethlens. Everybody's hauling. A week ago they were normal. Well. A week ago they were like now but less.", "My cousin's sitting on my hat."]],
			["oaks", "Building what?", ["A tower next to the tower. It wanted three oaks for the beams. I picked them myself. Lovely trees.", "> Did you ask?", "Who?"]],
			["think", "What do you think it is?", ["The wood. Something's come down out of the wood. The wolves are wrong as well, they don't run when they should. I'd put my axe on it."]],
			["yes", "I'll have a look at them.", ["Look at all five. Then tell me it's not the wood."], {"end": true, "do": func(): mark("cs_job"); Hud.toast("New quest: Muma Pădurii and the Feast")}]])
	elif mad_seen() < MAD.size(): G.start_dialogue(who, ["Have you seen the one with the oak?"])
	elif not has("cs_denisa"): G.start_dialogue(who, ["Well? The wood.", "> Could be the wood.", "Denisa wants you as well. She's got a theory. She's always got one, she had one about my knee."])
	elif not has("cs_wolves"): G.start_dialogue(who, ["Bread. She said it to my face. With my cousin on my hat. BREAD.", "West. Past the last houses. And leave your axe here, there's one in there who counts."])
	elif not has("cs_done"):
		G.start_dialogue(who, [
			"So it was the bread.", "> It was the bread.", "And the wolves?", "> That wasn't the bread.",
			"(He looks at the fire. The whole street's rye is in it.)",
			"She laid eggs in that hat. Real ones. We ate them. I haven't asked Denisa about it and I'm not going to.",
			"Sit down. No, here. You're the only guest this month who hasn't told me what the church is thinking.",
			"(The man next to you fills your cup. He's tall. He's handsome. There's nobody else on his bench.)",
			"Vlad Marin: Salma's left me.", "> I'm sorry.", "Vlad Marin: Drink. (He fills it again.) They all leave me. Every one. Drink.",
			"(Another cup. Something green, from Denisa's shelf. He's telling you about Ilse now.)",
			"(It's the first time on this road that you don't say no.)", "(The lanterns have got brothers.)", "(The fiddles go on without you.)",
		], func(): if is_instance_valid(G.level) and G.level.has_method("feast"): G.level.feast())
	else: G.start_dialogue(who, ["You sang.", "> I don't sing.", "No, I know that now."])

func _denisa() -> void:
	var who := "Denisa, herbalist"
	if mad_seen() < MAD.size(): G.start_dialogue(who, ["Not yet. Look at all of them. And ask yourself what a man with an oak and a woman with a hat have in common.", "> A village.", "Closer."])
	elif has("cs_denisa"): G.start_dialogue(who, ["Burn the rye. I've told them three times. I'll have it put on my stone."])
	else:
		Talk.open("denisa", who, ["(She looks at your tongue without asking.)", "You haven't been here long."], func() -> Array:
			var t: Array = [["wood", "Gheorghe says it's the wood.", ["Gheorghe says it's the wood when his soup's cold."]],
				["bread", "It's the bread." if has("cs_hint_bread") else "What do they have in common?", (["(She puts down the knife.)", "Who told you?", "> A woman who brings her own."] if has("cs_hint_bread") else ["Breakfast."]) + [
					"(She breaks a loaf and holds it to the light. There are black spurs in it, like mouse claws.)",
					"It rained in June. The rye goes black in the ear, and you can pick it out, or you can be in a hurry.", "Here they were in a hurry."]]]
			if Talk.asked("denisa", "bread"):
				t.append(["wolves", "Wolves don't eat bread.", ["No.", "(She doesn't like that. You can see her trying to make it fit.)", "No, they don't."]])
				t.append(["go", "Who do I ask about the wolves?", ["There's a woman in there. She doesn't care for hunters. She doesn't care for foresters. Don't bring her anything, she'll think you want something."], {"end": true, "do": func(): mark("cs_denisa"); Hud.toast("The forest lies west, past the last houses.")}])
			return t)

func _mad(id: String, who: String, lines: Array) -> void:
	var first := not has("cs_m_" + id)
	if not has("cs_job"):
		G.start_dialogue(who, lines)
		return
	mark("cs_m_" + id)
	G.start_dialogue(who, lines, func():
		if not first: return
		var n := mad_seen()
		Hud.toast("Madness %d/%d" % [n, MAD.size()] if n < MAD.size() else "All five. Tell Gheorghe, then Denisa."))

func use(p: Prop) -> void:
	var L = G.level
	match p.id:
		"forest":
			if not has("cs_denisa"): G.start_dialogue("The forest", ["(Beech, a long way in. Not yet.)"])
			else: Loader.goto_level("crisforest")
		"fox", "deer", "owl":
			if not has("cs_" + p.id): L.free_animal(p)
		"bear": L.wake_bear()
		"bandage":
			if has("cs_bear_down") and not has("cs_bear"): L.bandage_bear()
		"exit": L.leave()
		"road":
			if not has("cs_done"): G.start_dialogue("The road south", ["> There's still a man here with an oak."])
			else: Loader.goto_level("malancrav")
		"rye":
			G.start_dialogue("The rye", ["(It smells of bread. You step back anyway.)" if has("cs_wolves") else "(This year's rye. You rub an ear between your fingers. Some of the grains are black, and too long.)"])
