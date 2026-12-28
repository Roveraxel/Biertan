## Title screen, in-game HUD, dialogue box, death screen, story cards and ending, drawn immediate-mode.
## Title art uses a 1440x810 design space, story cards a centred 1280x720 one, the HUD plain screen pixels
## scaled by height/720. Autoloaded as Hud.
extends CanvasLayer

const ITEMS := ["Begin the Hunt", "Continue", "Saved journeys", "Chapters", "Bestiary", "Quit"]
var chapter_open := false
var chapter_idx := 0
var _chapter_rects: Array[Rect2] = []
const TEXT := Color("e8e2d2")
const MUTED := Color("9a9486")
const AMBER := Color("ffb347")
const BLOOD := Color("b31b22")
const UL := 0; const UC := 1; const UR := 2; const ML := 3; const MC := 4; const MR := 5

## The page shown while a place is fetched and built: its name, where he comes from, and the engraved map of the place,
## which takes on its colours from left to right as the work goes on. Places with no map of their own have only the name.
class LoadPage extends Control:
	var hud
	var shown := 0.0
	func _process(dt: float) -> void:
		shown = move_toward(shown, hud.load_p, dt * maxf(0.15, absf(hud.load_p - shown) * 4.0)) if hud.load_p >= shown else hud.load_p
		queue_redraw()
	func _draw() -> void:
		var s := minf(size.x / 1440.0, size.y / 810.0)
		draw_rect(Rect2(Vector2.ZERO, size), PrintPage.CREAM)
		draw_texture_rect(PrintPage.paper, Rect2(Vector2.ZERO, size), false)
		var map: Texture2D = hud._load_map
		if map == null:
			var nw := PrintPage.width(PrintPage.textura, hud._load_to, 84 * s)
			PrintPage.rubric(self, Vector2((size.x - nw) / 2.0, size.y * 0.42), hud._load_to, 84 * s)
			return
		var h := 560.0 * s
		var w := h * map.get_width() / map.get_height()
		if w > size.x - 216.0 * s: w = size.x - 216.0 * s; h = w * map.get_height() / map.get_width()
		var top := 178.0 * s + (560.0 * s - h) / 2.0
		var r := Rect2((size.x - w) / 2.0, top, w, h)
		PrintPage.rubric(self, Vector2(r.position.x, r.position.y - 112 * s), hud._load_to, 72 * s)
		if hud._load_from != "":
			var line := "from " + str(hud._load_from)
			var fs := roundi(30 * s)
			var lw := PrintPage.width(PrintPage.text_font, line, fs)
			draw_string(PrintPage.text_font, Vector2(r.end.x - lw, r.position.y - 26 * s), line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, PrintPage.RED)
		draw_texture_rect(map, r, false)
		var tex: Texture2D = hud._load_view
		if tex:   # the colours, laid on in brush strokes
			var n := 160
			var ts := tex.get_size()
			for i in n:
				var y := i / float(n)   # a ragged wet edge: a slow wave and the hairs of the brush
				var edge := 0.022 * sin(y * 9.0 + 1.3) + 0.014 * sin(y * 23.0) + 0.012 * PrintPage._wobble(i / 2, 5)
				var u := clampf(shown * 1.1 - 0.05 + edge, 0.0, 1.0) if shown > 0.0 else 0.0
				if u > 0.0: draw_texture_rect_region(tex, Rect2(r.position + Vector2(0, h * i / n), Vector2(w * u, h / n + 0.6)), Rect2(0, ts.y * i / n, ts.x * u, ts.y / n))
		draw_rect(r.grow(5 * s), PrintPage.INK, false, 2.6 * s)
		draw_rect(r.grow(10 * s), PrintPage.INK, false, 1.0 * s)

class Canvas extends Control:
	var hud
	func _draw() -> void: hud.draw()

