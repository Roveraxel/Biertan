## Apold, the winter of 1507: the hunter's memory, in the middle of the wedding (hillchurch.gd sends him here when the
## Keeper says "You managed it at Apold"). First the player walks as Măriuca, dead since the first snow and hungry, from
## door to door; at every door the light goes out. Then the same night as the hunter, over her footprints.
## There is only one way it ends. Built in Blender (apoldw.py, the model of Apold with SNOW=1).
extends ModelledVillage

const DOORS := [   # id, plan point, title
	["farm", Vector2(1900, 1352), "A farm"], ["mistress", Vector2(2190, 1108), "The house with the scrubbed step"],
	["baker", Vector2(944, 1150), "The baker's window"], ["pub", Vector2(540, 1214), "The pub"], ["last", Vector2(190, 1350), "The last house"]]

var hers := true                 # whose night it is
var step := 0
var lamps: Array = []            # per door: the glows of its windows
var girl: Prop
var keeper: Prop

func ambient() -> Color: return Color(0.30, 0.34, 0.56)

func build() -> void:
	title = "APOLD"
	subtitle = "The winter of 1507"
	rng = NetRandom.new(1507)
	by_hour = true; pace = 0.72
	cam_size = 760.0 * Fx.S
	lay("apoldw")
	glows.clear()   # lit by hand, house by house: they go out
	ground = Color("b9c6d6")
	hers = not G.side_has("w7_hers")
	step = 0
	spawn = at(1960, 545) if hers else at(560, 1262)
	if hers: subtitle = "The winter of 1507 · Somebody else's night"
	for i in DOORS.size():
		add_prop("task", DOORS[i][0], DOORS[i][2], at(DOORS[i][1].x, DOORS[i][1].y) + Vector2(0, 20), "E   Knock" if hers else "E   Look at the footprints")
		if not hers: add_decor(at(DOORS[i][1].x, DOORS[i][1].y) + Vector2(0, 46), "wet_steps")
	if hers: return
	pace = 1.0
	keeper = add_prop("npc", "sexton7", "The young man with the key", at(610, 1256), "E   Speak with him", Color("4a4438"))
	girl = add_prop("npc", "mariuca", "The girl", at(DOORS[4][1].x, DOORS[4][1].y) + Vector2(0, 34), "", Color("9ab0c8"))
	girl.facing = Vector2(0, -1)

func on_enter() -> void:
	super()
	G.player.unarmed = true
	G.player.guise = "mariuca" if hers else ""
	var dog := prop_by_id("azorel")   # he is not born yet
	if dog: remove_prop(dog)
	for i in DOORS.size():
		var lamp: Array = []
		if hers or i == 4:
			for o in [Vector2(-34, -40), Vector2(38, -40)]: lamp.append(glow_at(at(DOORS[i][1].x + o.x, DOORS[i][1].y + o.y), 74.0))
		lamps.append(lamp)
	Audio.set_music("music_doina", -12.0)
	_open.call_deferred()

func _open() -> void:
	while G.transitioning: await get_tree().process_frame
	if not is_inside_tree(): return
	if hers: G.start_dialogue("", ["(It's cold. It isn't as cold as it was.)", "(There are lights down there. Somebody's having soup.)"])
	else: G.start_dialogue("The young man with the key", [
		"Fifteen florins. Ten for you, five for me. I found you the work. It's usual.",
		"> It's a girl, you said.", "It WAS a girl. It goes for people at night. I've had four houses crying on my shoulder. (He's got one key, on a string, and very bad boots.)",
		"> Has she hurt anybody?", "Do you want to wait till she does?", "(The snow's stopped. You can see every step she took.)"])

func remove_lamp(i: int) -> void:
	for l in lamps[i]:
		if is_instance_valid(l): l.queue_free()
	lamps[i] = []
	Audio.sfx("step_wood", -4.0, 0.6)

func talk(npc: String) -> bool:
	if npc == "sexton7": G.start_dialogue("The young man with the key", ["Go on. It's cold.", "(He's stamping his feet. The left one goes straight through to the snow.)"] if step < 4 else ["Go ON, then."])
	elif npc == "mariuca": _end()
	return true

func marker(npc: String) -> bool: return npc == "mariuca" and not hers and step >= 4
func pending(p: Prop) -> bool: return step < DOORS.size() and p.id == DOORS[step][0]
func target() -> Array:
	if step >= DOORS.size() or not hers and step >= 4: return [girl.pos, "The girl"] if is_instance_valid(girl) else []
	return [at(DOORS[step][1].x, DOORS[step][1].y) + Vector2(0, 20), DOORS[step][2]]
func objective() -> String:
	if hers: return "You are hungry. Try the lights. (%d/%d)" % [step, DOORS.size()]
	return "Follow the footprints. (%d/4)" % step if step < 4 else "The last house. She is at the door."

