## Sighișoara: the whole upper citadel as one painted map (Nano Banana render 2720x1530, upscaled 2x with Real-ESRGAN x4plus, 2026-12-19,
## sprites/Scenes/sig_city/). Orthographic camera on the picture. Walkable ground is a mask over the map
## (sprites/Scenes/sig_city/walk_mask.png, one cell = 6 painting pixels, white = walkable); everything else is solid.
## Tall things (Clock Tower, churches, the covered stair, trees) are cut out of the same picture and laid half
## see-through over the hunter when he walks behind them.
## Act I: the bacon thieves (SigQuest). Act III: the last night and the wedding of the dead (FinQuest).
## The old generated town is kept in tools/old_levels/.
extends Level

const PAINTING := "res://sprites/Scenes/sig_city/sig_city.png"
const MASK := "res://sprites/Scenes/sig_city/walk_mask.png"
const PW := 2720.0
const PH := 1530.0
const CELL := 6.0
const SX := 1.6                       # map pixels per painting pixel, across
var SY := SX / sin(deg_to_rad(Fx.PITCH))   # and down the picture
var painted := true
var reach_by_mask := true
var cam_size := 792.0 * Fx.S          # the screen shows 792 map pixels of height; the camera follows the hunter

## Things the hunter can walk behind: outline in the painting and the line where it stands on the ground.
const OCCLUDERS := [
	{"id": "clock_tower", "base": 1425.0, "poly": [Vector2(1395, 800), Vector2(1420, 800), Vector2(1440, 960), Vector2(1520, 1080), Vector2(1520, 1425), Vector2(1300, 1425), Vector2(1300, 1080), Vector2(1370, 960)]},
	{"id": "monastery", "base": 1230.0, "poly": [Vector2(1717, 1096), Vector2(1884, 1078), Vector2(1880, 1045), Vector2(1896, 950), Vector2(1906, 950), Vector2(1921, 1045), Vector2(1918, 1090), Vector2(2010, 1068), Vector2(2064, 1138), Vector2(2072, 1300), Vector2(1760, 1374), Vector2(1688, 1330), Vector2(1686, 1180)]},   # base: he is behind it only north of this; the lane by the wall runs in front
	{"id": "stair_roof", "base": 775.0, "poly": [Vector2(585, 480), Vector2(650, 470), Vector2(820, 700), Vector2(810, 775), Vector2(740, 775), Vector2(575, 545)]},
	{"id": "sq_tree", "base": 760.0, "poly": [Vector2(1620, 560), Vector2(1780, 560), Vector2(1800, 680), Vector2(1730, 760), Vector2(1660, 760), Vector2(1610, 680)]},
	{"id": "church_tree", "base": 1240.0, "poly": [Vector2(1550, 1040), Vector2(1720, 1040), Vector2(1730, 1160), Vector2(1660, 1240), Vector2(1600, 1240), Vector2(1545, 1160)]},
	{"id": "dracul", "base": 1190.0, "poly": [Vector2(990, 900), Vector2(1190, 890), Vector2(1270, 1000), Vector2(1270, 1190), Vector2(1000, 1190)]},
	{"id": "south_tower", "base": 1300.0, "poly": [Vector2(548, 1166), Vector2(566, 1195), Vector2(646, 1285), Vector2(640, 1300), Vector2(500, 1300), Vector2(494, 1288), Vector2(532, 1195)]},
	{"id": "east_tower", "base": 1272.0, "poly": [Vector2(2165, 1138), Vector2(2182, 1160), Vector2(2246, 1250), Vector2(2240, 1272), Vector2(2090, 1272), Vector2(2084, 1250), Vector2(2148, 1160)]},
	{"id": "west_south_row", "base": 1195.0, "poly": [Vector2(240, 965), Vector2(280, 930), Vector2(430, 922), Vector2(600, 932), Vector2(690, 918), Vector2(760, 912), Vector2(990, 902), Vector2(1110, 898), Vector2(1280, 1000), Vector2(1280, 1195), Vector2(300, 1195), Vector2(240, 1110)]},
	{"id": "west_gate", "base": 1458.0, "poly": [Vector2(1170, 1305), Vector2(1235, 1262), Vector2(1325, 1262), Vector2(1330, 1458), Vector2(1180, 1458)]},
	{"id": "north_row", "base": 645.0, "poly": [Vector2(1600, 470), Vector2(1700, 428), Vector2(1860, 470), Vector2(1870, 645), Vector2(1600, 645)]},
	{"id": "north_west_row", "base": 705.0, "poly": [Vector2(1280, 430), Vector2(1350, 440), Vector2(1560, 480), Vector2(1610, 600), Vector2(1580, 705), Vector2(1280, 705)]},
	{"id": "north_lane_row", "base": 500.0, "poly": [Vector2(1150, 330), Vector2(1330, 340), Vector2(1330, 500), Vector2(1150, 500)]},
	{"id": "hill_church", "base": 470.0, "poly": [Vector2(300, 40), Vector2(740, 40), Vector2(740, 470), Vector2(290, 470)]},
]

