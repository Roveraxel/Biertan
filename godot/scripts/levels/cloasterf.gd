## The inn at Cloașterf (Klosdorf), on the road between Criț and Saschiz. The hunter sleeps, sets off in the morning, and
## the road brings him back to the same inn at dusk, with something gone from it. The innkeeper has been dead a week and
## has not been told: every night he counts his guests, and he is one short. Ionuț left without paying. (He was taken.)
## Built in Blender (tools/blender/town/cloasterf.py).
extends ModelledVillage

const YARD := Vector2(1030, 440)
var night := 1
var slept := false
var host: Prop
var chairs: Array = []
var leaving := false

static func has(f: String) -> bool: return G.side_has(f)

func ambient() -> Color: return Color(0.42, 0.40, 0.58) if not slept else Color(1, 0.98, 0.92)

func build() -> void:
	title = "THE INN AT CLOAȘTERF"
	subtitle = "Klosdorf · One short"
	rng = NetRandom.new(1521)
	by_hour = true; pace = 1.1
	cam_size = 840.0 * Fx.S
	lay("cloasterf", 5152.0, 1932.0)
	ground = Color("20261a")
	spawn = at(140, 592)
	night = 3 if has("in_n3") else (2 if has("in_n2") else 1)
	add_prop("troita", "troita", "Troiță", at(640, 540), "E   Pray at the troiță")
	add_prop("task", "on", "The road to Saschiz", at(2490, 596), "E   Walk on to Saschiz")
	add_trigger(area(2540, 420, 2576, 760), _road_on)
	for q in [Vector2(905, 492), Vector2(1168, 498)]: chairs.append(add_decor(at(q.x, q.y), "chair"))
	add_torch(at(1022, 420), 260.0, Color(1, 0.7, 0.4), 0.7)
	if has("in_done"):
		slept = true
		_stone()
		return
	host = add_prop("npc", "innkeeper", "The innkeeper", at(YARD.x, YARD.y), "E   Speak with the innkeeper", Color("6a4a3a"))
	add_prop("clue", "hostcup", "His cup", at(1120, 505), "E   Look at the cup")
	add_prop("task", "register", "The guest book", at(950, 505), "E   Read the guest book")
	add_decor(at(950, 474), "book")
	add_prop("clue", "stablecl", "The stable", at(1378, 412), "E   Look into the stable")
	_missing()

## Every night something else is not there.
func _missing() -> void:
	if night >= 2 and chairs.size() > 1 and is_instance_valid(chairs[1]): remove_decor(chairs[1])
	if night >= 3 and is_instance_valid(chairs[0]): remove_decor(chairs[0])

func _stone() -> void:
	add_prop("task" if not has("in_bag") else "clue", "doorstone", "The doorstep", at(1022, 420), "E   Look under the doorstep")

func on_enter() -> void:
	super()
	G.dusk = 0.62 if not slept else 0.0
	WorldBuilder.apply_darkness(self)

# ------------------------------------------------------------------ the job

func objective() -> String:
	if has("in_done"): return "The inn is shut." if has("in_bag") else "The inn is shut. There is something under the doorstep."
	if slept: return "Morning. On to Saschiz."
	match night:
		1: return "It is getting dark. There is an inn."
		2: return "The same inn. (Something is missing. So is somebody.)"
	return "The same inn again. Find out who he is counting."

func target() -> Array:
	if has("in_done"): return [at(1022, 420), "The doorstep"] if not has("in_bag") else [at(2490, 596), "The road to Saschiz"]
	if slept: return [at(2490, 596), "The road to Saschiz"]
	if night >= 2 and not has("in_book"): return [at(950, 505), "The guest book"]
	return [host.pos, "The innkeeper"] if is_instance_valid(host) else []

func marker(npc: String) -> bool: return npc == "innkeeper" and not slept
func pending(p: Prop) -> bool: return p.id == "register" and night >= 2 and not has("in_book") or p.id == "doorstone" and not has("in_bag") or p.id == "on" and slept

func talk(npc: String) -> bool:
	if npc != "innkeeper": return false
	if slept:
		G.start_dialogue("The innkeeper", ["Off already? Mind the bend. (He's looking over your shoulder and counting something. His lips are moving.)"])
		return true
	Talk.open("innkeeper%d" % night, "The innkeeper", [
		["Good evening! (He's got an apron, and a pencil behind each ear.) You'll want a bed. Everybody wants a bed.", "(Azorel won't come into the yard.)"],
		["Good evening! You'll want a bed. First time in Cloașterf?", "> I was here last night.", "I'd remember. (He looks at his book. He looks worried about his book.)"],
		["Good evening! You'll want a... (He stops.) There was a chair here."]][night - 1], _topics)
	return true