var cv: Canvas
var pixel: PixelHud
var _small: SubViewport
var _glass: TextureRect
var font: Font
var bold: Font
var gothic: Font              # names, titles, the wax seal
const INKED := PrintPage.INK
const INK_SOFT := Color("6b5f58")
const PAPER := PrintPage.CREAM
const WAX := PrintPage.RED
var _title_word: Texture2D
var _title_art: Texture2D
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
var _trail: Control   # the page shown while a level loads
var _load_map: Texture2D    # the engraving of the place, and the same view in colour
var _load_view: Texture2D
var load_p := 0.0     # 0..1, how far the load has got
var _load_from := ""
var _load_to := ""
var _soft: Texture2D
var _menu_rects: Array[Rect2] = []
var _choice_rects: Array[Rect2] = []

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = PrintPage.text_font
	bold = PrintPage.text_font
	gothic = PrintPage.textura
	for f: FontFile in [font, gothic]: f.fallbacks = [ThemeDB.fallback_font]
	_title_word = load("res://sprites/UI/print/title.png")
	_title_art = load("res://sprites/Story/act_2.png")
	cv = Canvas.new()
	cv.hud = self
	cv.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cv.set_anchors_preset(Control.PRESET_FULL_RECT)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cv)
	_small = SubViewport.new()   # the HUD of the game itself: whole pixels, enlarged (PixelHud)
	_small.disable_3d = true; _small.transparent_bg = true
	_small.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_small)
	pixel = PixelHud.new(); pixel.hud = self
	_small.add_child(pixel)
	_glass = TextureRect.new()
	_glass.texture = _small.get_texture()
	_glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glass)
	move_child(_glass, 0)   # under the printed pages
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
	_loading.add_theme_color_override("font_color", PrintPage.CREAM)
	_loading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_loading.visible = false
	top.add_child(_loading)
	_trail = LoadPage.new()
	_trail.hud = self
	_trail.set_anchors_preset(Control.PRESET_FULL_RECT)
	_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trail.visible = false
	top.add_child(_trail)
	_soft = _soft_blob()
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

# ------------------------------------------------------------------ what the game calls

func toast(s: String) -> void:
	for t in toasts:
		if t[0] == s:
			t[1] = 4.5
			return
	toasts.append([s, 4.5])
	if toasts.size() > 5: toasts.pop_front()

func banner(s: String, sub := "") -> void:
	banner_text = nice(s); banner_sub = sub; banner_t = 3.6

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
func loading(text: String, from := "", to := "", id := "") -> void:
	_loading.text = text
	_loading.visible = text != ""
	_load_from = from; _load_to = to
	load_p = 0.0
	var drawn := "res://sprites/UI/print/place_%s.png" % id
	_load_map = load(drawn) if id != "" and ResourceLoader.exists(drawn) else null
	_load_view = load(drawn.replace("place_", "view_").replace(".png", ".jpg")) if _load_map and ResourceLoader.exists(drawn.replace("place_", "view_").replace(".png", ".jpg")) else null
	_trail.visible = text != "" and to != ""
	if _trail.visible: _loading.visible = false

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
	if G.state != G.State.TITLE and G.state != G.State.BESTIARY and G.state != G.State.PAUSE: play_time += dt
	cv.queue_redraw()
	var scr := cv.size
	pixel.u = maxi(1, roundi(scr.y / 380.0))
	var ss := Vector2i((scr / pixel.u).ceil())
	if _small.size != ss: _small.size = ss; pixel.size = Vector2(ss)
	_glass.size = Vector2(ss * pixel.u)

func _input(ev: InputEvent) -> void:
	if opening and G.state == G.State.TITLE:   # the notice before the title goes at a touch
		if (ev is InputEventKey or ev is InputEventMouseButton) and ev.pressed: opening = false; get_viewport().set_input_as_handled()
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if G.state == G.State.TITLE:
			if chapter_open:
				for i in _chapter_rects.size():
					if _chapter_rects[i].has_point(ev.position):
						chapter_idx = i
						_begin(func(): G.start_chapter(i))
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
		elif G.state == G.State.ENDING and G.ending_t > 4.0: _past_ending()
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
					_begin(func(): G.start_chapter(chapter_idx))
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
			if G.ending_t > 4.0: _past_ending()

