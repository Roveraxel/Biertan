## The forest above Criț: the old path over a brook, past the wild roses where a wolf pack lies up, to Sfânta Vineri's
## shrine in its clearing. Built in Blender, tools/blender/town/critforest.py.
extends ModelledVillage

var pack: Array[Enemy] = []
var shrine_at := Vector2.ZERO

func build() -> void:
	title = "THE FOREST ABOVE CRIȚ"
	subtitle = "The old path to Sfânta Vineri"
	quest = CritQuest.new()
	rng = NetRandom.new(1271)
	pace = 1.1; by_hour = true
	cam_size = 820.0 * Fx.S
	lay("critforest", 5152.0, 1932.0)
	ground = Color("22281c")
	spawn = at(120, 512)
	add_prop("task", "exit", "Back to Criț", at(60, 516), "")
	add_trigger(area(0, 400, 16, 640), func(): Loader.goto_level("crit", ModelledVillage.plan_spot(2495, 612)))
	add_decor(at(150, 482), "ribbons")
	add_decor(at(2150, 540), "forest_offerings", 0.2)
	add_decor(at(2420, 430), "hanging_charms", 0.2)
	_roses()
	_shrine()

func _roses() -> void:   # and the pack lying up among them
	var picked := G.side_has("cr_roses")
	var r := at(1235, 392)
	add_decor(r, "rose_bare" if picked else "rose_bush")
	add_prop("task", "roses", "Wild roses", r + Vector2(0, 40), "E   Cut wild roses")
	if picked: return
	for o in [Vector2(1100, 455), Vector2(1370, 440), Vector2(1330, 500), Vector2(1130, 510)]:
		var w := spawn_enemy("wolf", at(o.x, o.y))
		w.aggro = 1.0
		pack.append(w)
	add_trigger(area(1120, 350, 1350, 475), _wake_pack)

func _shrine() -> void:
	shrine_at = at(2290, 462)
	add_decor(shrine_at + Vector2(40, 30), "candle"); add_decor(shrine_at + Vector2(-34, 34), "candle")
	if G.side_has("cr_shrine"): add_decor(shrine_at + Vector2(-60, 60), "basket")
	add_prop("task", "shrine", "Sfânta Vineri's shrine", shrine_at + Vector2(0, 50), "E   Lay the offering at the shrine")
	add_torch(shrine_at, 300.0, Color(1, 0.85, 0.6), 0.55)

func _wake_pack() -> void:
	var any := false
	for w in pack:
		if is_instance_valid(w) and w.aggro < 10.0:
			w.aggro = 2000.0; w.state = "chase"; any = true
	if any:
		Audio.sfx("howl", -6.0)
		Hud.toast("The undergrowth comes alive.")

func offering() -> void:
	add_decor(shrine_at + Vector2(-60, 60), "basket")
	# she stands in front of her shrine, beside the hunter, where the camera sees her
	var at := shrine_at + Vector2(95, 75)
	if is_instance_valid(G.player) and G.player.pos.x > shrine_at.x: at = shrine_at + Vector2(-95, 75)
	var vineri := add_prop("npc", "vineri", "Sfânta Vineri", at, "", Color("e8e0c8"))
	vineri.facing = (G.player.pos - at).normalized() if is_instance_valid(G.player) else Vector2(0, 1)
	var glow := add_torch(at + Vector2(0, -20), 360.0, Color(1, 0.95, 0.8), 1.1)
	Audio.sfx("bell", -14.0, 1.6)
	G.start_dialogue("Sfânta Vineri", [
		"(You put the basket down and light the candle. It burns straight up. There's a wind, but it goes round.)",
		"(You had thought she would be tall. She's about as tall as your grandmother, and she has already taken an apple.)",
		"These are Anna's. Good. She prunes too hard.",
		"> It's for the girl.",
		"It isn't, though. Veta told you not to say that.",
		"(She eats. She doesn't hurry.)",
		"Six days you may scratch at the world with your needles and your ploughs. Then it's sore. So one day you leave it alone, and I sit with it. That's all it is. It isn't about linen.",
		"> And the hands?",
		"Somebody has to notice. If I burn a girl's fingers, a street notices. If nobody does, I have to do it with hail.",
		"The girl did it because she's happy. She can have her hands back tonight. The mother I'd like to see sit down once before she dies. Tell her Thursday.",
		"(She takes a ribbon from the roof and ties it on you. Then she keeps hold of your wrist, and turns your hand over.)",
		"This one is still wet.",
		"> It's fourteen years.",
		"I know how long it is. It was a Friday.",
		"(She folds your fingers shut, one at a time, and gives you your hand back.)",
		"Where you're going there's an hour that belongs to nobody. Don't be out in it.",
		"(The candle is still burning. There's an apple core on the shrine.)",
	], func():
		G.side_add("cr_shrine")
		remove_prop(vineri)
		glow.queue_free()
		Hud.toast("A red ribbon from the shrine. Go back to Floarea's mother."))
