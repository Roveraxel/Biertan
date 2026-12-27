## The old road between two villages: one stretch of beech wood, a troiță under a lime, a hollow off to the side.
## Every time he walks it somebody else is on it. Built in Blender, tools/blender/town/road.py.
extends ModelledVillage

static var route_key := "crit_saschiz"
static var next_dest := "saschiz"

const CROSS := Vector2(1000, 486)     # before the troiță
const HOLLOW := Vector2(1430, 278)
const STUBBLE := Vector2(1370, 706)
const TITLES := {"sighisoara_viscri": "Two days to Saint Mary's market", "viscri_crit": "Stubble", "crit_saschiz": "Somebody's parcel",
	"saschiz_sapartoc": "Earth on the road", "sapartoc_apold": "After dark", "apold_cris": "An oak on a cart"}
## Where the light goes while he follows it; at the last place it lets him come near.
const LIGHT_AT: Array[Vector2] = [Vector2(560, 500), Vector2(800, 536), Vector2(1052, 508)]

var hostile := 0
var child: Prop
var child_light: OmniLight3D
var child_at := 0

func build() -> void:
	title = "ON THE ROAD"
	subtitle = TITLES.get(route_key, "")
	rng = NetRandom.new(hash(route_key) & 0x7fffffff)
	by_hour = true; pace = 1.1
	cam_size = 820.0 * Fx.S
	lay("road", 5152.0, 1932.0)
	id = "road_stretch"
	ground = Color("20261a")
	spawn = at(120, 556)
	add_prop("troita", "troita", "Troiță", at(CROSS.x, CROSS.y + 6), "E   Pray at the troiță")
	add_prop("task", "continue", "Road to %s" % _there(), at(2500, 546), "E   Walk on to %s" % _there())
	add_trigger(area(2540, 380, 2576, 700), _finish_road)
	if not has("rs_stash_" + route_key):
		add_decor(at(1530, 246), "pack_saddle", 12.0)
		add_prop("task", "stash", "Pack saddle", at(1530, 256), "E   Look in the pack saddle")
	match route_key:
		"sighisoara_viscri": _pedlar()
		"viscri_crit": _scarecrow()
		"crit_saschiz": _parcel()
		"saschiz_sapartoc": _earth()
		"sapartoc_apold": _lost_child()
		_: _carter()

func has(flag: String) -> bool: return G.side_has(flag)
func done() -> bool: return has("rs_enc_" + route_key)   # a road already cleared stays cleared
func _there() -> String: return G.NAMES.get(next_dest, next_dest.capitalize())

func _finish_road() -> void:
	G.side_add("road_" + next_dest)
	Loader.goto_level("cloasterf" if route_key == "crit_saschiz" and not has("in_done") else next_dest)   # the inn at Cloașterf lies in between

func _reward(coins: int, tinctures := 0) -> void:
	G.side_add("rs_enc_" + route_key)
	G.player.coins += coins; G.player.potions += tinctures
	Audio.sfx("coin", -4.0)

## Sets a pack on the plan; `after` runs when the last of them is down.
func _pack(who: Array, after := Callable()) -> void:
	for w: Array in who:
		var e := spawn_enemy(w[0], free_spot(at(w[1].x, w[1].y)))
		hostile += 1
		e.died.connect(func(_e: Enemy) -> void:
			hostile -= 1
			if hostile <= 0 and after.is_valid(): after.call())

func _find(pid: String) -> Prop:
	for p in props:
		if is_instance_valid(p) and p.id == pid: return p
	return null

# --- Sighișoara to Viscri: Vlad's horse stops, and the pedlar who will not let go of the cross
const CART_STOP := Vector2(214, 552)
var _called := false