var _sure_t := -99.0
## A new beginning writes over the journey on the disk: it has to be asked for twice.
func _begin(journey: Callable) -> void:
	if has_save and t - _sure_t > 4.0:
		_sure_t = t
		msg = "This will take the place of your saved journey. Once more to begin."; msg_t = 4.0
		return
	_sure_t = -99.0
	chapter_open = false
	play_time = 0.0
	journey.call()

func activate(i: int) -> void:
	var enabled := has_save if i == 1 else true
	if not enabled:
		msg = "There is no journey to go on with yet."
		msg_t = 2.5
		return
	match i:
		0: _begin(G.start_game)
		1: play_time = 0.0; G.continue_game()
		2: Pause.open_title()
		3: chapter_open = true; chapter_idx = 0
		4:
			if has_node("/root/HudMap"): get_node("/root/HudMap").open_bestiary()
			else: msg = "The bestiary is still being written."; msg_t = 2.5
		5:
			if OS.has_feature("web"): msg = "Close the tab to leave the valley."; msg_t = 2.5
			else: get_tree().quit()

# ------------------------------------------------------------------ drawing helpers

## Text with a dark outline inside a rect.
func txt(r: Rect2, s: String, size: float, c: Color, anchor := UL, wrap := false) -> void:
	if s == "" or c.a <= 0.0: return
	var fs := maxi(6, roundi(size * 1.1))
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

func slip(r: Rect2, k: float, a := 1.0) -> void: PrintPage.sheet(cv, r, k, a)

func parchment(r: Rect2, s: float) -> void: PrintPage.sheet(cv, r, s)

static func _name_of(s: String) -> String: return s.split(",")[0].split("·")[0].strip_edges()

## Is it somebody who speaks, or a thing that is being looked at?
func _is_person(who: String) -> bool:
	for n in get_tree().get_nodes_in_group("interact"):
		if n is Prop and n.kind == "npc" and n.fig != null and _name_of(n.display) == _name_of(who): return true
	return false

func box(r: Rect2, c: Color) -> void:
	cv.draw_rect(r, c)

func frame(r: Rect2, c: Color, w: float) -> void:
	cv.draw_rect(r.grow(-w / 2.0), c, false, w)

func disc(c: Vector2, r: float, col: Color) -> void:
	cv.draw_circle(c, r, col)

func soft(c: Vector2, rx: float, ry: float, col: Color) -> void:
	cv.draw_texture_rect(_soft, Rect2(c.x - rx, c.y - ry, rx * 2.0, ry * 2.0), false, col)

func bar(r: Rect2, frac: float, col: Color, k: float) -> void: PrintPage.measure(cv, r, frac, k, col)

func photo(photo_id: String) -> Texture2D:
	if not photos.has(photo_id):
		if not ResourceLoader.exists("res://photos/%s.jpg" % photo_id): return PrintPage.paper   # still on its way (ScenePacks.BOOK)
		photos[photo_id] = Mats.tex("res://photos/%s.jpg" % photo_id)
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
		G.State.ENDING:
			if last_word_t >= 0.0: _draw_notice(NOTICE_LAST, t - last_word_t)
			else: _draw_ending(G.ending_t)
		_:
			if is_instance_valid(G.player): _draw_hud(G.player)
	for p in pages: p.draw()

## The title page of a printed book: the name, the town cut in wood, and what the reader may do.
const NOTICE := ["This is a work of fiction.", "The villages are real, and so are their churches.", "Everybody in them is made up. Any resemblance to real persons,", "living, dead or undecided, is purely coincidental."]
const NOTICE_LAST := ["This was a work of fiction.", "Any resemblance to real persons, living, dead or undecided,", "is purely coincidental.", "", "Except for Magda. She really is that annoying."]
var opening := true      # the notice before the title
var last_word_t := -1.0  # and the one after the end

