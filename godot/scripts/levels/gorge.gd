## The gorge on the road back from Biertan: a drowned quarry between rock walls, old standing stones on its floor
## and a water mill under the pit. Magda's mushroom stew has the hunter fight a Solomonar and his balaur there.
## Then he wakes up wet: the balaur was the mill wheel, the hail was grain, the Solomonar is the miller.
## Only Azorel, who had no stew, sits and watches.
## Built in Blender, tools/blender/town/gorge.py, on these same coordinates.
extends ModelledVillage

const CENTRE := Vector2(1000, 1350)
const STONES := [Vector2(700, 1150), Vector2(1300, 1150), Vector2(780, 1480), Vector2(620, 1600), Vector2(1380, 1600), Vector2(1280, 940)]
const MILL := Vector2(560, 1310)      # on the bank, across the race from the wheel
const LEDGE := Vector2(1560, 820)
const COL := Color(0.8, 0.88, 1)

var balaur: StormBalaur
var wizard: Prop
var cursed := false
var hail_t := 0.0
var hails: Array[Dictionary] = []
var strikes: Array[Dictionary] = []
var _seen_t := 0.0

func ambient() -> Color:
	return Color(0.42, 0.44, 0.52) if not cursed else Color(0.24, 0.26, 0.36)

func build() -> void:
	title = "THE GORGE"
	subtitle = "The mill under the quarry"
	rng = NetRandom.new(505)
	cam_size = 820.0 * Fx.S
	lay("gorge", 2576.0, 1932.0)
	ground = Color("2a2723")
	spawn = Vector2(900, 2210)
	for p in [Vector2(760, 2050), Vector2(1040, 2050)]: add_brazier(p)
	add_torch(CENTRE, 620.0, Color(0.6, 0.7, 0.9), 0.4)
	add_prop("task", "back", "Back to Biertan", Vector2(900, 2340), "E   Go back up to Biertan")
	add_prop("task", "road", "The road on", Vector2(1000, 120), "E   Take the road down to the vineyards")
	var has := func(f: String) -> bool: return G.side_has(f)
	if has.call("gg_done"):
		wizard = add_prop("npc", "solomonar", "The miller", MILL, "E   Speak with the miller")
		return
	wizard = add_prop("npc", "solomonar", "A beggar", Vector2(900, 1880), "E   Speak with the beggar")
	add_decor(Vector2(960, 1870), "book")
	add_trigger(Rect2(140, 1740, 1520, 40), curse)

func target() -> Array:
	if not G.side_has("gg_done"):
		if not cursed: return to_spot("solomonar", "A beggar on the road")
		if is_instance_valid(balaur) and not balaur.done: return []
		return to_spot("solomonar", "The old man")
	return to_spot("road", "The road on")

func objective() -> String:
	if G.side_has("gg_done"): return "It was a mill. The road runs on down to the vineyards."
	if not cursed: return "The road back runs through the old quarry. Somebody is sitting in the middle of it."
	if not is_instance_valid(balaur) or not balaur.done: return "The Solomonar's storm. Beat his balaur back; lightning takes the tallest thing."
	return "The balaur is down. It is making a sound like a wheel."

func marker(id: String) -> bool:
	return id == "solomonar" and not G.side_has("gg_done") and (not cursed or (is_instance_valid(balaur) and balaur.done))

func _process(dt: float) -> void:
	super(dt)
	if not is_instance_valid(G.player): return
	if not G.side_has("gg_arrive") and G.state == G.State.PLAY and not G.transitioning:
		_seen_t += dt
		if _seen_t > 0.6:
			G.side_add("gg_arrive")
			G.start_dialogue("The gorge", [
				"(The cart stops. The road's turned into stones. It's the first morning since you've known them that nobody's shouted. She's wearing his hat.)",
				"Magda: That's it for the horse. He'll have gone to Viscri, the tunnel comes out there. The other way in is through the Wolf Forest, past the vines.",
				"Magda: Eat first. Mushroom stew. I made it.", "Laurențiu: I picked them.",
				"(It's good. There's a lot of it. Azorel sniffs the bowl and goes to sit somewhere else.)", "Laurențiu: The spotted ones were the prettiest.",
				"(They're gone, and there's an old quarry in front of you, and the rock's breathing. There's a man sitting in the road with a very large book on his knee.)"])
	if not cursed or G.state != G.State.PLAY: return
	var live := is_instance_valid(balaur) and not balaur.done
	# hail, as long as the curse holds
	if live:
		hail_t -= dt
		if hail_t <= 0.0:
			hail_t = 0.55
			var at: Vector2 = G.player.pos + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * 170.0
			Fx.ring(at, Color(0.85, 0.9, 1, 0.5), 34.0, 0.5)
			hails.append({at = at, t = 0.5})
	for h in hails.duplicate():
		h.t -= dt
		if h.t > 0.0: continue
		hails.erase(h)
		Fx.ring(h.at, Color(1, 1, 1, 0.9), 22.0, 0.15)
		if G.player.pos.distance_to(h.at) < 36.0 and G.player.inv_t <= 0.0:
			G.player.hurt(4.0, Vector2.ZERO)
			G.player.slow_t = maxf(G.player.slow_t, 0.6)
	for s in strikes.duplicate():
		s.t -= dt
		if s.t > 0.0: continue
		strikes.erase(s)
		_bolt(s.at, s.stone)

