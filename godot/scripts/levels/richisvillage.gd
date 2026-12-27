## Richiș (Rätsch) under an October frost: the hall church with the green men, and on the ridge road to
## Biertan seven Iele dancing out of season. Quest: The Brothers and the Iele. Built in Blender, tools/blender/town/richisvillage.py.
extends ModelledVillage

var dancers: Array[Prop] = []
var toader: Prop
var toader_home := Vector2.ZERO
var ring_at := Vector2.ZERO
var t := 0.0
var laugh_t := 0.0

func build() -> void:
	title = "RICHIȘ"
	subtitle = "Rätsch · The Brothers and the Iele"
	quest = RcQuest.new()
	arrive_flag = "rc_arrive"
	rng = NetRandom.new(1499)
	by_hour = true; pace = 1.15
	cam_size = 860.0 * Fx.S
	lay("richisvillage")
	ground = Color("50565a")
	spawn = at(90, 1340)   # the road from Mălâncrav comes in from the south-west
	spots["shop"] = at(1180, 860); spots["shop_painted"] = true
	spots["cart"] = at(1445, 985)
	_people()
	_ridge()
	add_prop("task", "forest", "The forest", at(750, 90), "E   Go into the forest")
	add_prop("troita", "troita", "Troiță", at(812, 345), "E   Pray at the troiță")

func _people() -> void:
	var freed := G.side_has("rc_iele")
	add_prop("npc", "ilie", "Moș Ilie", at(505, 530), "E   Speak with Moș Ilie", Color("5a4a3a"))
	if not G.side_has("rc_agree"): add_decor(at(470, 510), "nai")
	add_torch(at(505, 505), 220.0, Color(1, 0.65, 0.35), 0.55)
	add_prop("npc", "petrea", "Petrea", at(430, 552), "E   Talk to Petrea")
	add_prop("npc", "denisa", "Denisa · Herbalist", at(1620, 1055), "E   Speak with Denisa", Color("5a4a5a"))
	add_decor(at(1660, 1046), "decoction" if G.side_has("rc_brew") else "basil")
	var cel := at(650, 1236)
	add_decor(cel, "trapdoor")
	add_decor(cel + Vector2(90, -30), "garlic_braid")
	add_prop("task", "cellar", "A cellar", cel + Vector2(0, 40), "E   Knock at the cellar")
	# Toader, dancing alone at the edge of a field; once the Iele are gone he sits with his brother
	toader_home = at(560, 545) if freed else at(2100, 1100)
	toader = add_prop("npc", "toader", "Toader", toader_home, "E   Talk to Toader")
	if not freed: add_decor(toader_home + Vector2(0, 80), "iele_circle")

## The ridge road to Biertan, shut, with the seven dancing on it.
func _ridge() -> void:
	var freed := G.side_has("rc_iele")
	var gate := at(2180, 500)
	add_decor(gate + Vector2(0, -60), "ridge_barrier", 0.0 if freed else 40.0)
	if not freed:
		ring_at = at(2330, 430)
		for i in 7: dancers.append(add_prop("npc", "ieledancer", "", ring_at, "", Color("e0e0f0")))
		add_torch(ring_at, 520.0, Color(0.75, 0.8, 1), 0.55)
	add_prop("task", "ridge", "The road to Biertan" if freed else "The ridge path", at(2590, 332) if freed else gate + Vector2(0, 60), "E   Take the ridge road to Biertan" if freed else "E   Look at the ridge path")

func _process(dt: float) -> void:
	super(dt)
	t += dt
	# seven in a ring on the ridge, turning
	for i in dancers.size():
		if not is_instance_valid(dancers[i]): continue
		var a := t * 0.7 + i * TAU / 7.0
		dancers[i].pos = ring_at + Vector2(cos(a), sin(a) * 0.6) * 150.0
	if is_instance_valid(toader) and not G.side_has("rc_iele"):
		var a := t * 2.2
		toader.pos = toader_home + Vector2(cos(a), sin(a * 2.0) * 0.5) * 45.0
		laugh_t -= dt
		if laugh_t <= 0.0:
			laugh_t = 4.0 + randf() * 3.0
			Fx.text(toader.pos, "Hop! Hop!" if randf() < 0.5 else "Ha ha! The wind!", Color(0.9, 0.9, 1), 80.0)

func brothers() -> void:
	G.start_dialogue("The brothers", [
		"(Toader's on the bench. He has taken the bells off and put them in a row. He's looking at his brother's face like a man reading a long bill.)",
		"Toader: You got old.", "Ilie: You didn't. You just got grey.", "Toader: Is that my nai?", "Ilie: It's mine.", "Toader: You were always terrible at it.",
		"(Ilie laughs. It takes him a while to stop, and by then it isn't that any more, and you find something to look at on the ridge.)",
		"Petrea: Here. (A clay whistle, shaped like a bird with a cold.) You blow it and the wind comes. Once. Then it's tired.",
		"Ilie: And this. It was on the nail underneath. (A ring of flowers, dry as paper.) One of them dropped it, that June. I never knew what to do with it. You're going that way.",
	], func():
		G.side_add("rc_done"); G.side_add("token_flower_ring"); G.side_add("rc_whistle")
		G.player.coins += 25
		Audio.sfx("coin", -4.0)
		Hud.toast("Quest complete: The Brothers and the Iele.  Token: a ring of dried flowers")
		Hud.toast("Petrea's whistle: press G for one gust of wind (it rests between uses)."))