func _pedlar() -> void:
	Road.cart(self, at(CART_STOP.x, CART_STOP.y))
	var v := add_prop("npc", "cartvlad", "Vlad Laurențiu", at(CART_STOP.x + 84, CART_STOP.y + 14), "E   Speak with Vlad")
	v.facing = Vector2(1, 0)
	spawn = at(CART_STOP.x + 130, CART_STOP.y + 22)
	add_prop("npc", "pedlar", "Pedlar", at(1056, 516), "E   Speak with the pedlar")
	add_decor(at(1104, 520), "pack_saddle", 12.0)
	if not done(): _pack([["wolf", Vector2(820, 560)], ["wolf", Vector2(1200, 580)], ["wolf", Vector2(1260, 500)]])

## Two things that happen by themselves: Vlad pulls up, and the pedlar calls out before the hunter has found him.
func _cart_step() -> void:
	if G.transitioning: return
	if not has("rs_vlad_stop"):
		G.side_add("rs_vlad_stop")
		G.start_dialogue("Vlad Laurențiu", ["(The horse has stopped. Vlad tells it a few things. It stays stopped.)", "There might be trouble ahead.",
			"> How do you know?", "She knows. (He means the horse.) And somebody's shouting, up by the cross.", "You go and look. I'll stay here and mind the salt."])
	elif not _called and hostile > 0 and G.player.pos.distance_to(_find("pedlar").pos) < 520.0:
		_called = true
		G.start_dialogue("Pedlar", ["(A man has got both arms round the cross and his eyes shut.)", "Who's that? If you've got four legs, I've only got needles!"])

func _talk_vlad() -> void:
	if hostile > 0: G.start_dialogue("Vlad Laurențiu", ["Is it still trouble?", "> It's still trouble.", "Then I'm still here."])
	elif not has("rs_vlad_after"):
		G.side_add("rs_vlad_after")
		G.start_dialogue("Vlad Laurențiu", ["Well?", "> Wolves.", "Are, or were?", "> Were.", "(He tells the horse. She'd rather see it for herself.)", "You walk in front. We'll be right behind you. Some way behind you."])
	else: G.start_dialogue("Vlad Laurențiu", ["Go on, go on. She likes to see your back."])

func _talk_pedlar() -> void:
	if hostile > 0:
		G.start_dialogue("Pedlar", ["(He's got both arms round the cross.)", "They don't come any nearer than this. I don't know if it's the cross or the onions. Don't ask me to let go and find out."])
		return
	Talk.open("pedlar", "Pedlar", ["Are they gone? All of them? You've counted?"] if not done() else ["I'll sit here a bit. It's a nice cross."], func() -> Array: return [
		["gone", "They're gone.", ["(He lets go, one arm at a time.)", "Three hours I've been telling Him I'd stop putting water in the lamp oil. You didn't hear that.", "Here. That's real. That's my own, that isn't for selling."],
			{"do": func() -> void: if not done(): _reward(10, 1)}],
		["sell", "What do you sell?", ["Needles. Thread. Ribbon. Mirrors, if they last. Wick."],],
		["wick", "Who buys wick?", ["Churches. One church. There's a church keeper up there, he takes all I've got, every time. I said to him, how many altars have you got? He said it was a big parish.", "It isn't. I've been there. It's Viscri."]] if Talk.asked("pedlar", "sell") else ["", "", []],
		["boots", "What does he look like, the Keeper?", ["Like a man who's paid on time. Good boots."]] if Talk.asked("pedlar", "wick") else ["", "", []],
	].filter(func(t: Array) -> bool: return t[0] != ""))

# --- Viscri to Criț: a scarecrow in a better coat than yours
func _scarecrow() -> void:
	if done(): return
	add_prop("task", "crows", "Crows", at(1200, 640), "E   Look at the crows")
	for i in 4: add_decor(at(1130 + i * 34, 650), "crow")
	_pack([["scarecrow", STUBBLE], ["wolf", Vector2(1640, 560)]], func() -> void:
		add_prop("task", "coat", "A good coat", at(STUBBLE.x, STUBBLE.y + 8), "E   Look at the coat")
		Hud.toast("There's something sewn into that coat."))