static var dracul_door := Vector2.ZERO   # the door of Casa Vlad Dracul; draculhouse puts the hunter back here
static var cellar_door := Vector2.ZERO   # the cellar under the Butchers' Tower; the cellar puts him back here
static var crate_hole := Vector2.ZERO   # where the spiriduși's stair from the deepest cellar comes out, behind the salt crate

var butcher: Prop
var butcher_at_tower := Vector2.ZERO
var _escort := false
var _occ: Array = []   # [{base, x0, x1, top, node}]
var _paint_mats: Array = []
var _glows: Array = []   # StandardMaterial3D of each lantern glow
var _lit := -1.0
var _birds: Array = []   # [node, kind, phase, speed]: pigeons round the spire, and a flock now and then
var _flock_t := 6.0
var _crow: Node3D   # the crow on its post by the Clock Tower, until shooed
var _bell_t := 40.0
var _caw_t := 12.0

var finale := false
var follower: Prop           # Azorel, at heel
var lorena_p: Prop
var mort: VampireBoss
var night := false
var night_t := 0.0
var bell_cd := 0.0
var _fin_t := 0.0
const DAWN_AFTER := 100.0

## A point of the painting, in map pixels.
func pp(x: float, y: float) -> Vector2: return Vector2(x * SX, y * SY)

## Where things stand, in painting pixels.
const SQUARE := Vector2(1650, 900)
const AT := {
	"spawn": Vector2(1560, 950), "azorel": Vector2(1503, 963), "notice": Vector2(1480, 780), "stall": Vector2(1345, 925),
	"keys": Vector2(1203, 900), "crow": Vector2(1600, 1010), "dracul": Vector2(1233, 1222), "vlad": Vector2(1378, 1490),
	"travel": Vector2(1378, 1430),
	# the butchers' quarter at the Butchers' Tower, in the north-west
	"thomas_tower": Vector2(305, 830), "wife": Vector2(278, 800), "hearth": Vector2(248, 780), "mihai": Vector2(225, 957),
	"flour": Vector2(205, 826), "grating": Vector2(162, 798), "hook": Vector2(192, 780), "smoke": Vector2(232, 845),
	"cellar": Vector2(158, 786), "sign": Vector2(160, 780), "crate": Vector2(140, 812),
	# act III
	"captain": Vector2(262, 850), "tower": Vector2(2547, 621), "bell": Vector2(1470, 1010), "priest": Vector2(1450, 830),
	"joimarita": Vector2(1875, 975), "baron": Vector2(1797, 861), "lorena": Vector2(1700, 985), "stair": Vector2(813, 777),
}
## Lanterns and lit doors that glow on the painting after dark: painting point and reach.
const GLOWS := [
	[Vector2(1233, 1215), 90], [Vector2(250, 790), 80], [Vector2(2547, 615), 90], [Vector2(1470, 1005), 80], [Vector2(1378, 1440), 100],
	[Vector2(1340, 870), 70], [Vector2(1730, 890), 70], [Vector2(1950, 885), 70], [Vector2(1650, 930), 110], [Vector2(1700, 1335), 70],
	[Vector2(370, 450), 80], [Vector2(1910, 285), 70], [Vector2(600, 938), 70], [Vector2(300, 945), 70], [Vector2(700, 1228), 70],
	[Vector2(1000, 1218), 70], [Vector2(2330, 860), 70], [Vector2(2250, 1060), 70], [Vector2(200, 825), 70], [Vector2(805, 770), 60],
]
## The Butchers' Tower's smoke mouths: the smoke comes down into the yard instead of going up (the fourth clue).
const SMOKE_MOUTHS := [Vector2(62, 680), Vector2(128, 672)]
## Chimneys that smoke (painting points, where the chimney tops are).
const CHIMNEYS := [Vector2(348, 948), Vector2(465, 938), Vector2(513, 943), Vector2(855, 930), Vector2(918, 940), Vector2(1022, 1250),
	Vector2(1147, 1253), Vector2(1733, 186), Vector2(1860, 378), Vector2(1438, 350), Vector2(1988, 538), Vector2(2100, 638), Vector2(2490, 703)]