## The balaur throws lightning at a spot; it lands a moment later, on a standing stone if one is near.
func lightning(at: Vector2) -> void:
	var stone := false
	for c in STONES:
		if c.distance_to(at) < 150.0:
			at = c; stone = true
			break
	Fx.ring(at, Color(0.9, 0.95, 1, 0.8), 80.0, 0.85)
	strikes.append({at = at, t = 0.85, stone = stone})

func _bolt(at: Vector2, stone: bool) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 9.0, 0.12)
	m.mesh = bm
	m.material_override = Mats.unlit(Color(0.92, 0.96, 1))
	m.position = Fx.to3(at, 4.5)
	add_child(m)
	var l := OmniLight3D.new()
	l.light_color = COL; l.light_energy = 6.0; l.omni_range = 14.0
	l.position = Fx.to3(at, 2.0)
	add_child(l)
	get_tree().create_timer(0.12, false).timeout.connect(func(): m.queue_free(); l.queue_free())
	Fx.shake(0.25)
	Audio.sfx_at("ignite", at, 2.0, 0.5)
	Fx.ring(at, Color(1, 1, 1, 0.9), 90.0, 0.25)
	if stone:
		if randf() < 0.5: Fx.text(at, "(the stone takes it)", COL, 110.0)
	elif G.player.pos.distance_to(at) < 80.0 and G.player.inv_t <= 0.0:
		G.player.hurt(14.0, (G.player.pos - at).normalized())

func curse() -> void:
	if cursed or G.side_has("gg_done"): return
	cursed = true
	G.start_dialogue("A beggar", [
		"(He doesn't look up.)", "Have you come to be ground?", "> What?", "(He turns a page. It takes a long time. It goes all the way round.) I said, have you come about the ground.",
		"(He stands up. It's a cloak, not an apron. It's a staff, not a shovel. He's as tall as the rock.)", "> You're a Solomonar.", "I'm WHAT?",
		"(Something very long turns over in the cloud, and groans, and turns over.)",
	], func():
		await G.show_story("balaur_rise")   # the storm opens and the balaur comes down: the picture, then the fight
		Hud.fade_to(0.0, 0.6)
		wizard.display = "The Solomonar"
		wizard.pos = LEDGE
		spots["solomonar"] = LEDGE
		WorldBuilder.apply_darkness(self)
		Hud.banner("THE SOLOMONAR", "Hail, wind, and what he rides. Azorel sits down to watch.")
		Audio.sfx("boss_roar", -2.0, 0.8)
		balaur = spawn_enemy("storm_balaur", CENTRE + Vector2(520, 0), StormBalaur)
		balaur.centre = CENTRE; balaur.arena = self
		balaur.beaten.connect(_beaten))

func _beaten() -> void:
	hails.clear(); strikes.clear()
	WorldBuilder.apply_darkness(self)
	Hud.banner("THE BALAUR IS DOWN", "It stops turning. Somebody is shouting at you from a long way up.")
	var at := balaur.pos + Vector2(110, 60)
	wizard.pos = at
	spots["solomonar"] = at

func talk(id: String) -> bool:
	if id != "solomonar": return false
	if G.side_has("gg_done"):
		G.start_dialogue("The miller", ["(The wheel's turning. He's watching it, and he's watching you.)", "If there's ever a wedding, I do bread. Don't bring the stew."])
	elif not cursed: curse()
	elif is_instance_valid(balaur) and balaur.done:
		G.start_dialogue("The miller", [
			"(It's stopped hailing. You're wet to the neck, and you're holding on to something. It's a spoke.)",
			"(It's a mill. It has a wheel. The wheel's got three boards missing and your sabre in it. There's grain all over the yard, and four sacks with holes in them.)",
			"The miller: Why did you hit my mill?", "> It started it.",
			"The miller: You called it a WORM.", "(Azorel yawns. He's been sitting on the same stone the whole time.)",
			"The miller: What have you been eating?", "> Stew.", "The miller: Whose?", "> Laurențiu picked the mushrooms.", "The miller: Ah. He sold me some in spring. I married a gatepost.",
			"(You put the boards back. It takes you till noon. He holds the nails and doesn't say anything, which is worse. Then you break Laurențiu's loaf and give him the bigger half.)",
			"The miller: The one with the keys comes through here at night. With a cart, from Biertan. Up to the Wolf Forest. I thought, what does a church want with a forest? He never buys flour.",
			"> His lordship sends him.", "The miller: Does he? He's always on his own when he whistles.",
		], func():
			G.side_add("gg_done"); G.side_add("favour_solomonar")
			cursed = false
			WorldBuilder.apply_darkness(self)
			wizard.display = "The miller"
			wizard.pos = MILL
			spots["solomonar"] = MILL
			if is_instance_valid(balaur): balaur.queue_free()
			Audio.sfx("coin", -4.0)
			Hud.toast("The wheel turns again. The miller will bring bread, if there is ever a wedding."))
	else:
		G.start_dialogue("The Solomonar", ["(His mouth's moving. What comes out is hail.)"])
	return true

func use(p: Prop) -> void:
	match p.id:
		"back":
			if cursed: Hud.toast("The road behind you has gone soft.")
			else: Loader.goto_level("biertanfort")
		"road":
			if not G.side_has("gg_done"): G.start_dialogue("The road on", ["> He's sitting in the middle of it."])
			else: Loader.goto_level("vineyard")