# --- Criț to Saschiz: the pricolici, and who he is by day
func _parcel() -> void:
	if done():
		add_prop("npc", "pricman", "Man in a sheepskin", at(HOLLOW.x - 30, HOLLOW.y + 40), "E   Speak with him")
		return
	add_decor(at(1465, 284), "sacks", 12.0)
	add_prop("task", "parcel", "Parcel", at(1465, 296), "E   Look at the parcel")
	_pack([["pricolici", HOLLOW + Vector2(-20, 24)]], func() -> void:
		await get_tree().create_timer(1.6).timeout
		if not is_inside_tree(): return
		Fx.puff(at(HOLLOW.x - 30, HOLLOW.y + 40))
		add_prop("npc", "pricman", "Man with no shirt", at(HOLLOW.x - 30, HOLLOW.y + 40), "E   Speak with him"))

func _talk_pricman() -> void:
	Talk.open("pricman", "Man in a sheepskin" if done() else "Man with no shirt",
		["(There was a wolf here. Now there's a man sitting in the leaves, holding his ribs.)", "Don't look. Have you got a blanket?"] if not done() else ["It's a warm one, this. I'll send it back with somebody."], func() -> Array:
		var list: Array = [
			["you", "Was that you?", ["It's in the family. My uncle had it. You go round a stump three times, my uncle said, and I thought, he's drunk.", "He was drunk. It works anyway."]],
			["parcel", "And the parcel?", ["It smelled of sausage. I'm not proud of it. When I'm like that I can't read."]]]
		if Talk.asked("pricman", "parcel"): list.append(["whose", "Whose is it?", ["(He turns it over and spells it out.) \"For... the... smith... in... Saschiz.\" That's my brother-in-law.", "Oh, she'll kill me."]])
		if not done():
			list.append(["skin", "Take my sheepskin.", ["(He gets into it like a man getting into bed.)", "I hit you, didn't I? I think I hit you. I'm sorry. I remember it the way you remember a wedding.", "Take the money. No, take it. I had it in my mouth, I'd better say that."],
				{"do": func() -> void: _reward(20, 1); G.side_add("rs_sheepskin"), "end": true}])
			list.append(["home", "Go home before somebody sees you.", ["Like this?", "(He looks down at himself.) ...I'll go round by the brook."], {"do": func() -> void: _reward(10, 1), "end": true}])
		return list)

# --- Saschiz to Șapartoc: a leaking sack
const SPILL: Array[Vector2] = [Vector2(420, 548), Vector2(900, 540), Vector2(1180, 470)]
func _earth() -> void:
	if done(): return
	for i in SPILL.size():
		add_decor(at(SPILL[i].x, SPILL[i].y), "spilled_earth", 0.0)
		add_prop("task", "spill%d" % i, "Dark earth", at(SPILL[i].x, SPILL[i].y + 10), "E   Look at the earth")
	add_decor(at(HOLLOW.x + 20, HOLLOW.y - 20), "open_grave", 0.0)
	add_prop("task", "hole", "A hole", at(HOLLOW.x + 20, HOLLOW.y + 20), "E   Look into the hole")
	_pack([["strigoi", HOLLOW + Vector2(-60, 30)], ["shade", HOLLOW + Vector2(90, 40)]])

# --- Șapartoc to Apold: a child nobody named
func _lost_child() -> void:
	if done(): return
	child_at = 0
	child = add_prop("npc", "lostchild", "A small light", at(LIGHT_AT[0].x, LIGHT_AT[0].y), "")
	child_light = add_torch(at(LIGHT_AT[0].x, LIGHT_AT[0].y), 190.0, Color(0.72, 0.85, 1.0), 0.8)

func _child_step() -> void:
	if not is_instance_valid(child) or done() or child_at >= LIGHT_AT.size() - 1: return
	if G.player.pos.distance_to(child.pos) > 170.0: return
	child_at += 1
	Audio.sfx_at("whisper", child.pos, -14.0, 1.6)
	remove_prop(child)
	var to := at(LIGHT_AT[child_at].x, LIGHT_AT[child_at].y)
	child = add_prop("npc", "lostchild", "A small light", to, "E   Go closer" if child_at == LIGHT_AT.size() - 1 else "")
	child_light.position = Fx.to3(to, 1.0)
	if child_at == 1: Hud.toast("(It's crying. It goes on ahead when you come near.)")