const OCC_ALPHA := 0.62   # how much of a building stays when the hunter is behind it
const SPIRE := Vector2(1408, 830)   # the top of the Clock Tower's spire: pigeons circle it
const FOLK := [Vector2(1580, 830), Vector2(1905, 819), Vector2(1250, 1230)]

func build() -> void:
	title = "SIGHIȘOARA"
	subtitle = "The citadel on the hill · Autumn, Anno MDXXI"
	finale = FinQuest.on()
	quest = FinQuest.new() if finale else SigQuest.new()
	if finale: subtitle = "The citadel on the hill · The wedding of the dead"
	size = Vector2(PW * SX, PH * SY)
	spawn = pp(AT.spawn.x, AT.spawn.y)
	ground = Color("6b6258")
	tile = ""
	rng = NetRandom.new(1191)
	add_block(Rect2(-200, -200, size.x + 400, 200), "hidden", 0.0)
	add_block(Rect2(-200, size.y, size.x + 400, 200), "hidden", 0.0)
	add_block(Rect2(-200, 0, 200, size.y), "hidden", 0.0)
	add_block(Rect2(size.x, 0, 200, size.y), "hidden", 0.0)
	_walls_from_mask()
	add_block(Rect2(pp(100, 765), pp(30, 22)), "hidden", 0.0)   # the painted salt crate by the Butchers' Tower
	cellar_door = P("cellar")
	crate_hole = P("crate") + Vector2(40, 50)
	dracul_door = P("dracul")
	spots["church"] = pp(700, 640)
	spots["shop"] = pp(1725, 975)   # Meister Georg the cutler, at the striped stall painted in the square
	spots["shop_painted"] = true
	if not finale:   # the church on the hill is open from the start; in the last act the stair waits for the wedding
		add_trigger(Rect2(pp(590, 495), pp(50, 18)), to_church)
		add_trigger(Rect2(pp(335, 440), pp(70, 14)), to_church)
	if finale: _finale()
	else: _tutorial()

func P(k: String) -> Vector2: return pp(AT[k].x, AT[k].y)

## By the cellar door in the Butchers' Tower yard: up from the cellar, or waking after a fall in it.
static func yard_spot() -> Vector2: return Vector2(AT["cellar"].x * SX, AT["cellar"].y * SX / sin(deg_to_rad(Fx.PITCH))) + Vector2(0, 60)

## Where the hunter stands when he comes back down from the church.
static func church_spot() -> Vector2: return Vector2(700.0 * SX, 640.0 * SX / sin(deg_to_rad(Fx.PITCH)))

## Solid ground everywhere the mask is black, as a shell of rectangles two cells thick round the walkable ground.
func _walls_from_mask() -> void:
	var img := (load(MASK) as Texture2D).get_image()
	var w := img.get_width(); var h := img.get_height()
	var open := PackedByteArray(); open.resize(w * h)
	for y in h:
		for x in w: open[y * w + x] = 1 if img.get_pixel(x, y).r > 0.5 else 0
	var shell := PackedByteArray(); shell.resize(w * h)
	for y in h:
		for x in w:
			if open[y * w + x] == 1: continue
			var near := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var nx := x + dx; var ny := y + dy
					if nx >= 0 and ny >= 0 and nx < w and ny < h and open[ny * w + nx] == 1: near = true
			if near: shell[y * w + x] = 1
	var prev: Dictionary = {}   # "x0:x1" -> start row; runs along each row, runs of one width stacked into one box
	for y in h + 1:
		var cur: Dictionary = {}
		if y < h:
			var x := 0
			while x < w:
				if shell[y * w + x] == 1:
					var x0 := x
					while x < w and shell[y * w + x] == 1: x += 1
					cur["%d:%d" % [x0, x]] = prev.get("%d:%d" % [x0, x], y)
				else: x += 1
		for k in prev:
			if not cur.has(k):
				var p: PackedStringArray = k.split(":")
				var r0: int = prev[k]
				var b := add_block(Rect2(pp(p[0].to_float() * CELL, r0 * CELL), pp((p[1].to_float() - p[0].to_float()) * CELL, (y - r0) * CELL)), "hidden", 0.0)
				b.shape.free(); b.erase("shape")   # kept for the pathfinder and is_free(); MaskWalls is what stops feet
		prev = cur
	MaskWalls.lay(self, open, w, h, pp(CELL, CELL))

# ------------------------------------------------------------------ act I: the bacon thieves

