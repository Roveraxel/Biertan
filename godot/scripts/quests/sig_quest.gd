## "The Stolen Bacon", Sighișoara's opening job. Look: four clues around the Butchers' Tower. Use things: the
## butcher and his wife, the child who saw "little men", a crate, a lantern lit at the hearth, the lever in the
## guild sign. Fight: the cellar under the tower, where a spiriduș steals the hunter's hat and the spiriduși
## faint rather than die. Then the captain's apology, the food-for-work deal brokered with the guild, and Vlad
## Laurențiu's cart to Viscri. Progress is kept as flags in G.side, so it saves with the game.
class_name SigQuest
extends RefCounted

const CLUES := ["flour", "grating", "hook", "smoke"]
const CLUE_TITLE := {"flour": "Footprints", "grating": "Cellar grating", "hook": "Empty hook", "smoke": "Smoke"}
const CLUE_TEXT := {
	"flour": ["(Somebody spilled flour here and walked through it. Bare feet. Smaller than a child's.)", "(Going in, light. Coming out, the heels are deep. They were carrying.)"],
	"grating": ["(A grating down into the cellar. Cold air on your hand.)", "> There's another way in down there."],
	"hook": ["(An empty hook. The grease on it is still soft.)", "> Too high for a child. And the ladder's chained up."],
	"smoke": ["(The smoke from the vents runs down the wall and in under the tower.)", "> Something's open down there that shouldn't be."],
}

static func has(f: String) -> bool: return G.side_has(f)
static func mark(f: String) -> void: G.side_add(f)

static func clues_found() -> int:
	var n := 0
	for c in CLUES:
		if has("sig_c_" + c): n += 1
	return n

func _to(id: String, label: String) -> Array:
	return [G.level.spots[id], label] if G.level.spots.has(id) else []

func target() -> Array:
	if G.current in ["cellar", "cellar2", "cellar3"]:
		var s: Dictionary = G.level.spots
		if has("sig_cellar"): return [s["out"], "The way out"]
		return [s["boss"], "The bacon thieves"] if s.has("boss") else [s["down"], "Further down"]
	if G.current != "sighisoara": return []
	if not has("sig_notice"): return _to("notice", "Notice board")
	if not has("sig_job"): return _to("butcher", "Meister Thomas")
	if clues_found() < CLUES.size():
		var pl: Vector2 = G.player.pos
		var best := []; var bd := INF
		for c in CLUES:
			if not has("sig_c_" + c) and G.level.spots.has(c) and pl.distance_to(G.level.spots[c]) < bd:
				bd = pl.distance_to(G.level.spots[c]); best = [G.level.spots[c], "Butchers' Tower"]
		return best
	if not has("sig_wife"): return _to("butcherwife", "Frau Gertrud")
	if not has("sig_child"): return _to("child", "Mihai")
	if not has("sig_crate"): return _to("crate", "The crate")
	if not has("sig_flame"): return _to("hearth", "Gertrud's hearth")
	if not has("sig_lever"): return _to("sign", "Guild sign")
	if not has("sig_cellar"): return _to("cellar", "Cellar door")
	if not has("sig_deal"): return _to("butcher", "Meister Thomas")
	return _to("vlad", "Vlad's cart")

func objective() -> String:
	if not has("sig_notice"): return "Find work."
	if not has("sig_job"): return "Ask about the notice at the butchers' stall on the citadel square."
	if clues_found() < CLUES.size(): return "Look around the Butchers' Tower for signs of the thief (%d/%d clues)." % [clues_found(), CLUES.size()]
	if not has("sig_wife"): return "Ask the butcher's wife, Frau Gertrud, about it."
	if not has("sig_child"): return "Find little Mihai behind Frau Gertrud's kitchen."
	if not has("sig_open"): return "Get into the cellar under the Butchers' Tower."
	if not has("sig_cellar"): return "Get your hat back. Deal with the bacon thieves." if has("sig_hat_lost") else "Go down into the cellar."
	if not has("sig_deal"): return "Broker a deal for the spiriduși with Meister Thomas."
	return "Find Vlad Laurențiu's cart in the lower town and ride to Viscri."

func marker(id: String) -> bool:
	match id:
		"butcher": return (has("sig_notice") and not has("sig_job")) or (has("sig_cellar") and not has("sig_deal"))
		"butcherwife": return clues_found() == CLUES.size() and not has("sig_wife")
		"child": return has("sig_wife") and not has("sig_child")
		"captain": return not has("sig_cellar")
		"vlad": return has("sig_deal")
		"azorel": return not has("sig_azorel")
	return false

## Clues and tasks glint softly while there is still something to learn from them.
func pending(p: Prop) -> bool:
	if p.kind == "clue": return not has("sig_c_" + p.id)
	if p.kind != "task": return false
	match p.id:
		"notice": return not has("sig_notice")
		"crate": return has("sig_child") and not has("sig_crate")
		"hearth": return has("sig_crate") and not has("sig_flame")
		"sign": return has("sig_flame") and not has("sig_lever")
		"cellar": return has("sig_child") and not has("sig_cellar")
		"portrait": return not has("sig_portrait")
	return false