func _topics() -> Array:
	var l: Array = [
		["guests", "Have you many guests?", [["Seven tonight. Seven. (He counts on his fingers. He gets to six. He starts again.)"], ["Seven. I've been round with the candle. Six. I went round again."], ["I count them. Every night I count them. If the count's not right I can't lock up, can I? And if I can't lock up nobody can leave."]][night - 1]],
		["boy", "A lad with a green hat?", ["He's doing my roof! Good lad. Whistles. He's up there now. (There's nobody on the roof.)", "He had a friend come for him. With keys. They went out for a bit of air."]]]
	if night >= 2: l.append(["chair", "You had more chairs.", ["Did I? (He looks at the place.) When the count's wrong things go. It started with a spoon."]])
	if has("in_book"): l.append(["pay", "I'll pay for the boy.", ["(He gets the pencil down from behind his ear. The left one.)"], {"end": true, "do": _pay}])
	l.append(["bed", "One bed, please.", ["Up the stairs, second left. Mind your head. (It's a clean bed. It's as cold as a well.)"], {"end": true, "do": _sleep}])
	return l

func use(p: Prop) -> void:
	match p.id:
		"on": _road_on()
		"hostcup": G.start_dialogue("His cup", ["(Poured, and not drunk. There's a leaf in it. The leaf's been there some time.)"])
		"stablecl": G.start_dialogue("The stable", ["(Swept. There's a place where a donkey stood. Under the straw there's a tile, a good one, with a thumbprint in it.)"])
		"register":
			if night < 2: G.start_dialogue("The guest book", ["(He's got his elbow on it.)", "The innkeeper: When you've signed, sir."])
			else:
				G.start_dialogue("The guest book", [
					"(Everybody's in it, and everybody's crossed out when they've paid. You're in it %s. In different ink.)" % ("twice" if night == 2 else "three times"),
					"\"Ionuț of Sighișoara. Two nights. Soup, soup, bread. Less one roof. Owes 4.\"", "(It isn't crossed out.)",
					"(Under it he's written the number seven, and rubbed it out, and written it again. He's gone through the paper.)"], func(): G.side_add("in_book"); G.side_add("ion_inn"); Hud.toast("Ionuț slept here, and never paid."))
		"doorstone":
			if has("in_bag"): G.start_dialogue("The doorstep", ["(A hole the size of a fist.)"])
			else:
				G.start_dialogue("The doorstep", ["(A little linen bag, full of earth. It isn't from round here. It's colder than the stone.)", "(Somebody put it where a guest would step over it, and be let in.)", "> Who'd want him let in?"], func():
					G.side_add("in_bag")
					Hud.toast("A bag of grave earth, under the doorstep."))

func _sleep() -> void:
	await Hud.fade_to(1.0, 0.6)
	slept = true
	G.dusk = 0.0
	WorldBuilder.apply_darkness(self)
	G.player.hp = G.player.max_hp
	G.player.pos = free_spot(at(1022, 470)); G.player.vel = Vector2.ZERO
	get_tree().current_scene.snap_camera()
	await get_tree().create_timer(0.8).timeout
	await Hud.fade_to(0.0, 0.6)
	G.start_dialogue("Morning", [["(Somebody was walking up and down the passage all night with a candle, saying numbers.)", "(Nobody else comes down to breakfast.)"],
		["(Up and down, all night. \"Five. Six.\" And then your door, very quietly, opening. \"Seven?\" And closing.)"],
		["(He stood by the bed. You didn't open your eyes. \"No,\" he said. \"Not him.\")"]][night - 1])

func _road_on() -> void:
	if leaving or G.transitioning or G.state != G.State.PLAY: return
	leaving = true
	if has("in_done"):
		Loader.goto_level("saschiz")
		return
	if not slept:
		leaving = false
		G.start_dialogue("The road", ["(It's dark in there. Something in it has seen you first.)", "> In the morning."], func(): G.player.pos = free_spot(at(2380, 594)))
		return
	if night < 3: G.side_add("in_n%d" % (night + 1))
	Loader.card = "The road goes round a bend. It is evening again."
	Loader.goto_level("cloasterf")

func _pay() -> void:
	G.player.coins = maxi(0, G.player.coins - 4)
	Audio.sfx("coin", -4.0)
	G.start_dialogue("The innkeeper", [
		"Four. (He draws a line through it. He goes down the page with the pencil.) Paid. Paid. Paid. And that's... that's seven.", "(He puts the pencil down. It's as if somebody had taken a sack off him.)",
		"That's everybody. I can lock up.", "(He looks at his cup. He looks at his hands for a while.)", "...Oh.", "> When?",
		"There was a gentleman. Ever so polite. He stood on the step and asked, might he come in. (He thinks about it.) Well, you say yes, don't you? It's an inn.",
		"> What did he look like?", "Sorry. He looked sorry.", "(He takes off his apron and folds it. He gives you the key.) It's the wrong key. It's just, one likes to give somebody a key."], func():
			G.side_add("in_done")
			slept = true
			await Hud.fade_to(1.0, 0.5)
			if is_instance_valid(host): remove_prop(host)
			for id in ["hostcup", "register"]:
				var p := prop_by_id(id)
				if p: remove_prop(p)
			G.dusk = 0.0
			WorldBuilder.apply_darkness(self)
			_stone()
			G.player.coins += 15
			await Hud.fade_to(0.0, 0.8)
			Hud.toast("It is morning. The inn is shut. 15 coins in the key drawer."))