func _talk_child() -> void:
	G.start_choice("At the crossroads", ["(It's about as high as your belt. It has stopped under the cross and can't get any nearer to it.)",
		"(A child that died before anybody could christen it. They put them at the crossroads, because they can't go in the churchyard. For seven years it cries, and if nobody gives it a name in seven years, then it's a moroi, and then somebody like you gets sent for.)",
		"(You've been sent for. You never asked what they'd been before.)"],
		["\"Ion, if you're a boy. Maria, if you're a girl.\"", "\"Măriuca.\"", "(Leave it.)"], func(i: int) -> void:
			if i == 2:
				G.start_dialogue("At the crossroads", ["(It doesn't follow you. You can hear it, though.)"])
				return
			var own := i == 1
			G.start_dialogue("At the crossroads", ["(You tear a strip off your shirt. That's how it's done: something for it to wear, and a name.)",
				"> Măriuca. It's been used once. She wouldn't mind." if own else "> Ion, if you're a boy. Maria, if you're a girl.",
				"(It stops crying. It holds the strip of cloth up and looks at it from both sides.)", "(Then there's only the strip of cloth, over one arm of the cross. It's still moving a bit.)"], func() -> void:
					G.side_add("rs_named")
					if own: G.side_add("rs_mariuca")
					_reward(0)
					if is_instance_valid(child): remove_prop(child)
					if is_instance_valid(child_light): child_light.queue_free()
					Audio.sfx("bell", -16.0, 1.5)))

# --- Apold to Criș: somebody has been cutting where he should not
const CART := Vector2(1690, 530)
func _carter() -> void:
	if done(): return
	add_decor(at(CART.x, CART.y), "fallen_log", 30.0)
	add_prop("npc", "carter", "Carter", at(CART.x - 70, CART.y + 22), "E   Speak with the carter")
	add_prop("task", "eyes", "Something in the trees", at(1560, 470), "E   Look into the trees")

func _talk_carter() -> void:
	if done():
		G.start_dialogue("Carter", ["I'm going home. I'm going to buy a chair."])
		return
	if has("rs_oak_fight"):
		G.start_dialogue("Carter", ["You see? You see? It's only a tree!"] if hostile > 0 else ["That's one road home. How many of them are there, on the other one?", "Here. You've earned it. I'm not sure I have."], func() -> void:
			if hostile <= 0: _reward(25, 1))
		return
	Talk.open("carter", "Carter", ["Give me a hand, will you? It slid off. It's done that four times."], func() -> Array:
		var list: Array = [
			["where", "Where did you cut it?", ["In the wood. It's a wood. It's full of them."]],
			["four", "Four times?", ["It's tied. Look, that's a good knot. I turn round and it's lying in the road, and it's always pointing back the way we came."]]]
		if Talk.asked("carter", "where"): list.append(["whose", "Whose wood?", ["(He looks over his shoulder before he says it.) Nobody's. The old women at Criș say it's somebody's. They leave eggs out.", "It was a nice straight oak. I wanted a bed."]])
		list.append(["lift", "All right. Lift.", ["(You get it as high as the axle. Somewhere behind you a branch breaks. Then another one, closer, as if somebody wanted you to hear it.)"], {"end": true, "do": func() -> void:
			G.side_add("rs_oak_fight")
			_pack([["wolf", Vector2(1540, 500)], ["wolf", Vector2(1600, 580)], ["wolf", Vector2(1820, 560)], ["wolf", Vector2(1480, 540)]], func() -> void: Hud.toast("The carter's still under the cart."))}])
		if Talk.asked("carter", "four"): list.append(["back", "Take it back.", ["Take it back? It's a tree. It's cut. What's she going to do with it?", "> What are you?", "(He thinks about that. He looks at the trees. It's got very quiet over there, as if they'd like to know as well.)", "...You take the thin end."],
			{"end": true, "do": func() -> void:
				G.side_add("rs_oak_back")
				_reward(10, 1)
				remove_prop(_find("eyes"))
				for d in decors.duplicate():
					if d.name.contains("fallen_log"): remove_decor(d)
				Hud.toast("You lay it down among the stumps. On the way out somebody has left you an egg.")}])
		return list)

