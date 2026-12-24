## Title screen, in-game HUD, dialogue box, death screen, story cards and ending, drawn immediate-mode.
## Title art uses a 1440x810 design space, story cards a centred 1280x720 one, the HUD plain screen pixels
## scaled by height/720. Autoloaded as Hud.
extends CanvasLayer

const ITEMS := ["Begin the Hunt", "Continue", "Chapter Select", "Bestiary", "Leave the Valley"]
var chapter_open := false
var chapter_idx := 0
var _chapter_rects: Array[Rect2] = []
const TEXT := Color("e8e2d2")
const MUTED := Color("9a9486")
const AMBER := Color("ffb347")
const BLOOD := Color("b31b22")
const UL := 0; const UC := 1; const UR := 2; const ML := 3; const MC := 4; const MR := 5

## A dotted route from where the hunter set out (a ring) to where he is going (an X): the dots fill in as the place is built,
## and one bright dot runs along them toward the X.
class LoadTrail extends Control:
	var hud
	var t := 0.0
	func _process(dt: float) -> void:
		t += dt
		queue_redraw()
	func _pt(a: Vector2, c: Vector2, b: Vector2, u: float) -> Vector2:
		return a.lerp(c, u).lerp(c.lerp(b, u), u)   # a quadratic curve: the road bends
	func _draw() -> void:
		var f: Font = hud.font
		var sz := size
		var a := Vector2(sz.x * 0.18, sz.y * 0.68)
		var b := Vector2(sz.x * 0.82, sz.y * 0.36)
		var c := Vector2(sz.x * 0.5, sz.y * 0.80)
		var n := 36
		var lit := int(floor(clampf(hud.load_p, 0.0, 1.0) * n))
		var run := fmod(t * 0.55, 1.0)
		for i in n + 1:
			var u := i / float(n)
			var p := _pt(a, c, b, u)
			var col := Color(0.85, 0.74, 0.5, 0.95) if i <= lit else Color(0.5, 0.45, 0.35, 0.28)
			var r := 3.0 if i <= lit else 2.2
			# the bright runner moves along the lit part only
			var d := absf(u - run * clampf(hud.load_p, 0.05, 1.0))
			if i <= lit and d < 0.05: col = Color(1.0, 0.92, 0.7, 1.0); r = 5.0 - d * 40.0
			draw_circle(p, r, col)
		# the start: a ring
		draw_arc(a, 11.0, 0.0, TAU, 28, Color(0.85, 0.74, 0.5), 2.5, true)
		draw_circle(a, 3.5, Color(0.85, 0.74, 0.5))
		# the destination: an X, blood-red, that pulses as it gets close
		var pulse := 0.75 + 0.25 * sin(t * 4.0) if hud.load_p > 0.8 else 0.8
		var xc := Color(0.78, 0.16, 0.18, pulse)
		draw_line(b + Vector2(-13, -13), b + Vector2(13, 13), xc, 5.0, true)
		draw_line(b + Vector2(-13, 13), b + Vector2(13, -13), xc, 5.0, true)
		if f != null:
			draw_string(f, a + Vector2(-60, 34), hud._load_from, HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color(0.85, 0.74, 0.5, 0.9))
			draw_string(f, b + Vector2(-80, 40), hud._load_to, HORIZONTAL_ALIGNMENT_CENTER, 160, 20, Color(0.95, 0.85, 0.6, 1.0))

class Canvas extends Control:
	var hud
	func _draw() -> void: hud.draw()

