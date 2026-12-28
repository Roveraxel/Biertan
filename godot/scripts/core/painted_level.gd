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
var crisp := false       # a pixel picture at the size of the figures (one texel = one pixel of a sprite), made by tools/blender
var tiles: Array = []    # crisp: [path, Rect2 of picture px] for a picture in several textures; empty = `painting` alone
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
	img.clear_mipmaps()
	img.convert(Image.FORMAT_L8)
	var raw := img.get_data()
	var mw := img.get_width(); var mh := img.get_height()
	CELL = PW / mw if not crisp else 6.0
	var open := PackedByteArray(); open.resize(mw * mh)
	var shell := PackedByteArray(); shell.resize(mw * mh)   # solid cells within two of the floor
	for i in raw.size(): open[i] = 1 if raw[i] > 127 else 0
	for y in mh:
		for x in mw:
			var c := y * mw + x
			if open[c] == 0: continue
			if x > 0 and y > 0 and x < mw - 1 and y < mh - 1 and open[c - 1] + open[c + 1] + open[c - mw] + open[c + mw] == 4: continue
			for dy in range(maxi(-2, -y), mini(2, mh - 1 - y) + 1):
				for dx in range(maxi(-2, -x), mini(2, mw - 1 - x) + 1):
					var q := c + dy * mw + dx
					if open[q] == 0: shell[q] = 1
	var prev: Dictionary = {}   # runs along each row; runs of one width stacked into one box
	for y in mh + 1:
		var cur: Dictionary = {}
		if y < mh:
			var x := 0
			while x < mw:
				if shell[y * mw + x] == 1:
					var x0 := x
					while x < mw and shell[y * mw + x] == 1: x += 1
					cur[x0 * 4096 + x] = prev.get(x0 * 4096 + x, y)
				else: x += 1
		for k in prev:
			if cur.has(k): continue
			var r0: int = prev[k]; var x0: int = k / 4096; var x1: int = k % 4096
			var box := Rect2(pp(x0 * CELL, r0 * CELL), pp((x1 - x0) * CELL, (y - r0) * CELL))
			blocks.append({"c": Vector2(box.get_center().x, box.end.y), "size": box.size, "h": 0.0, "style": "hidden", "angle": 0.0, "solid": true})   # for the pathfinder and is_free(); MaskWalls is what stops feet
		prev = cur
	_nav.region = Rect2i(0, 0, mw, mh)
	_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_nav.update()
	for y in mh:
		for x in mw:
			var c := y * mw + x
			if open[c] == 0 or x < 3 or y < 2 or x >= mw - 3 or y >= mh - 2 or open[c - 3] + open[c + 3] + open[c - 2 * mw] + open[c + 2 * mw] < 4:
				_nav.set_point_solid(Vector2i(x, y))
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
func chase_dir(e: Enemy) -> Vector2: return dir_to(e, G.player.pos)

## The same for any goal: a cow on her way home.
func dir_to(e: Enemy, goal: Vector2) -> Vector2:
	var straight: Vector2 = (goal - e.pos).normalized()
	var w: Array = _way.get(e.get_instance_id(), [0.0, null])
	var now := Engine.get_physics_frames() / 60.0
	if now >= w[0]:
		w = [now + randf_range(0.2, 0.35), null]
		var a := _nav_cell(e.pos); var b := _nav_cell(goal)
		if a.x >= 0 and b.x >= 0 and not _nav_clear(a, b):
			var path := _nav.get_id_path(a, b)
			var at := mini(path.size() - 1, 12)
			while at > 1 and not _nav_clear(a, path[at]): at -= 1
			if at > 0: w[1] = pp((path[at].x + 0.5) * CELL, (path[at].y + 0.5) * CELL)
		_way[e.get_instance_id()] = w
	if w[1] == null or e.pos.distance_to(w[1]) < 6.0: return straight
	return ((w[1] as Vector2) - e.pos).normalized()

## The two lights carried through the dark of a crisp picture, in map units; the first call puts out all the others.
func carry_light(first: Vector2, r1: float, second: Vector2, r2: float) -> void:
	var a := Fx.to3(first); var b := Fx.to3(second)
	var la := Vector3(a.x, a.z, r1 * Fx.S); var lb := Vector3(b.x, b.z, r2 * Fx.S)
	_carried = [la, lb]
	for mat in _mats:
		mat.set_shader_parameter("lamp_a", la); mat.set_shader_parameter("lamp_b", lb)
	for o in _occ:
		if o.has("node"): o.node.material_override.set_shader_parameter("lamp_a", la); o.node.material_override.set_shader_parameter("lamp_b", lb)