func _process(dt: float) -> void:
	super(dt)
	if G.state != G.State.PLAY: return
	if route_key == "sapartoc_apold": _child_step()
	elif route_key == "sighisoara_viscri": _cart_step()

func objective() -> String:
	if done() or route_key == "": return "The road to %s." % _there()
	match route_key:
		"sighisoara_viscri": return "Somebody's shouting by the cross." if hostile > 0 else "The man by the cross."
		"viscri_crit": return "The crows won't sit in that field."
		"crit_saschiz": return "Something heavy went off the road here, towards the hollow." if hostile > 0 else "He was a wolf a minute ago."
		"saschiz_sapartoc": return "Somebody's sack has been leaking."
		"sapartoc_apold": return "Somebody small is crying."
	return "A cart across the road."

func talk(npc: String) -> bool:
	match npc:
		"pedlar": _talk_pedlar()
		"cartvlad": _talk_vlad()
		"pricman": _talk_pricman()
		"carter": _talk_carter()
		"lostchild":
			if child_at == LIGHT_AT.size() - 1: _talk_child()
		_: return false
	return true

func use(p: Prop) -> void:
	match p.id:
		"continue": _finish_road()
		"stash":
			G.side_add("rs_stash_" + route_key)
			G.player.coins += 15; G.player.potions += 1
			remove_prop(p)
			Audio.sfx("coin", -4.0)
			Hud.toast("15 coins and a tincture. No sign of the horse.")
		"crows": G.start_dialogue("Crows", ["(Four of them on the fence, in a row, with their backs to the field. There's plenty of grain lying about. They aren't having any.)"])
		"coat":
			G.start_dialogue("A good coat", ["(Wool. Lined. It's a better coat than yours. Who puts that on a scarecrow?)",
				"(There's a lump where the heart would be. Somebody's sewn a bag in. Earth, and a bit of church wick to tie it.)",
				"(There were 15 coins in the pocket as well. He forgot that. He doesn't forget much, whoever he is, but he forgot that.)"], func() -> void:
					_reward(15, 1); G.side_add("rs_coat")
					remove_prop(p))
		"parcel":
			G.start_dialogue("Parcel", ["(Brown cloth, string, a name on it. One corner's been chewed.)", "(It's sausage.)"])
		"eyes": G.start_dialogue("Something in the trees", ["(Wolves. Six or seven. They're sitting down. They aren't looking at you, they're looking at the oak.)"] if hostile <= 0 else ["(They aren't sitting any more.)"])
		"hole":
			if hostile > 0: return
			G.start_dialogue("A hole", ["(Somebody's dug out a grave that was never in a churchyard. They bury them off the road when they aren't sure about them. He was sure enough to want the earth.)",
				"(There's salt all over the grass. He took a carter's sack, tipped the salt out, and filled it with this.)",
				"(The thing that came out of the hole never crossed that patch. You fill two pouches.)"], func() -> void:
					G.player.salt_unlocked = true; G.player.salt += 2
					_reward(15)
					Hud.toast("2 pouches of salt. The dead won't cross it.")
					remove_prop(p))
		_:
			if p.id.begins_with("spill"):
				G.start_dialogue("Dark earth", [["(A handful of black earth on the road. There's no black earth round here. It's all clay.)"], ["(More of it. It's in a line, every ten paces. He's got a hole in his sack and he hasn't noticed.)"],
					["(It turns off here, up to the hollow. A good boot. He isn't in any hurry.)"]][int(p.id.right(1))])
			else: super(p)
