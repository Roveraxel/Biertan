## Last night, the church tower of Mălâncrav, as a drunk man remembers it: seven flights of stairs. Vlad is running up
## them to shout for Salma, the hunter is running up after him to bring him down, and whatever Vlad leans on comes down
## the stairs. Dodge it (Space). At the top there is a bell.
## Built in Blender (tools/blender/town/belltower.py). Entered from Malancrav._foe_down ("stones"), ends in the haystack morning.
extends PaintedLevel

const DIR := "res://sprites/Scenes/belltower/"
const K := 1.025
const SHOUT := ["SALMAAAAAAA!", "SAAAALMAAAAA!", "SALMA! IT'S ME!", "SALMAAAAAAAAAAAA!", "SALMA! I'VE CHANGED!", "SALMAAAAAAAA! ... SALMA?"]
const MIND := ["Mind the barrel!", "That one wasn't me!", "It's rolling!", "Sorry! I leaned on it!"]
const CALLS := ["Vlad! Come down!", "She lives in RICHIȘ, Vlad!", "How many STAIRS has this thing got?", "Vlad. Please. My knees."]
const SAY := Color(1, 0.92, 0.75)
const BODY := 30.0        # how near a barrel has to come

var way: Array[Vector2] = []
var mile: Array[float] = []      # length of the way up to each of its points
var climbed := 0.0               # where the hunter is on it
var ahead := 0.0                 # where Vlad is
var goal := 0.0                  # where he is running to
var friend: Prop
var barrels: Array = []          # [node, place on the way]
var shout_t := 1.0
var roll_t := 2.5
var call_t := 6.0
var fall := 0.0                  # tumbling back down: this much left to go
var n := 0
var at_top := false
var rang := false

func ambient() -> Color: return Color(0.72, 0.74, 0.86)
func line() -> String: return "Ring the bell." if at_top else "Get Vlad down from the tower."
func climb_target() -> Array: return [spots["rope"], "The bell"] if at_top and not rang else ([friend.pos, "Vlad"] if is_instance_valid(friend) else [])

func build() -> void:
	title = "THE CHURCH TOWER"
	subtitle = "Last night · It has more stairs than it had yesterday"
	quest = MlQuest.new()
	ground = Color.BLACK
	rng = NetRandom.new(1460)
	crisp = true
	cam_size = 560.0 * Fx.S
	occ_dir = DIR
	paint_setup(DIR + "picture.png", DIR + "walk.png", 1180, 1640, K)
	for p in JSON.parse_string(FileAccess.get_file_as_string(DIR + "way.json")): way.append(pp(p[0], p[1]))
	mile.append(0.0)
	for i in way.size() - 1: mile.append(mile[i] + way[i].distance_to(way[i + 1]))
	spawn = way[0]
	process_physics_priority = 50   # after the hunter has moved: the stairs have the last word
	ahead = mile[1] * 0.45
	friend = add_prop("npc", "vmlast", "Vlad", on_way(ahead), "")
	add_prop("task", "rope", "The bell rope", pp(628, 292), "E   Ring the bell")
	for i in 7: add_torch(pp(590 + (-1 if i % 2 == 0 else 1) * 143, 1318 - i * 168), 210.0, Color(1, 0.62, 0.32), 0.5)

func on_way(s: float) -> Vector2:
	for i in range(1, way.size()):
		if s <= mile[i]: return way[i - 1].lerp(way[i], (s - mile[i - 1]) / maxf(1.0, mile[i] - mile[i - 1]))
	return way[-1]

