## "The Three Churches", Șapartoc. A light walks between three churches at night and the village has emptied.
## Watch, light the five lamps along its path in order, meet Ana (walled in to guard "the holy place", and now
## guarding three), then give each church new work so they stand on their own: a canteen, a concert hall, a mass.
class_name SpQuest
extends RefCounted

const LAMPS := 5
const CLUES := ["light", "door"]

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func lamps_lit() -> int:
	var n := 0
	for i in LAMPS:
		if has("sp_lamp%d" % i): n += 1
	return n

static func clues_found() -> int:
	var n := 0
	for c in CLUES:
		if has("sp_c_" + c): n += 1
	return n

static func ready_to_summon() -> bool: return clues_found() == CLUES.size()

static func population() -> int:
	var p := 27
	if has("sp_letters"): p += 6
	if has("sp_canteen"): p += 14
	if has("sp_concert"): p += 11
	if has("sp_mass"): p += 19
	return p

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
	if not has("sp_job"): return _to("radu", "Radu's inn")
	if not ready_to_summon():
		var l := []
		for c in CLUES:
			if not has("sp_c_" + c): l.append([c, "Something odd"])
		return _near(l)
	if not has("sp_ana"): return _to("lamp%d" % lamps_lit(), "Lamp %d of %d" % [lamps_lit() + 1, LAMPS])
	if not has("sp_plan"): return _to("radu", "Radu")
	if not has("sp_materials"): return _to("materials", "Planks and tools")
	if not has("sp_letters"): return _to("horia", "Mayor Horia")
	var todo := []
	if not has("sp_canteen"): todo.append(["canteen", "The Catholic church"])
	if not has("sp_concert"): todo.append(["concert", "The Reformed church"])
	if not has("sp_priest"): todo.append(["traveller", "The sheep pasture"])
	elif not has("sp_mass"): todo.append(["mass", "The Orthodox church"])
	if not todo.is_empty(): return _near(todo)
	if not has("sp_done"): return _to("ana", "Ana")
	return _to("road", "The road south")

func objective() -> String:
	var pop := "  (Șapartoc: %d souls)" % population()
	if not has("sp_job"): return "An almost empty village. Find somebody to talk to." + pop
	if not ready_to_summon(): return "Watch the churches after dark (%d/%d)." % [clues_found(), CLUES.size()] + pop
	if not has("sp_ana"): return "Light the lamps on the path between the churches, in order (%d/%d)." % [lamps_lit(), LAMPS] + pop
	if not has("sp_plan"): return "Tell Radu what the ghost said." + pop
	if not has("sp_materials"): return "Gather planks and tools from the old barn." + pop
	if not has("sp_letters"): return "Write to the city for help, and get Mayor Horia to sign." + pop
	var need := PackedStringArray()
	if not has("sp_canteen"): need.append("a canteen in the Catholic church")
	if not has("sp_concert"): need.append("a concert hall in the Reformed church")
	if not has("sp_priest"): need.append("a priest for the Orthodox church")
	elif not has("sp_mass"): need.append("the first mass in the Orthodox church")
	if need.size() > 0: return "Give the churches new work: " + ", ".join(need) + "." + pop
	if not has("sp_done"): return "Go and tell Ana." + pop
	return "The road south leads to Apold." + pop

func marker(id: String) -> bool:
	match id:
		"radu": return not has("sp_job") or (has("sp_ana") and not has("sp_plan"))
		"horia": return has("sp_materials") and not has("sp_letters")
		"traveller": return has("sp_letters") and not has("sp_priest")
		"ana": return has("sp_canteen") and has("sp_concert") and has("sp_mass") and not has("sp_done")
	return false

func pending(p: Prop) -> bool:
	if p.kind == "clue": return has("sp_job") and not has("sp_c_" + p.id)
	if p.id.begins_with("lamp"): return ready_to_summon() and not has("sp_ana") and not has("sp_" + p.id)
	match p.id:
		"materials": return has("sp_plan") and not has("sp_materials")
		"canteen": return has("sp_letters") and not has("sp_canteen")
		"concert": return has("sp_letters") and not has("sp_concert")
		"mass": return has("sp_priest") and not has("sp_mass")
	return false