var cv: Canvas
var font: Font
var bold: Font
var gothic: Font              # names, titles, the wax seal
const INKED := Color("2b1b12")
const INK_SOFT := Color("7a5a3c")
const PAPER := Color("e2d4af")
const WAX := Color("8e211f")
const IRON := Color("6d6c68")
var _hud_empty: Texture2D
var _hud_red: Texture2D
var _paper: Texture2D
var _face_hunter: Texture2D
var _faces := {}
var toasts: Array = []        # [text, seconds left]
var banner_text := ""
var banner_sub := ""
var banner_t := 0.0
var t := 0.0
var msg := ""
var msg_t := 0.0
var play_time := 0.0
var menu_idx := 0
var has_save := false
var show_pointer := true
var last_state := -1
var photos := {}
var credits := {}
var pages: Array = []         # extra screens (map, journal, bestiary) that draw and take keys while open
var _fade: ColorRect
var _fade_tw: Tween
var _loading: Label
var _trail: Control   # the dotted route drawn on the black screen while a level loads
var load_p := 0.0     # 0..1, how far the load has got
var _load_from := ""
var _load_to := ""
var _soft: Texture2D
var _moon: Texture2D
var _grad: Texture2D
var _menu_rects: Array[Rect2] = []
var _choice_rects: Array[Rect2] = []

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://fonts/Grenze-Regular.ttf")
	bold = load("res://fonts/Grenze-SemiBold.ttf")
	gothic = load("res://fonts/GrenzeGotisch-SemiBold.ttf")
	for f: FontFile in [font, bold, gothic]: f.fallbacks = [ThemeDB.fallback_font]
	_hud_empty = load("res://sprites/UI/hud_empty.png")
	_hud_red = load("res://sprites/UI/hud_red.png")
	_paper = load("res://sprites/UI/parchment.png")
	_face_hunter = load("res://sprites/UI/face_hunter.png")
	cv = Canvas.new()
	cv.hud = self
	cv.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cv)
	var top := CanvasLayer.new()
	top.layer = 20
	add_child(top)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(_fade)
	_loading = Label.new()
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.add_theme_font_override("font", font)
	_loading.add_theme_font_size_override("font_size", 28)
	_loading.add_theme_color_override("font_color", Color(0.85, 0.74, 0.5))
	_loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading.visible = false
	top.add_child(_loading)
	_trail = LoadTrail.new()
	_trail.hud = self
	_trail.set_anchors_preset(Control.PRESET_FULL_RECT)
	_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail.visible = false
	top.add_child(_trail)
	_soft = _soft_blob()
	_moon = _blood_moon()
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.02, 0.02, 0.03, 0.88), Color(0.02, 0.02, 0.03, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	_grad = gt
	var cj = JSON.parse_string(FileAccess.get_file_as_string("res://photos/credits.json")) if FileAccess.file_exists("res://photos/credits.json") else null
	if cj is Dictionary:
		for k in cj: credits[k] = "Photo: %s · %s · Wikimedia Commons" % [cj[k].get("artist", "?"), cj[k].get("license", "?")]
	has_save = G.has_save()
	if has_save: menu_idx = 1

static func _soft_blob() -> Texture2D:
	var n := 128
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var r := clampf(Vector2((x + 0.5) / n * 2.0 - 1.0, (y + 0.5) / n * 2.0 - 1.0).length(), 0.0, 1.0)
			var a := 1.0 - r
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	return ImageTexture.create_from_image(img)

static func _blood_moon() -> Texture2D:
	var n := 192
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fn := FastNoiseLite.new()
	fn.seed = 1521
	fn.frequency = 0.018
	fn.fractal_octaves = 2
	for y in n:
		for x in n:
			var p := Vector2((x + 0.5) / n * 2.0 - 1.0, (y + 0.5) / n * 2.0 - 1.0)
			var r := p.length()
			if r >= 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var edge := smoothstep(1.0, 0.93, r)
			var limb := clampf(1.0 - r * r * 0.22, 0.78, 1.0)
			var m := fn.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var maria := lerpf(0.87, 1.0, smoothstep(0.35, 0.68, m))
			var shade := limb * maria
			# luminous pale-rose / copper harvest moon, subtle enough to sit in the twilight sky
			var col := Color(0.92 * shade, 0.72 * shade, 0.66 * shade, edge * 0.58)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

# ------------------------------------------------------------------ what the game calls

func toast(s: String) -> void:
	for t in toasts:
		if t[0] == s:
			t[1] = 4.5
			return
	toasts.append([s, 4.5])
	if toasts.size() > 5: toasts.pop_front()

func banner(s: String, sub := "") -> void:
	banner_text = s; banner_sub = sub; banner_t = 3.6

## Fade the whole screen to black (1) or back (0); await it.
func fade_to(alpha: float, duration: float) -> void:
	if _fade_tw: _fade_tw.kill()
	if G.instant:
		_fade.color.a = alpha
		return
	_fade_tw = create_tween()
	_fade_tw.tween_property(_fade, "color:a", alpha, duration)
	# wait on a timer, not on the tween: a tween killed by a later fade never finishes, and whoever was
	# waiting on it (a level change holding G.transitioning) would hang for good
	await get_tree().create_timer(duration).timeout

## A line on the black screen while a level is built: big towns take seconds in a browser.
func loading(text: String, from := "", to := "") -> void:
	_loading.text = text
	_loading.visible = text != ""
	_load_from = from; _load_to = to
	load_p = 0.0
	_trail.visible = text != "" and to != ""
	if _trail.visible: _loading.position.y = -sz_up()

func sz_up() -> float: return get_viewport().get_visible_rect().size.y * 0.3

func load_progress(p: float) -> void:
	load_p = p

func set_black(alpha: float) -> void:
	if _fade_tw: _fade_tw.kill()
	_fade.color.a = alpha

func open_map(travel: bool) -> void:
	if has_node("/root/HudMap"): get_node("/root/HudMap").open(travel)
	else: toast("The map is not drawn yet.")

# ------------------------------------------------------------------ timers and input

func _process(dt: float) -> void:
	t += dt
	msg_t = maxf(0.0, msg_t - dt)
	banner_t = maxf(0.0, banner_t - dt)
	for i in range(toasts.size() - 1, -1, -1):
		toasts[i][1] -= dt
		if toasts[i][1] <= 0.0: toasts.remove_at(i)
	if G.state != last_state:
		if G.state == G.State.TITLE:
			has_save = G.has_save()
			toasts.clear()
			banner_t = 0.0
		last_state = G.state
	if G.state != G.State.TITLE and G.state != G.State.BESTIARY: play_time += dt
	cv.queue_redraw()

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if G.state == G.State.TITLE:
			if chapter_open:
				for i in _chapter_rects.size():
					if _chapter_rects[i].has_point(ev.position):
						chapter_idx = i
						chapter_open = false
						play_time = 0.0
						G.start_chapter(i)
						return
				chapter_open = false
				return
			for i in _menu_rects.size():
				if _menu_rects[i].has_point(ev.position):
					menu_idx = i
					activate(i)
		elif G.state == G.State.DIALOGUE and Engine.get_process_frames() > G.dlg_frame:
			if not G.choosing_now(): G.advance_dialogue()
			else:
				for i in _choice_rects.size():
					if _choice_rects[i].has_point(ev.position): G.dlg_sel = i; G.advance_dialogue(); break
			return
		elif G.state == G.State.STORY and G.story_t > 1.5: G.close_story()
		elif G.state == G.State.ENDING and G.ending_t > 4.0: G.leave_ending()
		for p in pages: p.click(ev.position)
		return
	if ev is InputEventMouseMotion and G.state == G.State.DIALOGUE:
		if G.choosing_now():
			for i in mini(_choice_rects.size(), G.dlg_choices.size()):
				if _choice_rects[i].has_point(ev.position): G.dlg_sel = i
		return
	if ev is InputEventMouseMotion and G.state == G.State.TITLE:
		if chapter_open:
			for i in _chapter_rects.size():
				if _chapter_rects[i].has_point(ev.position): chapter_idx = i
			return
		for i in _menu_rects.size():
			if _menu_rects[i].has_point(ev.position): menu_idx = i
		return
	if not (ev is InputEventKey) or not ev.pressed or ev.echo: return
	var k: int = ev.keycode
	var next := k in [KEY_ENTER, KEY_KP_ENTER, KEY_E, KEY_SPACE]
	var down := k in [KEY_DOWN, KEY_S]; var up := k in [KEY_UP, KEY_W]
	for p in pages:
		if p.key(k, next): return
	match G.state:
		G.State.TITLE:
			if chapter_open:
				var nc := G.CHAPTERS.size()
				if k == KEY_ESCAPE: chapter_open = false
				elif down: chapter_idx = (chapter_idx + 1) % nc
				elif up: chapter_idx = (chapter_idx + nc - 1) % nc
				elif next:
					chapter_open = false
					play_time = 0.0
					G.start_chapter(chapter_idx)
				return
			if down: menu_idx = (menu_idx + 1) % ITEMS.size()
			if up: menu_idx = (menu_idx + ITEMS.size() - 1) % ITEMS.size()
			if next: activate(menu_idx)
		G.State.PLAY:
			if k == KEY_T:
				show_pointer = not show_pointer
				toast("Quest arrow on  (T)" if show_pointer else "Quest arrow off: follow the objective, or press T")
		G.State.DEAD:
			if next: G.respawn()
		G.State.DIALOGUE:
			if Engine.get_process_frames() <= G.dlg_frame: return
			if G.choosing_now():
				var nc := G.dlg_choices.size()
				if down: G.dlg_sel = (G.dlg_sel + 1) % nc
				if up: G.dlg_sel = (G.dlg_sel + nc - 1) % nc
				if k >= KEY_1 and k <= KEY_9 and k - KEY_1 < nc: G.dlg_sel = k - KEY_1
				if k in [KEY_ENTER, KEY_KP_ENTER, KEY_E]: G.advance_dialogue()
			elif next: G.advance_dialogue()
		G.State.STORY:
			if G.story_t > 1.5: G.close_story()
		G.State.ENDING:
			if G.ending_t > 4.0: G.leave_ending()

func activate(i: int) -> void:
	var enabled := has_save if i == 1 else true
	if not enabled:
		msg = "Complete the game to unlock Chapter Select." if i == 2 else "%s is not yet part of this tale." % ITEMS[i]
		msg_t = 2.5
		return
	match i:
		0: play_time = 0.0; G.start_game()
		1: play_time = 0.0; G.continue_game()
		2: chapter_open = true; chapter_idx = 0
		3:
			if has_node("/root/HudMap"): get_node("/root/HudMap").open_bestiary()
			else: msg = "The bestiary is still being written."; msg_t = 2.5
		4:
			if OS.has_feature("web"): msg = "Close the tab to leave the valley."; msg_t = 2.5
			else: get_tree().quit()

# ------------------------------------------------------------------ drawing helpers

## Text with a dark outline inside a rect.
func txt(r: Rect2, s: String, size: float, c: Color, anchor := UL, wrap := false) -> void:
	if s == "" or c.a <= 0.0: return
	var fs := maxi(6, roundi(size * 1.12))   # Grenze runs small and narrow
	var h_align: HorizontalAlignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][anchor % 3]
	var asc := font.get_ascent(fs)
	var y := r.position.y + asc
	if anchor >= 3: y = r.position.y + (r.size.y - font.get_height(fs)) / 2.0 + asc
	var at := Vector2(r.position.x, y)
	var o := maxi(2, roundi(size / 12.0))
	var oc := Color(0, 0, 0, c.a * 0.85)
	if wrap:
		cv.draw_multiline_string_outline(font, at, s, h_align, r.size.x, fs, -1, o, oc)
		cv.draw_multiline_string(font, at, s, h_align, r.size.x, fs, -1, c)
	else:
		cv.draw_string_outline(font, at, s, h_align, r.size.x, fs, o, oc)
		cv.draw_string(font, at, s, h_align, r.size.x, fs, c)