## The stairs are narrow and he is drunk: he stays on them by himself. Along the flight, or simply up and down.
func _physics_process(dt: float) -> void:
	if not built or not is_instance_valid(G.player) or at_top or G.state != G.State.PLAY: return
	if G.instant: climbed = minf(climbed + 1500.0 * dt, mile[-1])   # the story bot has no patience for stairs
	elif fall > 0.0:
		var d := minf(fall, 520.0 * dt)
		fall -= d; climbed = maxf(0.0, climbed - d)
	else:
		var v := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
		var up := (on_way(climbed + 12.0) - on_way(climbed - 1.0)).normalized()
		var k := 0.0
		if absf(v.x) > 0.3: k = signf(v.x * up.x)
		elif absf(v.y) > 0.3: k = -signf(v.y)
		climbed = clampf(climbed + k * dt * (620.0 if G.player.dodge_t > 0.0 else 185.0), 0.0, mile[-1])
	G.player.pos = on_way(climbed)

func on_enter() -> void:
	super()
	G.player.unarmed = true
	G.player.drunk_t = 2.0
	var dark := MeshInstance3D.new()   # the picture sways: nothing but night round the edge of it
	var pm := PlaneMesh.new(); pm.size = Vector2(160, 160)
	dark.mesh = pm; dark.material_override = Mats.unlit(Color(0.0, 0.0, 0.0)); dark.position = Fx.to3(pp(590, 820), 0.001)
	add_child(dark)
	_open.call_deferred()

func _open() -> void:
	while G.transitioning: await get_tree().process_frame
	Hud.banner("LAST NIGHT · THE TOWER", "He leans on things. Dodge them (Space).")
	friend.walk([on_way(mile[1])], 210.0)
	ahead = mile[1]
	_shout("SALMAAAAAAA!")
	Audio.sfx_at("salma", friend.pos, -3.0)

func _process(dt: float) -> void:
	super(dt)
	if not built or not is_instance_valid(G.player) or rang: return
	if G.player.drunk_t <= 0.0: G.player.drunk_t = 2.0
	if G.state != G.State.PLAY: return
	_vlad(dt)
	_barrels(dt)
	call_t -= dt
	if call_t <= 0.0 and not at_top:
		call_t = 9.0
		Fx.text(G.player.pos, CALLS[n % CALLS.size()], Color(0.9, 0.95, 1.0), 95.0)
	if not at_top and climbed > mile[-1] - 330.0: _top()

func _next_landing(s: float) -> float:
	for i in range(1, mile.size()):
		if mile[i] > s + 90.0 and (i % 2 == 0 or i >= mile.size() - 2): return mile[i]
	return mile[-1]

## The whole valley hears this one: big letters that hang in the stairwell for a while.
func _shout(s: String) -> void:
	var l := Label3D.new()
	l.text = s; l.font = Hud.gothic; l.font_size = 72; l.outline_size = 18; l.pixel_size = 0.0105
	l.modulate = SAY; l.outline_modulate = Color(0.05, 0.02, 0.02, 0.95)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 6; l.outline_render_priority = 5
	add_child(l)
	var mid := pp(590, 0).x
	l.position = Fx.to3(friend.pos + Vector2((mid - friend.pos.x) * 0.35, 0), 2.7)
	l.scale = Vector3.ONE * 0.5
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE * 1.15, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "scale", Vector3.ONE, 0.5)
	tw.tween_interval(1.1)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

## Always a flight ahead: he waits on the landing until he is nearly caught, shouts out of the window, and runs on.
func _vlad(dt: float) -> void:
	if not is_instance_valid(friend) or at_top: return
	shout_t -= dt
	if shout_t <= 0.0:
		shout_t = 3.6
		_shout(SHOUT[n % SHOUT.size()]); n += 1
		Audio.sfx_at("salma", friend.pos, -3.0)
	if not friend.walk_path.is_empty(): return
	if ahead - climbed < 230.0 and ahead < mile[-1]:
		var to := _next_landing(ahead)
		var steps: Array = []
		for i in mile.size():
			if mile[i] > ahead + 1.0 and mile[i] < to - 1.0: steps.append(way[i])
		steps.append(on_way(to))
		ahead = to
		friend.walk(steps, 250.0)
		roll_t = maxf(roll_t, 1.0)

# ------------------------------------------------------------------ what comes down the stairs