func arrive() -> void:
	if has("sp_arrive"): return
	mark("sp_arrive")
	G.start_dialogue("Șapartoc", [
		"(Three church towers on one hill. You count the smoking chimneys. That's one as well.)",
		"(There's grass on the roofs. There's a goat on the grass.)"])

func talk(id: String) -> bool:
	match id:
		"radu": _radu()
		"horia": _horia()
		"traveller": _priest()
		"ana": _ana()
		_: return false
	return true

func _radu() -> void:
	if not has("sp_job"):
		Talk.open("radu", "Radu, innkeeper", ["A guest! Sit. No, not there, that one's for show."] if not Talk.asked("radu", "empty") else ["Eat something. I've cooked for twelve. I always cook for twelve."], func() -> Array:
			var t: Array = [
				["empty", "Where is everybody?", ["There were eight hundred when I came. Nine years ago, from Cluj, for the quiet.", "> And now?", "Twenty-seven. Two are goats. The clerk was drunk and I didn't like to say."]],
				["mud", "It's a long way up here.", ["It's the mud. The young ones will tell you it was the mud. In March you can lose a cart in that road. We have.", "> And was it the mud?", "It was the mud that let them say so."]],
				["cluj", "Why did you leave Cluj?", ["Noise. My neighbour played the trumpet.", "(He listens for a moment.)", "I think about that trumpet."]]]
			if Talk.asked("radu", "empty"):
				t.append(["why", "What drove them out?", ["Doors. One slams up there, then the next one, then the third. All night. And a light going up and down between them.", "> The wind.", "I said that. For a year. Then I went up with a candle and the wind said \"mind the step\"."]])
				t.append(["yes", "I'll go up tonight.", ["Take the lantern. Take bread. Take the goat, if you like, the goat's not afraid of anything."], {"end": true, "do": func(): mark("sp_job"); Hud.toast("New quest: The Three Churches")}])
			return t)
	elif has("sp_ana") and not has("sp_plan"):
		Talk.open("radu2", "Radu, innkeeper", ["A woman? In the wall? All this time?", "> Holding them up. All three."] if not Talk.asked("radu2", "how") else ["So. Which is which?"], func() -> Array:
			var t: Array = [["pull", "We could pull two of them down.", ["(He looks at you the way you'd look at a man who offers to shoot two of your three dogs.)"]],
				["how", "A house falls down when nobody lives in it.", ["And when somebody does, it doesn't.", "(He puts his spoon down.)", "I've got a pot that's too big for this inn. I've always said that."]]]
			if Talk.asked("radu2", "how"): t.append(["plan", "Soup in one.", ["In the Catholic one, it's got the chimney. And the Reformed one, have you ever dropped anything in there? It rings for a week. Fiddles!",
				"> And the third?", "The third's a church. Somebody has to be able to complain about the other two.", "Planks from the old barn. A letter to the town, so they know there's soup. Horia has to sign it. And a priest.", "> Where do I find a priest?", "In this village? Asleep."],
				{"end": true, "do": func(): mark("sp_plan"); Hud.toast("Give the three churches new work.")}])
			return t)
	elif has("sp_done"): G.start_dialogue("Radu, innkeeper", ["%d! And the goats are still in it, I'm not touching the book." % population()])
	else: G.start_dialogue("Radu, innkeeper", ["After dark. You'll hear it. Everybody hears it, that's why there's nobody."])