func talk(id: String) -> bool:
	match id:
		"azorel":
			G.start_dialogue("Azorel", ["(He has already seen the cart.)"] if has("sig_deal")
				else ["(He sniffs the guild-hall door, sneezes and sits down on your foot.)"], func(): mark("sig_azorel"))
		"butcher":
			var who := "Meister Thomas, guild master"
			if not has("sig_notice"): G.start_dialogue(who, ["Closed.", "> I'm looking for work.", "Then read the board. By the Clock Tower."])
			elif not has("sig_job"): _thomas_asks(who, ["You're here about the notice.", "You smell of sheep."], ["What's missing?", "Who have you asked?", "What does it pay?", "I'll take a look."])
			elif has("sig_cellar") and not has("sig_deal"):
				G.start_dialogue(who, [
					"Well?",
					"> Spiriduși. About twenty of them.",
					"In my cellar.",
					"> They were hungry.",
					"My grandmother used to put a bowl of milk by the hearth at night. I thought it was for the cat.",
					"> Leave food out for them. They'll haul your stock up from the market before dawn.",
					"For scraps?",
					"> For bacon.",
					"The ends. They get the ends.",
					"Twenty-five, as agreed. Count it if you like. If you want more work, Viscri is asking for someone. Trouble with dogs, I think. I didn't read it all.",
					"> Lorena's in Viscri.",
					"Who's Lorena?",
					"> How do I get there?",
					"Vlad Laurențiu, in the lower town. He has a cart. He talks.",
					"(Somebody pulls at your trousers. It is the captain. He gives you a bent tin button and waits until you put it in your pocket.)",
				], func():
					mark("sig_deal"); mark("token_tin_button")
					G.player.coins += 25
					Audio.sfx("coin", -4.0)
					Hud.toast("+25 coins.  Quest complete: The Stolen Bacon.  Token: a bent tin button"))
			elif clues_found() < CLUES.size(): G.start_dialogue(who, ["Still here? West wall. The tower that smells of smoke."])
			else: G.start_dialogue(who, ["Ask Gertrud. She knows everybody's business."])
		"butcherwife":
			if clues_found() == CLUES.size() and not has("sig_wife"):
				G.start_dialogue("Frau Gertrud", [
					"Wipe your feet.",
					"> There are footprints in your flour.",
					"Children. I chase them out of there every day.",
					"> Smaller than that.",
					"How much smaller?",
					"(You show her.)",
					"Mihai said something about little men. I gave him a sausage and sent him outside.",
					"He's by the woodpile. Don't shout at him, the watch already did.",
				], func(): mark("sig_wife"))
			else:
				G.start_dialogue("Frau Gertrud", ["Thomas hired you? Get paid first." if has("sig_job") else "Work? Ask Thomas. He's at the stall."])
		"child":
			if has("sig_wife") and not has("sig_child"):
				G.start_dialogue("Mihai", [
					"I already told them.",
					"> Tell me.",
					"Little men. With red caps. Four of them had a ham and one was just shouting.",
					"> Where did they go?",
					"Behind the big crate. There's a hole.",
					"You need a light. Frau Gertrud lets me light mine from her hearth. She doesn't know.",
					"And you have to pull the ox's tongue, on the sign, or the door won't open. I can't reach it.",
				], func():
					mark("sig_child")
					Hud.toast("Move the crate, light a lantern, pull the ox's tongue."))
			else:
				G.start_dialogue("Mihai", ["Can you get me one of the caps?"] if has("sig_wife") else ["(He looks at your knife and doesn't answer.)"])
		"captain":
			if not has("sig_cellar"):
				G.start_dialogue("Spiriduș-căpitan", [
					"(The captain opens one eye, sees you, and starts pushing the others into a line.)",
					"SORRY! SORRY! WE WERE HUNGRY!",
					"> How long have you been down here?",
					"Since nobody puts the bowls out.",
					"> My hat.",
					"(Nobody moves. Then the smallest one takes it off.)",
					"> I'll talk to the butcher.",
				], func():
					mark("sig_cellar"); mark("sig_hat_back")
					Hud.toast("Hat recovered. Go back to Meister Thomas."))
			else:
				G.start_dialogue("Spiriduș-căpitan", ["He gives us the ends. The ends are good." if has("sig_deal") else "Did you ask him? Ask him again."])
		"vlad":
			if not has("sig_deal"):
				G.start_dialogue("Vlad Laurențiu, merchant", ["Wheel's off. Come back later. Unless you know about wheels?", "> No.", "Nobody does. That's what's wrong with this town."])
			else:
				G.start_dialogue("Vlad Laurențiu, merchant", [
					"> I need to get to Viscri.",
					"I go past it. Get on. You can sit on the cloth. Not on the salt.",
					"> The dog comes too.",
					"That's a dog?",
					"(Azorel is already lying on the salt.)",
				], func():
					mark("sig_left")
					Loader.goto_level("viscri"))
		_: return false
	return true

