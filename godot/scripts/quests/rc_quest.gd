## "The Brothers and the Iele", Richiș. Seven Iele dance on the ridge road out of season; Toader the călușar
## has been "lovit de Iele" for years. The four protective plants calm him for a moment, and then his brother
## Ilie has to play the nai again, on the ridge, with the hunter standing in the ring.
class_name RcQuest
extends RefCounted

const HERBS := ["wormwood", "walnut", "garlic", "basil"]

static var ridge_gate := Vector2.ZERO
static var forest_gate := Vector2.ZERO

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func herbs_have() -> int:
	var n := 0
	for h in HERBS:
		if has("rc_" + h): n += 1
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
	if G.current == "ieleridge": return []
	var forest: bool = G.current == "richisforest"
	if not has("rc_job"): return _to("ilie", "Moș Ilie")
	if not has("rc_o_ridge") or not has("rc_o_toader"):
		var l := []
		if not has("rc_o_ridge"): l.append(["ridge", "The ridge path"])
		if not has("rc_o_toader"): l.append(["toader", "Toader"])
		return _near(l)
	if herbs_have() < HERBS.size():
		var l := []
		if forest:
			if not has("rc_wormwood"): l.append(["wormwood", "Wormwood"])
			if not has("rc_walnut"): l.append(["walnut", "Walnut leaves"])
			return _to("exit", "Back to Richiș") if l.is_empty() else _near(l)
		if not has("rc_wormwood") or not has("rc_walnut"): l.append(["forest", "The forest"])
		if not has("rc_garlic"): l.append(["cellar", "The cellar"])
		if not has("rc_basil"): l.append(["denisa", "Denisa"])
		return _near(l)
	if forest: return _to("exit", "Back to Richiș")
	if not has("rc_brew"): return _to("denisa", "Denisa")
	if not has("rc_calm"): return _to("toader", "Toader")
	if not has("rc_agree"): return _to("ilie", "Moș Ilie")
	if not has("rc_iele"): return _to("ridge", "The ridge clearing")
	if not has("rc_done"): return _to("ilie", "The brothers")
	return _to("ridge", "The road to Biertan")

func objective() -> String:
	if G.current == "ieleridge": return G.level.line()
	if not has("rc_arrive"): return ""
	if not has("rc_job"): return "The road to Biertan runs over the ridge. Somebody here knows why it's shut."
	if not has("rc_o_ridge") or not has("rc_o_toader"): return "See the ridge path, and Toader, for yourself."
	if herbs_have() < HERBS.size():
		var need := PackedStringArray()
		if not has("rc_wormwood"): need.append("wormwood")
		if not has("rc_walnut"): need.append("walnut leaves")
		if not has("rc_garlic"): need.append("garlic")
		if not has("rc_basil"): need.append("basil")
		return "Gather the protective plants: " + ", ".join(need) + "."
	if not has("rc_brew"): return "Take the plants to Denisa for the decoction."
	if not has("rc_calm"): return "Give Toader the decoction."
	if not has("rc_agree"): return "Only music can pull the spell out. Ask Moș Ilie to play."
	if not has("rc_iele"): return "Ilie is waiting at the ridge clearing with his nai."
	if not has("rc_done"): return "The ridge is quiet. Go and see the brothers."
	return "The ridge path is open. Biertan lies beyond it."

func marker(id: String) -> bool:
	match id:
		"ilie": return not has("rc_job") or (has("rc_calm") and not has("rc_agree")) or (has("rc_iele") and not has("rc_done"))
		"denisa": return (herbs_have() == HERBS.size() and not has("rc_brew")) or (has("rc_job") and not has("rc_basil"))
		"toader": return has("rc_job") and (not has("rc_o_toader") or (has("rc_brew") and not has("rc_calm")))
	return false

func pending(p: Prop) -> bool:
	if p.kind != "task": return false
	match p.id:
		"ridge": return has("rc_job") and (not has("rc_o_ridge") or (has("rc_agree") and not has("rc_iele")))
		"cellar": return has("rc_job") and not has("rc_garlic")
		"forest": return has("rc_job") and not (has("rc_wormwood") and has("rc_walnut"))
		"wormwood", "walnut": return not has("rc_" + p.id)
	return false