func _horia() -> void:
	if not has("sp_materials"):
		Talk.open("horia", "Horia, mayor", ["Do you have an appointment?"], func() -> Array: return [
			["no", "No.", ["Good. I haven't got anything on till spring."]],
			["sign", "What do you do here?", ["I sign things.", "> What was the last one?", "A cow. Two years ago. (He shows you the pen. It's very clean.)"]]])
	elif has("sp_letters"): G.start_dialogue("Horia, mayor", ["I've written to my cousin as well. He's got six children and a drum."])
	else:
		G.start_dialogue("Horia, mayor", [
			"\"Free roof, free land, soup daily, music Sundays.\" Who wrote this?", "> Radu.", "It says soup three times.",
			"(He signs. He stamps it. The ink jumps out of the pot. He looks ten years younger.)", "Have you got anything else?",
		], func(): mark("sp_letters"); Hud.toast("Letters signed and sent. The first families are coming."))

func _ana() -> void:
	if not has("sp_ana"): return
	if has("sp_canteen") and has("sp_concert") and has("sp_mass") and not has("sp_done"):
		G.start_dialogue("Ana", [
			"(She has been leaning on the Orthodox church. She takes her shoulder away, carefully, like somebody who has been holding a door.)",
			"(It stands.)",
			"Two hundred and ten years.", "> You can go now.", "Where? Everybody I know is a bridge.",
			"There's a room in here he forgot about. This big. I've got a hammock in it, and somebody left a book. I'm at the part where she doesn't marry him.",
			"(She gives you her lantern. It's cold, and it doesn't flicker when you breathe.)",
			"Mind the step.",
		], func():
			mark("sp_done"); mark("token_ana_lantern")
			G.player.coins += 20
			Audio.sfx("bell", -10.0, 1.2)
			if is_instance_valid(G.level) and G.level.has_method("ana_retires"): G.level.ana_retires()
			Hud.toast("Quest complete: The Three Churches.  Șapartoc: %d souls.  Token: Ana's lantern" % population()))
	elif has("sp_done"): G.start_dialogue("Ana", ["(A page turns, inside the wall.)", "She's marrying him. Idiot. Close the door."])
	else:
		Talk.open("ana", "Ana", ["(She's walking. You have to walk with her.)"], func() -> Array: return [
			["manole", "What was he like?", ["Manole? Good with stone.", "> And with you?", "I brought him his lunch. That's how it happened. Whoever came first with the lunch."]],
			["rest", "Can't you just stop?", ["I did, once. In the time of the plague. I sat down for a minute. (She points at the crack in the Reformed tower.)"]],
			["fill", "What if they were full?", ["Of what?", "> People.", "(She stops walking. All three doors stay shut.)"]]])

func _priest() -> void:
	if has("sp_priest"):
		G.start_dialogue("Father Bálint", ["First the mass. Then the wine. It's the other order that got me the field."])
		return
	if not has("sp_letters"):
		G.start_dialogue("A man among the sheep", ["(A man in a cassock, asleep between two sheep. One of them has its head on his jug.)"])
		return
	G.start_choice("A man among the sheep", [
		"(One eye.) Bálint. Priest. Formerly of Odorhei.", "> And now?", "Of these. (He means the sheep.) They come every morning, they're on time, and nobody sings flat.",
		"You've got the face of a man with a church. What does it pay?",
	], ["Wine. After the mass.", "A bed. And Radu cooks.", "Nothing. It's God's work."], func(pick: int):
		if pick == 2:
			G.start_dialogue("Father Bálint", ["(The eye closes.) Then He knows where to find me."])
			return
		G.start_dialogue("Father Bálint", [
			"After.", "> After.", "The whole mass?", "> The whole mass.", "(He gets up. It takes some planning.) You'd have made a bishop.",
		] if pick == 0 else ["For twelve?", "> He always cooks for twelve.", "(He's on his feet before you've finished.) I'm bringing the small one. She has a voice."], func():
			mark("sp_priest")
			if is_instance_valid(G.level) and G.level.has_method("priest_to_church"): G.level.priest_to_church()
			Hud.toast("Father Bálint goes to the Orthodox church.")))