func _tutorial() -> void:
	add_prop("npc", "azorel", "Azorel", P("azorel"), "E   Speak to Azorel", Color("d8d0c0"))
	add_decor(P("notice") + Vector2(0, -16), "town_notice", 20.0)
	add_block(Rect2(P("notice") + Vector2(-44, -34), Vector2(88, 26)), "hidden", 0.0)   # the board's legs and frame are solid
	add_prop("task", "notice", "Notice board", P("notice") + Vector2(0, 30), "E   Read the notice board")
	if not G.side_has("sig_keys"):
		add_decor(P("keys"), "crate", 18.0)
		add_prop("task", "watch_keys", "Watchman's chest", P("keys") + Vector2(0, 28), "E   Pick up dropped keys & open chest")
	if not G.side_has("sig_crow"):
		_crow = add_decor(P("crow"), "crow", 10.0)
		add_prop("task", "clock_crow", "Clock Tower crow", P("crow") + Vector2(0, 24), "E   Shoo the crow")
	add_prop("npc", "vlad", "Vlad Laurențiu · Merchant", P("vlad"), "E   Speak with Vlad Laurențiu", Color("4a5a6a"))
	add_prop("troita", "travel", "The Clock Tower gate", P("travel"), "E   Set out from the Clock Tower gate")
	butcher_at_tower = P("thomas_tower")
	butcher = add_prop("npc", "butcher", "Meister Thomas · Guild master", butcher_at_tower if G.side_has("sig_job") else P("stall"), "E   Speak with Meister Thomas", Color("6a3a30"))
	if G.side_has("sig_job"): spots["butcher"] = butcher_at_tower
	add_prop("task", "portrait", "Casa Vlad Dracul", P("dracul"), "E   Look into Casa Vlad Dracul")
	add_torch(P("dracul") + Vector2(0, 20), 260.0, Color(1, 0.6, 0.3), 0.8)
	# the butchers' quarter by the tower
	add_prop("npc", "butcherwife", "Frau Gertrud", P("wife"), "E   Speak with Frau Gertrud", Color("5a4a5a"))
	add_prop("npc", "child", "Mihai", P("mihai"), "E   Speak with Mihai", Color("6a5a40"))
	# the hearth, the smoking hook, the cellar grating, the cellar door, the ox-head sign, the salt crate and the flour prints are painted into the map
	add_prop("task", "hearth", "Hearth", P("hearth"), "E   Look at the hearth")
	add_torch(pp(248, 735), 160.0, Color(1, 0.55, 0.25), 0.6)
	for c in ["flour", "grating", "hook"]:
		add_prop("clue", c, "", P(c), "E   Examine")
	var breath := Node3D.new()   # the painted cellar grating breathes out into the yard
	breath.position = Fx.to3(P("grating") + Vector2(0, -14), 0.01)
	add_child(breath)
	Atmosphere.smoke(breath)
	add_prop("clue", "smoke", "", P("smoke"), "E   Examine")
	add_prop("task", "cellar", "Cellar door", cellar_door, "E   Try the cellar door")
	add_prop("task", "sign", "Guild sign", P("sign"), "E   Look at the guild sign")
	add_prop("task", "crate", "Crate", P("crate"), "E   Look at the crate")
	for i in FOLK.size():
		add_prop("npc", "folk_%d" % [1, 2, 4][i], ["Lukas, night watch", "Katharina", "Rozalia"][i], pp(FOLK[i].x, FOLK[i].y), "E   Speak with " + ["the watchman", "the egg woman", "the woman at the gate"][i])   # not folk_3: Hans looks too much like Meister Thomas

## After giving the job Meister Thomas walks with the hunter to the Butchers' Tower and waits at Gertrud's door.
func butcher_to_tower() -> void:
	spots["butcher"] = butcher_at_tower
	if not is_instance_valid(butcher): return
	_escort = true
	butcher.follow(true)

func _escort_step() -> void:
	if not _escort or not is_instance_valid(butcher) or not is_instance_valid(G.player): return
	if G.player.pos.distance_to(butcher_at_tower) > 420.0: return
	_escort = false
	butcher.follow(false)
	butcher.walk(find_path(butcher.pos, butcher_at_tower, 8.0, butcher), 90.0)

# ------------------------------------------------------------------ act III: the last night and the morning after

func ambient() -> Color:
	if not finale: return Color(1, 1, 1)
	if night: return Color(0.2, 0.22, 0.34)
	if G.side_has("fin_dawn"): return Color(0.88, 0.68, 0.5)   # sunrise on a wedding morning
	return Color(0.95, 0.9, 0.82).lerp(Color(0.12, 0.14, 0.3), 0.7)