func arrive() -> void:
	if has("rc_arrive"): return
	mark("rc_arrive")
	G.start_dialogue("Richiș", [
		"(Frost. White as a tablecloth. It stops at the brook, in a straight line.)",
		"(On the ridge, where the road to Biertan goes over, there's washing on a line. It's dancing.)",
		"(There's no line.)"])

func talk(id: String) -> bool:
	match id:
		"ilie":
			if G.current == "ieleridge": return true
			_ilie()
		"petrea":
			if has("rc_done"): G.start_dialogue("Petrea", ["Uncle Toader asked me what I'm called. I told him. He asked again. (He's very pleased.)"])
			else:
				Talk.open(id, "Petrea", ["You've got something on your shoulder.", "> What?", "It's gone now."], func() -> Array: return [
					["see", "What do you see up there?", ["Seven. One of them can't dance.", "> Which one?", "The one who's looking at you."]],
					["born", "Why can you see them in the day?", ["I was born with my shirt on. Mother kept it. It's in the flour."]],
					["faces", "Have you seen the faces in the church?", ["With the leaves coming out of their mouths? The monks made those. Grandfather says so that something would be on our side."]]])
		"denisa": _denisa()
		"toader": return _toader()
		_: return false
	return true

func _ilie() -> void:
	var who := "Moș Ilie"
	if not has("rc_job"):
		Talk.open("ilie", who, ["(There's a nai on the wall behind him with a cobweb over the low notes.)", "The road's shut."] if not Talk.asked("ilie", "road") else ["(He's got his back to the wall. To the nai.)"], func() -> Array:
			var t: Array = [["road", "What shut it?", ["Them. (He doesn't point.) Dumnealor. The ladies. Seven. You don't say the other word, not outside.", "They come at Rusalii, in June, a week, and they go. This year they've come back. In the frost. They've got no shoes on."]]]
			if Talk.asked("ilie", "road"):
				t.append(["over", "What if I just walk past them?", ["You would. And then it's Easter and you're sitting in a tree."]])
				t.append(["nai", "Do you play that?", ["No.", "> It's in a good place, for something you don't play.", "(He says nothing for a bit.)", "I played it once at the wrong end of the village. They liked it. My brother went out to fetch me. He was a călușar, he had the stick, he had the bells, he knew what to do.", "He got me home."], {"do": func(): mark("rc_told")}])
			if Talk.asked("ilie", "nai"):
				t.append(["brother", "And your brother?", ["He's in the field. You'll hear him. He's still got the bells on."], {"end": true, "do": func(): mark("rc_job"); Hud.toast("New quest: The Brothers and the Iele")}])
			return t)
	elif has("rc_iele") and not has("rc_done"):
		if is_instance_valid(G.level) and G.level.has_method("brothers"): G.level.brothers()
	elif has("rc_calm") and not has("rc_agree"):
		G.start_dialogue(who, [
			"He said something about the goat.", "> He asked if you were still cross.", "(He looks at the wall.) It was a good goat.",
			"Thirty-one years. I thought, if I never touch it again, that's the price paid. But nobody ever came to collect.",
			"(He takes it down. He blows. A spider leaves by the third pipe.)",
			"I can't play what I played then. I was good then. (He tries a note. It isn't a good note.) Up there, then. Before I think about it.",
		], func(): mark("rc_agree"); Hud.toast("Go to the ridge clearing. Ilie will play."))
	elif has("rc_done"): G.start_dialogue(who, ["(He's playing. It's terrible. Toader is telling him so.)"])
	else: G.start_dialogue(who, ["Mother hung things in the doors. Wormwood, garlic, basil, walnut. Every June. We stopped when she stopped."])

