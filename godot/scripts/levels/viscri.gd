## Viscri (Deutsch-Weißkirch), built house by house in Blender (tools/blender/town/viscri.py) like Sighișoara: 5152x2898 px,
## one texel = one pixel of a figure. The white church in its ring of walls on the hill, the lane down to the wide street,
## Lorena's blue house, the smithy, the butcher, the goose pen, the old barn, the stream with its two bridges.
## Mask and cut-outs come from the model (vexport.py). Quest: The Silent Dogs.
extends PaintedLevel

const DIR := "res://sprites/Scenes/viscri/"
const K := 1.025    # map units per picture pixel, as in Sighișoara
const PLAN := 2.0   # the places below are written on the plan, half the size of the picture

const AT := {
	"spawn": Vector2(110, 1190), "azorel": Vector2(70, 1205), "west": Vector2(45, 1215),
	"lorena": Vector2(1325, 1030), "lorenagate": Vector2(1388, 1012), "butcher": Vector2(930, 1045), "smith": Vector2(1512, 1008),
	"goosewife": Vector2(1640, 800), "geese": Vector2(1610, 745), "pen": Vector2(1680, 690), "caretaker": Vector2(1040, 640),
	"dog": Vector2(470, 1062), "scraps": Vector2(1545, 745), "barn": Vector2(1570, 565), "hay": Vector2(1720, 494), "cryptdoor": Vector2(622, 543),
	"greta": Vector2(1078, 232), "georg": Vector2(1095, 345), "children": Vector2(1010, 420), "church": Vector2(853, 408),
	"troita": Vector2(1931, 1222), "peddler": Vector2(1962, 1290), "road": Vector2(1880, 1390), "lane": Vector2(1500, 1060),
}
## The sleeping dogs, one by every gate.
const DOGS := [Vector2(760, 1030), Vector2(1190, 1035), Vector2(1835, 912), Vector2(2190, 838), Vector2(1430, 1330), Vector2(1980, 1370)]
## The trail of scraps from the street, by the barn, up to the churchyard gate.
const TRAIL := [Vector2(1610, 900), Vector2(1575, 820), Vector2(1540, 700), Vector2(1470, 640), Vector2(1330, 645), Vector2(1200, 655), Vector2(1080, 670), Vector2(985, 660)]

var road_prop: Prop
var barn_at := Vector2.ZERO
var goose_at := Vector2.ZERO
var lane_top := Vector2.ZERO
var watching := false
var reach_by_mask := true
var _arrive_t := 0.0

func P(k: String) -> Vector2: return at(AT[k])
## Before the cellar door in the ring wall, for whoever comes up from below.
static func crypt_spot() -> Vector2: return PaintedLevel.spot(AT["cryptdoor"].x * PLAN, AT["cryptdoor"].y * PLAN, K) + Vector2(0, 70)
## A point of the plan, as map units.
func at(v: Vector2) -> Vector2: return pv(v * PLAN)

func build() -> void:
	title = "VISCRI"
	subtitle = "Deutsch-Weißkirch · The village with the white church"
	quest = VisQuest.new()
	rng = NetRandom.new(1185)
	crisp = true; by_hour = true; pace = 1.15
	cam_size = 860.0 * Fx.S
	paint_setup("", DIR + "walk.png", 5152, 2898, K)
	for t in [["tl", 0, 0], ["tr", 1, 0], ["bl", 0, 1], ["br", 1, 1]]:
		tiles.append([DIR + "tiles/viscri_%s.png" % t[0], Rect2(t[1] * PW / 2.0, t[2] * PH / 2.0, PW / 2.0, PH / 2.0)])
	occ_dir = DIR + "occ/"
	ground = Color("4a5a34")
	smokes = [[Vector2(984, 1621), 0.9], [Vector2(1800, 1605), 0.7], [Vector2(2584, 1521), 1.0], [Vector2(3005, 1532), 0.9], [Vector2(3637, 1305), 0.7], [Vector2(4355, 1168), 0.9], [Vector2(2687, 2532), 0.7], [Vector2(4166, 2239), 0.8]]   # picture px
	glows = [[Vector2(2984, 1900), 190.0], [Vector2(2487, 1942), 60.0], [Vector2(2597, 1942), 60.0], [Vector2(895, 2013), 60.0], [Vector2(1003, 2013), 60.0], [Vector2(1405, 1961), 60.0], [Vector2(1511, 1958), 60.0], [Vector2(3579, 1687), 60.0], [Vector2(3689, 1674), 60.0], [Vector2(3955, 1613), 60.0], [Vector2(4055, 1600), 60.0], [Vector2(1855, 1934), 110.0], [Vector2(4313, 1571), 60.0], [Vector2(2789, 1961), 90.0]]
	spawn = P("spawn")
	barn_at = P("barn"); goose_at = P("pen"); lane_top = at(TRAIL[-1])
	VisQuest.crypt_door = P("cryptdoor")
	spots["shop"] = P("peddler"); spots["shop_painted"] = true   # Konrad goes on foot, his pack on his back
	if Loader.direct_start: G.side_add("vis_arrive")
	_people()
	_clues()
	_ways()

