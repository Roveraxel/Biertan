## Copșa Mare (Großkopisch), over the hill from Biertan, one valley short of the end of the road. All the dogs of Biertan
## have moved here, and with them the man who used to ring its bell. Nobody will say why. The dogs have each carried
## something away; Azorel does the asking. At dusk people come over the hill to fetch the old man back.
## Built in Blender (tools/blender/town/copsa.py).
extends ModelledVillage

const DOGS := [   # id, coat, where, what he has, what it is
	["dogboot", "dog_brown", Vector2(1660, 1240), "cm_boot"], ["dogbell", "dog_grey", Vector2(1010, 930), "cm_clapper"], ["dogbag", "dog_ginger", Vector2(1880, 1010), "cm_bag"]]
const IDLE := [["dog_white", Vector2(560, 1010)], ["dog_brown", Vector2(700, 1060)], ["dog_grey", Vector2(1330, 1050)], ["dog_ginger", Vector2(1200, 760)], ["dog_white", Vector2(1100, 700)], ["dog_brown", Vector2(1470, 1040)], ["dog_grey", Vector2(2280, 1000)]]

var pack: Array[Prop] = []
var thralls: Array[Enemy] = []
var fight := false
var bite_t := 0.0
var bark_t := 3.0

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)
static func found() -> int:
	var n := 0
	for d in DOGS:
		if has(d[3]): n += 1
	return n

func ambient() -> Color: return Color(0.44, 0.40, 0.56) if fight or has("cm_dusk") and not has("cm_done") else Color(0.97, 0.93, 0.88)

func build() -> void:
	title = "COPȘA MARE"
	subtitle = "Großkopisch · The Dogs of Biertan"
	arrive_flag = "cm_arrive"
	quest = self
	rng = NetRandom.new(1519)
	by_hour = true; pace = 1.15
	cam_size = 860.0 * Fx.S
	lay("copsa")
	ground = Color("4a5a34")
	spawn = at(120, 1012)
	add_prop("npc", "toma", "The old man at the gate", at(1200, 700), "E   Sit down with him", Color("4a443a"))
	add_prop("npc", "cmwidow", "The widow", at(1540, 985), "E   Speak with the widow", Color("5a3a3a"))
	add_prop("npc", "cmfam", "A man with his bed on his back", at(780, 1010), "E   Speak with him", Color("5a4a3a"))
	add_prop("npc", "cmgirl", "A girl", at(1290, 1010), "E   Speak with the girl")
	add_prop("troita", "troita", "Troiță", at(560, 1060), "E   Pray at the troiță")
	add_prop("clue", "bowls", "Bowls", at(1660, 1000), "E   Look at the bowls")
	add_prop("task", "road", "The road to Biertan", at(2520, 985), "E   Take the road to Biertan")
	add_trigger(area(2556, 820, 2576, 1140), func(): use(prop_by_id("road")))
	for d in DOGS: _dog(d[0], d[1], d[2], "A dog with something in his mouth" if not has(d[3]) else "A dog", "E   Azorel, ask him")
	for i in IDLE.size(): _dog("dog%d" % i, IDLE[i][0], IDLE[i][1], "A dog of Biertan", "E   ...")
	if has("cm_dusk") and not has("cm_done"): _begin_fight.call_deferred()

func _dog(id: String, coat: String, where: Vector2, shown: String, prompt: String) -> void:
	var p := add_prop("npc", id, shown, free_spot(at(where.x, where.y)), prompt)
	if p.fig: p.fig.height = 1.05; p.fig.set_figure(coat)
	p.facing = Vector2.from_angle(rng.f() * TAU)
	pack.append(p)

# ------------------------------------------------------------------ the job

func arrive() -> void:
	if has("cm_arrive"): return
	mark("cm_arrive")
	G.start_dialogue("Copșa Mare", ["(Dogs. On the wall, on the well, on the roof of the pig-house. Thirty, or forty.)", "(They've all stopped what they were doing. They aren't looking at you.)", "(Azorel sits up very straight.)"],
		func(): Hud.toast("New quest: The Dogs of Biertan.  Find out why they left."))

func objective() -> String:
	if fight: return "They have come for the old man. The dogs are with you."
	if has("cm_done"): return "The road over the hill goes down to Biertan."
	if not has("cm_sausage"): return "The dogs of Biertan are all here. Ask somebody why."
	if found() < 3: return "Three of the dogs have carried something off. Azorel can ask. (%d/3)" % found()
	return "Show the old man at the church gate what the dogs had."