## Ink on parchment: no outline.
func ink(r: Rect2, s: String, size: float, c: Color, f: Font, anchor := UL, wrap := false) -> void:
	var fs := maxi(6, roundi(size))
	var al: HorizontalAlignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][anchor % 3]
	var y := r.position.y + f.get_ascent(fs)
	if anchor >= 3: y += (r.size.y - f.get_height(fs)) / 2.0
	if wrap: cv.draw_multiline_string(f, Vector2(r.position.x, y), s, al, r.size.x, fs, -1, c)
	else: cv.draw_string(f, Vector2(r.position.x, y), s, al, r.size.x, fs, c)

func _w(f: Font, s: String, size: float) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size)).x

## A slip of parchment for short notes.
func slip(r: Rect2, k: float, a := 1.0) -> void:
	box(Rect2(r.position + Vector2(2, 3) * k, r.size), Color(0, 0, 0, 0.45 * a))
	box(r, Color(INKED.r * 0.6, INKED.g * 0.6, INKED.b * 0.6, a))
	box(r.grow(-2.0 * k), Color(0.776, 0.682, 0.522, a))
	box(r.grow(-4.0 * k), Color(PAPER.r, PAPER.g, PAPER.b, a))

## The framed parchment: corners as drawn, edges repeated so the embroidery keeps its size.
func parchment(r: Rect2, s: float) -> void:
	var ts := _paper.get_size(); var m := 36.0; var e := m * s
	var mid := ts - Vector2(m, m) * 2.0
	cv.draw_texture_rect_region(_paper, Rect2(r.position + Vector2(e, e), r.size - Vector2(e, e) * 2.0), Rect2(m, m, mid.x, mid.y))
	for hor: bool in [true, false]:
		var span := (r.size.x if hor else r.size.y) - e * 2.0
		var part := mid.x if hor else mid.y
		var n := maxi(1, roundi(span / (part * s)))
		for i in n:
			var d := span / n
			for far: bool in [false, true]:
				if hor: cv.draw_texture_rect_region(_paper, Rect2(r.position.x + e + i * d, r.end.y - e if far else r.position.y, d + 0.5, e), Rect2(m, ts.y - m if far else 0.0, part, m))
				else: cv.draw_texture_rect_region(_paper, Rect2(r.end.x - e if far else r.position.x, r.position.y + e + i * d, e, d + 0.5), Rect2(ts.x - m if far else 0.0, m, m, part))
	for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		cv.draw_texture_rect_region(_paper, Rect2(r.position + (r.size - Vector2(e, e)) * c, Vector2(e, e)), Rect2((ts - Vector2(m, m)) * c, Vector2(m, m)))

static func _name_of(s: String) -> String: return s.split(",")[0].split("·")[0].strip_edges()

## The speaker's head, cut from the figure standing in the level; null for things and places.
func _face(who: String) -> Texture2D:
	if who == "": return _face_hunter
	for n in get_tree().get_nodes_in_group("interact"):
		if not (n is Prop) or n.kind != "npc" or n.fig == null or _name_of(n.display) != _name_of(who): continue
		var key: String = n.fig.fig_name
		if _faces.has(key): return _faces[key]
		var path := "res://sprites/Pixel/%s/rotation_%s.png" % [key, "south-east" if n.id == "azorel" else "south"]
		if not ResourceLoader.exists(path): return null
		var img: Image = (load(path) as Texture2D).get_image()
		if img.is_compressed(): img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var u := img.get_used_rect()
		var side := maxi(20, roundi(u.size.y * 0.42)) if u.size.y > u.size.x * 1.1 and n.id != "azorel" else maxi(u.size.x, u.size.y) + 2
		var cut := Image.create(side, side, false, Image.FORMAT_RGBA8)
		cut.blit_rect(img, Rect2i(u.get_center().x - side / 2, u.position.y - 2, side, side), Vector2i.ZERO)
		cut.resize(side * 6, side * 6, Image.INTERPOLATE_NEAREST)
		_faces[key] = ImageTexture.create_from_image(cut)
		return _faces[key]
	return null

func box(r: Rect2, c: Color) -> void:
	cv.draw_rect(r, c)

func frame(r: Rect2, c: Color, w: float) -> void:
	cv.draw_rect(r.grow(-w / 2.0), c, false, w)

func disc(c: Vector2, r: float, col: Color) -> void:
	cv.draw_circle(c, r, col)

func soft(c: Vector2, rx: float, ry: float, col: Color) -> void:
	cv.draw_texture_rect(_soft, Rect2(c.x - rx, c.y - ry, rx * 2.0, ry * 2.0), false, col)

func bar(r: Rect2, frac: float, col: Color, k: float) -> void:
	var g := 2.0 * k
	box(r.grow(g), Color(0, 0, 0, 0.75))
	box(r, Color(0.12, 0.1, 0.1, 0.9))
	box(Rect2(r.position, Vector2(r.size.x * clampf(frac, 0.0, 1.0), r.size.y)), col)
	frame(r.grow(g), IRON, 1.5 * k)

func photo(photo_id: String) -> Texture2D:
	if not photos.has(photo_id): photos[photo_id] = Mats.tex("res://photos/%s.jpg" % photo_id)
	return photos[photo_id]

## Draw a texture filling a rect, cropped to it (or fitted inside it).
func image(tex: Texture2D, r: Rect2, crop := true, mod := Color.WHITE) -> void:
	var ts := tex.get_size()
	var ta := ts.x / ts.y; var ra := r.size.x / r.size.y
	if crop:
		var src := Rect2(Vector2.ZERO, ts)
		if ta > ra: src = Rect2((ts.x - ts.y * ra) / 2.0, 0, ts.y * ra, ts.y)
		else: src = Rect2(0, (ts.y - ts.x / ra) / 2.0, ts.x, ts.x / ra)
		cv.draw_texture_rect_region(tex, r, src, mod)
	else:
		var dst := r
		if ta > ra: dst = Rect2(r.position.x, r.position.y + (r.size.y - r.size.x / ta) / 2.0, r.size.x, r.size.x / ta)
		else: dst = Rect2(r.position.x + (r.size.x - r.size.y * ta) / 2.0, r.position.y, r.size.y * ta, r.size.y)
		cv.draw_texture_rect(tex, dst, false, mod)

# ------------------------------------------------------------------ draw

func draw() -> void:
	for p in pages:
		if p.covers():
			p.draw()
			return
	match G.state:
		G.State.TITLE: _draw_title()
		G.State.STORY: _draw_story()
		G.State.ENDING: _draw_ending(G.ending_t)
		_:
			if is_instance_valid(G.player): _draw_hud(G.player)
	for p in pages: p.draw()

