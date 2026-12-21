## The butchers' guild smoke-cellar under the Butchers' Tower, Sighișoara: the first of three cellar floors, one painted
## picture (sprites/Scenes/cellar/cellar1.png). Stairs down from the yard, the cold store (a spiriduș takes the hunter's
## hat), the storeroom fight, the smokehouse with its swinging hams, and the corner where the wall has been dug through:
## a greasy hole down into the spiriduși's burrows (cellar2).
extends PaintedLevel

func build() -> void:
	title = "THE SMOKE-CELLAR"
	subtitle = "Under the Butchers' Tower"
	quest = SigQuest.new()
	rng = NetRandom.new(1521)
	paint_setup("res://sprites/Scenes/cellar/cellar1.png", "res://sprites/Scenes/cellar/walk1.png", 2576, 1449, 0.7)
	art = Rect2(-169.0, -143.3, 2926.1, 1737.3)   # where the pixel-art picture lies, measured against the first painting (tools/cellar_pixel_art.md)
	tint = Color(0.86, 0.85, 0.86)
	OCC = [[490, 560, 550, 745], [725, 560, 785, 745]]   # the two stone pillars of the cold store
	spawn = pp(235, 760)
	spots["up"] = pp(65, 740); spots["down"] = pp(2420, 760); spots["out"] = spots["up"]
	add_torch(pp(170, 700), 224.0, Color(1, 0.65, 0.35), 1.6)
	add_torch(pp(640, 720), 336.0, Color(0.85, 0.82, 0.92), 1.4)   # cold store: a grey draught of daylight
	add_torch(pp(1250, 780), 294.0, Color(1, 0.65, 0.35), 1.2)
	add_torch(pp(1810, 640), 336.0, Color(1, 0.52, 0.22), 1.9)   # the smoking fire
	add_torch(pp(2300, 780), 266.0, Color(1, 0.62, 0.3), 1.2)
	# the smokehouse: hams on chains swinging across the way through
	for h in [[1700, 760, 0.0, false, "ham_hook"], [1815, 700, 0.6, true, "bacon_hook"], [1815, 880, 1.3, true, "sausage_hook"], [1935, 770, 0.9, false, "ham_hook"]]:
		var hk := SwingingHook.new()
		add_child(hk)
		hk.setup(pp(h[0], h[1]), h[4], 0.0, false, 0.6)
		hk.anchor = pp(h[0], h[1]); hk.phase = h[2]; hk.along_x = h[3]; hk.reach = 105.0 if h[3] else 90.0
	if not G.side_has("sig_cellar"):
		for p in [Vector2(620, 700), Vector2(640, 1025)]: spawn_enemy("spiridus", pv(p)).aggro = 130.0   # slip past them
		for p in [Vector2(1150, 760), Vector2(1300, 720), Vector2(1250, 900), Vector2(1410, 790)]: spawn_enemy("spiridus", pv(p))
		for p in [Vector2(1680, 780), Vector2(1800, 740), Vector2(1950, 800), Vector2(1750, 960), Vector2(1880, 1060)]: spawn_enemy("spiridus", pv(p))
		for p in [Vector2(2250, 780), Vector2(2360, 850)]: spawn_enemy("spiridus", pv(p))
	add_trigger(pr(40, 660, 85, 830), _leave)
	add_trigger(pr(2350, 715, 2490, 800), func(): Loader.goto_level("cellar2"))
	add_trigger(pr(425, 600, 470, 1060), _hat_theft)

## A spiriduș darts out of the hams, snatches the hunter's hat and is gone into the dark.
func _hat_theft() -> void:
	if G.side_has("sig_hat_lost"): return
	G.side_add("sig_hat_lost")
	var pl: Player = G.player
	pl.frozen = true
	# a spiriduș drops off a smoking-hook right beside him, snatches the hat and runs off into the dark between the hams
	var th := add_prop("npc", "hatthief", "", pl.pos + Vector2(70, -30), "", Color("8a2a22"))
	th.remove_from_group("interact"); th.set_solid(false)
	var glow := add_torch(th.pos, 260.0, Color(1, 0.75, 0.45), 2.2)   # a light goes with him, so the theft can be seen
	var gy := glow.position.y
	var follow_glow := func() -> void:
		while is_instance_valid(th) and is_instance_valid(glow):
			glow.position = Fx.to3(th.pos, gy)
			await get_tree().process_frame
		if is_instance_valid(glow): glow.queue_free()
	follow_glow.call()
	Audio.sfx("cackle", -10.0, 1.8)
	Fx.text(th.pos + Vector2(0, -20), "!", Fx.AMBER, 60.0)
	await get_tree().create_timer(0.8).timeout   # a beat to see him: small, red-capped, grinning
	th.walk([pl.pos + Vector2(26, -6)], 200.0)
	await get_tree().create_timer(0.45).timeout
	Audio.sfx("swing", -8.0, 1.5)
	Fx.text(pl.pos + Vector2(0, -40), "HEY!", Color(1, 0.9, 0.8), 50.0)
	Fx.text(th.pos + Vector2(0, -36), "*your hat*", Color(0.95, 0.85, 0.7), 34.0)
	th.walk([pl.pos + Vector2(420, -40), pp(1250, 790), pp(1800, 790)], 190.0, func(): remove_prop(th))
	await get_tree().create_timer(2.2).timeout   # watch him run off with it before anyone talks
	pl.frozen = false
	G.start_dialogue("Hey!", ["Something small and quick dropped from a smoking-hook, snatched the hat off your head and is gone between the hams, giggling.", "Your hat. Your good hat."],
		func(): Hud.toast("Get your hat back."))

func _leave() -> void:
	var door: Vector2 = load("res://scripts/levels/sighisoara.gd").cellar_door
	Loader.goto_level("sighisoara", door + Vector2(0, 60) if door != Vector2.ZERO else null)
