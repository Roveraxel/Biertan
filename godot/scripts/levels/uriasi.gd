## Cetatea Uriașilor, the Giants' Fortress on the wooded hill above Saschiz: a broken ring wall, boulders stacked
## like a child's blocks, and the giant with three children in his apron. Built in Blender, tools/blender/town/uriasi.py.
extends ModelledVillage

const KIDS := ["Paul", "Ioana", "Andrei"]

var mid := Vector2.ZERO
var safe: Array[Vector2] = []
var giant: Giant
var kids: Array = [null, null, null]
var freed := [false, false, false]
var exit_prop: Prop
var coming := false       # they walk down to Saschiz behind the hunter
var homecoming := false   # after the fight: the children come back to sit by him

## Inside the broken ring wall of the hill fortress.
func inside_ring(p: Vector2) -> bool:
	var d := p - mid
	return d.x * d.x / (1400.0 * 1400.0) + d.y * d.y / (960.0 * 960.0) < 1.0

func build() -> void:
	title = "CETATEA URIAȘILOR"
	subtitle = "The Giants' Fortress above Saschiz"
	quest = SxQuest.new()
	rng = NetRandom.new(1347)
	by_hour = true
	cam_size = 900.0 * Fx.S
	lay("uriasi")
	ground = Color("2a3022")
	mid = at(1288, 700)
	safe = [at(1190, 1170), at(1235, 1190), at(1345, 1175)]
	spawn = at(1286, 1330)
	for x in [1132.0, 1444.0]:   # torches by the two stones of the south gate
		add_decor(at(x, 1112), "lantern")   # hard against the stone: nothing of its own to bump into
		add_torch(at(x, 1112), 240.0, Color(1, 0.65, 0.35), 0.75)
	exit_prop = add_prop("task", "exit", "Down to Saschiz", at(1286, 1405), "")
	add_trigger(area(1130, 1425, 1450, 1449), func(): if G.side_has("sx_giant"): quest.use(exit_prop))
	add_torch(mid, 420.0, Color(0.75, 0.8, 1), 0.3)
	if G.side_has("sx_giant"):
		if not G.side_has("sx_done"): coming = true; SxQuest.children_behind(self, spawn)
		add_prop("npc", "giant", "Uriașul", mid + Vector2(0, -60), "E   Speak with the giant", Color("6a6a60"))
		return
	for i in 3:
		kids[i] = add_prop("npc", "kid%d" % (i + 1), KIDS[i], mid + Vector2(-50 + i * 50, 40), "E   Speak", Color("6a5a40"))
		kids[i].set_solid(false)
	giant = spawn_enemy("giant", mid, Giant)
	spots["giant"] = mid
	giant.child_freed.connect(_freed)
	giant.sat_down.connect(_on_sat)
	G.boss = giant

func _process(dt: float) -> void:
	super(dt)
	if homecoming and not coming and (G.side_has("sx_goodbye") or G.player.pos.distance_to(kids[1].pos) > 420.0): _come_along()
	if not is_instance_valid(giant): return
	for i in 3:
		if not is_instance_valid(kids[i]): continue
		if homecoming: continue
		if freed[i]:
			if kids[i].label: kids[i].label.visible = true
			kids[i].pos = kids[i].pos.move_toward(safe[i], 220.0 * dt)
		else:
			if kids[i].label: kids[i].label.visible = false
			kids[i].pos = giant.pos + Vector2(-48 + i * 48, -28)

func _freed(n: int) -> void:
	var i := n - 1
	if i < 0 or i > 2 or freed[i]: return
	freed[i] = true
	Audio.sfx("blip", -4.0, 1.4)
	Hud.banner("THE LAST CHILD" if n == 3 else "A CHILD SLIPS FREE", ["Paul tumbles out of the apron and runs for the gate.", "Ioana wriggles out and runs, clutching her clay horse.", "Andrei climbs down the giant's knee."][i])

func _on_sat() -> void:
	G.side_add("sx_giant")
	G.boss = null
	Hud.banner("THE GIANT SITS DOWN", "The rot on his back is broken. He looks at his hands as if he has never seen them.")
	# the giant himself stays sitting where he is; this is only the spot to speak to him from
	var p := add_prop("npc", "giant", "Uriașul", giant.pos + Vector2(0, 90), "E   Speak with the giant", Color("6a6a60"))
	if p.fig: p.fig.visible = false
	p.set_solid(false)
	Enemy.all.erase(giant)
	_after_fight()

## The rot leaves him in black puffs, he sinks down to sit, and the children he took come back and sit by his knees.
func _after_fight() -> void:
	giant.face = Vector2(0, 1)
	for k in 5:
		var a := k * 1.3
		Fx.ring(giant.pos + Vector2(cos(a) * 30.0, -20.0 + sin(a) * 20.0), Color(0.06, 0.05, 0.07), 90.0 + k * 30.0, 0.9)
		Audio.sfx("hit", -14.0, 0.4)
		await get_tree().create_timer(0.35).timeout
		if not is_instance_valid(giant): return
	Fx.shake(0.28)
	await get_tree().create_timer(1.6).timeout
	if not is_instance_valid(giant): return
	homecoming = true
	for i in 3:
		if not is_instance_valid(kids[i]): continue
		var seat: Vector2 = giant.pos + Vector2(-90 + i * 90, 95 + (i % 2) * 20)
		kids[i].walk([seat], 120.0, func(): kids[i].facing = Vector2(0, -1))
	Hud.toast("The children come back, slowly, and sit by his knees.")

## Said goodbye, or the hunter has turned to go: they get up and run after him.
func _come_along() -> void:
	coming = true
	for i in 3: SxQuest.at_heel(kids[i], i)
	Hud.toast("Paul, Ioana and Andrei come with you.")