func target() -> Array:
	if fight or not built: return []
	if has("cm_done"): return [at(2520, 985), "The road to Biertan"]
	if not has("cm_sausage"): return [at(1540, 985), "The widow"]
	for d in DOGS:
		if not has(d[3]): return [at(d[2].x, d[2].y), "A dog with something in his mouth"]
	var old := prop_by_id("toma")
	return [old.pos, "The old man at the gate"] if old else []

func marker(npc: String) -> bool:
	match npc:
		"cmwidow": return has("cm_arrive") and not has("cm_sausage")
		"toma": return found() == 3 and not has("cm_dusk")
	for d in DOGS:
		if npc == d[0]: return has("cm_sausage") and not has(d[3])
	return false

func pending(p: Prop) -> bool: return p.id == "road" and has("cm_done")

func talk(npc: String) -> bool:
	match npc:
		"toma": _toma()
		"cmwidow": _widow()
		"cmfam": G.start_dialogue("A man with his bed on his back", ["We're not from Biertan.", "> I didn't ask.", "Good. Because we're not. (His little boy says \"Yes we ARE\". He's told to look at the nice dogs.)"] if not has("cm_done") else ["We ARE from Biertan. (He puts the bed down. He's been wanting to for a week.) Nice town. Lovely people. You wake up and there's one less."])
		"cmgirl": G.start_dialogue("A girl", ["I've got nine. (Dogs. She's lying on some of them.)", "They came over the hill in one night, all in a line. The big one was carrying the little one.", "They don't bark. Only when the wind's from over there."])
		"dogboot": _ask(0, ["(They smell each other for a while. It's a long story, evidently.)", "(It's a boot. A left one. It's a very good boot, and it's been bitten in the calf by somebody who meant it.)", "> Whose is that?", "(The dog spits.)"], "A very good left boot, bitten.")
		"dogbell": _ask(1, ["(He's lying on it. He won't get up for you. He gets up for Azorel.)", "(It's iron, as long as your arm, and it's got a loop at one end. He's carried that over a hill.)", "> That's off a bell."], "The clapper of a bell.")
		"dogbag": _ask(2, ["(He hasn't got it in his mouth. He's sitting beside it, as far away as he can and still be guarding it.)", "(A little linen bag. Earth. Azorel's hair is standing up all the way down his back.)", "> I know. We've met them."], "A bag of grave earth. Nobody here will touch it.")
		_:
			if npc.begins_with("dog"): G.start_dialogue("A dog of Biertan", [["(He looks at you, then at Azorel, then at you. He seems to think Azorel could have done better.)"], ["(She's got a collar with a name on it. Somebody was fond of her.)"], ["(He's asleep with one ear up. The ear follows you.)"], ["(He turns round three times and lies down with his back to the hill.)"]][int(npc.substr(3)) % 4])
			else: return false
	return true

func _widow() -> void:
	if has("cm_sausage"):
		G.start_dialogue("The widow", ["There's no more sausage. There's no more of ANYTHING. (She's putting out another bowl.)"])
		return
	Talk.open("cmwidow", "The widow", ["Are you coming from there or going there?", "> Going.", "Hm. (She looks at Azorel.) He's not."], func() -> Array: return [
		["dogs", "Why did they leave?", ["Dogs don't leave. You can hit a dog and he won't leave. (She's quite angry about it.)", "Every dog in Biertan walked out in one night, fifteen years back, and there's never been one there since. Ask them why, not me."]],
		["old", "Who's the old man at the church?", ["Toma. He came with them. He used to ring over there. He doesn't talk to people. He says he's tried it."]],
		["mouth", "Some of them have things in their mouths.", ["They brought them. They won't give them up. I've tried. I've been a widow eleven years and I was never growled at like that.",
			"Here. (She gives you a ring of sausage, all of it.) Not for you. And don't you ask them. Let HIM ask."], {"end": true, "do": func(): mark("cm_sausage"); Audio.sfx("coin", -4.0); Hud.toast("A ring of sausage. Let Azorel do the talking.")}]])

func _ask(i: int, lines: Array, said: String) -> void:
	var d: Array = DOGS[i]
	if has(d[3]): G.start_dialogue("A dog", ["(He's got sausage. He's got nothing further to say.)"])
	elif not has("cm_sausage"): G.start_dialogue("A dog with something in his mouth", ["(He growls round the edges of it. He isn't cross with you. He's on duty.)"])
	else: G.start_dialogue("Azorel", lines, func(): mark(d[3]); Audio.sfx("coin", -4.0); Hud.toast(said + "  (%d/3)" % found()))