func _finale() -> void:
	var has := func(f: String) -> bool: return G.side_has(f)
	follower = add_prop("npc", "azorel", "Azorel", P("azorel"), "E   Azorel", Color("d8d0c0"))
	add_prop("troita", "travel", "The Clock Tower gate", P("travel"), "E   Set out from the Clock Tower gate")
	add_prop("npc", "captain", "The spiriduș captain", P("captain"), "E   Speak with the captain")
	add_prop("npc", "butcher", "Meister Thomas · Guild master", P("thomas_tower"), "E   Speak with Meister Thomas", Color("6a3a30"))
	add_decor(P("hearth") + Vector2(40, -10), "hams_rack", 30.0)
	add_torch(P("dracul") + Vector2(0, 20), 260.0, Color(1, 0.6, 0.3), 0.8)
	if has.call("fin_lorena"):
		add_prop("npc", "baron", "The baron of Biertan", P("baron"), "E   Speak with the baron", Color("5a2030"))
	add_prop("task", "dracul_door", "Casa Vlad Dracul", dracul_door, "E   Go into the house with the dragon")
	add_decor(P("tower") + Vector2(-40, -20), "garlic_braid"); add_decor(P("tower") + Vector2(40, -20), "garlic_braid", 0.0, true)
	add_prop("task", "tower", "The Tinsmiths' Tower", P("tower"), "E   Unlock the tower")
	if has.call("fin_lorena"): lorena_p = add_prop("npc", "lorena", "Lorena", P("lorena"), "E   Speak with Lorena", Color("5a3a30"))
	add_decor(P("bell") + Vector2(0, -30), "bell_rope")
	add_prop("task", "bell", "The Clock Tower bell", P("bell"), "E   Ring the bell")
	if has.call("fin_dawn"):   # the wedding of the dead wants three things
		add_prop("npc", "bvlad", "Vlad Laurențiu", P("vlad"), "E   Speak with Vlad")
		add_prop("npc", "bmagda", "Magda", P("vlad") + Vector2(110, 0), "E   Speak with Magda")
		add_prop("npc", "finpriest", "Father Bálint", P("priest"), "E   Wake the priest", Color("3a3430"))
		add_decor(P("joimarita") + Vector2(0, -30), "joimarita", 20.0)
		add_prop("task", "joimarita", "Joimărița", P("joimarita") + Vector2(0, 40), "E   Speak with Joimărița")
	add_prop("task", "stair", "The Scholars' Stair", P("stair"), "E   Climb to the Church on the Hill")

func midnight() -> void:
	night = true; night_t = 0.0
	WorldBuilder.apply_darkness(self)
	var b := _prop("baron")
	var at := b.pos if b else spawn
	if b: remove_prop(b)
	Audio.sfx("bell", -2.0, 0.6)
	Hud.banner("MIDNIGHT", "He warned you. Hold him until first light. The Clock Tower bell pins him.")
	mort = spawn_enemy("strigoi_mort", at, VampireBoss)
	Audio.set_music("music_vlad", -6.0)

func night_line() -> String:
	return "Hold him until first light. Ring the Clock Tower bell to pin him, then strike. (Dawn in %d s)" % ceili(maxf(0.0, DAWN_AFTER - night_t))

func bell_ready() -> bool: return night and is_instance_valid(mort) and mort.stun_t2 <= 0.0 and bell_cd <= 0.0

func ring_bell() -> void:
	if not night or not is_instance_valid(mort):
		G.start_dialogue("The Clock Tower bell", ["The rope of the great bell. Seven wooden figures up there keep the days of the week; tonight they are all looking down."])
		return
	if bell_cd > 0.0:
		Hud.toast("The bell is still swinging back.")
		return
	bell_cd = 8.0
	mort.stun_t2 = 4.5
	Audio.sfx("bell", 0.0, 0.6)
	Fx.shake(0.3)
	Fx.ring(mort.pos, Color(1, 0.85, 0.5, 0.9), 140.0, 0.6)
	Hud.toast("DONG. The bell's voice pins him where he stands. Strike!")