func on_enter() -> void:
	if crisp:
		_lay_crisp()
		return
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

## The picture and its cut-outs (occ.json: [id, x0, y0, x1, y1, [foot line, one picture y every 8 px]]).
func _lay_crisp() -> void:
	_pieces = "" if tiles.is_empty() else str(tiles[0][0]).get_base_dir().get_base_dir() + "/pieces/"
	if not FileAccess.file_exists(_pieces + "0_0.webp"): _pieces = ""
	if _pieces != "": _lay_near()
	for t in [] if _pieces != "" else (tiles if not tiles.is_empty() else [[painting, Rect2(0, 0, PW, PH)]]):
		var r: Rect2 = t[1]
		var q := MeshInstance3D.new()
		var pm := PlaneMesh.new(); pm.size = Vector2(r.size.x * SX * Fx.S, r.size.y * SY * Fx.S)
		q.mesh = pm
		q.position = Fx.to3(pv(r.get_center()), 0.002)
		q.material_override = _sharp(ScenePacks.picture(t[0]), false)
		_mats.append(q.material_override)
		add_child(q)
	_add_smoke(); _add_glows()
	if occ_dir == "": return
	for o in JSON.parse_string(FileAccess.get_file_as_string(occ_dir + "occ.json")):
		var tex: Texture2D = ScenePacks.picture(occ_dir + str(o[0]) + ".png")
		var r := Rect2(o[1], o[2], o[3] - o[1], o[4] - o[2])
		var line := PackedFloat32Array(o[5])
		var m := MeshInstance3D.new()
		m.mesh = _standing(r, line)
		m.material_override = _sharp(tex, true)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_occ.append({"base": Array(o[5]).max(), "line": line, "x0": r.position.x, "x1": r.end.x, "top": r.position.y, "node": m, "tex": tex, "rect": r, "shade": true})

# In the web build the big picture comes cut in pieces, and only those round the hunter are held: a whole village is 80 MB
# on the graphics card, what he can see of it is a third. Each piece carries EDGE px of its neighbours, so no seam shows.
const PIECE := 640
const EDGE := 8
var _pieces := ""        # their folder; empty = the picture is laid whole
var _laid := {}          # Vector2i -> the piece on the ground
var _carried: Array = []   # carry_light's last word, for pieces that are laid later

func _lay_near() -> void:
	var cam := Fx.cam
	var fwd := -cam.global_basis.z
	var c := cam.global_position + fwd * (cam.global_position.y / maxf(0.01, -fwd.y))
	var view := get_viewport().get_visible_rect().size
	var half := Vector2(cam.size * view.x / maxf(1.0, view.y), cam.size / sin(deg_to_rad(Fx.PITCH))) / 2.0
	if Fx.yaw != 0.0: half = Vector2.ONE * half.length()
	var k := Vector2(Fx.S * SX, Fx.S * SY)
	var seen := Rect2(Vector2(c.x, c.z) / k - half / k, half * 2.0 / k).grow(120.0)   # the picture may sway: a drunk hunter, a heavy blow
	var near := seen.grow(200.0); var far := seen.grow(440.0)
	for at: Vector2i in _laid.keys():
		if far.intersects(Rect2(at * PIECE, Vector2.ONE * PIECE)): continue
		_mats.erase(_laid[at].material_override)
		_laid[at].queue_free(); _laid.erase(at)
	var spare := Engine.get_process_frames() % 3 == 0   # out of sight there is no hurry: one piece every third frame
	for y in range(maxi(0, int(near.position.y / PIECE)), mini(ceili(PH / PIECE), ceili(near.end.y / PIECE))):
		for x in range(maxi(0, int(near.position.x / PIECE)), mini(ceili(PW / PIECE), ceili(near.end.x / PIECE))):
			var at := Vector2i(x, y)
			if _laid.has(at): continue
			if not seen.intersects(Rect2(at * PIECE, Vector2.ONE * PIECE)):
				if not spare: continue
				spare = false
			_lay_piece(at)

func _lay_piece(at: Vector2i) -> void:
	var tex := ScenePacks.picture(_pieces + "%d_%d.png" % [at.x, at.y])
	var r := Rect2(at * PIECE, Vector2.ONE * PIECE).intersection(Rect2(0, 0, PW, PH))
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(r.size.x * SX * Fx.S, r.size.y * SY * Fx.S)
	q.mesh = pm
	q.position = Fx.to3(pv(r.get_center()), 0.002)
	var mat := _sharp(tex, false)
	var ts := tex.get_size()
	mat.set_shader_parameter("part", Vector4(EDGE / ts.x, EDGE / ts.y, r.size.x / ts.x, r.size.y / ts.y))
	mat.set_shader_parameter("tint", tint)
	if not _carried.is_empty(): mat.set_shader_parameter("lamp_a", _carried[0]); mat.set_shader_parameter("lamp_b", _carried[1])
	q.material_override = mat
	_mats.append(mat)
	add_child(q)
	_laid[at] = q

