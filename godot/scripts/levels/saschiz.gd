## Saschiz (Keisd): the great church with its boarded fighting floor, the clock tower the neighbours envy, the inn, the
## potters' street, vineyards, and the path up to the giants' fortress on the wooded hill. Built in Blender,
## tools/blender/town/saschiz.py. Quest: The Missing Children.
extends ModelledVillage

var mob_at := Vector2.ZERO
var kids: Array = []                 # the three behind the hunter, until they see Ilinca
var kid_spots: Array[Vector2] = []
var brawlers: Array[Enemy] = []

func build() -> void:
	title = "SASCHIZ"
	subtitle = "Keisd · The Missing Children"
	quest = SxQuest.new()
	arrive_flag = "sx_arrive"
	rng = NetRandom.new(1347)
	by_hour = true; pace = 1.15
	cam_size = 860.0 * Fx.S
	lay("saschiz")
	ground = Color("4a5a34")
	spawn = at(2112, 1385)   # the road from Criț comes in from the south
	spots["shop"] = at(1395, 800); spots["shop_painted"] = true   # Michael the potter, between the two stalls
	spots["cart"] = at(1230, 880)
	_lights()
	_people()
	_clues()
	_ways()

func _people() -> void:
	var ilinca := at(1660, 790)
	add_prop("npc", "ilinca", "Ilinca · Potter", ilinca, "E   Speak with Ilinca", Color("5a6a8a"))
	mob_at = at(985, 775)
	if not G.side_has("sx_brawl"):
		add_prop("npc", "mob", "Hannes the smith", mob_at, "E   Speak with Hannes", Color("6a3a30"))
		for o in [Vector2(-90, 40), Vector2(95, 30), Vector2(20, 95)]: add_decor(mob_at + o, "lantern")
	add_torch(mob_at, 260.0, Color(1, 0.55, 0.25), 0.7)
	var ch := add_prop("task", "church_door", "The church door", at(1253, 680), "E   Go into the church")
	ch.set_meta("goto", "saschiz_church"); ch.set_meta("back", at(1253, 704))
	add_prop("troita", "troita", "Troiță", at(1500, 862), "E   Pray at the troiță")
	for i in 3: kid_spots.append(ilinca + Vector2(-190 + i * 80, 110))
	if G.side_has("sx_giant") and not G.side_has("sx_done"):   # they have walked down the hill with the hunter
		_bring_them.call_deferred()
	elif G.side_has("sx_done"):
		for i in 3: add_prop("npc", "kid%d" % (i + 1), ["Paul", "Ioana", "Andrei"][i], kid_spots[i], "E   Speak", Color("6a5a40"))

func _bring_them() -> void:
	kids = SxQuest.children_behind(self, G.player.pos)

## Close to Ilinca they let go of the hunter and run to her.
func _process(dt: float) -> void:
	super(dt)
	if kids.is_empty() or G.player.pos.distance_to(spots["ilinca"]) > 330.0: return
	for i in 3:
		if not is_instance_valid(kids[i]): continue
		kids[i].follow(false)
		kids[i].walk(find_path(kids[i].pos, kid_spots[i], 8.0, kids[i], 300.0), 190.0)
	kids = []

func _clues() -> void:
	add_prop("clue", "tracks", "Footprints", at(612, 1062), "E   Look at the footprints")
	add_prop("clue", "clayhorse", "Clay horse", at(300, 1150), "E   Look at the clay figure")
	add_prop("clue", "stones", "Stacked stones", at(330, 660), "E   Look at the stones")
	add_prop("task", "carts", "The neighbours' carts", at(2280, 842), "E   Look at the carts")

func _ways() -> void:
	var hill := at(92, 352)
	SxQuest.hill_path = hill
	add_decor(at(130, 350), "lantern", 12.0)
	add_torch(at(130, 350), 220.0, Color(1, 0.65, 0.35), 0.7)
	add_prop("task", "hill", "Path to the fortress", hill, "E   Climb to the fortress")
	add_trigger(area(0, 215, 34, 380), func(): if G.side_has("sx_brawl"): Loader.goto_level("uriasi"))
	var road := add_prop("task", "road", "The road west", at(50, 1034), "E   Take the road west")
	add_trigger(area(0, 960, 14, 1110), func(): quest.use(road))

func _lights() -> void:
	smoking([Vector2(526, 658), Vector2(311, 695), Vector2(1668, 542), Vector2(1863, 532), Vector2(1764, 879), Vector2(1937, 937), Vector2(2154, 913), Vector2(311, 1071), Vector2(721, 1063), Vector2(1145, 1058), Vector2(2392, 1195)])
	lit([Vector2(279, 882), Vector2(337, 879), Vector2(497, 861), Vector2(537, 858), Vector2(662, 855), Vector2(701, 853), Vector2(1636, 729), Vector2(1692, 726), Vector2(1829, 716), Vector2(1884, 713), Vector2(2030, 701), Vector2(2070, 697), Vector2(2113, 695), Vector2(1670, 1058), Vector2(1722, 1072), Vector2(1832, 1109), Vector2(1884, 1125), Vector2(2129, 1097), Vector2(2187, 1095), Vector2(2283, 1087), Vector2(2326, 1082), Vector2(2371, 1079), Vector2(264, 1266), Vector2(322, 1263), Vector2(461, 1259), Vector2(500, 1255), Vector2(541, 1253), Vector2(679, 1253), Vector2(737, 1251), Vector2(887, 1245), Vector2(949, 1243), Vector2(1101, 1239), Vector2(1157, 1238), Vector2(1322, 1254), Vector2(1379, 1258), Vector2(1525, 1279), Vector2(1563, 1283), Vector2(1603, 1287), Vector2(2355, 1386), Vector2(2413, 1382), Vector2(1739, 793)])

func brawl() -> void:
	Audio.sfx("hit", -4.0, 0.8)
	Hud.banner("A BRAWL", "Fists only. Nobody here wants to hurt anybody. Much.")
	for p in props.duplicate():
		if p.id == "mob": remove_prop(p)
	var left := [4]
	for o in [Vector2(-120, 0), Vector2(120, 20), Vector2(0, 120), Vector2(40, -110)]:
		var e := spawn_enemy("brawler", mob_at + o)
		brawlers.append(e)
		e.died.connect(func(_e):
			left[0] -= 1
			if left[0] == 0: _end_brawl())

func _end_brawl() -> void:
	await G.wait(1.2)
	for e in brawlers:
		if is_instance_valid(e): e.queue_free()
	brawlers.clear()
	quest.after_brawl()
