## A conversation the player steers. The topics are asked for again after every answer, so what somebody says or what
## the hunter does can open and close questions. A topic already asked is gone for good (flag tk_<npc>_<id>).
## Topic: [id, what the hunter says, [answer lines], options]. Options: "do" a Callable, "end" true closes the talk,
## "keep" true may be asked again (give it "end" too), "quiet" true does not repeat the hunter's line.
class_name Talk
extends RefCounted

const LEAVE := "(Leave)"
const MAX := 7

static func asked(npc: String, id: String) -> bool: return G.side_has("tk_%s_%s" % [npc, id])

static func open(npc: String, who: String, greet: Array, topics: Callable) -> void:
	var list: Array = []
	for t: Array in topics.call():
		if not asked(npc, t[0]) and list.size() < MAX: list.append(t)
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