## Thomas answers what the hunter asks, in any order; a question asked is gone from the list. The last one takes the job.
func _thomas_asks(who: String, lines: Array, left: Array) -> void:
	G.start_choice(who, lines, left, func(i: int):
		var q: String = left[i]
		var rest := left.duplicate(); rest.remove_at(i)
		var said := ["> " + q]
		match q:
			"What's missing?": said += ["Eleven hams. From the store under the Butchers' Tower. And the door is barred now, from the inside.", "> From the inside?", "That's what I said."]
			"Who have you asked?": said += ["The watch. They told me it's rats.", "> Rats don't bar doors.", "I pay those men."]
			"What does it pay?": said += ["Twenty-five.", "> Now?", "After."]
			_:
				G.start_dialogue(who, said + ["Start outside, by the tower. They get in somewhere.", "I'll walk down with you. Gertrud will want to know who you are."], func():
					mark("sig_job")
					if is_instance_valid(G.level) and G.level.has_method("butcher_to_tower"): G.level.butcher_to_tower()
					Hud.toast("New quest: The Stolen Bacon.  L: journal"))
				return
		_thomas_asks(who, said, rest))

func use(p: Prop) -> void:
	if p.kind == "clue":
		var first := not has("sig_c_" + p.id)
		mark("sig_c_" + p.id)
		G.start_dialogue(CLUE_TITLE.get(p.id, p.id), CLUE_TEXT.get(p.id, ["..."]), func():
			if first: Hud.toast("Clue %d/%d" % [clues_found(), CLUES.size()] + (". Ask the butcher's wife." if clues_found() == CLUES.size() else "")))
		return
	match p.id:
		"notice":
			G.start_dialogue("Notice board", [
				"WANTED: a man who is not afraid of cellars. Good pay. Ask at the butchers' stall on the square.",
				"(Under it, in another hand: ask him what he means by good.)",
			], func(): mark("sig_notice"))
		"crate":
			if not has("sig_child"): G.start_dialogue("Crate", ["(A crate of salt, pushed up against the tower.)"])
			elif not has("sig_crate"):
				mark("sig_crate")
				Audio.sfx("blip", -4.0, 0.6)
				G.start_dialogue("Crate", ["(You push it aside. There is a hole in the wall, about as high as your knee. The edge is greasy.)"])
		"hearth":
			if not has("sig_crate"): G.start_dialogue("Hearth", ["(Gertrud's hearth. She keeps it going all day.)"])
			elif not has("sig_flame"):
				mark("sig_flame")
				G.player.torch = true
				Audio.sfx("blip", -4.0, 1.2)
				G.start_dialogue("Hearth", ["(You light the lantern.)"])
		"sign":
			if not has("sig_flame"): G.start_dialogue("Guild sign", ["(The butchers' guild of Schäßburg. An ox with its tongue out.)"])
			elif not has("sig_lever"):
				mark("sig_lever")
				Audio.sfx("bell", -16.0, 0.6)
				G.start_dialogue("Guild sign", ["(You pull the tongue. Something heavy drops inside the wall, and the cellar door opens.)"], func(): mark("sig_open"))
		"stash":
			mark("sig_stash")
			G.player.potions += 1
			G.player.coins += 8
			G.level.remove_prop(p)
			G.start_dialogue("Stolen goods", ["(Buttons, thimbles, a key, a few coins. Under them a bottle of tincture, still sealed.)"],
				func(): Hud.toast("+1 tincture, +8 coins"))
		"cellar":
			if not has("sig_child"): G.start_dialogue("Cellar door", ["(Barred from the inside.)"])
			elif not has("sig_crate"): G.start_dialogue("Cellar door", ["(Barred. Mihai said they use a hole behind the crate.)"])
			elif not has("sig_flame"): G.start_dialogue("Cellar door", ["> Can't see a thing. I need a light."])
			elif not has("sig_open"): G.start_dialogue("Cellar door", ["(Still barred. Mihai said to pull the ox's tongue.)"])
			elif has("sig_cellar"): G.start_dialogue("Cellar", ["(Somebody is snoring down there.)"])
			else: Loader.goto_level("cellar")
		"portrait":
			mark("sig_portrait")
			G.start_dialogue("Casa Vlad Dracul", [
				"(They say Vlad Dracul lived here. There is a portrait in the hall.)",
				"(Somebody has scratched the face out with a knife. The shavings are still on the floor.)",
			])
		"watch_keys":
			if not has("sig_keys"):
				mark("sig_keys")
				G.player.coins += 12
				G.player.potions += 1
				Audio.sfx("coin", -4.0)
				G.level.remove_prop(p)
				G.start_dialogue("Watchman's chest", [
					"(The watchman's spare keys.)",
					"(Twelve coins and a tincture. The watch has done nothing to earn either.)",
				])
		"clock_crow":
			if not has("sig_crow"):
				mark("sig_crow")
				G.player.coins += 15
				Audio.sfx("crow", -4.0)
				G.level.remove_prop(p)
				if G.level.has_method("crow_flies"): G.level.crow_flies()
				G.start_dialogue("Clock Tower crow", [
					"(You clap your hands. The crow drops what it was holding and leaves.)",
					"(Fifteen coins. It had been saving.)",
				])
