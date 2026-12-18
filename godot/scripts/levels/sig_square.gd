## The market square of Sighișoara as one painted picture (PixelLab, in the style of Alex's reference).
## The camera has no perspective and looks at the painting square on, so the screen shows the picture exactly.
## Houses, the tree, stalls and parasols are cut out of the same painting: when the hunter walks behind one,
## its cut-out is laid over him half see-through, so he goes behind it and stays visible.
extends Level

const PAINTING := "res://sprites/Scenes/sig_square.png"
const PW := 688.0
const PH := 384.0
const SX := 2.2                       # map pixels per painting pixel, across: the hunter stands as tall as a door
var SY := SX / sin(deg_to_rad(Fx.PITCH))   # and down the picture: the ground runs away from the camera
var painted := true
var cam_size := PH * SX * Fx.S * 0.9   # the screen shows nine tenths of the picture's height

## Where the houses meet the street, left to right (painting pixels). Everything above is building.
const STREET_EDGE := [Vector2(0, 262), Vector2(110, 215), Vector2(200, 173), Vector2(290, 128), Vector2(345, 106),
	Vector2(402, 90), Vector2(408, 52), Vector2(452, 46), Vector2(458, 82), Vector2(555, 86), Vector2(610, 118),
	Vector2(650, 132), Vector2(688, 150)]

## Things the hunter can walk behind: the outline in the painting, the line where it stands on the ground,
## and what blocks the feet ([x, y, w, h] in painting pixels).
const OCCLUDERS := [
	{"id": "house_front", "base": 400.0, "poly": [Vector2(0, 260), Vector2(30, 258), Vector2(75, 273), Vector2(150, 316), Vector2(188, 352), Vector2(188, 384), Vector2(0, 384)],
		"block": [[0, 290, 60, 94], [60, 300, 70, 84], [130, 335, 58, 49]]},
	{"id": "tree", "base": 186.0, "poly": [Vector2(455, 72), Vector2(470, 40), Vector2(520, 32), Vector2(580, 40), Vector2(602, 75), Vector2(600, 120), Vector2(585, 150), Vector2(545, 158), Vector2(540, 188), Vector2(515, 188), Vector2(515, 150), Vector2(470, 140), Vector2(455, 110)],
		"block": [[516, 172, 24, 16]]},
	{"id": "bench", "base": 206.0, "poly": [Vector2(497, 182), Vector2(535, 182), Vector2(535, 210), Vector2(497, 210)], "block": [[499, 192, 35, 14]]},
	{"id": "well", "base": 147.0, "poly": [Vector2(288, 104), Vector2(322, 104), Vector2(322, 148), Vector2(288, 148)], "block": [[291, 128, 30, 19]]},
	{"id": "crates", "base": 250.0, "poly": [Vector2(114, 186), Vector2(160, 186), Vector2(186, 210), Vector2(186, 250), Vector2(114, 250)], "block": [[118, 222, 66, 28]]},
	{"id": "stall_w", "base": 268.0, "poly": [Vector2(226, 210), Vector2(292, 210), Vector2(292, 270), Vector2(226, 270)], "block": [[230, 240, 58, 28]]},
	{"id": "flowers", "base": 280.0, "poly": [Vector2(206, 246), Vector2(234, 246), Vector2(234, 282), Vector2(206, 282)], "block": [[210, 268, 22, 12]]},
	{"id": "barrel", "base": 300.0, "poly": [Vector2(378, 264), Vector2(432, 264), Vector2(432, 302), Vector2(378, 302)], "block": [[381, 284, 48, 16]]},
	{"id": "butcher", "base": 308.0, "poly": [Vector2(484, 220), Vector2(596, 220), Vector2(596, 310), Vector2(484, 310)], "block": [[486, 274, 108, 34]]},
	{"id": "cafe_1", "base": 168.0, "poly": [Vector2(588, 120), Vector2(640, 120), Vector2(640, 170), Vector2(588, 170)], "block": [[598, 150, 34, 18]]},
	{"id": "cafe_2", "base": 224.0, "poly": [Vector2(562, 156), Vector2(622, 156), Vector2(622, 226), Vector2(562, 226)], "block": [[572, 196, 42, 28]]},
	{"id": "cafe_3", "base": 216.0, "poly": [Vector2(628, 155), Vector2(688, 155), Vector2(688, 218), Vector2(628, 218)], "block": [[636, 190, 46, 26]]},
	{"id": "cafe_4", "base": 280.0, "poly": [Vector2(624, 222), Vector2(686, 222), Vector2(686, 282), Vector2(624, 282)], "block": [[630, 252, 50, 28]]},
	{"id": "cafe_5", "base": 342.0, "poly": [Vector2(638, 282), Vector2(688, 282), Vector2(688, 344), Vector2(638, 344)], "block": [[644, 314, 44, 28]]},
]

