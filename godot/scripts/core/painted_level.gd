## A level that is one painted picture laid on the floor under an orthographic camera (like Sighișoara and the
## Church on the Hill). Where the hunter may walk comes from a walk mask (white = floor), one mask pixel per CELL
## painting pixels; everything else is solid. Positions in the subclasses are painting pixels: pp() turns them into
## map units. OCC lists pieces of the painting (x0, top, x1, base) drawn see-through over the hunter when he is behind
## them (pillars, racks).
class_name PaintedLevel
extends Level

var painting := ""
var art := Rect2()   # painting px the picture covers; empty = all of it. A set one is true pixel art: shown unfiltered
var mask := ""
var PW := 2576.0
var PH := 1449.0
var SX := 1.1
var SY := 1.1
var CELL := 6.0
var painted := true
var cam_size := 900.0 * Fx.S
var OCC: Array = []
var tint := Color.WHITE
var occ_dir := ""        # folder with cut-outs baked ahead of time: occ.json [[id, base, x0, y0, x1, y1]] and <id>.png
var occ_alpha := 0.42   # plain rectangles only (OCC); baked cut-outs go by Behind.alpha()
var by_hour := false     # the picture darkens with the level's ambient light (dusk, night); indoors `tint` is set once
var smokes: Array = []   # chimneys: [Vector2 px, thickness 0..1]
var glows: Array = []    # windows and fires: [Vector2 px, radius px]; they show only once the light goes (by_hour)
var _glow_nodes: Array = []
var _occ: Array = []
var _nav := AStarGrid2D.new()   # floor cells a creature's body fits on
var _way: Dictionary = {}       # enemy id -> [when to look again, next point or null for straight on]
var _mats: Array = []

func pp(x: float, y: float) -> Vector2: return Vector2(x * SX, y * SY)
func pv(v: Vector2) -> Vector2: return pp(v.x, v.y)
## A rectangle of painting pixels, as map units.
func pr(x0: float, y0: float, x1: float, y1: float) -> Rect2: return Rect2(pp(x0, y0), pp(x1 - x0, y1 - y0))

## Call first in build(): sets the size and walls off everything that is not painted floor.
func paint_setup(pic: String, walk: String, w: float, h: float, sx: float) -> void:
	painting = pic; mask = walk; PW = w; PH = h; SX = sx
	SY = SX / sin(deg_to_rad(Fx.PITCH))
	size = Vector2(PW * SX, PH * SY)
	tile = ""
	ground = Color("1e1a16")
	var img := (load(mask) as Texture2D).get_image()
	if img.is_compressed(): img.decompress()
	var mw := img.get_width(); var mh := img.get_height()
	CELL = PW / mw
	var open := PackedByteArray(); open.resize(mw * mh)
	for y in mh:
		for x in mw: open[y * mw + x] = 1 if img.get_pixel(x, y).r > 0.5 else 0
	var shell := PackedByteArray(); shell.resize(mw * mh)
	for y in mh:
		for x in mw:
			if open[y * mw + x] == 1: continue
			var near := false
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var nx := x + dx; var ny := y + dy
					if nx >= 0 and ny >= 0 and nx < mw and ny < mh and open[ny * mw + nx] == 1: near = true
			if near: shell[y * mw + x] = 1
	var prev: Dictionary = {}   # runs along each row; runs of one width stacked into one box
	for y in mh + 1:
		var cur: Dictionary = {}
		if y < mh:
			var x := 0
			while x < mw:
				if shell[y * mw + x] == 1:
					var x0 := x
					while x < mw and shell[y * mw + x] == 1: x += 1
					cur["%d:%d" % [x0, x]] = prev.get("%d:%d" % [x0, x], y)
				else: x += 1
		for k in prev:
			if not cur.has(k):
				var p: PackedStringArray = k.split(":")
				var r0: int = prev[k]
				var b := add_block(Rect2(pp(p[0].to_float() * CELL, r0 * CELL), pp((p[1].to_float() - p[0].to_float()) * CELL, (y - r0) * CELL)), "hidden", 0.0)
				b.shape.free(); b.erase("shape")   # kept for the pathfinder and is_free(); MaskWalls is what stops feet
		prev = cur
	_nav.region = Rect2i(0, 0, mw, mh)
	_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_nav.update()
	for y in mh:
		for x in mw:
			for d in [Vector2i.ZERO, Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 2), Vector2i(0, -2)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x < 0 or q.y < 0 or q.x >= mw or q.y >= mh or open[q.y * mw + q.x] == 0:
					_nav.set_point_solid(Vector2i(x, y)); break
	MaskWalls.lay(self, open, mw, mh, pp(CELL, CELL))

