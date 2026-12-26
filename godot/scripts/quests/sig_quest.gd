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
			if has("sig_deal"): G.start_dialogue("Azorel", ["(He has already seen the cart.)"], func(): mark("sig_azorel"))
			else:
				mark("sig_azorel")
				Talk.open(id, "Azorel", ["(He sniffs the guild-hall door, sneezes and sits down on your foot.)"], func() -> Array: return [
					["off", "Get off.", ["(He leans.)"]],
					["hungry", "Hungry?", ["(He gets off your foot.)"]]])
		"butcher": _thomas()
		"butcherwife": _gertrud()
		"child": _mihai()
		"captain": _captain()
		"vlad": _vlad()
		"folk_1": _lukas()
		"folk_2": Talk.open(id, "Katharina", ["Eggs? Two for a coin."], func() -> Array: return [
			["eggs", "Two eggs.", ["Here. They're from today. Yesterday, that one."], {"do": func():
				if Events.pay(1, "You need a coin."):
					G.player.hp = minf(G.player.max_hp, G.player.hp + 15.0)
					Hud.toast("Two eggs.  +15 health")}],
			["who", "Do you know everybody here?", ["Most of them. I know who keeps hens and doesn't say."]],
			["thomas", "What about Meister Thomas?", ["He pays. He counts the eggs first."]],
			["gertrud", "And Gertrud?", ["Takes ten a day. For two people.", "> She feeds the children.", "I know what she does. I put in twelve."]]])
		"folk_4" when has("ion_home"):
			mark("ion_thanked")
			G.start_dialogue("Rozalia", ["(She isn't at the gate. There's a green hat on the post, drying.)", "(Then the shutter opens.) He's asleep. He's eaten nine eggs. Come here.", "(She takes your face in both hands and looks at it, and lets go, and shuts the shutter.)"])
		"folk_4": Talk.open(id, "Rozalia", ["Are you coming from the square?"], func() -> Array: return [
			["wait", "Are you waiting for someone?", ["My son. He went to Biertan with a load of tiles.", "> When?", "He should have been back on Sunday."]],
			] + ([["son", "What's his name?", ["Ionuț. He has a green hat. If you see it, tell him his mother is standing at the gate like an idiot."]]] if Talk.asked("folk_4", "wait") else []) + [
			["house", "Who lives in the house with the dragon?", ["Nobody."]],
			] + ([["light", "Nobody at all?", ["There was a light in it last night. I didn't go and look. You go and look."]]] if Talk.asked("folk_4", "house") else []))
		_: return false
	return true

## What Thomas owes: haggled up, partly paid in front, or shared with the spiriduși.
static func pay_due() -> int:
	return (30 if has("sig_thirty") else 25) - (10 if has("sig_front") else 0) - (5 if has("sig_middle") else 0)

func _thomas() -> void:
	var who := "Meister Thomas, guild master"
	if not has("sig_notice"):
		G.start_dialogue(who, ["Closed.", "> I'm looking for work.", "Then read the board. By the Clock Tower."])
	elif not has("sig_job"):
		Talk.open("butcher", who, ["You're here about the notice.", "You smell of sheep."] if not Talk.asked("butcher", "missing") else ["Well? Are you doing it?"], func() -> Array:
			var t: Array = [
				["missing", "What's missing?", ["Eleven hams. From the store under the Butchers' Tower. And the door is barred now, from the inside.", "> From the inside?", "That's what I said."]],
				["asked", "Who have you asked?", ["The watch. They told me it's rats.", "> Rats don't bar doors.", "I pay those men."]],
				["pay", "What does it pay?", ["Twenty-five.", "> Now?", "After."]]]
			if Talk.asked("butcher", "pay") and not has("sig_front") and not has("sig_thirty"):
				t.append(["thirty", "Thirty.", ["Twenty-five.", "> Then ask the watch again.", "...Thirty. And you don't touch the sausages."], {"do": func(): mark("sig_thirty")}])
				t.append(["front", "Ten now, the rest after.", ["What for?", "> A lantern. And something to eat.", "Ten. If you run, I know what you look like."], {"do": func():
					mark("sig_front"); G.player.coins += 10; Audio.sfx("coin", -4.0); Hud.toast("+10 coins")}])
			t.append(["sheep", "I was with the sheep all summer.", ["I didn't ask."]])
			t.append(["yes", "I'll take a look.", ["Start outside, by the tower. They get in somewhere.", "I'll walk down with you. Gertrud will want to know who you are."], {"end": true, "do": func():
				mark("sig_job")
				if is_instance_valid(G.level) and G.level.has_method("butcher_to_tower"): G.level.butcher_to_tower()
				Hud.toast("New quest: The Stolen Bacon.  L: journal")}])
			return t)
	elif has("sig_cellar") and not has("sig_deal"):
		Talk.open("butcher", who, ["Well?"], func() -> Array:
			var t: Array = []
			if not Talk.asked("butcher", "them"):
				t.append(["rats", "Rats.", ["Rats.", "> Big ones.", "I'm not paying for rats."]])
				t.append(["them", "Spiriduși. About twenty of them.", ["In my cellar.", "> They were hungry.", "My grandmother used to put a bowl of milk by the hearth at night. I thought it was for the cat."]])
				return t
			if not Talk.asked("butcher", "work"):
				t.append(["gone", "I could throw them out.", ["Could you?", "> No."]])
				t.append(["work", "Feed them. They'll haul your stock up from the market at night.", ["For scraps?", "> For bacon.", "The ends. They get the ends."]])
				return t
			if not has("sig_middle"):
				t.append(["middle", "Take five off my pay and give them proper bacon.", ["You want to buy them bacon.", "> Five coins' worth.", "...It's your money."], {"do": func(): mark("sig_middle")}])
			t.append(["done", "Then we're done.", _pay_lines(), {"end": true, "do": _paid}])
			return t)
	elif has("sig_deal"):
		Talk.open("butcher", who, ["I have customers."], func() -> Array: return [
			["how", "How are they doing?", ["The barrels are upstairs every morning. Stacked by size. I never asked for that."]],
			["milk", "Did you put the milk out?", ["No.", "(There is a bowl behind the counter.)"]]])
	elif clues_found() < CLUES.size():
		Talk.open("butcher", who, ["Still here?"], func() -> Array: return [
			["where", "Where do I start?", ["The yard. The tower that smells of smoke. Look at the ground, look at the hooks."], {"keep": true, "end": true}],
			["key", "Don't you have a key?", ["It's a bar, not a lock. What would I do with a key?"]]])
	else: G.start_dialogue(who, ["Ask Gertrud. She knows everybody's business."])