func _draw_notice(lines: Array, e: float) -> void:
	var W := cv.size.x; var H := cv.size.y; var k := H / 720.0
	image(PrintPage.paper, Rect2(0, 0, W, H), true)
	var y := H * 0.5 - lines.size() * 21.0 * k
	for i in lines.size():
		var last: bool = i == lines.size() - 1 and lines == NOTICE_LAST
		var c := WAX if last else INKED
		c.a = clampf(e * 1.4 - (3.2 if last else i * 0.35), 0.0, 1.0)
		ink(Rect2(0, y, W, 42 * k), lines[i], (40 if i == 0 else 29) * k, c, gothic if i == 0 else font, MC)
		y += (58 if i == 0 else 42) * k
	if e > 2.0: PrintPage.lozenge(cv, Vector2(W / 2.0, H - 40 * k), (9 + sin(t * 3.0)) * k)

## The last page is turned: first the small print, then the title again.
func _past_ending() -> void:
	if last_word_t < 0.0: last_word_t = t
	elif t - last_word_t > 3.0:
		last_word_t = -1.0
		G.leave_ending()

func _draw_title() -> void:
	if opening:
		if t > 7.0: opening = false
		_draw_notice(NOTICE, t)
		return
	var W := cv.size.x; var H := cv.size.y; var s := minf(W / 1440.0, H / 810.0)
	image(PrintPage.paper, Rect2(0, 0, W, H), true)
	var th := 560.0 * s   # the hunter and Azorel before Biertan, from the story pages
	var tw := th * _title_art.get_width() / _title_art.get_height()
	cv.draw_circle(Vector2(W - tw * 0.455, H - th * 0.60), 262.0 * s, WAX, true, -1.0, true)
	cv.draw_texture_rect(_title_art, Rect2(W - tw * 0.97, H - th * 1.02, tw, th), false)
	var x := 108.0 * s
	var bw := 780.0 * s
	cv.draw_texture_rect(_title_word, Rect2(x - 14 * s, 66 * s, bw, bw * _title_word.get_height() / _title_word.get_width()), false)
	ink(Rect2(x, 330 * s, 500 * s, 40 * s), "A hunter’s ballad", 33 * s, WAX, font)
	ink(Rect2(x, 370 * s, 500 * s, 40 * s), "of Transylvania", 33 * s, WAX, font)
	_menu_rects.clear()
	for i in ITEMS.size():
		var r := Rect2(x, (436 + i * 52) * s, 330 * s, 50 * s)
		_menu_rects.append(r)
		var enabled := has_save if i == 1 else true
		if i == menu_idx: PrintPage.lozenge(cv, Vector2(x - 34 * s, r.get_center().y), 13 * s)
		ink(r, ITEMS[i], 37 * s, Color(INKED, 1.0 if enabled else 0.34), font, ML)
	if msg_t > 0.0: ink(Rect2(x, H - 58 * s, 600 * s, 28 * s), msg, 22 * s, WAX, font)
	if not chapter_open: return
	box(Rect2(0, 0, W, H), Color(INKED, 0.55))
	var n := G.CHAPTERS.size()
	var rh := minf(42.0, 560.0 / n)
	var cp := Rect2(W / 2.0 - 340 * s, H / 2.0 - (75.0 + n * rh / 2.0) * s, 680 * s, (150.0 + n * rh) * s)
	PrintPage.sheet(cv, cp, s)
	PrintPage.rules(cv, cp, s, [cp.position.x + 66 * s, cp.end.x - 66 * s], [cp.position.y + 96 * s])
	PrintPage.rubric(cv, cp.position + Vector2(92, 28) * s, "Chapters", 54 * s)
	_chapter_rects.clear()
	for i in n:
		var cr := Rect2(cp.position.x + 92 * s, cp.position.y + (112.0 + i * rh) * s, 500 * s, rh * s)
		_chapter_rects.append(cr)
		var parts: PackedStringArray = G.CHAPTERS[i].name.split(" · ")
		if i == chapter_idx: PrintPage.lozenge(cv, Vector2(cp.position.x + 44 * s, cr.get_center().y), 10 * s)
		ink(cr, parts[0], 22 * s, WAX, font, ML)
		ink(Rect2(cr.position.x + 120 * s, cr.position.y, cr.size.x, cr.size.y), parts[1] if parts.size() > 1 else "", 29 * s, INKED, gothic, ML)