var butcher: Prop = null
var _occ: Array = []   # [{base, x0, x1, node}]

## A point of the painting, in map pixels.
func pp(x: float, y: float) -> Vector2: return Vector2(x * SX, y * SY)

func build() -> void:
	title = "SIGHIȘOARA"
	subtitle = "The market square"
	size = Vector2(PW * SX, PH * SY)
	spawn = pp(330, 330)
	ground = Color("6b6258")
	tile = ""
	rng = NetRandom.new(1191)
	# the rim of the picture
	add_block(Rect2(-200, -200, size.x + 400, 200), "hidden", 0.0)
	add_block(Rect2(-200, size.y, size.x + 400, 200), "hidden", 0.0)
	add_block(Rect2(-200, 0, 200, size.y), "hidden", 0.0)
	add_block(Rect2(size.x, 0, 200, size.y), "hidden", 0.0)
	# the houses round the square: solid down to the street, in strips that follow the edge
	for i in STREET_EDGE.size() - 1:
		var a: Vector2 = STREET_EDGE[i]; var b: Vector2 = STREET_EDGE[i + 1]
		if a.x == b.x or (a.x >= 400.0 and b.x <= 460.0 and min(a.y, b.y) < 60.0): continue   # the lane up the hill stays open
		var x := a.x
		while x < b.x:
			var x2 := minf(x + 8.0, b.x)
			var y := maxf(lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)), lerpf(a.y, b.y, (x2 - a.x) / (b.x - a.x))) - 4.0
			add_block(Rect2(pp(x, 0), pp(x2 - x, y)), "hidden", 0.0)
			x = x2
	add_block(Rect2(pp(400, 0), pp(8, 90)), "hidden", 0.0); add_block(Rect2(pp(452, 0), pp(8, 84)), "hidden", 0.0)   # the lane's sides
	for o in OCCLUDERS:
		for r in o.block: add_block(Rect2(pp(r[0], r[1]), pp(r[2], r[3])), "hidden", 0.0)
	# ways out: up the lane, down the bottom of the square, off the right past the cafés
	add_trigger(Rect2(pp(408, 0), pp(44, 14)), leave)
	add_trigger(Rect2(pp(190, PH - 6), pp(498, 6)), leave)
	add_trigger(Rect2(pp(PW - 6, 220), pp(6, 160)), leave)
	spots["out"] = pp(330, PH - 3)
	_people()

## The opening job of the bacon quest plays out here: Azorel, the notice board, Meister Thomas at his stall,
## the watchman's chest, and townsfolk who make the square lived in.
const FOLK := [Vector2(412, 232), Vector2(436, 246), Vector2(458, 232), Vector2(548, 336), Vector2(584, 340), Vector2(316, 196)]
func _people() -> void:
	quest = SigQuest.new()
	add_prop("npc", "azorel", "Azorel", pp(300, 338), "E   Speak to Azorel", Color("d8d0c0"))
	add_decor(pp(364, 190), "town_notice", 20.0)
	add_prop("task", "notice", "Notice board", pp(364, 200), "E   Read the notice board")
	if not G.side_has("sig_keys"):
		add_decor(pp(262, 300), "crate", 18.0)
		add_prop("task", "watch_keys", "Watchman's chest", pp(262, 312), "E   Pick up dropped keys & open chest")
	if not G.side_has("sig_job"):
		butcher = add_prop("npc", "butcher", "Meister Thomas · Guild master", pp(540, 322), "E   Speak with Meister Thomas", Color("6a3a30"))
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
