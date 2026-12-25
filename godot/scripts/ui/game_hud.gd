## Title screen, in-game HUD, dialogue box, death screen, story cards and ending, drawn immediate-mode.
## Title art uses a 1440x810 design space, story cards a centred 1280x720 one, the HUD plain screen pixels
## scaled by height/720. Autoloaded as Hud.
extends CanvasLayer

const ITEMS := ["Begin the Hunt", "Continue", "Chapters", "Bestiary", "Quit"]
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
		var s := minf(size.x / 1280.0, size.y / 720.0)
		draw_rect(Rect2(Vector2.ZERO, size), PrintPage.CREAM)
		draw_texture_rect(PrintPage.paper, Rect2(Vector2.ZERO, size), false)
		var a := size * Vector2(0.24, 0.60)
		var b := size * Vector2(0.76, 0.44)
		var c := size * Vector2(0.5, 0.74)
		var n := 30
		var lit := int(floor(clampf(hud.load_p, 0.0, 1.0) * n))
		for i in range(1, n):   # the road, a red dash for every stretch already walked
			var u := i / float(n)
			var p := _pt(a, c, b, u)
			var d := (_pt(a, c, b, u + 0.01) - p).normalized() * 6.0 * s
			draw_line(p - d, p + d, PrintPage.RED if i <= lit else Color(PrintPage.INK, 0.3), 3.0 * s, true)
		PrintPage.lozenge(self, a, 10 * s, PrintPage.INK)
		PrintPage.lozenge(self, b, (14.0 + sin(t * 4.0) * 1.5) * s)
		for e: Array in [[a, hud._load_from], [b, hud._load_to]]:
			PrintPage.rubric(self, e[0] + Vector2(-PrintPage.width(PrintPage.textura, e[1], 36 * s) / 2.0, 16 * s), e[1], 36 * s)

class Canvas extends Control:
	var hud
	func _draw() -> void: hud.draw()

var cv: Canvas
var font: Font
var bold: Font
var gothic: Font              # names, titles, the wax seal
const INKED := PrintPage.INK
const INK_SOFT := Color("6b5f58")
const PAPER := PrintPage.CREAM
const WAX := PrintPage.RED
var _title_word: Texture2D
var _title_town: Texture2D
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
	_title_town = load("res://sprites/UI/print/title_town.png")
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
	_loading.add_theme_color_override("font_color", PrintPage.CREAM)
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

