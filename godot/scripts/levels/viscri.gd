## Viscri (Deutsch-Weißkirch): one painted map (sprites/Scenes/viscri/, a Nano Banana picture finished to match
## Sighișoara, tools/viscri_town_style.py.txt). The white church in its ring wall on the hill, the lane down to the wide
## street, Lorena's blue house, the smithy, the butcher, the goose pen, the old barn. Walk mask and cut-outs:
## tools/viscri_mask_and_cutouts.py.txt. Positions are px of the 2576x1449 picture. Quest: The Silent Dogs.
## The village generated from the survey is kept in tools/old_levels/.
extends PaintedLevel

const AT := {
	"spawn": Vector2(110, 1190), "azorel": Vector2(70, 1205), "west": Vector2(45, 1215),
	"lorena": Vector2(1325, 1030), "lorenagate": Vector2(1388, 1012), "butcher": Vector2(930, 1045), "smith": Vector2(1530, 1000),
	"goosewife": Vector2(1640, 800), "geese": Vector2(1610, 745), "pen": Vector2(1680, 690), "caretaker": Vector2(1040, 640),
	"dog": Vector2(470, 1062), "scraps": Vector2(1545, 745), "barn": Vector2(1570, 565), "cryptdoor": Vector2(606, 572),
	"greta": Vector2(1052, 232), "georg": Vector2(1095, 345), "children": Vector2(1010, 420), "church": Vector2(872, 432),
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

func P(k: String) -> Vector2: return pv(AT[k])

func build() -> void:
	title = "VISCRI"
	subtitle = "Deutsch-Weißkirch · The village with the white church"
	quest = VisQuest.new()
	rng = NetRandom.new(1185)
	paint_setup("res://sprites/Scenes/viscri/viscri.png", "res://sprites/Scenes/viscri/walk.png", 2576, 1449, 1.6)
	cam_size = 792.0 * Fx.S
	occ_dir = "res://sprites/Scenes/viscri/occ/"
	occ_alpha = 0.62
	by_hour = true
	ground = Color("4a5a34")
	smokes = [[Vector2(495, 836), 0.9], [Vector2(1313, 788), 1.0], [Vector2(1455, 770), 0.8], [Vector2(2022, 646), 0.9], [Vector2(478, 1352), 0.7], [Vector2(919, 1312), 0.8], [Vector2(1364, 1270), 0.7]]
	glows = [[Vector2(1492, 905), 60.0], [Vector2(1265, 938), 26.0], [Vector2(1312, 938), 26.0], [Vector2(450, 980), 24.0], [Vector2(705, 952), 24.0],
		[Vector2(1800, 822), 24.0], [Vector2(1985, 783), 24.0], [Vector2(960, 580), 34.0], [Vector2(875, 380), 30.0]]
	spawn = P("spawn")
	barn_at = P("barn"); goose_at = P("pen"); lane_top = pv(TRAIL[-1])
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
	for i in DOGS.size(): add_decor(pv(DOGS[i]), "dog_bark" if barking else "dog_sleep", 18.0, i % 2 == 0)
	for i in TRAIL.size():
		if not barking or i % 3 == 0: add_decor(pv(TRAIL[i]), "scraps" if i % 2 == 0 else "bone")
	add_prop("clue", "scraps", "Meat scraps", P("scraps"), "E   Look at the scraps")
	add_prop("task", "barn", "Old barn", barn_at + Vector2(0, 20), "E   Watch the barn")
	add_prop("task", "cryptdoor", "Cellar door", P("cryptdoor"), "E   Open the cellar door")

func _ways() -> void:
	add_prop("troita", "troita", "Troiță", P("troita"), "E   Pray at the troiță")   # the painted roadside cross
	road_prop = add_prop("task", "road", "Road to Criț", P("road"), "E   Take the road south")
	add_trigger(pr(1800, 1428, 1980, 1449), func(): quest.use(road_prop))

## Where Matei runs home to: down the main street.
func church_lane() -> Vector2: return P("lane")

## The bag behind the old barn (Road.BAGS is in the old survey's coordinates).
func place(_p: Vector2) -> Vector2: return pp(1690, 520)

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
	pl.visible = false   # he is down in the hay: only his eyes show
	var peep := add_decor(barn_at + Vector2(0, 18), "haystack_plain", 0.0)
	# the village is asleep behind its shutters: nobody is out to see the sexton, or to talk to the hunter
	var away: Array = []
	for p in props:
		if is_instance_valid(p) and p.kind == "npc" and p.visible:
			p.visible = false; p.remove_from_group("interact"); away.append(p)
	pl.pos = barn_at + Vector2(0, 10)
	var old_dusk := G.dusk
	G.dusk = 0.85
	WorldBuilder.apply_darkness(self)
	var start := pp(1640, 1010)
	var s := add_prop("npc", "watchsexton", "", start, "", Color("3a3430"))
	s.remove_from_group("interact")
	s.set_solid(false)
	G.cam_look = s
	var stops := [pp(1600, 880), pp(1565, 780), pp(1555, 690)]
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
	pl.visible = true
	watching = false
	G.dusk = old_dusk
	WorldBuilder.apply_darkness(self)
	pl.frozen = false
	done.call()

func _walk_to(p: Prop, goal: Vector2, speed: float) -> void:
	var path := find_path(p.pos, goal, 9.0, p, 1200.0)
	if path.is_empty(): path = [goal]
	var fin := [false]
	p.walk(path, speed, func(): fin[0] = true)
	var guard := 0.0
	while not fin[0] and guard < 30.0 and is_instance_valid(p):
		await get_tree().process_frame
		guard += get_process_delta_time()