func _toma() -> void:
	if has("cm_done"):
		G.start_dialogue("Toma", ["(He's oiling the clapper. He's got his good coat on.)", "Go on. I walk slower than you. I'll be along."])
		return
	if found() < 3:
		G.start_dialogue("The old man at the gate", [["(You sit down. He doesn't look round. Azorel puts his head on the old man's foot. The old man lets him.)", "(That seems to be the conversation.)"], ["(You sit down.)", "He's got a good head, your dog.", "(That's all. But it's a start.)"]][1 if found() > 0 else 0])
		return
	G.start_dialogue("Toma", [
		"(You put the three things down on the step. The dogs have all come to look.)", "(He picks up the clapper. He holds it for a long time, the way you'd hold somebody's hand.)",
		"I rang that bell for thirty-one years. Then we got a new Keeper. First thing he says, his lordship sleeps badly. No more bell. He took her tongue out with a pair of tongs.",
		"> His lordship ordered it?", "The Keeper SAID his lordship ordered it. (He turns the boot over with his stick.) They all left that night. This one took a piece of him along.",
		"It isn't the lord they bark at, you know. I've seen them with the lord. He used to scratch their ears.", "(You think about that. Not enough.)", "> He gets into people's heads.", "Does he. (He looks at you for some time.) Dogs haven't got much in theirs. It makes them hard to lie to.",
		"Don't be in the church after midnight. If you are, listen for me.", "(All the dogs stand up at once.)"], func():
			mark("cm_dusk")
			_begin_fight())

func use(p: Prop) -> void:
	if p == null: return
	match p.id:
		"bowls": G.start_dialogue("Bowls", ["(Forty-one of them, and a christening font.)"])
		"road":
			if fight: Hud.toast("Not now.")
			elif not has("cm_done"): G.start_dialogue("The road", ["(Azorel sits down in the middle of it. Then all the others come and sit down behind him.)", "> All right. I'll ask."], func(): G.player.pos = free_spot(at(2440, 985)))
			else: Loader.goto_level("biertanfort")

# ------------------------------------------------------------------ they come over the hill

func _begin_fight() -> void:
	if fight: return
	fight = true
	WorldBuilder.apply_darkness(self)
	Audio.set_music("music_vlad", -8.0)
	Hud.banner("THEY WANT HIM BACK", "People of Biertan, fast asleep, with spades. Don't kill them. They'll have work tomorrow.")
	G.player.pos = free_spot(at(1160, 760))
	for i in 6:
		var e := spawn_enemy("thrall", free_spot(at(760 + i * 160, 1000)))
		e.state = "chase"; e.aggro = 4000.0
		thralls.append(e)
		e.died.connect(func(_e): _thrall_down())

func _thrall_down() -> void:
	for e in thralls:
		if is_instance_valid(e) and e.hp > 0.0 and not e.fainted: return
	if not fight: return
	fight = false
	mark("cm_done")
	WorldBuilder.apply_darkness(self)
	Audio.set_music("music_hub", -9.0)
	G.start_dialogue("Toma", [
		"(They sit up one after the other in the grass, and look at their spades, and are terribly embarrassed. A dog is sitting on the schoolmaster.)",
		"The schoolmaster: Is it Tuesday?", "Toma: They'll be all right. They always are. That's what's wrong with it.",
		"(He's got the clapper under his arm. He's standing up. It turns out he's quite tall.)", "Toma: I've sat here fifteen years with my back to that hill.", "> You don't have to come.", "Toma: I know that. They told me. (He means the dogs.)"], func():
			G.player.coins += 25; G.player.potions += 1
			Audio.sfx("coin", -4.0)
			Hud.toast("Quest complete: The Dogs of Biertan.  Toma will come after you, with the tongue of the bell."))

func _process(dt: float) -> void:
	super(dt)
	if G.state != G.State.PLAY: return
	bark_t -= dt
	if bark_t <= 0.0:
		bark_t = 1.0 if fight else 9.0
		var p: Prop = pack[int(rng.f() * pack.size()) % pack.size()]
		if is_instance_valid(p): Fx.text(p.pos, "WOOF!" if fight else ["hff.", "(yawns)", "(scratches)"][int(rng.f() * 3.0) % 3], Fx.AMBER, 50.0)
		if fight: Audio.sfx("bark", -10.0, 0.8 + rng.f() * 0.5)
	if not fight: return
	bite_t -= dt
	var live := thralls.filter(func(e): return is_instance_valid(e) and e.hp > 0.0 and not e.fainted)
	if live.is_empty(): return
	for i in pack.size():   # every dog has picked somebody
		if is_instance_valid(pack[i]):
			var e: Enemy = live[i % live.size()]
			pack[i].steer_to(e.pos + Vector2.from_angle(i * 1.1) * 40.0, 260.0, dt, 30.0)
			if bite_t <= 0.0 and pack[i].pos.distance_to(e.pos) < 95.0: e.hurt(3.0, (e.pos - pack[i].pos).normalized())
	if bite_t <= 0.0: bite_t = 1.0