## The title page of a printed book: the name, the town cut in wood, and what the reader may do.
func _draw_title() -> void:
	var W := cv.size.x; var H := cv.size.y; var s := minf(W / 1440.0, H / 810.0)
	image(PrintPage.paper, Rect2(0, 0, W, H), true)
	var th := 640.0 * s
	var tw := th * _title_town.get_width() / _title_town.get_height()
	cv.draw_texture_rect(_title_town, Rect2(W - tw * 0.86, H - th * 0.955, tw, th), false)
	var x := 108.0 * s
	var bw := 780.0 * s
	cv.draw_texture_rect(_title_word, Rect2(x - 14 * s, 66 * s, bw, bw * _title_word.get_height() / _title_word.get_width()), false)
	ink(Rect2(x, 330 * s, 500 * s, 40 * s), "A hunter’s ballad", 33 * s, WAX, font)
	ink(Rect2(x, 370 * s, 500 * s, 40 * s), "of Transylvania", 33 * s, WAX, font)
	_menu_rects.clear()
	for i in ITEMS.size():
		var r := Rect2(x, (452 + i * 58) * s, 330 * s, 54 * s)
		_menu_rects.append(r)
		var enabled := has_save if i == 1 else true
		if i == menu_idx: PrintPage.lozenge(cv, Vector2(x - 34 * s, r.get_center().y), 13 * s)
		ink(r, ITEMS[i], 40 * s, Color(INKED, 1.0 if enabled else 0.34), font, ML)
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
	var W := cv.size.x; var H := cv.size.y; var k := H / 720.0
	var R := func(x: float, y: float, w: float, h: float) -> Rect2: return Rect2(x * k, y * k, w * k, h * k)
	var full := Rect2(0, 0, W, H)
	if p.hurt_flash > 0.0: box(full, Color(0.7, 0.05, 0.05, p.hurt_flash * 0.8))
	if G.current == "hollow" and p.madness > p.max_hp:
		var mk := (p.madness - p.max_hp) / p.max_hp
		box(full, Color(0.3, 0.1, 0.4, maxf(0.0, 0.12 * mk + 0.05 * mk * sin(t * 5.0))))
	if p.vamp_t > 0.0: box(full, Color(0.4, 0, 0.05, 0.12))
	# strength, ruled and hatched, and what is in the pocket
	var extra: Array = []   # [share, words]
	if G.current in ["forest", "hills", "vineyard"]: extra = [G.dusk, "dusk" if G.dusk < 0.85 else ("night falls" if G.dusk < 1.0 else "midnight")]
	elif G.current == "hollow": extra = [p.madness / (p.max_hp * 2.0), "madness"]
	elif G.current == "church": extra = [p.vamp_t / 18.0, "tinctures burn"] if p.vamp_t > 0.0 else [p.blood / 5.0, "blood"]
	var top: Rect2 = R.call(14, 12, 292, 84 if not extra.is_empty() else 64)
	PrintPage.sheet(cv, top, k)
	PrintPage.measure(cv, R.call(28, 23, 264, 17), p.hp / p.max_hp, k)
	var pocket := "%d coin%s     %d tincture%s" % [p.coins, "" if p.coins == 1 else "s", p.potions, "" if p.potions == 1 else "s"]
	if p.salt_unlocked: pocket += "     %d salt" % p.salt
	if p.haste_t > 0.0: pocket += "     swift"
	ink(R.call(28, 43, 270, 24), pocket, 18 * k, INKED, font, ML)
	if not extra.is_empty():
		PrintPage.measure(cv, R.call(28, 72, 150, 9), extra[0], k, INKED)
		ink(R.call(190, 66, 110, 20), extra[1], 16 * k, WAX, font, ML)
	# the job in hand
	var ql := _short_objective(Quests.objective())
	if ql != "":
		var qr := Rect2(14 * k, top.end.y + 8 * k, _w(font, ql, 21 * k) + 52 * k, 34 * k)
		slip(qr, k)
		PrintPage.lozenge(cv, Vector2(qr.position.x + 20 * k, qr.get_center().y), 8 * k)
		ink(Rect2(qr.position.x + 38 * k, qr.position.y, qr.size.x, qr.size.y), ql, 21 * k, INKED, font, ML)
	if show_pointer and G.state == G.State.PLAY:
		var tg := Quests.target()
		if not tg.is_empty(): _draw_pointer(p, tg[0], tg[1], k)
	for i in toasts.size():
		var ta := minf(1.0, toasts[i][1])
		var tw := _w(font, toasts[i][0], 19 * k) + 30 * k
		var tr := Rect2(W - tw - 18 * k, (18 + i * 36) * k, tw, 30 * k)
		slip(tr, k, ta)
		ink(tr, toasts[i][0], 19 * k, Color(INKED, ta), font, MC)
	if banner_t > 0.0:
		var a := minf(1.0, banner_t) * minf(1.0, (3.6 - banner_t) * 3.0)
		var gw := maxf(PrintPage.width(gothic, banner_text, 50 * k), _w(font, banner_sub, 22 * k)) + 110 * k
		var gr := Rect2(W / 2.0 - gw / 2.0, 108 * k, gw, (104 if banner_sub != "" else 76) * k)
		PrintPage.sheet(cv, gr, k, a)
		var nw := PrintPage.width(gothic, banner_text, 50 * k)
		PrintPage.rubric(cv, Vector2(W / 2.0 - nw / 2.0, gr.position.y + 8 * k), banner_text, 50 * k, a)
		ink(Rect2(gr.position.x, gr.position.y + 68 * k, gw, 28 * k), banner_sub, 22 * k, Color(WAX, a), font, MC)
	var bs = G.boss
	if bs != null and is_instance_valid(bs) and bs.max_hp > 0.0:
		var hint: String = bs.hud_hint()
		var br := Rect2(W / 2.0 - 300 * k, 12 * k, 600 * k, (92 if hint != "" else 68) * k)
		PrintPage.sheet(cv, br, k)
		var title: String = bs.hud_name()
		if title == title.to_upper(): title = title.capitalize()
		PrintPage.rubric(cv, Vector2(W / 2.0 - PrintPage.width(gothic, title, 27 * k) / 2.0, br.position.y + 3 * k), title, 27 * k)
		var r := Rect2(W / 2.0 - 280 * k, br.position.y + 41 * k, 560 * k, 16 * k)
		bar(r, bs.hp / bs.max_hp, WAX, k)
		for u: float in [0.33, 0.66]: box(Rect2(r.position.x + r.size.x * u - k, r.position.y, 2 * k, r.size.y), INKED)
		if hint != "": ink(Rect2(br.position.x, br.position.y + 61 * k, br.size.x, 24 * k), hint, 18 * k, WAX, font, MC)
	if G.state == G.State.PLAY:
		var near := Interact.nearest(p.pos)
		if near and not (near is Prop and near.id == "azorel"): _draw_prompt(near, k)   # he is always at your heel: E still works, no tag
	if G.state == G.State.DIALOGUE and G.dlg_idx < G.dlg_lines.size(): _draw_dialogue(W, H, k)
	if G.state == G.State.DEAD:
		box(full, Color(0.1, 0, 0, 0.6))
		var dr := Rect2(W / 2.0 - 260 * k, H / 2.0 - 76 * k, 520 * k, 152 * k)
		PrintPage.sheet(cv, dr, k)
		PrintPage.rubric(cv, Vector2(W / 2.0 - PrintPage.width(gothic, "You have fallen", 58 * k) / 2.0, dr.position.y + 18 * k), "You have fallen", 58 * k)
		ink(Rect2(dr.position.x, dr.position.y + 98 * k, dr.size.x, 30 * k), "E   get up in " + G.home_name(), 23 * k, WAX, font, MC)
	if play_time < 25.0 and G.state == G.State.PLAY:
		var ha := clampf(25.0 - play_time, 0.0, 1.0)
		var help := "WASD  walk     click  strike     Space  dodge     E  speak, take     Q  tincture     L  journal     M  map"
		var hr := Rect2(14 * k, H - 48 * k, _w(font, help, 18 * k) + 32 * k, 34 * k)
		PrintPage.sheet(cv, hr, k, ha)
		ink(hr, help, 18 * k, Color(INKED, ha), font, MC)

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
	for o in [[1.32, PAPER], [1.0, WAX]]:
		var u: float = 13.0 * k * o[0]
		cv.draw_colored_polygon(PackedVector2Array([pos + dir * u, pos - dir * u + side * u * 0.75, pos - dir * u * 0.55, pos - dir * u - side * u * 0.75]), o[1])