func _draw_title() -> void:
	var sz := cv.size; var W := sz.x; var H := sz.y; var s := W / 1440.0
	var oy := (H - 810.0 * s) / 2.0   # letterbox when the window is taller than 16:9
	box(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.03))
	var D := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(x * s, oy + y * s, w * s, h * s)
	# the photo fills the whole window (cropped) with a slow breathing drift
	var tp := photo("title_biertan")
	var pa := tp.get_size().x / tp.get_size().y if tp else 16.0 / 9.0
	var drift := 1.018 + 0.015 * sin(t * 0.14)
	var cam_r := Rect2((1.0 - drift) * 0.5 * W, (1.0 - drift) * 0.5 * H, W * drift, H * drift)
	if tp: image(tp, cam_r, true, Color(0.95, 0.92, 0.96))
	# where the cropped photo actually lands, so the moon and lit windows stay on the photo in any window shape
	var tw := cam_r.size.x if W / H > pa else cam_r.size.y * pa
	var th := tw / pa; var tx := cam_r.position.x + (cam_r.size.x - tw) / 2.0; var ty := cam_r.position.y + (cam_r.size.y - th) / 2.0; var ps := tw / 1440.0
	var PV := func(x: float, y: float) -> Vector2: return Vector2(tx + x * ps, ty + y * ps)
	# warm dusk rim behind the fortified church towers
	soft(PV.call(1030, 520), 420 * ps, 260 * ps, Color(AMBER.r, AMBER.g * 0.55, BLOOD.b * 0.4, 0.14))
	# luminous harvest/blood moon behind thin night clouds
	var mc: Vector2 = PV.call(1150, 150)
	soft(mc, 260 * ps, 260 * ps, Color(0.75, 0.35, 0.28, 0.18))
	var mr := 50.0 * ps
	cv.draw_texture_rect(_moon, Rect2(mc.x - mr, mc.y - mr, mr * 2.0, mr * 2.0), false)
	# faint, diffused candlelight inside the tall nave lancet windows (no hard rectangles)
	var flp := 0.14 + 0.04 * sin(t * 3.2)
	for wp in [Vector2(778, 650), Vector2(832, 650)]:
		soft(PV.call(wp.x, wp.y), 14 * ps, 28 * ps, Color(AMBER.r, AMBER.g * 0.8, AMBER.b * 0.5, flp))
	# drifting mist
	for m in 2:
		var my := 520.0 if m == 0 else 600.0
		var mx := 720.0 + sin(t * (0.16 if m == 0 else 0.12) + (0.0 if m == 0 else 1.7)) * 80.0
		soft(PV.call(mx, my + 120.0), 820.0 * ps, 140.0 * ps, Color(0.59, 0.63, 0.69, 0.10))
	# rising ember motes across the valley
	for e in 14:
		var seed_e := float(e) * 1.731
		var phase := fmod(t * (0.045 + 0.015 * sin(seed_e * 3.1)) + seed_e * 0.29, 1.0)
		var ex := fmod(seed_e * 0.37, 1.0) * W + sin(t * 0.9 + seed_e * 5.0) * 28.0 * s
		var ey := H * (1.05 - phase * 1.1)
		var ea := sin(phase * PI) * (0.35 + 0.25 * sin(t * 3.5 + seed_e))
		var ec := AMBER if e % 3 != 0 else BLOOD.lightened(0.2)
		soft(Vector2(ex, ey), 7.0 * s, 7.0 * s, Color(ec.r, ec.g, ec.b, ea * 0.45))
		disc(Vector2(ex, ey), (1.6 if e % 2 == 0 else 1.1) * s, Color(ec.r, ec.g, ec.b, ea))
	# atmospheric left & bottom vignette for readable typography
	cv.draw_texture_rect(_grad, Rect2(0, 0, 820 * s, H), false)
	box(Rect2(0, H - 90 * s, W, 90 * s), Color(0.02, 0.02, 0.03, 0.42))
	txt(D.call(96, 224, 900, 30), "Anno MDXXI · Siebenbürgen", 20 * s, AMBER.lerp(MUTED, 0.45))
	txt(D.call(88, 222, 1000, 150), "Biertan", 122 * s, TEXT)
	txt(D.call(96, 394, 900, 40), "A Hunter’s Ballad of Transylvania", 28 * s, MUTED)
	# hairline rule + crimson diamond ornament above the menu
	var rule_y := oy + 442.0 * s
	box(Rect2(96 * s, rule_y, 380 * s, maxf(1.0, 1.5 * s)), Color(AMBER.r, AMBER.g, AMBER.b, 0.32))
	var oc := Vector2(96 * s, rule_y + 0.5 * s); var od := 4.5 * s
	cv.draw_colored_polygon(PackedVector2Array([oc + Vector2(0, -od), oc + Vector2(od, 0), oc + Vector2(0, od), oc + Vector2(-od, 0)]), BLOOD)
	_menu_rects.clear()
	for i in ITEMS.size():
		var r: Rect2 = D.call(88, 466 + i * 58, 460, 50)
		_menu_rects.append(r)
		var enabled := has_save if i == 1 else true
		var sel := i == menu_idx
		var col := TEXT if sel else MUTED
		if not enabled: col.a = 0.45
		if sel:
			box(Rect2(r.position.x, r.position.y + 4 * s, r.size.x, r.size.y - 8 * s), Color(BLOOD.r * 0.42, BLOOD.g * 0.15, BLOOD.b * 0.15, 0.32))
			box(Rect2(r.position.x, r.position.y + 4 * s, 3.0 * s, r.size.y - 8 * s), BLOOD)
			var c := Vector2(r.position.x + 20 * s, r.position.y + r.size.y / 2.0)
			var d := 7.8 * s
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0)]), BLOOD)
		txt(Rect2(r.position.x + (42 + (6.0 if sel else 0.0)) * s, r.position.y + 5 * s, r.size.x, r.size.y), ITEMS[i], 32 * s, col)
	txt(D.call(96, 770, 900, 26), "Salt for the dead. Silver for what walks.", 18 * s, MUTED.darkened(0.3))
	txt(D.call(644, 772, 700, 24), "WASD move · Mouse attack · Space dodge · E interact · Q tincture · T quest arrow", 15 * s, MUTED.darkened(0.35), UR)
	if msg_t > 0.0: txt(D.call(96, 738, 900, 28), msg, 20 * s, Color(AMBER.r, AMBER.g, AMBER.b, minf(1.0, msg_t)))
	if chapter_open:
		box(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.03, 0.78))
		var pw := 640.0 * s; var ph := 560.0 * s
		var px := (W - pw) * 0.5; var py := (H - ph) * 0.5
		box(Rect2(px, py, pw, ph), Color(0.08, 0.07, 0.06, 0.96))
		frame(Rect2(px, py, pw, ph), Color(AMBER.r, AMBER.g, AMBER.b, 0.45), maxf(1.5, 2.0 * s))
		txt(Rect2(px + 28 * s, py + 20 * s, pw - 56 * s, 34 * s), "CHAPTER SELECT", 26 * s, AMBER)
		txt(Rect2(px + 28 * s, py + 52 * s, pw - 56 * s, 20 * s), "Choose where to begin your hunt (Esc to close)", 14 * s, MUTED)
		_chapter_rects.clear()
		for i in G.CHAPTERS.size():
			var cr := Rect2(px + 28 * s, py + (84.0 + i * 36.0) * s, pw - 56 * s, 32.0 * s)
			_chapter_rects.append(cr)
			var csel := i == chapter_idx
			if csel:
				box(cr, Color(BLOOD.r * 0.45, BLOOD.g * 0.16, BLOOD.b * 0.16, 0.45))
				box(Rect2(cr.position.x, cr.position.y, 3.0 * s, cr.size.y), BLOOD)
			txt(Rect2(cr.position.x + 14 * s, cr.position.y + 4 * s, cr.size.x - 20 * s, cr.size.y), G.CHAPTERS[i].name, 19 * s, TEXT if csel else MUTED)