func _nav_cell(p: Vector2) -> Vector2i:
	var c := Vector2i(int(p.x / SX / CELL), int(p.y / SY / CELL))
	for r in 6:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r: continue
				var q := c + Vector2i(dx, dy)
				if _nav.region.has_point(q) and not _nav.is_point_solid(q): return q
	return Vector2i(-1, -1)

func _nav_clear(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(1, maxi(absi(a.x - b.x), absi(a.y - b.y)))
	for i in n + 1:
		if _nav.is_point_solid(Vector2i(Vector2(a).lerp(Vector2(b), i / float(n)).round())): return false
	return true

## Straight at the hunter when nothing is between them, otherwise along the floor round the corners.
func chase_dir(e: Enemy) -> Vector2:
	var straight: Vector2 = (G.player.pos - e.pos).normalized()
	var w: Array = _way.get(e.get_instance_id(), [0.0, null])
	var now := Engine.get_physics_frames() / 60.0
	if now >= w[0]:
		w = [now + randf_range(0.2, 0.35), null]
		var a := _nav_cell(e.pos); var b := _nav_cell(G.player.pos)
		if a.x >= 0 and b.x >= 0 and not _nav_clear(a, b):
			var path := _nav.get_id_path(a, b)
			var at := mini(path.size() - 1, 12)
			while at > 1 and not _nav_clear(a, path[at]): at -= 1
			if at > 0: w[1] = pp((path[at].x + 0.5) * CELL, (path[at].y + 0.5) * CELL)
		_way[e.get_instance_id()] = w
	if w[1] == null or e.pos.distance_to(w[1]) < 6.0: return straight
	return ((w[1] as Vector2) - e.pos).normalized()

func on_enter() -> void:
	var tex := load(painting) as Texture2D
	if tex == null: return
	var q := MeshInstance3D.new()
	var lies := art if art.has_area() else Rect2(0, 0, PW, PH)
	var pm := PlaneMesh.new(); pm.size = Vector2(lies.size.x * SX * Fx.S, lies.size.y * SY * Fx.S)
	q.mesh = pm
	q.position = Fx.to3(pv(lies.get_center()), 0.002)
	q.material_override = _flat(tex, false)
	_mats.append(q.material_override)
	add_child(q)
	_add_smoke(); _add_glows()
	if occ_dir != "":
		for o in JSON.parse_string(FileAccess.get_file_as_string(occ_dir + "occ.json")):
			_cut_out(load(occ_dir + str(o[0]) + ".png"), Rect2(o[2], o[3], o[4] - o[2], o[5] - o[3]), float(o[1]))
	if OCC.is_empty(): return
	var k := Vector2(tex.get_size()) / lies.size
	var img := tex.get_image()
	if img.is_compressed(): img.decompress()
	for o in OCC:
		var ri := Rect2i(Vector2i(((Vector2(o[0], o[1]) - lies.position) * k).round()), Vector2i((Vector2(o[2] - o[0], o[3] - o[1]) * k).round()))
		var r := Rect2(lies.position + Vector2(ri.position) / k, Vector2(ri.size) / k)   # whole pixels of the picture
		var cut := img.get_region(ri)
		_cut_out(ImageTexture.create_from_image(cut), r, float(o[3]))

func _add_smoke() -> void:
	for sm in smokes:
		var n := Node3D.new()
		n.position = Fx.to3(pv(sm[0]), 0.01)
		add_child(n)
		var p := Atmosphere.smoke(n)
		p.direction = Vector3(0.45, 0, -1); p.spread = 10.0
		p.gravity = Vector3(0.12, 0, -0.06)
		p.amount = 16
		p.scale_amount_min = 1.3; p.scale_amount_max = 2.2
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		g.colors = PackedColorArray([Color(0.6, 0.59, 0.57, 0), Color(0.55, 0.54, 0.53, 0.6 * sm[1]), Color(0.5, 0.5, 0.52, 0)])
		p.color_ramp = g

func _add_glows() -> void:
	if glows.is_empty(): return
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5); gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64; gt.height = 64
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1, 0.78, 0.45, 1), Color(1, 0.6, 0.3, 0.45), Color(1, 0.5, 0.2, 0)])
	gt.gradient = g
	for gl in glows:
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(gl[1] * 2.0 * SX * Fx.S, gl[1] * 2.0 * SY * Fx.S)
		m.mesh = pm
		m.position = Fx.to3(pv(gl[0]), 0.003)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = gt
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.disable_fog = true
		m.material_override = mat
		m.visible = false
		add_child(m)
		_glow_nodes.append(m)

