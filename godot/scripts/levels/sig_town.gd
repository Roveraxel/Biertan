## Sighișoara as one painted map (Astra render, converted to pixel art by PixelLab, in four segments joined at x=688 and y=384).
## Orthographic camera looking straight at the picture. The walkable ground is a mask painted over the map (sprites/Scenes/sig_town/walk_mask.png,
## one cell = 8 map pixels, white = walkable); everything else is solid. Houses, the gate tower, the tree and the stalls are cut out of the same picture:
## when the hunter walks behind one, its cut-out is laid half see-through over him. The way up to the church on the hill is open from the start.
extends Level

const PAINTING := "res://sprites/Scenes/sig_town/sig_town_full.png"
const MASK := "res://sprites/Scenes/sig_town/walk_mask.png"
const PW := 1376.0
const PH := 768.0
const CELL := 8.0
const SX := 2.4                       # map pixels per painting pixel, across
var SY := SX / sin(deg_to_rad(Fx.PITCH))   # and down the picture
var painted := true
var reach_by_mask := true
var cam_size := 330.0 * SX * Fx.S     # the screen shows 330 painting pixels of height; the camera follows the hunter

## Things the hunter can walk behind: outline in the painting, the line where it stands on the ground, and nothing else
## (what blocks the feet comes from the mask).
const OCCLUDERS := [
	{"id": "gate_tower", "base": 716.0, "poly": [Vector2(768, 484), Vector2(792, 484), Vector2(812, 520), Vector2(840, 560), Vector2(840, 716), Vector2(743, 716), Vector2(743, 560), Vector2(770, 520)]},
	{"id": "house_e1", "base": 512.0, "poly": [Vector2(815, 478), Vector2(845, 422), Vector2(900, 419), Vector2(928, 450), Vector2(925, 482), Vector2(888, 512), Vector2(830, 512)]},
	{"id": "tree", "base": 472.0, "poly": [Vector2(668, 378), Vector2(700, 372), Vector2(780, 372), Vector2(788, 420), Vector2(770, 450), Vector2(745, 470), Vector2(700, 470), Vector2(672, 440)]},
	{"id": "stalls", "base": 412.0, "poly": [Vector2(485, 350), Vector2(668, 350), Vector2(668, 412), Vector2(485, 412)]},
	{"id": "well", "base": 486.0, "poly": [Vector2(560, 420), Vector2(615, 420), Vector2(615, 486), Vector2(560, 486)]},
	{"id": "fountain", "base": 238.0, "poly": [Vector2(430, 188), Vector2(488, 188), Vector2(488, 240), Vector2(430, 240)]},
	{"id": "south_row", "base": 626.0, "poly": [Vector2(500, 505), Vector2(560, 505), Vector2(700, 556), Vector2(700, 605), Vector2(690, 626), Vector2(500, 602)]},
	{"id": "central_row", "base": 345.0, "poly": [Vector2(495, 228), Vector2(690, 228), Vector2(690, 345), Vector2(495, 345)]},
	{"id": "w_nw", "base": 495.0, "poly": [Vector2(283, 380), Vector2(340, 362), Vector2(405, 355), Vector2(425, 400), Vector2(410, 440), Vector2(395, 495), Vector2(335, 495), Vector2(285, 440)]},
	{"id": "w_tall", "base": 405.0, "poly": [Vector2(370, 300), Vector2(440, 295), Vector2(467, 330), Vector2(465, 405), Vector2(400, 405), Vector2(372, 380)]},
	{"id": "w_mid", "base": 628.0, "poly": [Vector2(332, 590), Vector2(400, 512), Vector2(440, 510), Vector2(437, 560), Vector2(425, 628), Vector2(345, 628)]},
	{"id": "w_row", "base": 580.0, "poly": [Vector2(415, 520), Vector2(450, 465), Vector2(512, 470), Vector2(520, 510), Vector2(515, 580), Vector2(430, 580)]},
	{"id": "w_small", "base": 655.0, "poly": [Vector2(440, 640), Vector2(475, 600), Vector2(507, 640), Vector2(505, 655), Vector2(445, 655)]},
	{"id": "church", "base": 172.0, "poly": [Vector2(950, 48), Vector2(1150, 48), Vector2(1150, 172), Vector2(950, 172)]},
]

var butcher: Prop = null
var _occ: Array = []   # [{base, x0, x1, top, node}]

## A point of the painting, in map pixels.
func pp(x: float, y: float) -> Vector2: return Vector2(x * SX, y * SY)

func build() -> void:
	title = "SIGHIȘOARA"
	subtitle = "The citadel"
	size = Vector2(PW * SX, PH * SY)
	spawn = pp(788, 558)
	ground = Color("6b6258")
	tile = ""
	rng = NetRandom.new(1191)
	add_block(Rect2(-200, -200, size.x + 400, 200), "hidden", 0.0)
	add_block(Rect2(-200, size.y, size.x + 400, 200), "hidden", 0.0)
	add_block(Rect2(-200, 0, 200, size.y), "hidden", 0.0)
	add_block(Rect2(size.x, 0, 200, size.y), "hidden", 0.0)
	_walls_from_mask()
	# the gate (down to the old town and the Butchers' Tower) and the church on the hill
	add_trigger(Rect2(pp(770, 579), pp(54, 8)), leave)
	add_trigger(Rect2(pp(1028, 172), pp(40, 14)), to_church)
	spots["out"] = pp(796, 578)
	spots["church"] = pp(1048, 196)
	_people()

