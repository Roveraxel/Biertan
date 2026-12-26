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
		"(You set the basket down: apples and plums, wild roses, red poppies. The candle flame stands up straight. Then the clearing fills with a soft light, and in it, a woman in red, very old and very calm.)",
		"It has been a long time since anyone walked my path. The young ones have forgotten me, and the old ones are too tired to come.",
		"You call me a saint in your stone churches, and a witch when you whisper by the chimney. I am neither. I am Friday.",
		"(You say that the girl only wanted her bridal linen finished.)",
		"Six days the wheel may scream and the needle bite. On the seventh the earth must sleep: Friday is the breath between the seed and the leaf. Who spins or sews or hammers on my day pierces the skin of the earth, and the frost and the locusts walk in through the hole.",
		"So I burn the fingers. If I did not, the hail would burn the whole valley.",
		"The girl worked on my day. I do not forgive that lightly. But she worked for love, and her mother worked her for pride.",
		"Tell that house to rest on my day, every one of them. The mother first. Then the girl's hands will heal before the wedding.",
		"(She draws a red ribbon from the roof of the shrine and ties it round your wrist.) Take this, so they believe you.",
		"(She turns her pale old eyes on you.) And you, hunter, who are walking toward Biertan: mind your own hours. Midnight there belongs to nobody living.",
		"(The light goes out. The candle is still burning.)",
	], func():
		G.side_add("cr_shrine")
		remove_prop(vineri)
		glow.queue_free()
		Hud.toast("A red ribbon from the shrine. Go back to Floarea's mother."))