const STEP := 8.0          # picture px between two points of a foot line
const FIGURE_LEAN := 0.42  # metres a figure's picture stands nearer the camera than its feet

## The cut-out, drawn where it lies in the picture and pulled along the camera's line of sight to the depth of its foot:
## the depth test then covers everybody who stands behind the foot line and nobody in front of it.
func _standing(r: Rect2, line: PackedFloat32Array) -> ArrayMesh:
	var a := deg_to_rad(Fx.PITCH)
	var v := PackedVector3Array(); var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for i in line.size() - 1:
		var xa := r.position.x + i * STEP; var xb := minf(xa + STEP, r.end.x)
		if i == line.size() - 2: xb = r.end.x
		var foot := maxf(line[i], line[i + 1])
		var n := v.size()
		for c in [Vector2(xa, r.position.y), Vector2(xb, r.position.y), Vector2(xb, r.end.y), Vector2(xa, r.end.y)]:
			var p := Fx.to3(pv(c), 0.0)
			var pull: float = maxf(0.0, (foot - c.y) * SY * Fx.S * cos(a)) + FIGURE_LEAN
			v.append(p + Vector3(0, sin(a), cos(a)) * pull)
			uv.append((c - r.position) / r.size)
		ix.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

static var _sharp_picture: Shader = preload("res://scripts/core/sharp_picture.gdshader")
static var _sharp_cutout: Shader = preload("res://scripts/core/sharp_cutout.gdshader")
func _sharp(t: Texture2D, over: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _sharp_cutout if over else _sharp_picture
	mat.set_shader_parameter("tex", t)
	mat.render_priority = -5 if over else 0   # before the effects, which then show over the walls
	return mat

var _laid_tint := Color(0, 0, 0, 0)
func _crisp_step() -> void:
	var fresh := tint != _laid_tint   # only what changed is told to the graphics card: two hundred cut-outs a frame cost old machines dear
	if fresh:
		_laid_tint = tint
		for m in _mats: m.set_shader_parameter("tint", tint)
	var at := Vector2(-1e6, 0)
	if is_instance_valid(G.player): at = Vector2(G.player.pos.x / SX, G.player.pos.y / SY)
	var a := Behind.alpha()
	for o in _occ:   # solid for everybody, a little less so where it hides the hunter
		var hides: bool = (o.rect as Rect2).grow(20.0).has_point(at - Vector2(0, 25)) and at.y < Behind.foot(o, at.x)
		var to: float = snappedf(a, 0.01) if hides else 1.0
		if fresh or o.get("solid", -1.0) != to:
			o["solid"] = to
			o.node.material_override.set_shader_parameter("tint", Color(tint.r, tint.g, tint.b, to))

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
	for gl in glows: glow_at(pv(gl[0]), gl[1])

static var _glow_tex: GradientTexture2D

## A pool of warm light on the picture, r picture px wide; it shows once the light goes. Lamps lit during play use it too.
func glow_at(p: Vector2, r: float, tone := Color.WHITE) -> MeshInstance3D:
	if _glow_tex == null:
		_glow_tex = GradientTexture2D.new()
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5); _glow_tex.fill_to = Vector2(1.0, 0.5)
		_glow_tex.width = 64; _glow_tex.height = 64
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 0.78, 0.45, 1), Color(1, 0.6, 0.3, 0.45), Color(1, 0.5, 0.2, 0)])
		_glow_tex.gradient = g
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(r * 2.0 * SX * Fx.S, r * 2.0 * SY * Fx.S)
	m.mesh = pm
	m.position = Fx.to3(p, 0.003)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _glow_tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.disable_fog = true
	m.material_override = mat
	m.visible = false
	m.set_meta("tone", tone)
	add_child(m)
	_glow_nodes.append(m)
	return m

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
			if not is_instance_valid(m): continue
			m.visible = gl > 0.01
			var tone: Color = m.get_meta("tone", Color.WHITE)
			m.material_override.albedo_color = Color(tone.r, tone.g, tone.b, gl * 0.85)
	if crisp:
		if _pieces != "": _lay_near()
		_crisp_step()
		return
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