func _denisa() -> void:
	var who := "Denisa, herbalist"
	if not has("rc_job"): G.start_dialogue(who, ["You're sober.", "> It's early.", "What's the matter with this one, then? They all walk on one side of the brook."])
	elif not has("rc_basil"):
		G.start_dialogue(who, [
			"Ladies in the frost. And you're looking at me.", "> You said it's always the bread.", "I looked at the bread.",
			"(She pulls the pot of basil off her window and doesn't quite let go of it.)",
			"I don't believe in this. I want you to know that. Four things: basil, garlic, wormwood, walnut leaf. My grandmother's. I've never written it down.",
		], func(): mark("rc_basil"); Hud.toast("Basil"))
	elif herbs_have() < HERBS.size(): G.start_dialogue(who, ["Wormwood and walnut, that's the wood. Garlic, that's anybody with a cellar and a conscience."])
	elif not has("rc_brew"):
		G.start_dialogue(who, [
			"(Into the pot. It goes brown, then green, then something else.)", "Smell that.", "> No.", "Good. If it smelled of anything I'd have done it wrong.",
			"A cup. All of it. If he spits, start again.",
		], func(): mark("rc_brew"); Hud.toast("The decoction. Take it to Toader."))
	else: G.start_dialogue(who, ["It did what it does. It opened the window. Somebody still has to call him in."])

func _toader() -> bool:
	if not has("rc_job"): G.start_dialogue("Toader", ["Hop! Hop! (He makes room for you in a ring that isn't there.)"])
	elif not has("rc_o_toader"):
		mark("rc_o_toader")
		Talk.open("toader", "Toader", ["(An old man in a young man's costume. The ribbons have gone grey. There are bells on his shins, and one of them has lost its tongue.)", "Seven. Seven. Seven. Hop."], func() -> Array: return [
			["name", "Toader?", ["(His feet miss one. Only one.)"]],
			["dance", "(Dance a round with him.)", ["(You don't know the steps. He's very patient with you.)", "(At the end he bows, and his face is quite close, and somebody in there is looking out.)"], {"do": func(): mark("rc_danced")}],
			["ilie", "Ilie sent me.", ["Ilie's up in the tree. I've got to get him down. Hop! I've nearly got him."], {"end": true, "do": func():
				Hud.toast("Protective plants, then. Ask around." if has("rc_o_ridge") else "The ridge path, next.")}]])
	elif has("rc_brew") and not has("rc_calm"):
		G.start_dialogue("Toader", [
			"(He drinks. He makes a face you haven't seen on him before. It's an ordinary face.)", "(The bells stop.)",
			"...That's Mother's.", "Where's Ilie? Is he cross about the goat?", "> He's at home.", "He's got a home?",
			"(He looks at his hands. He counts the spots on them. He's just beginning to be frightened when something moves on the ridge, and his left foot taps.)", "Hop. Hop.",
		], func(): mark("rc_calm"); Hud.toast("It didn't last. Tell Ilie."))
	elif has("rc_iele"): return false
	else: G.start_dialogue("Toader", ["Seven. Hop."])
	return true

func use(p: Prop) -> void:
	match p.id:
		"ridge":
			if has("rc_done"): Loader.goto_level("biertanfort" if has("bt_arrive") else "copsa")   # Copșa Mare lies in between
			elif has("rc_agree") and not has("rc_iele"): Loader.goto_level("ieleridge")
			elif has("rc_iele"): G.start_dialogue("The ridge path", ["(Nobody. Frost, with a ring worn in it.)", "> The brothers first."])
			else:
				var first := not has("rc_o_ridge")
				if has("rc_job"): mark("rc_o_ridge")
				G.start_dialogue("The ridge path", [
					"(Poles across the road, with garlic on them, and white rags. The garlic's from this week.)",
					"(Behind it, seven of them. You look at the first one, and by the time you've got to the third you've taken two steps, and Azorel has you by the trousers.)",
				], func():
					if first and has("rc_job"): Hud.toast("Protective plants, then. Ask around." if has("rc_o_toader") else "Now Toader."))
		"cellar":
			if not has("rc_job"): G.start_dialogue("A cellar", ["(Somebody's cellar.)"])
			elif not has("rc_garlic"):
				mark("rc_garlic")
				G.start_dialogue("The cellar", ["A widow: Take two. He tied them. He was better at it than I am, that's why there's so many.", "(You say something about her husband. She corrects the date.)"], func(): Hud.toast("Garlic"))
		"forest":
			if not has("rc_job"): G.start_dialogue("The forest", ["(Not yet.)"])
			else: Loader.goto_level("richisforest")
		"wormwood", "walnut": G.level.pick(p)
		"exit": G.level.leave()