func _pay_lines() -> Array:
	var n: String = {30: "Thirty", 25: "Twenty-five", 20: "Twenty", 15: "Fifteen", 10: "Ten"}.get(pay_due(), str(pay_due()))
	return ["%s. Count it if you like." % n, "If you want more work, Viscri is asking for someone. Trouble with dogs, I think. I didn't read it all.",
		"> Lorena's in Viscri.", "Who's Lorena?", "> How do I get there?", "Vlad Laurențiu, in the lower town. He has a cart. He talks.",
		"(Somebody pulls at your trousers. It is the captain. He gives you a bent tin button and waits until you put it in your pocket.)"] + (
		["(Then he gives you a small bottle as well, and pats your knee.)"] if has("sig_middle") else [])

func _paid() -> void:
	var n := pay_due()
	mark("sig_deal"); mark("token_tin_button")
	G.player.coins += n
	if has("sig_middle"): G.player.potions += 1
	Audio.sfx("coin", -4.0)
	Hud.toast("+%d coins%s.  Quest complete: The Stolen Bacon.  Token: a bent tin button" % [n, ", +1 tincture" if has("sig_middle") else ""])

func _gertrud() -> void:
	var open := clues_found() == CLUES.size() and not has("sig_wife")
	Talk.open("butcherwife", "Frau Gertrud", ["Wipe your feet."], func() -> Array:
		var t: Array = []
		if open and not has("sig_wife"):
			t.append(["flour", "There are footprints in your flour.", ["Children. I chase them out of there every day.", "> Smaller than that.", "How much smaller?", "(You show her.)",
				"Mihai said something about little men. I gave him a sausage and sent him outside.", "He's by the woodpile. Don't shout at him, the watch already did."], {"do": func(): mark("sig_wife")}])
		if has("sig_job") and not has("sig_deal"):
			t.append(["paid", "Thomas hired me.", ["Get paid first."]])
			t.append(["night", "Did you hear anything at night?", ["Thomas. He snores."]])
		if not has("sig_job"): t.append(["work", "I'm looking for work.", ["Ask Thomas. He's at the stall."]])
		if has("sig_deal"): t.append(["friends", "They won't take any more hams.", ["They were in here this morning. One of them wiped his feet."]])
		t.append(["house", "Do you know the house with the dragon?", ["I used to scrub the stairs there. I stopped.", "> Why?", "You scrub them, and in the morning there's mud on them again. Only going up."]])
		t.append(["lorena", "Has a woman called Lorena been through?", ["Her? She sat right there. Ate two bowls and told me my chimney was crooked.", "> Is it?", "It is now that I look at it."]])
		return t)