func _draw_hud(p: Player) -> void:
	var W := cv.size.x; var H := cv.size.y; var k := H / 720.0
	var R := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(x * k, y * k, w * k, h * k)
	var full := Rect2(0, 0, W, H)
	if p.hurt_flash > 0.0: box(full, Color(0.7, 0.05, 0.05, p.hurt_flash * 0.8))
	if G.current == "hollow" and p.madness > p.max_hp:
		var mk := (p.madness - p.max_hp) / p.max_hp
		box(full, Color(0.3, 0.1, 0.4, maxf(0.0, 0.12 * mk + 0.05 * mk * sin(t * 5.0))))
	if p.vamp_t > 0.0: box(full, Color(0.4, 0, 0.05, 0.12))
	var hs := 0.72 * k
	var ho := Vector2(12, 9) * k
	var hz := _hud_empty.get_size()
	cv.draw_texture_rect(_hud_empty, Rect2(ho, hz * hs), false)
	var hw := 139.0 + 286.0 * clampf(p.hp / p.max_hp, 0.0, 1.0)
	cv.draw_texture_rect_region(_hud_red, Rect2(ho, Vector2(hw, hz.y) * hs), Rect2(0, 0, hw, hz.y))
	var sub: Rect2 = R.call(122, 85, 170, 6)
	var sub_label: Rect2 = R.call(300, 80, 400, 16)
	if G.current in ["forest", "hills", "vineyard"]:
		bar(sub, G.dusk, Color("5a6aa8").lerp(Color("e8a94a"), 1.0 - G.dusk), k)
		txt(sub_label, "DUSK" if G.dusk < 0.85 else ("NIGHT FALLS" if G.dusk < 1.0 else "MIDNIGHT"), 12 * k, TEXT if G.dusk < 0.85 else BLOOD, ML)
	elif G.current == "hollow":
		var cap := p.max_hp * 2.0
		bar(sub, p.madness / cap, Color("7a4aa8"), k)
		txt(sub_label, "MADNESS" if p.madness < cap * 0.75 else "THE WOOD WHISPERS", 12 * k, Color("b08ad8"), ML)
	elif G.current == "church":
		if p.vamp_t > 0.0:
			bar(sub, p.vamp_t / 18.0, Color("8a0a14"), k)
			txt(sub_label, "VAMPIRE  (tinctures burn)", 12 * k, BLOOD, ML)
		else:
			bar(sub, p.blood / 5.0, Color("8a0a14"), k)
			txt(sub_label, "BLOOD CURSE", 12 * k, Color("d07070"), ML)
	var iy := 97.0 if G.current in ["forest", "hills", "vineyard", "hollow", "church"] else 86.0
	var ix := 126.0
	for it: Array in [["coin", p.coins], ["tincture", p.potions]] + ([["salt", p.salt]] if p.salt_unlocked else []):
		var ic: Vector2 = Vector2(ix + 6, iy + 9) * k
		match it[0]:
			"coin":
				disc(ic, 7.5 * k, INKED); disc(ic, 5.5 * k, Color("d9a441"))
			"tincture":
				box(Rect2(ic + Vector2(-3, -9) * k, Vector2(6, 6) * k), INKED); disc(ic + Vector2(0, 1) * k, 7.0 * k, INKED); disc(ic + Vector2(0, 1) * k, 5.0 * k, Color("a5344c"))
			"salt":
				box(Rect2(ic - Vector2(7, 6) * k, Vector2(14, 13) * k), INKED); box(Rect2(ic - Vector2(5, 4) * k, Vector2(10, 9) * k), TEXT)
		txt(R.call(ix + 19, iy, 80, 18), str(it[1]), 16 * k, Color("f1e3bf"), ML)
		ix += 32.0 + 9.0 * str(it[1]).length() + 14.0
	if p.haste_t > 0.0: txt(R.call(ix, iy, 200, 18), "Swift %ds" % int(p.haste_t), 14 * k, Color(0.7, 0.9, 0.6), ML)
	# the job in hand: a slip of parchment under a wax seal
	var ql := _short_objective(Quests.objective())
	if ql != "":
		var qr := Rect2(32 * k, 122 * k, _w(font, ql, 19 * k) + 50 * k, 32 * k)
		slip(qr, k)
		var sc := Vector2(qr.position.x + 5 * k, qr.get_center().y)
		disc(sc, 18 * k, Color("2a0808")); disc(sc, 16 * k, Color("6b1515")); disc(sc, 12.5 * k, WAX); disc(sc - Vector2(2, 2) * k, 10 * k, Color("a62c28"))
		ink(Rect2(sc.x - 16 * k, sc.y - 16 * k, 32 * k, 32 * k), "B", 21 * k, Color("f0d9b0"), gothic, MC)
		ink(Rect2(qr.position.x + 34 * k, qr.position.y, qr.size.x, qr.size.y), ql, 19 * k, INKED, font, ML)
	if show_pointer and G.state == G.State.PLAY:
		var tg := Quests.target()
		if not tg.is_empty(): _draw_pointer(p, tg[0], tg[1], k)
	for i in toasts.size():
		var ta := minf(1.0, toasts[i][1])
		var tw := _w(font, toasts[i][0], 17 * k) + 26 * k
		var tr := Rect2(W - tw - 18 * k, (18 + i * 36) * k, tw, 30 * k)
		slip(tr, k, ta)
		ink(tr, toasts[i][0], 17 * k, Color(INKED.r, INKED.g, INKED.b, ta), font, MC)
	if banner_t > 0.0:
		var a := minf(1.0, banner_t) * minf(1.0, (3.6 - banner_t) * 3.0)
		txt(Rect2(0, 112 * k, W, 50 * k), banner_text, 44 * k, Color(TEXT.r, TEXT.g, TEXT.b, a), MC)
		txt(Rect2(0, 164 * k, W, 30 * k), banner_sub, 18 * k, Color(MUTED.r, MUTED.g, MUTED.b, a), MC)
	var bs = G.boss
	if bs != null and is_instance_valid(bs) and bs.max_hp > 0.0:
		var r := Rect2(W / 2.0 - 280 * k, 60 * k, 560 * k, 14 * k)
		bar(r, bs.hp / bs.max_hp, Color("b3372f"), k)
		box(Rect2(r.position.x + r.size.x * 0.33 - k, r.position.y, 2 * k, r.size.y), Color.BLACK)
		box(Rect2(r.position.x + r.size.x * 0.66 - k, r.position.y, 2 * k, r.size.y), Color.BLACK)
		txt(Rect2(0, 34 * k, W, 22 * k), bs.hud_name(), 18 * k, TEXT, MC)
		var hint: String = bs.hud_hint()
		if hint != "": txt(Rect2(0, 82 * k, W, 22 * k), hint, 14 * k, AMBER, MC)
	if G.state == G.State.PLAY:
		var near := Interact.nearest(p.pos)
		if near and not (near is Prop and near.id == "azorel"): _draw_prompt(near, k)   # he is always at your heel: E still works, no tag
	if G.state == G.State.DIALOGUE and G.dlg_idx < G.dlg_lines.size(): _draw_dialogue(W, H, k)
	if G.state == G.State.DEAD:
		box(full, Color(0.1, 0, 0, 0.6))
		txt(Rect2(0, H / 2.0 - 50 * k, W, 64 * k), "You have fallen", 56 * k, BLOOD, MC)
		txt(Rect2(0, H / 2.0 + 20 * k, W, 30 * k), "Press E to rise again in " + G.home_name(), 20 * k, MUTED, MC)
	if play_time < 25.0 and G.state == G.State.PLAY:
		var ha := clampf(25.0 - play_time, 0.0, 1.0)
		box(Rect2(14 * k, H - 44 * k, 660 * k, 26 * k), Color(0.03, 0.03, 0.05, 0.65 * ha))
		txt(Rect2(24 * k, H - 40 * k, W, 20 * k), "WASD move · Mouse aim + click attack · Space dodge · E interact · Q tincture · L journal · M map", 14 * k, Color(TEXT.r, TEXT.g, TEXT.b, 0.85 * ha))