## Worn down, or simply outlasted: either way the sky is going grey.
func mort_down(v: VampireBoss) -> void:
	if not night: return
	night = false
	G.boss = null
	var at := v.pos
	v.queue_free()
	mort = null
	G.side_add("fin_dawn")
	G.start_dialogue("First light", [
		"(Grey over the Clock Tower. A cock, somewhere in the lower town. The thing in front of you stops in the middle of a step, like a man who has forgotten why he came into a room.)",
		"(Then it is only him again. On his knees on the cobbles, in a coat two hundred years old, with a bandaged hand.)",
		"The baron: Did I hurt anyone? (No.) You are sure. (Yes.) ...Thank you. That is twice I have had to ask a stranger that. I do not want there to be a third.",
		"Two hundred years, hunter. I never asked for one of them. All I ever wanted was to stand up in a church beside somebody.",
		"Lorena, from the tower steps, with her arms folded: Then somebody had better bury him properly. As a groom. It is what he is owed, and it is the only thing that will hold.",
		"(The wedding of the dead: the unmarried are buried in their wedding clothes, with a fir tree standing where the bride should. Biertan refused it to him in 1321.)",
		"The baron: (very quietly) I should like that. If it is not too much trouble.",
	], func():
		G.player.coins += 50
		Audio.set_music("music_hub", -9.0)
		Hud.toast("A wedding of the dead wants a fir tree, a priest and a table.")
		Loader.goto_level("sighisoara", at))

func _prop(pid: String) -> Prop:
	for p in props:
		if is_instance_valid(p) and p.id == pid: return p
	return null

# ------------------------------------------------------------------ the painting

func on_enter() -> void:
	# The painting is stored as 2x2 tiles (each a quarter of the picture, 4x the painting coordinates), since one
	# texture that large is past what a browser will take. Falls back to the single picture.
	var tiles := []
	for t in [["tl", 0, 0], ["tr", 1, 0], ["bl", 0, 1], ["br", 1, 1]]:
		var path := "res://sprites/Scenes/sig_city/tiles/sig_city_%s.png" % t[0]
		if not ResourceLoader.exists(path): tiles.clear(); break
		tiles.append([load(path), Rect2(t[1] * PW / 2.0, t[2] * PH / 2.0, PW / 2.0, PH / 2.0)])
	if tiles.is_empty(): tiles = [[load(PAINTING), Rect2(0, 0, PW, PH)]]
	for t in tiles:
		var r: Rect2 = t[1]
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(r.size.x * SX * Fx.S, r.size.y * SY * Fx.S)
		q.mesh = pm
		q.position = Fx.to3(pp(r.get_center().x, r.get_center().y), 0.002)
		q.material_override = _flat(t[0], false)
		_paint_mats.append(q.material_override)
		add_child(q)
	_add_glows()
	_add_smoke()
	_add_life()
	var all_occ: Array = OCCLUDERS.duplicate()
	# roofs over the far side of a street (tools/sig_city_grow_under_roofs.py.txt): the ground under them is walkable
	var aj := FileAccess.get_file_as_string("res://sprites/Scenes/sig_city/occ/auto.json")
	if aj != "":
		for a in JSON.parse_string(aj):
			var poly := PackedVector2Array()
			for v in a.poly: poly.append(Vector2(v[0], v[1]))
			all_occ.append({"id": a.id, "base": float(a.base), "poly": poly})
	for o in all_occ:   # cut out ahead of time by tools/sig_city_occluders.py.txt
		var baked := "res://sprites/Scenes/sig_city/occ/%s.png" % o.id
		if not ResourceLoader.exists(baked): continue
		var poly := PackedVector2Array(o.poly)
		var r := Rect2(poly[0], Vector2.ZERO)
		for v in poly: r = r.expand(v)
		var ri := Rect2i(int(r.position.x), int(r.position.y), int(ceil(r.size.x)), int(ceil(r.size.y))).intersection(Rect2i(0, 0, int(PW), int(PH)))
		var m := MeshInstance3D.new()
		var cm := PlaneMesh.new(); cm.size = Vector2(ri.size.x * SX * Fx.S, ri.size.y * SY * Fx.S)
		m.mesh = cm
		m.position = Fx.to3(pp(ri.position.x + ri.size.x / 2.0, ri.position.y + ri.size.y / 2.0), 0.004)
		m.material_override = _flat(load(baked), true)
		m.visible = false
		add_child(m)
		_occ.append({"base": o.base, "x0": r.position.x, "x1": r.end.x, "top": r.position.y, "node": m, "rect": Rect2(ri), "shade": true})

## Shooed: the crow takes off over the Clock Tower and is gone.
func crow_flies() -> void:
	if not is_instance_valid(_crow): return
	var tw := create_tween()
	tw.tween_property(_crow, "position", _crow.position + Vector3(2.5, 3.0, -6.0), 1.6).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(_crow, "scale", Vector3(0.6, 0.6, 0.6), 1.6)
	tw.tween_callback(_crow.queue_free)