func _people() -> void:
	var done := G.side_has("vis_done")
	if VisQuest.taken():   # the baron came up through the cellars and took her
		add_prop("task", "lorenagate", "Lorena's gate", P("lorenagate"), "E   Look at the gate")
		add_decor(P("lorena"), "chair", 0.0, true)
		add_decor(P("lorena") + Vector2(-70, 20), "potlid")
		add_prop("task", "v3road", "The road to Sighișoara", P("west"), "E   Take the road to Sighișoara")
		add_trigger(Rect2(0, P("west").y - 160.0, 40, 330), func(): if G.side_has("v3_azorel"): Loader.goto_level("sighisoara"))
	else: add_prop("npc", "lorena", "Lorena", P("lorena"), "E   Speak with Lorena", Color("5a3a30"))
	add_prop("npc", "azorel", "Azorel", P("lorenagate") + Vector2(110, 45) if VisQuest.taken() else P("azorel"), "E   Azorel", Color("d8d0c0"))   # at the hunter's heel
	if G.side_has("vis_matei") and not done:   # the boy came up out of the cellar with you
		var m := add_prop("npc", "matei", "Matei", P("cryptdoor") + Vector2(60, 60), "E   Speak with Matei", Color("6a5a40"))
		m.follow(true)
	add_prop("npc", "vbutcher", "Hans · Butcher", P("butcher"), "E   Speak with Hans", Color("6a3a30"))
	add_prop("npc", "goosewife", "Katharina · Goose-keeper", P("goosewife") + Vector2(60, 60), "E   Speak with Katharina", Color("5a4a5a"))
	add_prop("npc", "caretaker", "Michael · Church caretaker", P("caretaker"), "E   Speak with Michael", Color("4a4a40"))
	add_prop("npc", "vsmith", "Hannes · Smith", P("smith"), "E   Speak with the smith", Color("4a3a30"))
	add_prop("npc", "hamkeeper", "Old Greta · Keeper of the bacon tower", P("greta"), "E   Speak with Old Greta", Color("5a4a5a"))
	add_prop("npc", "storeman", "Georg · Airing the grain", P("georg"), "E   Speak with Georg", Color("4a4a40"))
	add_prop("npc", "fortkid", "Children", P("children"), "E   Speak with the children", Color("6a5a40"))
	var y := P("children") + Vector2(-110, -30)
	add_decor(y, "goose"); add_decor(y + Vector2(50, 24), "goose_honk", 0.0, true)
	var ch := add_prop("task", "church_door", "The church door", P("church"), "E   Go into the church")
	ch.set_meta("goto", "viscri_church"); ch.set_meta("back", P("church") + Vector2(0, 60))

func _clues() -> void:
	var barking := G.side_has("vis_crypt")
	add_decor(goose_at, "goose" if barking else "goose_honk")
	add_decor(goose_at + Vector2(55, -18), "goose", 0.0, true)
	add_decor(goose_at + Vector2(20, 45), "goose")
	add_prop("clue", "geese", "Geese", P("geese") + Vector2(0, 20), "E   Look at the geese")
	add_decor(P("dog"), "dog_bark" if barking else "dog_sleep", 20.0)
	add_prop("clue", "dog", "Yard dog" if barking else "Sleeping dog", P("dog") + Vector2(0, 40), "E   Look at the dog")
	for i in DOGS.size(): add_decor(at(DOGS[i]), "dog_bark" if barking else "dog_sleep", 18.0, i % 2 == 0)
	for i in TRAIL.size():
		if not barking or i % 3 == 0: add_decor(at(TRAIL[i]), "scraps" if i % 2 == 0 else "bone")
	add_prop("clue", "scraps", "Meat scraps", P("scraps"), "E   Look at the scraps")
	add_prop("task", "barn", "Haystack by the old barn", P("hay"), "E   Hide in the hay")   # the stack of the picture itself
	add_prop("task", "cryptdoor", "Cellar door", P("cryptdoor"), "E   Open the cellar door")

func _ways() -> void:
	add_prop("troita", "troita", "Troiță", P("troita"), "E   Pray at the troiță")   # the painted roadside cross
	road_prop = add_prop("task", "road", "Road to Criț", P("road"), "E   Take the road south")
	add_trigger(pr(3600, 2850, 3960, 2898), func(): quest.use(road_prop))

## Where Matei runs home to: down the main street.
func church_lane() -> Vector2: return P("lane")

