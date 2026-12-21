## A level that is one painted picture laid on the floor under an orthographic camera (like Sighișoara and the
## Church on the Hill). Where the hunter may walk comes from a walk mask (white = floor), one mask pixel per CELL
## painting pixels; everything else is solid. Positions in the subclasses are painting pixels: pp() turns them into
## map units. OCC lists pieces of the painting (x0, top, x1, base) drawn see-through over the hunter when he is behind
## them (pillars, racks).
class_name PaintedLevel
extends Level

var painting := ""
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
var _occ: Array = []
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
				add_block(Rect2(pp(p[0].to_float() * CELL, r0 * CELL), pp((p[1].to_float() - p[0].to_float()) * CELL, (y - r0) * CELL)), "hidden", 0.0)
		prev = cur

func on_enter() -> void:
	var tex := load(painting) as Texture2D
	if tex == null: return
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(size.x * Fx.S, size.y * Fx.S)
	q.mesh = pm
	q.position = Fx.to3(size / 2.0, 0.002)
	q.material_override = _flat(tex, false)
	_mats.append(q.material_override)
	add_child(q)
	if OCC.is_empty(): return
	var k := tex.get_width() / PW
	var img := tex.get_image()
	if img.is_compressed(): img.decompress()
	for o in OCC:
		var r := Rect2(o[0], o[1], o[2] - o[0], o[3] - o[1])
		var cut := img.get_region(Rect2i(Vector2i(r.position * k), Vector2i(r.size * k)))
		var m := MeshInstance3D.new()
		var cm := PlaneMesh.new(); cm.size = Vector2(r.size.x * SX * Fx.S, r.size.y * SY * Fx.S)
		m.mesh = cm
		m.position = Fx.to3(pp(r.get_center().x, r.get_center().y), 0.004)
		m.material_override = _flat(ImageTexture.create_from_image(cut), true)
		m.visible = false
		add_child(m)
		_occ.append({"base": float(o[3]), "x0": r.position.x, "x1": r.end.x, "top": r.position.y, "node": m})

func _process(dt: float) -> void:
	super(dt)
	for pm in _mats: pm.albedo_color = tint
	if not is_instance_valid(G.player): return
	var hx: float = G.player.pos.x / SX; var hy: float = G.player.pos.y / SY
	for o in _occ:
		o.node.visible = hy < o.base and hy > o.top - 6.0 and hx > o.x0 - 4.0 and hx < o.x1 + 4.0
		o.node.material_override.albedo_color = Color(tint.r, tint.g, tint.b, 0.42)

func _flat(t: Texture2D, over: bool) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = t
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