## The town breathing: chimney smoke, pigeons round the Clock Tower spire, a flock crossing now and then.
func _add_life() -> void:
	for c in CHIMNEYS:
		var n := Node3D.new()
		n.position = Fx.to3(pp(c.x, c.y), 0.01)
		add_child(n)
		var sm := Atmosphere.smoke(n)
		sm.amount = 14
		sm.scale_amount_min = 1.3; sm.scale_amount_max = 2.1
		var g := Gradient.new()   # a thin grey thread against the roofs
		g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		g.colors = PackedColorArray([Color(0.5, 0.49, 0.48, 0), Color(0.45, 0.45, 0.45, 0.55), Color(0.4, 0.4, 0.42, 0)])
		sm.color_ramp = g
	for i in 5:
		_birds.append([_bird(), "pigeon", TAU * i / 5.0 + randf() * 0.4, 0.55 + randf() * 0.25])

## One small dark bird, a flat sprite on the picture; its wings beat by squashing it.
func _bird() -> MeshInstance3D:
	var img := Image.create(9, 5, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ink := Color(0.12, 0.11, 0.12, 0.95)
	for p in [Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 3), Vector2i(6, 2), Vector2i(7, 2), Vector2i(8, 1)]:
		img.set_pixelv(p, ink)
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(9 * 3.6 * Fx.S, 5 * 3.6 * Fx.S)
	m.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.no_depth_test = true
	mat.render_priority = 30
	m.material_override = mat
	add_child(m)
	return m

func _life_step(dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for b in _birds:
		var m: MeshInstance3D = b[0]
		if b[1] == "pigeon":   # a loose ring round the spire, a little above it on the picture
			var a: float = b[2] + t * b[3]
			m.position = Fx.to3(pp(SPIRE.x + cos(a) * 55.0, SPIRE.y - 20.0 + sin(a) * 24.0), 0.02)
		else:   # a flock bird crossing the screen
			b[2] += dt
			m.position += Vector3(b[3], 0, -b[3] * 0.18) * dt
			if b[2] > 14.0: m.visible = false
		m.scale = Vector3(1, 1, 0.45 + 0.55 * absf(sin(t * 9.0 + b[2] * 3.0)))
	_birds = _birds.filter(func(b): return b[0].visible or b[1] == "pigeon")
	_flock_t -= dt
	if _flock_t <= 0.0 and is_instance_valid(G.player):   # a flock passes over, starting off the left edge of the screen
		_flock_t = 18.0 + randf() * 14.0
		var start := Fx.to3(G.player.pos + Vector2(-760, -260 + randf() * 300.0), 0.02)
		for i in 6:
			var m := _bird()
			m.position = start + Vector3(-absf(i - 2.5) * 0.25, 0, (i - 2.5) * 0.22)
			_birds.append([m, "flock", 0.0, 1.6 + randf() * 0.2])
	_bell_t -= dt
	if _bell_t <= 0.0:   # the Clock Tower strikes; the crows answer
		_bell_t = 75.0 + randf() * 30.0
		Audio.sfx("bell", -16.0, 0.9)
	_caw_t -= dt
	if _caw_t <= 0.0:
		_caw_t = 20.0 + randf() * 25.0
		Audio.sfx("crow", -20.0, 0.9 + randf() * 0.2)

## Warm pools of light, added onto the painting; they only show once the light goes.
func _add_glows() -> void:
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64; gt.height = 64
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 0.78, 0.45, 1), Color(1, 0.6, 0.3, 0.45), Color(1, 0.5, 0.2, 0)])
	gt.gradient = g
	for gl in GLOWS:
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(gl[1] * 2.0 * SX * Fx.S, gl[1] * 2.0 * SY * Fx.S)
		m.mesh = pm
		m.position = Fx.to3(pp(gl[0].x, gl[0].y), 0.003)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = gt
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.disable_fog = true
		mat.albedo_color = Color(1, 1, 1, 0)
		m.material_override = mat
		m.visible = false
		add_child(m)
		_glows.append(m)

func _add_smoke() -> void:
	for at in SMOKE_MOUTHS:
		var n := Node3D.new()
		n.position = Fx.to3(pp(at.x, at.y), 0.01)
		add_child(n)
		var p := Atmosphere.smoke(n)
		p.direction = Vector3(0.35, 0, 1)   # drifting down the picture, into the yard
		p.spread = 20.0
		p.gravity = Vector3(0.05, 0, 0.12)
		p.initial_velocity_min = 0.12; p.initial_velocity_max = 0.25
		p.amount = 40
		p.scale_amount_min = 1.6; p.scale_amount_max = 2.6
		var g := Gradient.new()   # thicker and darker than cellar-grating smoke, so it reads against the white tower
		g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		g.colors = PackedColorArray([Color(0.42, 0.4, 0.38, 0), Color(0.38, 0.37, 0.36, 0.7), Color(0.32, 0.32, 0.34, 0)])
		p.color_ramp = g