## Where the hunter stands in the citadel when he comes back down from the church.
## Just inside the gate, where the hunter stands when he comes back up from the old town.
static func gate_spot() -> Vector2: return Vector2(788.0 * SX, 556.0 * SX / sin(deg_to_rad(Fx.PITCH)))

static func church_spot() -> Vector2: return Vector2(1048.0 * SX, 200.0 * SX / sin(deg_to_rad(Fx.PITCH)))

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
	# runs along each row, then runs of identical width stacked into one box
	var prev: Dictionary = {}   # "x0:x1" -> start row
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
				add_block(Rect2(pp(p[0].to_float() * CELL, r0 * CELL), pp((p[1].to_float() - p[0].to_float()) * CELL, (y - r0) * CELL)), "hidden", 0.0)
		prev = cur

## Folk of the citadel, for the opening job of the bacon quest.
const FOLK := [Vector2(540, 484), Vector2(612, 508), Vector2(828, 324), Vector2(380, 276), Vector2(556, 204), Vector2(572, 636), Vector2(356, 348)]
func _people() -> void:
	quest = SigQuest.new()
	add_prop("npc", "azorel", "Azorel", pp(716, 564), "E   Speak to Azorel", Color("d8d0c0"))
	add_decor(pp(532, 436), "town_notice", 20.0)
	add_prop("task", "notice", "Notice board", pp(532, 446), "E   Read the notice board")
	if not G.side_has("sig_keys"):
		add_decor(pp(532, 620), "crate", 18.0)
		add_prop("task", "watch_keys", "Watchman's chest", pp(532, 630), "E   Pick up dropped keys & open chest")
	if not G.side_has("sig_job"):
		butcher = add_prop("npc", "butcher", "Meister Thomas · Guild master", pp(644, 438), "E   Speak with Meister Thomas", Color("6a3a30"))
	for i in FOLK.size():
		var f := add_prop("npc", "folk_%d" % (i + 1), "", pp(FOLK[i].x, FOLK[i].y), "")
		f.remove_from_group("interact")

## After the job Thomas walks down to the Butchers' Tower; he waits there in the old town.
func butcher_to_tower() -> void:
	if is_instance_valid(butcher): remove_prop(butcher)

func on_enter() -> void:
	var tex := load(PAINTING) as Texture2D
	if tex == null: return
	# the painting, on the ground under everything
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(size.x * Fx.S, size.y * Fx.S)
	q.mesh = pm
	q.position = Fx.to3(size / 2.0, 0.002)
	q.material_override = _flat(tex, false)
	add_child(q)
	# the cut-outs, taken from the same picture
	var img := tex.get_image()
	if img.is_compressed(): img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for o in OCCLUDERS:
		var poly := PackedVector2Array(o.poly)
		var r := Rect2(poly[0], Vector2.ZERO)
		for v in poly: r = r.expand(v)
		var ri := Rect2i(int(r.position.x), int(r.position.y), int(ceil(r.size.x)), int(ceil(r.size.y))).intersection(Rect2i(0, 0, int(PW), int(PH)))
		var cut := img.get_region(ri)
		for y in cut.get_height():
			for x in cut.get_width():
				if not Geometry2D.is_point_in_polygon(Vector2(ri.position.x + x + 0.5, ri.position.y + y + 0.5), poly):
					cut.set_pixel(x, y, Color(0, 0, 0, 0))
		var m := MeshInstance3D.new()
		var cm := PlaneMesh.new(); cm.size = Vector2(ri.size.x * SX * Fx.S, ri.size.y * SY * Fx.S)
		m.mesh = cm
		m.position = Fx.to3(pp(ri.position.x + ri.size.x / 2.0, ri.position.y + ri.size.y / 2.0), 0.004)
		m.material_override = _flat(ImageTexture.create_from_image(cut), true)
		m.visible = false
		add_child(m)
		_occ.append({"base": o.base, "x0": r.position.x, "x1": r.end.x, "top": r.position.y, "node": m})

## An unlit picture on the ground: the screen shows its colours as painted, with no sun, shade or haze on them.
func _flat(t: Texture2D, over: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = t
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.disable_fog = true
	mat.disable_receive_shadows = true
	if over:   # drawn after the hunter, without the depth test, a little see-through
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mat.render_priority = 20
		mat.albedo_color = Color(1, 1, 1, 0.62)
	return mat

## The camera keeps the picture filling the screen: it never shows past its edges.
func clamp_cam(t: Vector3, half: Vector2) -> Vector3:
	var w := size.x * Fx.S; var d := size.y * Fx.S
	t.x = w / 2.0 if half.x * 2.0 >= w else clampf(t.x, half.x, w - half.x)
	t.z = d / 2.0 if half.y * 2.0 >= d else clampf(t.z, half.y, d - half.y)
	return t

func _process(_dt: float) -> void:
	if not is_instance_valid(G.player): return
	var h: Vector2 = G.player.pos
	var hx := h.x / SX; var hy := h.y / SY
	for o in _occ:   # behind it: feet above where it stands, and inside its width
		o.node.visible = hy < o.base and hy > o.top - 6.0 and hx > o.x0 - 4.0 and hx < o.x1 + 4.0

func leave() -> void:
	if G.state != G.State.PLAY or G.transitioning: return
	Loader.goto_level("sighisoara")

## The way up to the church on the hill, where the vampire waits.
func to_church() -> void:
	if G.state != G.State.PLAY or G.transitioning: return
	Loader.goto_level("hillchurch")