func _barrels(dt: float) -> void:
	roll_t -= dt
	if roll_t <= 0.0 and not G.instant and not at_top and friend.walk_path.is_empty() and ahead - climbed > 200.0:
		roll_t = 2.0 + rng.f() * 1.3
		var q := Sprite3D.new()
		q.texture = load("res://sprites/Props/barrel_lid.png")
		q.pixel_size = friend.fig.sprite.pixel_size; q.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		q.scale = Vector3.ONE * 34.0 / q.texture.get_width()
		q.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		add_child(q)
		barrels.append([q, ahead - 40.0, 0.0])
		Fx.text(friend.pos, MIND[int(rng.f() * MIND.size()) % MIND.size()], SAY, 95.0)
		Audio.sfx_at("barrel_roll", friend.pos, -7.0)
	for b in barrels.duplicate():
		b[1] -= 205.0 * dt
		b[2] += dt * 9.0
		var node: Sprite3D = b[0]
		var hop := absf(sin(b[1] / 17.0)) * 0.10
		node.position = Fx.to3(on_way(b[1]), 0.38 + hop)
		if Fx.cam != null: node.global_basis = (Fx.cam.global_basis * Basis(Vector3.FORWARD, b[2] * (1.0 if on_way(b[1] - 5.0).x > on_way(b[1]).x else -1.0))).scaled(node.scale)
		if b[1] <= 30.0:
			Fx.puff(on_way(20.0)); node.queue_free(); barrels.erase(b)
		elif fall <= 0.0 and G.player.dodge_t <= 0.0 and absf(b[1] - climbed) < BODY and on_way(b[1]).distance_to(G.player.pos) < 62.0:
			fall = 130.0
			Fx.shake_amt = 0.25
			Fx.text(G.player.pos, ["Oof.", "My HAT!", "That was a whole flight.", "Who keeps barrels in a CHURCH?"][int(rng.f() * 4.0) % 4], Color(1, 0.85, 0.8), 95.0)
			Audio.sfx("hunter_hurt", -4.0)
			node.queue_free(); barrels.erase(b)

# ------------------------------------------------------------------ the top

func _top() -> void:
	at_top = true
	Audio.sfx("salma", -1.0)
	for b in barrels: b[0].queue_free()
	barrels.clear(); fall = 0.0
	friend.walk_path.clear()
	friend.pos = pp(452, 290); friend.facing = Vector2(0, -1)
	G.start_dialogue("Last night", [
		"Vlad: (out of the window, with everything he's got) SALMAAAAAAAAAAAAAAAA!", "(It goes out over the roofs. A dog answers. Then all the dogs.)",
		"> She's in Richiș, Vlad.", "Vlad: I know. (He thinks.) So it has to be louder.", "(You look at him. He looks at you. You both look at the bell.)"])

func use_rope() -> void:
	if not at_top or rang: return
	rang = true
	Audio.sfx("bell", 0.0, 0.8)
	Fx.shake_amt = 0.3
	G.start_dialogue("Last night", [
		"(BONG.)", "(It's the loudest thing you've ever done. You do it again.)", "(BONG.)", "Vlad: SALMAAAAAA!",
		"(And from a long way off, over all the hills, something answers. One stroke. Like somebody clearing his throat.)",
		"Vlad: ...Salma?", "> That was Biertan.", "Vlad: (He sits down under the bell.) They always send somebody else.",
		"> I AM THE KING OF MĂLÂNCRAV!", "Vlad: A king needs a FLAG!", "(That's true. You look down to see what you've got.)",
	], _down)

func _down() -> void:
	await G.show_story("flash_stones2")
	G.player.drunk_t = 0.0
	G.side_add("ml_f_stones")
	Loader.goto_level("malancrav", load("res://scripts/levels/malancrav.gd").STONES)
	Hud.toast("Remembered %d/%d" % [MlQuest.remembered(), MlQuest.FLASH.size()])