## The painting and its glows follow the hour the level asks for (day, dusk, midnight, dawn).
func _light_painting() -> void:
	var a := ambient()
	var lum := a.r * 0.3 + a.g * 0.59 + a.b * 0.11
	if absf(lum - _lit) < 0.002 and _lit >= 0.0: return
	_lit = lum
	var t := Color(minf(a.r * 1.5, 1.0), minf(a.g * 1.5, 1.0), minf(a.b * 1.5, 1.0)) if lum < 0.95 else Color.WHITE
	for pm in _paint_mats: pm.albedo_color = t
	for o in _occ: o.node.material_override.albedo_color = Color(t.r, t.g, t.b, o.node.material_override.albedo_color.a)
	var glow := clampf((0.75 - lum) / 0.45, 0.0, 1.0)
	for m in _glows:
		m.visible = glow > 0.01
		m.material_override.albedo_color = Color(1, 1, 1, glow * 0.85)

## An unlit picture on the ground: the screen shows its colours as painted, with no sun, shade or haze on them.
func _flat(t: Texture2D, over: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = t
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # a painted picture: smooth when magnified, no stair-stepped pixels
	mat.disable_fog = true
	mat.disable_receive_shadows = true
	mat.texture_repeat = false   # tile edges sample their own border, so the four quarters meet without a seam
	if over:   # drawn after the hunter, without the depth test, a little see-through
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mat.render_priority = 20
		mat.albedo_color = Color(1, 1, 1, OCC_ALPHA)
	return mat

## The camera keeps the picture filling the screen: it never shows past its edges.
func clamp_cam(t: Vector3, half: Vector2) -> Vector3:
	var w := size.x * Fx.S; var d := size.y * Fx.S
	t.x = w / 2.0 if half.x * 2.0 >= w else clampf(t.x, half.x, w - half.x)
	t.z = d / 2.0 if half.y * 2.0 >= d else clampf(t.z, half.y, d - half.y)
	return t

func _process(dt: float) -> void:
	super(dt)
	_light_painting()
	_life_step(dt)
	_escort_step()
	if is_instance_valid(G.player):
		var h: Vector2 = G.player.pos
		var hx := h.x / SX; var hy := h.y / SY
		var best = null   # behind it: feet above where it stands, and inside its width. One piece at a time (the
		var best_a := 0.0   # largest that fits), so two never stack into a darker patch over the hunter
		for o in _occ:
			o.node.visible = false
			if hy < o.base and hy > o.top - 6.0 and hx > o.x0 - 4.0 and hx < o.x1 + 4.0:
				var a: float = (o.x1 - o.x0) * (o.base - o.top)
				if a > best_a: best_a = a; best = o
		if best != null:
			best.node.visible = true
			best.node.material_override.albedo_color.a = Behind.alpha()   # every frame: it follows how far behind he is
	if not finale or not is_instance_valid(G.player): return
	var pl: Player = G.player
	if not G.side_has("fin_arrive") and G.state == G.State.PLAY and not G.transitioning:
		_fin_t += dt
		if _fin_t > 0.6: quest.arrive()
	if is_instance_valid(follower):   # Azorel, half a pace ahead
		var to := pl.pos + Vector2(50, 20) - follower.pos
		if to.length() > 60.0: follower.pos += to.limit_length(200.0 * dt)
	if not night or G.state != G.State.PLAY: return
	bell_cd = maxf(0.0, bell_cd - dt)
	night_t += dt
	if night_t >= DAWN_AFTER and is_instance_valid(mort): mort_down(mort)

## The way up to the church on the hill, where the vampire waits.
func to_church() -> void:
	if G.state != G.State.PLAY or G.transitioning: return
	G.transitioning = true
	await Hud.fade_to(1.0, 0.3)
	for i in range(1, STAIR_STEPS + 1, 6):   # the covered stair had 300 steps before 1849
		Hud.loading("%d" % i)
		await get_tree().create_timer(0.025).timeout
	Hud.loading("%d steps.\n%d too many." % [STAIR_STEPS, STAIR_STEPS - 1])
	await get_tree().create_timer(1.4).timeout
	G.transitioning = false
	Loader.card = "%d steps.\n%d too many." % [STAIR_STEPS, STAIR_STEPS - 1]
	Loader.goto_level("hillchurch")

const STAIR_STEPS := 300