func use(p: Prop) -> void:
	if step >= DOORS.size() or p.id != DOORS[step][0]:
		if hers and not pending(p): Hud.toast("The light's gone out." if _behind_her(p.id) else "Not that one. The nearest one first.")
		return
	if hers: _knock(p.id)
	else: _read(p.id)

func _behind_her(pid: String) -> bool:
	for i in step:
		if DOORS[i][0] == pid: return true
	return false

func _next(i: int) -> void:
	remove_lamp(i)
	step = i + 1

func _knock(pid: String) -> void:
	var i := step
	match pid:
		"farm": G.start_dialogue("A farm", [
			"(Through the window: dumplings. Five people, six chairs.)", "(You knock. It doesn't make as much noise as you meant.)",
			"Somebody: It's the wind.", "Somebody else: The wind doesn't knock TWICE."], _next.bind(i))
		"mistress": G.start_dialogue("The house with the scrubbed step", [
			"(You know this step. You did it every Saturday. Somebody's let it go.)", "(Your apron's on the nail, behind the door. Somebody else is wearing the other one.)",
			"The mistress: Don't look round. She's at the window.", "A man: Who is?", "The mistress: The girl. From before.", "A man: What was she called?",
			"The mistress: How should I know? She was only here since Easter."], _next.bind(i))
		"baker": G.start_choice("The baker's window", ["(There's a loaf on the sill, put out to cool. It's right there. It's steaming.)"],
			["Take it.", "Knock, and ask."], func(pick: int):
				if pick == 0: G.start_dialogue("The baker's window", ["(You never took anything in your life.)", "(Your hand goes to it and it isn't there. The loaf's there. Your hand isn't, much.)", "(It has to be given.)",
					"The baker's wife: Who's that? (She sees who it is. She takes the loaf in.)"], _next.bind(i))
				else: G.start_dialogue("The baker's window", ["\"Please,\" you say. It comes out as a bit of snow.", "The baker's wife: (She sees who it is. She takes the loaf in.)", "(It has to be given. You can't just have it.)"], _next.bind(i)))
		"pub": G.start_dialogue("The pub", [
			"(Singing. An old man lifts his cup to the window, and then he sees what he's lifting it to.)",
			"(In the corner a young man with one key is writing in a very new book. The man across from him isn't drinking. He's got a knife on the table, and he looks as if he'd like to be told it isn't his.)",
			"The young man: She'll be at the end house by midnight. They always go to all of them.", "(They're talking about somebody. You hope she gets something.)"], _next.bind(i))
		"last": G.start_dialogue("The last house", [
			"(It's a small one. The door isn't shut.)", "(There's a child at the table, by herself. She looks at you. She isn't frightened. She's got a plate of beans.)",
			"The child: Are you hungry?", "(She pushes the plate to the edge of the table. All the way to the edge.)", "(You put out your hand.)", "(Behind you, the snow creaks.)"], _his_turn)

func _his_turn() -> void:
	G.side_add("w7_hers")
	Loader.card = "The same night."
	Loader.goto_level("winter1507")

func _read(pid: String) -> void:
	var i := step
	step += 1
	match i:
		0: G.start_dialogue("Footprints", ["(Small. No shoes. She stood here a good while. Then she went away again.)"])
		1: G.start_dialogue("Footprints", ["(She wiped her feet. On the step. You can see where.)", "The mistress: (through the shutter) Is it gone?", "> What did she want?", "The mistress: How should I know? Nobody ASKED her."])
		2: G.start_dialogue("Footprints", ["(There's a dent in the snow on the sill, the size of a loaf. The steps stop well short of it.)"])
		3: G.start_dialogue("Footprints", ["(She looked in at you. She was standing just here. You had your back to the window.)", "The young man: (He's come up behind you. He's out of breath.) That's her. End house. There's a CHILD in there!"], func():
			if is_instance_valid(keeper): keeper.pos = at(270, 1400))

func _end() -> void:
	if step < 4:
		Hud.toast("Follow the footprints.")
		return
	G.start_choice("The last house", ["(She's got her back to you. She's putting out her hand. There's a plate.)", "The young man: NOW!"], ["Strike."], func(_i: int):
		G.side_add("w7_done")
		Audio.set_music("", -60.0)
		Audio.sfx("swing", 0.0, 0.7)
		await Hud.fade_to(1.0, 0.05)
		await get_tree().create_timer(1.1).timeout
		G.start_dialogue("", ["(A plate breaks.)", "The young man: First blow. Well, that's that. (A pen, scratching.) What do I put for the name?", "> I didn't ask."], func():
			Loader.card = "Sighișoara. The church."
			Loader.goto_level("hillchurch")))