func _draw_hud(p: Player) -> void:
	var W := cv.size.x; var H := cv.size.y
	var full := Rect2(0, 0, W, H)
	if p.hurt_flash > 0.0: box(full, Color(0.7, 0.05, 0.05, p.hurt_flash * 0.8))
	if G.current == "hollow" and p.madness > p.max_hp:
		var mk := (p.madness - p.max_hp) / p.max_hp
		box(full, Color(0.3, 0.1, 0.4, maxf(0.0, 0.12 * mk + 0.05 * mk * sin(t * 5.0))))
	if p.vamp_t > 0.0: box(full, Color(0.4, 0, 0.05, 0.12))
	if G.state == G.State.DEAD: box(full, Color(0.1, 0, 0, 0.6))

## Aim down the road rather than through the houses.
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
		# a card with no picture (the prologue): a page of text
		image(PrintPage.paper, Rect2(0, 0, W, H), true)
		var nt := nice(card.title)
		PrintPage.rubric(cv, Vector2(W / 2.0 - PrintPage.width(gothic, nt, 66 * s) / 2.0, oy + 96 * s), nt, 66 * s, clampf(e - 0.3, 0.0, 1.0))
		ink(D.call(290, 218, 700, 240), card.lore, 26 * s, Color(INK, clampf(e - 0.8, 0.0, 1.0)), font, UL, true)
		ink(D.call(290, 500, 700, 120), card.fact, 20 * s, Color(FOLK_RED, clampf(e - 1.6, 0.0, 1.0)), font, UL, true)
		if e > 1.5: PrintPage.lozenge(cv, D.call(640, 668, 0, 0).position, (10 + sin(t * 3.0)) * s)
		return
	var fr: Rect2 = D.call(60, 90, 640, 480)
	image(PrintPage.paper, Rect2(0, 0, W, H), true)
	box(D.call(55, 85, 650, 490), INK)
	var mod := Color(1, 1, 1, clampf(e, 0.0, 1.0))
	if tex.get_size().x / tex.get_size().y < 1.1:
		box(fr, Color("14110e"))
		image(tex, fr, false, mod)
	else: image(tex, fr, true, mod)
	if not own and credits.has(G.story_id): txt(D.call(60, 584, 640, 20), credits[G.story_id], 12 * s, Color(MUTED.r, MUTED.g, MUTED.b, 0.6))
	_story_words(card, D, s, e, 750.0)

## A title given in capitals is set as a name: "THE PIED PIPER" -> "The Pied Piper".
static func nice(s: String) -> String:
	if s != s.to_upper(): return s
	var out: PackedStringArray = []
	for w in s.to_lower().split(" "): out.append(w if w in ["of", "and", "the", "in", "for", "a", "to"] and not out.is_empty() and out[-1] != "·" else w.substr(0, 1).to_upper() + w.substr(1))
	return " ".join(out)