func _cut_out(tex: Texture2D, r: Rect2, base: float) -> void:
	var m := MeshInstance3D.new()
	var cm := PlaneMesh.new(); cm.size = Vector2(r.size.x * SX * Fx.S, r.size.y * SY * Fx.S)
	m.mesh = cm
	m.position = Fx.to3(pv(r.get_center()), 0.004)
	m.material_override = _flat(tex, true)
	m.visible = false
	add_child(m)
	_occ.append({"base": base, "x0": r.position.x, "x1": r.end.x, "top": r.position.y, "node": m, "rect": r, "shade": occ_dir != ""})

func _process(dt: float) -> void:
	super(dt)
	if by_hour:
		var a := ambient()
		var lum := a.r * 0.3 + a.g * 0.59 + a.b * 0.11
		tint = Color(minf(a.r * 1.5, 1.0), minf(a.g * 1.5, 1.0), minf(a.b * 1.5, 1.0)) if lum < 0.95 else Color.WHITE
		var gl := clampf((0.75 - lum) / 0.45, 0.0, 1.0)
		for m in _glow_nodes:
			m.visible = gl > 0.01
			m.material_override.albedo_color = Color(1, 1, 1, gl * 0.85)
	for pm in _mats: pm.albedo_color = tint
	if not is_instance_valid(G.player): return
	var hx: float = G.player.pos.x / SX; var hy: float = G.player.pos.y / SY
	var oa := Behind.alpha(self) if occ_dir != "" else occ_alpha
	for o in _occ:
		o.node.visible = hy < o.base and hy > o.top - 6.0 and hx > o.x0 - 4.0 and hx < o.x1 + 4.0
		o.node.material_override.albedo_color = Color(tint.r, tint.g, tint.b, oa)

func _flat(t: Texture2D, over: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = t
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST if art.has_area() else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.texture_repeat = false
	mat.disable_fog = true
	mat.disable_receive_shadows = true
	if over:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mat.render_priority = 20
		mat.albedo_color = Color(1, 1, 1, 0.42)
	return mat

func clamp_cam(t: Vector3, half: Vector2) -> Vector3:
	var w := size.x * Fx.S; var d := size.y * Fx.S
	t.x = w / 2.0 if half.x * 2.0 >= w else clampf(t.x, half.x, w - half.x)
	t.z = d / 2.0 if half.y * 2.0 >= d else clampf(t.z, half.y, d - half.y)
	return t

## Map position of a painting pixel in another painted level (for where Loader puts the hunter on arrival).
static func spot(x: float, y: float, sx := 1.1) -> Vector2:
	return Vector2(x * sx, y * sx / sin(deg_to_rad(Fx.PITCH)))