## The quest pointer: an arrow beside the hunter turning toward where the job sends him next, with the
## place's name and how far it is. T turns it off for players who would rather find their way.
func _draw_pointer(p: Player, at: Vector2, _label_text: String, k: float) -> void:
	var d := at - p.pos
	var metres := d.length() * Fx.S
	if metres < 2.5 or Fx.cam == null: return
	var c := cv.size / 2.0
	var world := Fx.to3(p.pos, 0.7)
	if not Fx.cam.is_position_behind(world): c = Fx.cam.unproject_position(world)
	var dir := (_road_aim(p.pos, at) - p.pos).normalized()
	var pos := c + dir * 92.0 * k
	var side := dir.orthogonal()
	for o in [[Vector2(1.5, 2.5) * k, Color(0.08, 0.03, 0.02, 0.9)], [Vector2.ZERO, Color("a62c28")]]:
		var q: Vector2 = pos + o[0]
		cv.draw_colored_polygon(PackedVector2Array([q + dir * 13.0 * k, q - dir * 13.0 * k + side * 11.0 * k, q - dir * 13.0 * k - side * 11.0 * k]), o[1])

## A small wooden tag over whatever E would act on.
func _draw_prompt(near: Node, k: float) -> void:
	var s: String = near.prompt_text()
	if s == "": return
	var key := s.begins_with("E  ")
	if key: s = s.substr(1).strip_edges()
	var at := Vector2(cv.size.x / 2.0, cv.size.y - 90.0 * k)
	var tall := 1.75 if near is Prop and near.kind == "npc" else 1.2
	if Fx.cam != null and not Fx.cam.is_position_behind(Fx.to3(near.pos, tall)): at = Fx.cam.unproject_position(Fx.to3(near.pos, tall))
	var w := _w(font, s, 18 * k) + (50.0 if key else 24.0) * k
	var r := Rect2(clampf(at.x - w / 2.0, 8 * k, cv.size.x - w - 8 * k), clampf(at.y - 34 * k, 170 * k, cv.size.y - 60 * k), w, 32 * k)
	box(Rect2(r.position + Vector2(2, 3) * k, r.size), Color(0, 0, 0, 0.45))
	box(r, Color("150d08")); box(r.grow(-2 * k), Color("6e4a30")); box(r.grow(-4 * k), Color("4a3020"))
	var x := r.position.x + 12 * k
	if key:
		var kr := Rect2(r.position.x + 8 * k, r.position.y + 6 * k, 22 * k, 20 * k)
		box(kr, Color("150d08")); box(Rect2(kr.position + Vector2(2, 2) * k, kr.size - Vector2(4, 6) * k), PAPER)
		ink(Rect2(kr.position - Vector2(0, 1) * k, kr.size), "E", 15 * k, INKED, bold, MC)
		x = kr.end.x + 9 * k
	ink(Rect2(x, r.position.y, w, r.size.y), s, 18 * k, Color("f1e3bf"), font, ML)

## The framed parchment. A line that starts with "> " is the hunter speaking; a line in brackets is what happens.
func _draw_dialogue(W: float, H: float, k: float) -> void:
	var line: String = G.dlg_lines[G.dlg_idx]
	var who: String = G.dlg_speaker
	var mine := line.begins_with("> ")
	if mine: line = line.substr(2)
	var act := line.begins_with("(") and line.ends_with(")") and line.count("(") == 1
	if act: line = line.substr(1, line.length() - 2)
	var face := _face("" if mine else who)
	var r := Rect2(W / 2.0 - 390 * k, H - 226 * k, 780 * k, 206 * k)
	parchment(r, 0.95 * k)
	var x := r.position.x + 44 * k
	var y := r.position.y + 36 * k
	if face != null:
		var fr := Rect2(x, r.get_center().y - 62 * k, 124 * k, 124 * k)
		box(fr, Color("15100c")); box(fr.grow(-2 * k), IRON); box(fr.grow(-6 * k), Color("15100c")); box(fr.grow(-8 * k), Color("2e2119"))
		cv.draw_texture_rect(face, fr.grow(-8 * k), false)
		x += 144 * k
	var tw := r.end.x - x - 48 * k
	ink(Rect2(x, y - 4 * k, tw, 34 * k), "The hunter" if mine else _name_of(who), 29 * k, WAX, gothic)
	ink(Rect2(x, y + 36 * k, tw, 110 * k), line, 21 * k if line.length() > 170 else 23 * k, INK_SOFT if act else INKED, font, UL, true)
	if G.choosing_now():
		var n: int = G.dlg_choices.size()
		_choice_rects.clear()
		for i in n:
			var cr := Rect2(r.position.x + 40 * k, r.position.y - (n - i) * 37 * k - 4 * k, r.size.x - 80 * k, 33 * k)
			_choice_rects.append(cr)
			slip(cr, k, 1.0 if i == G.dlg_sel else 0.86)
			if i == G.dlg_sel: cv.draw_colored_polygon(PackedVector2Array([cr.position + Vector2(12, 9) * k, cr.position + Vector2(12, 24) * k, cr.position + Vector2(23, 16.5) * k]), WAX)
			ink(Rect2(cr.position.x + 32 * k, cr.position.y, cr.size.x - 40 * k, cr.size.y), G.dlg_choices[i], 20 * k, WAX if i == G.dlg_sel else INKED, font, ML)
	else:
		var c := Vector2(r.end.x - 52 * k, r.end.y - 42 * k + sin(t * 4.0) * 2.0 * k)
		cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -5) * k, c + Vector2(9, -5) * k, c + Vector2(0, 6) * k]), WAX)

## Where the arrow should point: straight at the goal, unless the hunter stands on a road that also passes near
## the goal; then a spot a little way along that road toward it, so the arrow follows the bends.
func _road_aim(from: Vector2, at: Vector2) -> Vector2:
	if not is_instance_valid(G.level) or from.distance_to(at) < 260.0: return at
	for r in G.level.roads:
		var pts: Array = r.pts
		if pts.size() < 2: continue
		var a := _along(pts, from)
		if a[1] > r.width * 0.5 + 90.0: continue
		var b := _along(pts, at)
		if b[1] > r.width * 0.5 + 260.0: continue
		var s: float = a[0] + clampf(b[0] - a[0], -220.0, 220.0)
		if absf(b[0] - a[0]) < 60.0: return at
		return _point_at(pts, s)
	return at