## A small wooden tag over whatever E would act on.
func _draw_prompt(near: Node, k: float) -> void:
	var s: String = near.prompt_text()
	if s == "": return
	var key := s.begins_with("E  ")
	if key: s = s.substr(1).strip_edges()
	var at := Vector2(cv.size.x / 2.0, cv.size.y - 90.0 * k)
	var tall := 1.75 if near is Prop and near.kind == "npc" else 1.2
	if Fx.cam != null and not Fx.cam.is_position_behind(Fx.to3(near.pos, tall)): at = Fx.cam.unproject_position(Fx.to3(near.pos, tall))
	var w := _w(font, s, 21 * k) + (54.0 if key else 28.0) * k
	var r := Rect2(clampf(at.x - w / 2.0, 8 * k, cv.size.x - w - 8 * k), clampf(at.y - 36 * k, 170 * k, cv.size.y - 60 * k), w, 34 * k)
	slip(r, k)
	var x := r.position.x + 14 * k
	if key:
		cv.draw_string(gothic, Vector2(x, r.position.y + 26 * k), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(27 * k), WAX)
		x += 27 * k
	ink(Rect2(x, r.position.y, w, r.size.y), s, 21 * k, INKED, font, ML)

## The framed parchment. A line that starts with "> " is the hunter speaking; a line in brackets is what happens.
func _draw_dialogue(W: float, H: float, k: float) -> void:
	var line: String = G.dlg_lines[G.dlg_idx]
	var who: String = G.dlg_speaker
	var mine := line.begins_with("> ")
	if mine: line = line.substr(2)
	var act := line.begins_with("(") and line.ends_with(")") and line.count("(") == 1
	if act: line = line.substr(1, line.length() - 2)
	var person := mine or _is_person(who)
	var r := Rect2(W / 2.0 - 410 * k, H - 208 * k, 820 * k, 190 * k)
	PrintPage.sheet(cv, r, k)
	var x := r.position.x + 40 * k
	if person:
		PrintPage.block(cv, Rect2(r.position + Vector2(28, 28) * k, Vector2(134, 134) * k), "H" if mine else _name_of(who).substr(0, 1).to_upper(), INKED if mine else WAX, k)
		x = r.position.x + 192 * k
	PrintPage.rules(cv, r, k, [x - 14 * k, r.end.x - 40 * k], [])
	var tw := r.end.x - x - 56 * k
	PrintPage.rubric(cv, Vector2(x, r.position.y + 14 * k), "The hunter" if mine else _name_of(who), 40 * k)
	ink(Rect2(x, r.position.y + 66 * k, tw, 110 * k), line, (23.0 if line.length() > 170 else 27.0) * k, INK_SOFT if act else INKED, font, UL, true)
	if G.choosing_now():
		var n: int = G.dlg_choices.size()
		var cs := Rect2(r.position.x, r.position.y - (n * 36.0 + 30.0) * k, r.size.x, (n * 36.0 + 20.0) * k)
		PrintPage.sheet(cv, cs, k)
		_choice_rects.clear()
		for i in n:
			var cr := Rect2(cs.position.x + 28 * k, cs.position.y + (10.0 + i * 36.0) * k, cs.size.x - 56 * k, 36 * k)
			_choice_rects.append(cr)
			if i == G.dlg_sel: PrintPage.lozenge(cv, Vector2(cr.position.x + 10 * k, cr.get_center().y), 9 * k)
			ink(Rect2(cr.position.x + 34 * k, cr.position.y, cr.size.x - 40 * k, cr.size.y), G.dlg_choices[i], 24 * k, WAX if i == G.dlg_sel else INKED, font, ML)
	else: PrintPage.lozenge(cv, Vector2(r.end.x - 20 * k, r.end.y - 26 * k), 9 * k)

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