func _mihai() -> void:
	if not has("sig_wife"):
		G.start_dialogue("Mihai", ["(He looks at your knife and doesn't answer.)"])
		return
	if has("sig_child"):
		Talk.open("child", "Mihai", ["Did you see them?"] if has("sig_cellar") else ["Are you going now?"], func() -> Array:
			var t: Array = []
			if has("sig_cellar"): t.append(["saw", "You were right.", ["I know.", "> I'll tell the watch.", "Tell them loud."]])
			else: t.append(["how", "How do I get in again?", ["The crate. Then a light. Then the ox's tongue."], {"keep": true, "end": true}])
			t.append(["cap", "What do you want a red cap for?", ["To have one."]])
			if not has("sig_crow"): t.append(["crow", "Seen anything else?", ["The crow at the Clock Tower has money. It sits on it."]])
			return t)
		return
	Talk.open("child", "Mihai", ["I already told them."], func() -> Array:
		var t: Array = [["tell", "Tell me.", ["Little men. With red caps. Four of them had a ham and one was just shouting.", "> Where did they go?", "Behind the big crate. There's a hole.",
			"You need a light. Frau Gertrud lets me light mine from her hearth. She doesn't know.", "And you have to pull the ox's tongue, on the sign, or the door won't open. I can't reach it."], {"do": func():
				mark("sig_child"); Hud.toast("Move the crate, light a lantern, pull the ox's tongue.")}]]
		if not Talk.asked("child", "tell"):
			t.append(["true", "I believe you.", ["You don't know what it is yet."]])
			t.append(["lie", "The watch says you made it up.", ["The watch was asleep. I put a leaf on him."]])
		return t)

func _captain() -> void:
	var who := "Spiriduș-căpitan"
	if has("sig_cellar"):
		if has("sig_deal"): G.start_dialogue(who, ["We got the middle! THE MIDDLE!" if has("sig_middle") else "He gives us the ends. The ends are good."])
		else: G.start_dialogue(who, ["We carried a barrel. For practice." if has("sig_stern") else "Did you ask him? Ask him again."])
		return
	var met := Talk.asked("captain", "long") or Talk.asked("captain", "bacon") or Talk.asked("captain", "shout")
	Talk.open("captain", who, ["Sorry."] if met else ["(The captain opens one eye, sees you, and starts pushing the others into a line.)", "SORRY! SORRY! WE WERE HUNGRY!"], func() -> Array:
		var hat := ["(Nobody moves. Then the smallest one takes your hat off his head and holds it up.)"]
		return [
			["long", "How long have you been down here?", ["Since nobody puts the bowls out."]],
			["bacon", "Eleven hams?", ["Nine.", "(Somebody in the line coughs.)", "Eleven."]],
			["shout", "Why do you shout?", ["I'M THE CAPTAIN."]],
			["help", "My hat. Then I'll talk to the butcher.", hat, {"end": true, "do": _hat_back}],
			["stern", "My hat. And from now on you work for it.", hat + ["Work how?", "> Barrels. Up from the market, at night.", "(The captain looks at his arms.)"], {"end": true, "do": func(): mark("sig_stern"); _hat_back()}]])

func _hat_back() -> void:
	mark("sig_cellar"); mark("sig_hat_back")
	Hud.toast("Hat recovered. Go back to Meister Thomas.")

func _vlad() -> void:
	var who := "Vlad Laurențiu, merchant"
	Talk.open("vlad", who, ["There he is! Get on, get on." if has("sig_deal") else "Wheel's off. Unless you know about wheels?"], func() -> Array:
		var t: Array = []
		if has("sig_deal"):
			t.append(["ride", "I need to get to Viscri.", ["I go past it. You can sit on the cloth. Not on the salt.", "> The dog comes too.", "That's a dog?", "(Azorel is already lying on the salt.)"],
				{"end": true, "keep": true, "do": func(): mark("sig_left"); Loader.goto_level("viscri")}])
		else: t.append(["wheel", "No.", ["Nobody does. That's what's wrong with this town."]])
		t.append(["sell", "What do you sell?", ["Cloth, salt, needles. Mostly needles. Everybody loses needles.", "> Do you make a living?", "Ask me in spring."]])
		t.append(["road", "How's the road?", ["Up to Viscri it's fine. After that I sing.", "> Why?", "So whatever it is hears me coming."]])
		t.append(["wife", "Do you travel alone?", ["Magda's joining me further on. If she asks, I was here the whole time.", "> You were.", "Exactly like that."]])
		return t)

func _lukas() -> void:
	Talk.open("folk_1", "Lukas, night watch", ["I'm off duty."], func() -> Array:
		var t: Array = []
		if has("sig_job") and not has("sig_deal"):
			t.append(["rats", "You told Thomas it was rats.", ["It could be rats.", "> Did you go down there?", "It's dark down there."]])
		if Talk.asked("child", "lie"): t.append(["leaf", "The boy put a leaf on you.", ["(He takes off his cap. There is a leaf in it.)", "...When?"]])
		t.append(["night", "Quiet nights?", ["Quiet. Light in the Dracul house, now and then.", "> Did you go in?", "I've got the walls to do."]])
		if has("sig_keys") and not has("sig_keys_told"):
			t.append(["chest", "Is that your chest by the wall?", ["It is. Somebody took twelve coins out of it. If I find him I'll break his fingers.", "> Terrible."]])
			if G.player.coins >= 12: t.append(["honest", "I took twelve coins from your chest. Here.", ["(He counts them twice.)", "Nobody's ever done that.", "Take some of this. It's from the gate. The old men throw it at things that knock at night. I never asked what knocks."], {"do": func():
				mark("sig_keys_told")
				G.player.coins -= 12
				G.player.salt_unlocked = true
				G.player.salt += 6
				Hud.toast("-12 coins.  Six pinches of salt.  R to throw")}])
		return t)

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