## The bag behind the old barn (Road.BAGS is in the old survey's coordinates).
func place(_p: Vector2) -> Vector2: return at(Vector2(1640, 548))

func _process(dt: float) -> void:
	super(dt)
	if G.side_has("vis_arrive") or G.state != G.State.PLAY or G.transitioning:
		_arrive_t = 0.0
		return
	_arrive_t += dt
	if _arrive_t > 0.8: quest.arrive()   # once the picture has faded in

## The night watch from the barn, played out: the hooded sexton comes down the lane with his sack, feeds the
## dogs yard by yard, the geese scream, he drops his key and hurries back up to the churchyard.

func watch_barn(done: Callable) -> void:
	if watching: return   # a second E press must not start the scene again
	watching = true
	var pl: Player = G.player
	pl.frozen = true
	# he goes into the haystack of the picture: straw flies, then only his eyes show
	var hay := P("hay")
	pl.pos = hay
	pl.facing = Vector2(0, -1)
	Audio.sfx("step_grass", -2.0, 0.7); Audio.sfx("dodge", -10.0, 0.8)
	_straw(hay)
	await get_tree().create_timer(0.35).timeout
	hide_hunter = true
	var peep := add_decor(hay + Vector2(0, -24), "hay_peep")
	peep.position.y = 0.72
	var at_hay := prop_by_id("barn")
	at_hay.remove_from_group("interact")
	# the village is asleep behind its shutters: nobody is out to see the sexton, or to talk to the hunter
	var away: Array = []
	for p in props:
		if is_instance_valid(p) and p.kind == "npc" and p.visible:
			p.visible = false; p.remove_from_group("interact"); away.append(p)
	var old_dusk := G.dusk
	for k in 12:   # the light goes while he lies there
		G.dusk = lerpf(old_dusk, 0.68, (k + 1) / 12.0)
		WorldBuilder.apply_darkness(self)
		await get_tree().create_timer(0.16).timeout
	await get_tree().create_timer(0.8).timeout
	var start := at(Vector2(1640, 1010))
	var s := add_prop("npc", "watchsexton", "", start, "", Color("3a3430"))
	s.remove_from_group("interact")
	s.set_solid(false)
	G.cam_look = s
	var stops := [at(Vector2(1600, 880)), at(Vector2(1565, 780)), at(Vector2(1555, 690))]
	for i in stops.size():
		await _walk_to(s, stops[i], 80.0)
		if not is_instance_valid(s): break
		# he scatters scraps from the sack; the dog eats and lies down again without a sound
		add_decor(stops[i] + Vector2(30, 24), "scraps")
		Fx.text(stops[i], "...", Color(0.75, 0.72, 0.68), 30.0)
		await get_tree().create_timer(1.1).timeout
	# the geese see him
	Audio.sfx("goose", -1.0)
	Fx.text(goose_at, "HONK! HONK!", Fx.AMBER, 50.0)
	Fx.shake(0.18)
	await get_tree().create_timer(0.5).timeout
	if is_instance_valid(s):
		add_decor(s.pos + Vector2(10, 18), "key_iron" if PixelFigure.exists("key_iron") else "bone")
		await _walk_to(s, lane_top, 210.0)
		remove_prop(s)
	G.cam_look = null
	for p in away:
		if is_instance_valid(p): p.visible = true; p.add_to_group("interact")
	if is_instance_valid(peep): peep.queue_free()
	hide_hunter = false
	_straw(hay)
	if is_instance_valid(at_hay): at_hay.add_to_group("interact")
	watching = false
	G.dusk = old_dusk
	WorldBuilder.apply_darkness(self)
	pl.frozen = false
	done.call()

## Straw thrown up where he dives in.
func _straw(p: Vector2) -> void:
	var c := CPUParticles3D.new()
	var q := QuadMesh.new(); q.size = Vector2(0.14, 0.03)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("c2a054"); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m; c.mesh = q
	c.one_shot = true; c.explosiveness = 0.9; c.amount = 22; c.lifetime = 0.8
	c.direction = Vector3(0, 1, 0.4); c.spread = 55.0; c.initial_velocity_min = 1.6; c.initial_velocity_max = 3.2; c.gravity = Vector3(0, -7, 0)
	c.angle_max = 180.0
	c.position = Fx.to3(p, 0.5)
	add_child(c); c.emitting = true
	c.finished.connect(c.queue_free)

func _walk_to(p: Prop, goal: Vector2, speed: float) -> void:
	var path := find_path(p.pos, goal, 9.0, p, 1200.0)
	if path.is_empty(): path = [goal]
	var fin := [false]
	p.walk(path, speed, func(): fin[0] = true)
	var guard := 0.0
	while not fin[0] and guard < 30.0 and is_instance_valid(p):
		await get_tree().process_frame
		guard += get_process_delta_time()