func _story_words(card: Dictionary, D: Callable, s: float, e: float, x: float) -> void:
	var title := nice(card.title)
	var size := minf(60.0 * s, 60.0 * s * 480.0 * s / maxf(1.0, PrintPage.width(gothic, title, 60 * s)))
	PrintPage.rubric(cv, (D.call(x, 84, 0, 0) as Rect2).position + Vector2(0, 60.0 * s - size), title, size, clampf(e - 0.6, 0.0, 1.0))
	ink(D.call(x, 178, 480, 260), card.lore, 23 * s, Color(INK, clampf(e - 1.0, 0.0, 1.0)), font, UL, true)
	ink(D.call(x, 456, 480, 150), card.fact, 18 * s, Color(FOLK_RED, clampf(e - 2.0, 0.0, 1.0)), font, UL, true)
	if e > 1.5: PrintPage.lozenge(cv, D.call(x + 8, 636, 0, 0).position, (10 + sin(t * 3.0)) * s)

# ------------------------------------------------------------------ folk story cards
# A printed leaf: the drawing over a red sun (or a dark moon at night), the words beside it.
const INK := PrintPage.INK
const FOLK_RED := PrintPage.RED
const PARCH := PrintPage.CREAM
var _arts := {}

func _story_art(card_id: String) -> Texture2D:
	if not _arts.has(card_id):
		var path := "res://sprites/Story/%s.png" % card_id
		_arts[card_id] = load(path) if ResourceLoader.exists(path) else null
	return _arts[card_id]

func _draw_folk_story(card: Dictionary, art: Texture2D, D: Callable, s: float, e: float) -> void:
	var W := cv.size.x; var H := cv.size.y
	image(PrintPage.paper, Rect2(0, 0, W, H), true)
	var a := clampf(e * 1.5, 0.0, 1.0)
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
	_story_words(card, D, s, e, 724.0)

const ENDING := [
	["The Bells of Sighișoara", 60, 0], ["", 18, 1],
	["The Clock Tower rang first, and every bell on the road answered it, as far as Biertan.", 20, 1],
	["In Viscri the dogs barked. In Criț, Floarea danced at her wedding with healed hands.", 20, 1],
	["In Saschiz the children slept in their own beds. In Șapartoc, Ana's lantern went out at last.", 20, 1],
	["In Apold the dead complained about the colivă. In Criș nobody touched the rye.", 20, 1],
	["In Mălâncrav a pair of trousers is still talked about. In Richiș, two old brothers play the nai.", 20, 1],
	["In Biertan nineteen bolts hang open, and in the marriage prison a man is learning to spin.", 20, 1],
	["And every year, on the Thursday before Easter, the snowdrops come up along the road in a line.", 20, 1],
	["", 18, 1], ["A wedding for the dead. Bread for the stranger. Every pot on its face on a Tuesday.", 22, 2], ["", 18, 1],
	["Biertan, a hunter’s ballad of Transylvania", 16, 3],
	["Maps © OpenStreetMap contributors (ODbL) · Textures: Poly Haven (CC0) · Sounds: Kenney (CC0)", 14, 4],
	["Field recordings (CC BY, edited): ayamahambho, Benboncan, Bosk1, dobroide, Leandros.Ntounis,", 14, 4], ["plingativator, TheSoundcatcher, ultradust (freesound.org)", 14, 4],
	["Music by Kevin MacLeod (incompetech.com), licensed under CC BY 4.0", 14, 4],
]

func _draw_ending(e: float) -> void:
	var W := cv.size.x; var H := cv.size.y; var k := H / 720.0
	image(PrintPage.paper, Rect2(0, 0, W, H), true)
	var tones := [INKED, INKED, WAX, INKED, INK_SOFT]
	var total := 0.0
	for l in ENDING: total += (l[1] + 18) * k
	var y := maxf(H * 0.06, (H - 70 * k - total) * 0.5)
	for i in ENDING.size():
		var l: Array = ENDING[i]
		var c: Color = tones[l[2]]
		c.a = clampf(e - i * 0.6, 0.0, 1.0)
		ink(Rect2(0, y, W, (l[1] + 14) * k), l[0], l[1] * k, c, gothic if i == 0 else font, MC)
		y += (l[1] + 18) * k
	if e > 4.0: PrintPage.lozenge(cv, Vector2(W / 2.0, H - 40 * k), (9 + sin(t * 3.0)) * k)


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