## [distance along the polyline to the spot nearest q, how far q is from it]
func _along(pts: Array, q: Vector2) -> Array:
	var best := INF; var best_s := 0.0; var acc := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		var ab := b - a; var L2 := ab.length_squared()
		var t := 0.0 if L2 == 0.0 else clampf((q - a).dot(ab) / L2, 0.0, 1.0)
		var dd := q.distance_to(a + ab * t)
		if dd < best: best = dd; best_s = acc + sqrt(L2) * t
		acc += sqrt(L2)
	return [best_s, best]

func _point_at(pts: Array, s: float) -> Vector2:
	var acc := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]; var b: Vector2 = pts[i + 1]
		var l := a.distance_to(b)
		if acc + l >= s: return a.lerp(b, (s - acc) / maxf(l, 0.001))
		acc += l
	return pts[pts.size() - 1]

func _draw_story() -> void:
	var W := cv.size.x; var H := cv.size.y
	box(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.03))
	if not G.STORIES.has(G.story_id): return
	var card: Dictionary = G.STORIES[G.story_id].duplicate()
	var spoken: Array = Narration.LINES.get(G.story_id, [])
	if not spoken.is_empty():
		card.lore = spoken[0]
	var s := minf(W / 1280.0, H / 720.0); var ox := (W - 1280.0 * s) / 2.0; var oy := (H - 720.0 * s) / 2.0
	var D := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(ox + x * s, oy + y * s, w * s, h * s)
	var e := maxf(G.story_t, 0.0)
	var own: bool = G.story_id == "biertan"
	var tex := photo("biertan_story" if own else G.story_id)
	var again := Color(MUTED.r, MUTED.g, MUTED.b, 0.5 + 0.5 * sin(t * 3.0))
	var panels: Array = card.get("panels", [])
	if not panels.is_empty():
		var pi := mini(G.story_panel, panels.size() - 1)
		var pn: Dictionary = panels[pi]
		var pc := card.duplicate()
		pc.lore = spoken[pi] if pi < spoken.size() else pn.text
		pc.fact = "%d / %d" % [G.story_panel + 1, panels.size()]
		var pa := _story_art(pn.art)
		if pa:
			_draw_folk_story(pc, pa, D, s, e)
			return
	var art := _story_art(G.story_id)
	if art:
		_draw_folk_story(card, art, D, s, e)
		return
	if tex == null:
		# a card with no photograph (the prologue): the words alone, in the middle of the page
		var ea := clampf(e - 0.3, 0.0, 1.0)
		txt(D.call(240, 150, 800, 60), card.title, 46 * s, Color(TEXT.r, TEXT.g, TEXT.b, ea), MC)
		box(D.call(540, 222, 200, 2), Color(AMBER.r, AMBER.g, AMBER.b, ea * 0.7))
		txt(D.call(240, 250, 800, 220), card.lore, 20 * s, Color(TEXT.r, TEXT.g, TEXT.b, clampf(e - 0.8, 0.0, 1.0)), UC, true)
		txt(D.call(290, 480, 700, 140), card.fact, 15 * s, Color(AMBER.r, AMBER.g, AMBER.b, clampf(e - 1.6, 0.0, 1.0) * 0.85), UC, true)
		if e > 1.5: txt(D.call(0, 666, 1280, 24), "Press any key to continue", 15 * s, again, MC)
		return
	var fr: Rect2 = D.call(60, 90, 640, 480)
	box(D.call(52, 82, 656, 496), Color("3a2e20"))
	var mod := Color(1, 1, 1, clampf(e, 0.0, 1.0))
	if tex.get_size().x / tex.get_size().y < 1.1:
		box(fr, Color("14110e"))
		image(tex, fr, false, mod)
	else: image(tex, fr, true, mod)
	if not own and credits.has(G.story_id): txt(D.call(60, 584, 640, 20), credits[G.story_id], 12 * s, Color(MUTED.r, MUTED.g, MUTED.b, 0.6))
	var a := clampf(e - 0.5, 0.0, 1.0)
	txt(D.call(750, 100, 480, 56), card.title, 44 * s, Color(TEXT.r, TEXT.g, TEXT.b, a))
	box(D.call(752, 166, 248, 2), Color(AMBER.r, AMBER.g, AMBER.b, a * 0.7))
	txt(D.call(750, 190, 470, 230), card.lore, 19 * s, Color(TEXT.r, TEXT.g, TEXT.b, clampf(e - 1.0, 0.0, 1.0)), UL, true)
	txt(D.call(750, 424, 470, 150), card.fact, 15 * s, Color(AMBER.r, AMBER.g, AMBER.b, clampf(e - 2.0, 0.0, 1.0) * 0.85), UL, true)
	if e > 1.5: txt(D.call(0, 666, 1280, 24), "Press any key to continue", 15 * s, again, MC)

# ------------------------------------------------------------------ folk story cards
# Ink, folk red and parchment, after Romanian folk illustration: an embroidery band top and bottom, a red sun (or a
# dark moon at night) behind the drawing, the title in spaced red capitals.
const INK := Color("1b1714")
const FOLK_RED := Color("b01e23")
const PARCH := Color("e9dfc9")
var _arts := {}
var _parch: Texture2D

func _story_art(card_id: String) -> Texture2D:
	if not _arts.has(card_id):
		var path := "res://sprites/Story/%s.png" % card_id
		_arts[card_id] = load(path) if ResourceLoader.exists(path) else null
	return _arts[card_id]

## Old paper: warm cream with soft blotches and a darker edge, made once.
func _parchment() -> Texture2D:
	if _parch: return _parch
	var img := Image.create(320, 180, false, Image.FORMAT_RGB8)
	var n := FastNoiseLite.new(); n.frequency = 0.035; n.fractal_octaves = 4; n.seed = 1521
	var fine := FastNoiseLite.new(); fine.frequency = 0.5; fine.seed = 77
	for y in 180:
		for x in 320:
			var v := n.get_noise_2d(x, y) * 0.06 + fine.get_noise_2d(x, y) * 0.025
			var d := Vector2((x - 160.0) / 160.0, (y - 90.0) / 90.0).length()
			v -= maxf(0.0, d - 0.7) * 0.22   # the edges have browned
			img.set_pixel(x, y, Color(PARCH.r + v, PARCH.g + v * 1.05, PARCH.b + v * 1.2))
	_parch = ImageTexture.create_from_image(img)
	return _parch

## One row of embroidery: red diamonds with an ink heart, small crosses between, ink rules either side.
func _embroidery(y: float, x0: float, x1: float, h: float, a: float) -> void:
	var red := Color(FOLK_RED.r, FOLK_RED.g, FOLK_RED.b, a); var ink := Color(INK.r, INK.g, INK.b, a)
	cv.draw_rect(Rect2(x0, y, x1 - x0, h * 0.08), ink)
	cv.draw_rect(Rect2(x0, y + h * 0.92, x1 - x0, h * 0.08), ink)
	var cell := h * 1.1
	var x := x0 + cell / 2.0
	var i := 0
	while x < x1:
		var c := Vector2(x, y + h / 2.0)
		if i % 2 == 0:
			var r := h * 0.36
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), red)
			var q := r * 0.42
			cv.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -q), c + Vector2(q, 0), c + Vector2(0, q), c + Vector2(-q, 0)]), ink)
			for k in 4:   # the little hooks at the points, as stitched
				var dir := Vector2.from_angle(k * PI / 2.0)
				cv.draw_rect(Rect2(c + dir * r * 1.2 - Vector2.ONE * h * 0.05, Vector2.ONE * h * 0.1), ink)
		else:
			var w := h * 0.07; var l := h * 0.22
			cv.draw_rect(Rect2(c.x - w / 2.0, c.y - l, w, l * 2.0), red)
			cv.draw_rect(Rect2(c.x - l, c.y - w / 2.0, l * 2.0, w), red)
		x += cell / 2.0 + h * 0.25
		i += 1