func use(p: Prop) -> void:
	var L = G.level
	if p.kind == "clue":
		if not has("sp_job"):
			G.start_dialogue("Șapartoc", ["(There's nobody to ask. The goat pretends it isn't either.)"])
			return
		var first := not has("sp_c_" + p.id)
		mark("sp_c_" + p.id)
		var after := func():
			if first: Hud.toast("Clue %d/%d" % [clues_found(), CLUES.size()] + (". Light the lamps along the path, in order." if ready_to_summon() else ""))
		if p.id == "light":
			G.start_dialogue("The light", ["(It goes up the path at the pace of a tired woman. Nobody's under it.)", "(It stops at each lamp post. Not for long. Then it goes on.)"], after)
		else:
			G.start_dialogue("The door", ["(Bang. That's the Reformed. You count to nine. Bang. The Catholic. Nine. Bang.)", "(It isn't anger. Somebody's doing the rounds.)"], after)
		return
	if p.id.begins_with("lamp"):
		var i := int(p.id.substr(4))
		if not ready_to_summon() or has("sp_ana"):
			G.start_dialogue("Lamp", ["(An iron lamp on a post. There's still oil in it.)"])
			return
		if has("sp_lamp%d" % i): return
		if i != lamps_lit():
			for k in LAMPS: G.side.erase("sp_lamp%d" % k)
			L.lamps_out()
			G.start_dialogue("Lamp", ["(It catches, thinks about it, and goes out. So do the others.)", "> Wrong way round. She starts at the Catholic one."])
			return
		mark("sp_lamp%d" % i)
		L.light_lamp(i)
		Audio.sfx("blip", -6.0, 0.8 + i * 0.1)
		if lamps_lit() == LAMPS: L.summon()
		return
	match p.id:
		"materials":
			if not has("sp_plan"): G.start_dialogue("Old barn", ["(Planks, a saw, a bucket of nails, a table with three legs.)"])
			elif not has("sp_materials"):
				mark("sp_materials")
				Audio.sfx("blip", -4.0, 0.7)
				G.start_dialogue("Old barn", ["(You load the cart. The goat gets on.)", "(You push it up the hill with the goat on it.)", "> Now the letter."])
		"canteen":
			if not has("sp_letters"): G.start_dialogue("The Catholic church", ["(Pews, and swallows above the pews, and what swallows do on pews.)"])
			elif has("sp_canteen"): G.start_dialogue("The canteen", ["(There's a queue. Radu is telling it to sit down.)"])
			else:
				mark("sp_canteen"); L.canteen()
				G.start_dialogue("The Catholic church", ["(Pews to the wall, tables in the middle. The one with three legs goes in the corner, where the saint can hold it.)", "Radu: Twelve! (He counts again.) Twelve, and I cooked for twelve!", "(You wait for the bang. Nine. Ten. Eleven.)", "(One door less.)"])
		"concert":
			if not has("sp_letters"): G.start_dialogue("The Reformed church", ["(White walls. You cough. It coughs. It coughs. It coughs.)"])
			elif has("sp_concert"): G.start_dialogue("The concert hall", ["(Somebody's tuning. Somebody's telling him he isn't.)"])
			else:
				mark("sp_concert"); L.concert()
				G.start_dialogue("The Reformed church", ["(Two brothers from Albești bring a cimbalom on a cart. They aren't speaking to each other. They play.)", "(It goes up, it comes back, and it meets itself in the middle.)", "(Outside, nobody shuts a door.)"])
		"mass":
			if not has("sp_priest"): G.start_dialogue("The Orthodox church", ["(Icons, stubs, and a book open at a page from nine years ago.)"])
			elif not has("sp_mass"):
				mark("sp_mass")
				G.start_dialogue("The Orthodox church", ["(He says it in Romanian, in Hungarian, and in a third thing. Everybody understands a different part.)", "(The small sheep comes in at the Amen. She does have a voice.)", "(He doesn't look at the jug once. Afterwards he holds out his hand for it without looking either.)", "(That was the last door.)"])
		"road":
			if not has("sp_done"): G.start_dialogue("The road south", ["> She's still walking up and down up there."])
			else: Loader.goto_level("apold")
