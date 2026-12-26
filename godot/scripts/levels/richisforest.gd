## The wood above Richiș: a pack by the path, wormwood in a glade and an old walnut at the far end.
## Built in Blender, tools/blender/town/richisforest.py.
extends ModelledVillage

var pack: Array[Enemy] = []

func build() -> void:
	title = "THE WOOD ABOVE RICHIȘ"
	subtitle = "Wormwood and walnut"
	quest = RcQuest.new()
	rng = NetRandom.new(1501)
	by_hour = true; pace = 1.1
	cam_size = 820.0 * Fx.S
	lay("richisforest", 5152.0, 1932.0)
	ground = Color("22281e")
	spawn = at(130, 505)
	add_prop("task", "exit", "Back to Richiș", at(60, 510), "")
	add_trigger(area(0, 380, 16, 660), leave)
	if not G.side_has("rc_pack"):
		for o in [Vector2(910, 420), Vector2(1100, 410), Vector2(1120, 540), Vector2(920, 545), Vector2(1010, 560)]:
			var w := spawn_enemy("wolf", free_spot(at(o.x, o.y)))
			w.aggro = 1.0; w.flee_low = true
			w.fled.connect(func(_e): _pack_fled())
			pack.append(w)
		add_trigger(area(830, 370, 1190, 620), _wake_pack)
	var wormwood := at(1530, 395); var walnut := at(2280, 470)
	if not G.side_has("rc_wormwood"): add_prop("task", "wormwood", "Wormwood", wormwood, "E   Cut wormwood")
	add_decor(walnut + Vector2(40, 0), "walnut_leaves")
	if not G.side_has("rc_walnut"): add_prop("task", "walnut", "Walnut leaves", walnut + Vector2(40, 50), "E   Gather walnut leaves")
	add_torch(wormwood, 240.0, Color(0.75, 0.85, 1), 0.25)
	add_torch(walnut, 260.0, Color(0.75, 0.85, 1), 0.3)

func _wake_pack() -> void:
	var any := false
	for w in pack:
		if is_instance_valid(w) and w.aggro < 10.0:
			w.aggro = 2000.0; w.state = "chase"; any = true
	if any:
		Audio.sfx("howl", -6.0)
		Hud.toast("The undergrowth comes alive.")

func _pack_fled() -> void:
	for w in pack:
		if is_instance_valid(w) and not w.fleeing: return
	if G.side_has("rc_pack"): return
	G.side_add("rc_pack")
	Hud.toast("The pack breaks and runs. Muma's oath holds: none of hers dies by your hand.")

func pick(p: Prop) -> void:
	if G.side_has("rc_" + p.id): return
	G.start_dialogue(p.display, [
		"(Pelin. Grey-green and bitter enough to make your eyes water. The old women hang it in the doorways at Rusalii.)" if p.id == "wormwood" else "(Walnut leaves, still green underneath the frost. Nothing likes the smell of them: not flies, not Iele.)",
	], func():
		G.side_add("rc_" + p.id)
		remove_prop(p)
		Audio.sfx("blip", -6.0, 1.2)
		Hud.toast("Protective plants %d/%d" % [RcQuest.herbs_have(), RcQuest.HERBS.size()]))

func leave() -> void:
	if G.state != G.State.PLAY or G.transitioning: return
	Loader.goto_level("richisvillage", ModelledVillage.plan_spot(750, 150))
