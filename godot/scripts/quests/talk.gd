## A conversation the player steers. The topics are asked for again after every answer, so what somebody says or what
## the hunter does can open and close questions. A topic already asked is gone for good (flag tk_<npc>_<id>).
## Topic: [id, what the hunter says, [answer lines], options]. Options: "do" a Callable, "end" true closes the talk,
## "keep" true may be asked again (give it "end" too), "quiet" true does not repeat the hunter's line.
class_name Talk
extends RefCounted

const LEAVE := "(Leave)"
const MAX := 7

## Rozalia's boy, along the whole road: the same question to one or two people in every village, and what they saw.
## He set off happy. At the inn at Cloașterf a man with keys came for him. The hunter believes that man cannot help it.
const BOY := {
	"floarea": ["He sewed? No. I sewed. His hat had come apart. (She looks at her hands.) That was before.", "He was whistling. Somebody had promised him a roof in Biertan. A whole one."],
	"ilinca": ["Him and another one. They sat there. The other one paid.", "> What was wrong with that?", "He paid for everything. He paid for the water. I didn't like it."],
	"radu": ["No. But I've got his donkey. Came up the road by itself on Tuesday, with the baskets on.", "There's a list in one of them. Tiles. It starts off in a very nice hand."],
	"gheorghe": ["No.", "> You answered quickly.", "I'm a quick man. (He's gone to look at a tree. It's a perfectly ordinary tree.)"],
	"denisa": ["Two of them. The boy was the colour of cheese. I said, leave him here a week. The other one said they were expected.", "> Gheorghe says he saw nobody.", "Gheorghe's got a new axe. Ask him where he got the money. No, don't. He cries."],
	"petru": ["I saw a lantern. Three nights back. One in front with the lantern, and one behind.", "> Did you call out?", "I'm a farmer. If it's got a lantern it's somebody else's."],
	"petrea": ["He went down that road. At night. He had his hands like this. (She puts her wrists together.)", "He said good evening to me. The other one said there was nobody there."]}

static func asked(npc: String, id: String) -> bool: return G.side_has("tk_%s_%s" % [npc, id])

static func open(npc: String, who: String, greet: Array, topics: Callable) -> void:
	var list: Array = []
	for t: Array in topics.call():
		if not asked(npc, t[0]) and list.size() < MAX: list.append(t)
	if BOY.has(npc) and G.side_has("vis_done") and not G.side_has("ion_free") and not asked(npc, "boy") and list.size() < MAX:
		list.append(["boy", "Have you seen a lad in a green hat?", BOY[npc]])
	if list.is_empty():
		G.start_dialogue(who, greet)
		return
	var names: Array = []
	for t: Array in list: names.append(t[1])
	names.append(LEAVE)
	G.start_choice(who, greet, names, func(i: int):
		if i >= list.size(): return
		var t: Array = list[i]
		var o: Dictionary = t[3] if t.size() > 3 else {}
		if not o.get("keep", false): G.side_add("tk_%s_%s" % [npc, t[0]])
		var said: Array = ([] if o.get("quiet", false) else ["> " + t[1]]) + t[2]
		var act: Callable = o.get("do", Callable())
		if o.get("end", false): G.start_dialogue(who, said, act)
		else:
			if act.is_valid(): act.call()
			open(npc, who, said, topics))