func _draw_folk_story(card: Dictionary, art: Texture2D, D: Callable, s: float, e: float) -> void:
	var W := cv.size.x; var H := cv.size.y
	cv.draw_texture_rect(_parchment(), Rect2(0, 0, W, H), false)
	var a := clampf(e * 1.5, 0.0, 1.0)
	_embroidery(D.call(0, 22, 0, 0).position.y, 0, W, 34 * s, a)
	_embroidery(D.call(0, 664, 0, 0).position.y, 0, W, 34 * s, a)
	# the sun rises behind the drawing (a dark crescent moon for the night cards)
	var night: bool = card.get("night", false)
	var sc: Vector2 = D.call(360, 300, 0, 0).position - Vector2(0, 16.0 * s * clampf(e / 20.0, 0.0, 1.0))   # the sun keeps rising
	var rr := 250.0 * s * clampf(e * 1.2, 0.0, 1.0)
	if night:
		cv.draw_circle(sc, rr, Color(INK.r, INK.g, INK.b, 0.85 * a))
		cv.draw_circle(sc + Vector2(rr * 0.35, -rr * 0.12), rr * 0.92, Color(PARCH.r, PARCH.g, PARCH.b, a))
	else:
		cv.draw_circle(sc, rr, Color(FOLK_RED.r, FOLK_RED.g, FOLK_RED.b, 0.92 * a))
	# the drawing, pixel for pixel, standing on the lower band
	var sz := art.get_size()
	# slow camera movement over the drawing (a few percent of zoom and a drift up), so the card breathes
	var k := minf(590.0 * s / sz.y, 620.0 * s / sz.x) * (1.0 + 0.04 * clampf(e / 20.0, 0.0, 1.0))
	var drift := -14.0 * s * clampf(e / 20.0, 0.0, 1.0)
	var pan := 0.0
	if card.get("night", false):   # the night scenes move more: a slow push in and a drift across, like a camera
		k *= 1.0 + 0.1 * clampf(e / 12.0, 0.0, 1.0)
		pan = sin(e * 0.25) * 22.0 * s
	var dr := Rect2(sc.x - sz.x * k / 2.0 + pan, D.call(0, 652, 0, 0).position.y - sz.y * k + drift, sz.x * k, sz.y * k)
	if card.get("sway", false):   # drunk: the picture rocks like the deck of a boat
		var piv := dr.get_center()
		cv.draw_set_transform(piv, sin(t * 0.9) * 0.04, Vector2.ONE * (1.0 + sin(t * 1.3) * 0.015))
		cv.draw_texture_rect(art, Rect2(dr.position - piv, dr.size), false, Color(1, 1, 1, clampf(e - 0.3, 0.0, 1.0)))
		cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		cv.draw_texture_rect(art, dr, false, Color(1, 1, 1, clampf(e - 0.3, 0.0, 1.0)))
	# the words, in ink, the title in spaced red capitals
	var ta := clampf(e - 0.6, 0.0, 1.0)
	var spaced := " ".join(PackedStringArray(Array(card.title.split("")))).replace("    ", "   ") + "  ·"
	var tfs := 40.0 * s
	while tfs > 14.0 * s and font.get_string_size(spaced, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tfs)).x > 560.0 * s: tfs -= 2.0 * s   # long act titles shrink to fit
	txt(D.call(700, 96, 560, 60), spaced, tfs, Color(FOLK_RED.r, FOLK_RED.g, FOLK_RED.b, ta))
	txt(D.call(702, 160, 520, 220), card.lore, 19 * s, Color(INK.r, INK.g, INK.b, clampf(e - 1.0, 0.0, 1.0)), UL, true)
	cv.draw_rect(D.call(702, 432, 60, 2), Color(FOLK_RED.r, FOLK_RED.g, FOLK_RED.b, clampf(e - 1.8, 0.0, 1.0)))
	txt(D.call(702, 446, 520, 160), card.fact, 15 * s, Color(0.42, 0.13, 0.12, clampf(e - 2.0, 0.0, 1.0)), UL, true)
	if e > 1.5: txt(D.call(700, 612, 540, 24), "Press any key to continue", 14 * s, Color(INK.r, INK.g, INK.b, 0.35 + 0.3 * sin(t * 3.0)))

const ENDING := [
	["THE BELLS OF SIGHIȘOARA", 52, 0], ["", 18, 1],
	["The Clock Tower rang first, and every bell on the road answered it, as far as Biertan.", 20, 1],
	["In Viscri the dogs barked. In Criț, Floarea danced at her wedding with healed hands.", 20, 1],
	["In Saschiz the children slept in their own beds. In Șapartoc, Ana's lantern went out at last.", 20, 1],
	["In Apold the dead complained about the colivă. In Criș nobody touched the rye.", 20, 1],
	["In Mălâncrav a pair of trousers is still talked about. In Richiș, two old brothers play the nai.", 20, 1],
	["In Biertan nineteen bolts hang open, and in the marriage prison a man is learning to spin.", 20, 1],
	["And every year, on the Thursday before Easter, the snowdrops come up along the road in a line.", 20, 1],
	["", 18, 1], ["A wedding for the dead. Bread for the stranger. Every pot on its face on a Tuesday.", 22, 2], ["", 18, 1],
	["BIERTAN · A Hunter's Ballad of Transylvania", 16, 3],
	["Maps © OpenStreetMap contributors (ODbL) · Textures: Poly Haven (CC0) · Sounds: Kenney (CC0)", 14, 4],
	["Music by Kevin MacLeod (incompetech.com), licensed under CC BY 4.0", 14, 4],
]

func _draw_ending(e: float) -> void:
	var W := cv.size.x; var H := cv.size.y; var k := H / 720.0
	box(Rect2(0, 0, W, H), Color(0.02, 0.02, 0.03))
	var tones := [TEXT, MUTED, AMBER, MUTED.darkened(0.3), MUTED.darkened(0.4)]
	var total := 0.0
	for l in ENDING: total += (l[1] + 18) * k
	var y := maxf(H * 0.06, (H - 70 * k - total) * 0.5)
	for i in ENDING.size():
		var l: Array = ENDING[i]
		var c: Color = tones[l[2]]
		c.a = clampf(e - i * 0.6, 0.0, 1.0)
		txt(Rect2(0, y, W, (l[1] + 14) * k), l[0], l[1] * k, c, MC)
		y += (l[1] + 18) * k
	if e > 4.0: txt(Rect2(0, H - 56 * k, W, 30 * k), "Press any key to return", 16 * k, Color(MUTED.r, MUTED.g, MUTED.b, 0.5 + 0.5 * sin(t * 3.0)), MC)


## The objective strip shows the first sentence only, keeping any count like 3/5; the journal has the rest.
func _short_objective(q: String) -> String:
	var out := q
	var i := out.find(". ")
	if i > 0: out = out.substr(0, i + 1)
	if out.length() > 70:
		var cut := out.substr(0, 66)
		out = cut.substr(0, cut.rfind(" ")) + "..."
	var re := RegEx.create_from_string("\\(?\\d+ ?/ ?\\d+\\)?")
	var m := re.search(q)
	if m and not out.contains(m.get_string()): out += "  " + m.get_string()
	return out
