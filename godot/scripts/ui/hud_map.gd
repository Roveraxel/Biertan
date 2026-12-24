## The sheet Lorena drew: the road map (travel from a troiță), the journal on its back, and the bestiary.
## Autoloaded as HudMap; registers itself with the HUD as a page that draws and takes keys while open.
extends Node

const ROUTE := [   # name, level, lat, lon
	["Sighișoara", "sighisoara", 46.2202, 24.7934], ["Viscri", "viscri", 46.0567, 25.0974], ["Criț", "crit", 46.1212, 25.0202],
	["Saschiz", "saschiz", 46.1941, 24.9619], ["Șapartoc", "sapartoc", 46.1721, 24.8564], ["Apold", "apold", 46.1274, 24.8204],
	["Criș", "cris", 46.1436, 24.6938], ["Mălâncrav", "malancrav", 46.1112, 24.6484], ["Richiș", "richisvillage", 46.0979, 24.4818],
	["Biertan", "biertanfort", 46.1363, 24.5210]]
const QUESTS := [   # title, started flag, done flag, token, token flag
	["The Stolen Bacon", "sig_job", "sig_deal", "a bent tin button", "token_tin_button"],
	["The Silent Dogs", "vis_job", "vis_done", "the cellar key", "token_cellar_key"],
	["The Friday Curse", "cr_job", "cr_done", "the ribbon from the shrine", "token_ribbon"],
	["The Missing Children", "sx_job", "sx_done", "a stone from the fortress", "token_fort_stone"],
	["The Three Churches", "sp_job", "sp_done", "Ana's lantern", "token_ana_lantern"],
	["Sâmedru's Fire", "ap_job", "ap_done", "a candle lit from Sâmedru's fire", "token_samedru_candle"],
	["Muma Pădurii and the Feast", "cs_job", "cs_done", "a twig from Muma's oak", "token_muma_twig"],
	["The Morning After", "ml_job", "ml_done", "the church tower key", "token_tower_key"],
	["The Brothers and the Iele", "rc_job", "rc_done", "a ring of dried flowers", "token_flower_ring"],
	["The Locked Door", "bt_arrive", "bt_done", "", ""]]
const INK := Color("2b1b12"); const SOFT := Color("5a4028"); const RED := Color("7a160e")
const BELOW := [1, 5, 7, 8, 9]   # villages labelled under their dot

var sel := 0
var at_troita := false
var journal := false
var local := false   # the sheet shows the village the hunter is in, not the road
var open_frame := 0
var best_idx := 0
var best_scroll := 0.0
var entries: Array = []
var _s := 1.0; var _o := Vector2.ZERO
var _icons := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	entries = JSON.parse_string(FileAccess.get_file_as_string("res://data/bestiary.json"))
	Hud.pages.append(self)

func covers() -> bool: return G.state == G.State.BESTIARY

func _here() -> void:
	sel = 0
	for i in ROUTE.size():
		if ROUTE[i][1] == G.current: sel = i
	G.state = G.State.MAP
	open_frame = Engine.get_process_frames()   # the key that opened the sheet must not also choose a road
	Audio.sfx("blip", -10.0, 0.8)

func open(travel: bool) -> void:
	if G.state != G.State.PLAY: return
	if not G.side_has("map_unlocked"):
		Hud.toast("A troiță at the crossroads. Without a map, you don't know where its roads go." if travel else "You have no map yet.")
		return
	at_troita = travel; journal = false; local = false
	_here()

## The village he is standing in, sketched: streets, houses, the church, who is where.
func open_local() -> void:
	if G.state != G.State.PLAY or not is_instance_valid(G.level): return
	if G.level.blocks.size() < 6 and _place() == null:   # a forest: the road map instead
		open(false)
		return
	local = true; journal = false; at_troita = false
	_here()

func open_journal() -> void:
	if G.state != G.State.PLAY: return
	journal = true; at_troita = false; local = false
	_here()

func open_bestiary() -> void:
	best_idx = 0
	G.state = G.State.BESTIARY

## The painted places have their own ink drawing (tools/ui_sheet_cut.py.txt).
func _place() -> Texture2D:
	var p := "res://sprites/UI/place_%s.png" % G.current
	return _keep(p) if ResourceLoader.exists(p) else null

## The creature as it walks in the game, enlarged without blur.
const FIGURE := {"wolf_idle": "wolf", "wolf_run": "pricolici", "shade_a": "shade", "iele_a": "iele", "moroi_awake": "moroi", "strigoi_stand": "strigoi",
	"boss_idle": "varcolac", "muma_idle": "npc_muma", "bear_stand": "snare_bear", "vlad_idle": "vampire"}
func _figure(img: String) -> Texture2D:
	if img == "": return null
	var key := "fig:" + img
	if not _icons.has(key):
		_icons[key] = null
		var n: String = FIGURE.get(img, img)
		var beast := n in ["wolf", "pricolici", "varcolac", "snare_bear"]
		for p: String in ["res://sprites/Pixel/%s/rotation_%s.png" % [n, "south-west" if beast else "south"], "res://sprites/%s.png" % img]:
			if not ResourceLoader.exists(p): continue
			var im: Image = (load(p) as Texture2D).get_image()
			if im.is_compressed(): im.decompress()
			im.clear_mipmaps(); im.convert(Image.FORMAT_RGBA8)
			var u := im.get_used_rect()
			if u.size.x > 0: im = im.get_region(u)
			if im.get_height() < 160: im.resize(im.get_width() * 6, im.get_height() * 6, Image.INTERPOLATE_NEAREST)
			_icons[key] = ImageTexture.create_from_image(im)
			break
	return _icons[key]

## A picture drawn by hand must be held on to, or it is gone before the frame is shown.
func _keep(p: String) -> Texture2D:
	if not _icons.has(p): _icons[p] = load(p)
	return _icons[p]

func _icon(n: String, at: Vector2, h: float, a := 1.0, foot := true) -> void:
	if not _icons.has(n): _icons[n] = load("res://sprites/UI/%s.png" % n)
	var tex: Texture2D = _icons[n]
	var w := h * tex.get_width() / tex.get_height()
	Hud.cv.draw_texture_rect(tex, Rect2(at.x - w / 2.0, at.y - (h if foot else h / 2.0), w, h), false, Color(1, 1, 1, a))

static func reached(i: int) -> bool: return G.side_has("seen_" + ROUTE[i][1])

# ------------------------------------------------------------------ keys

func key(k: int, next: bool) -> bool:
	match G.state:
		G.State.PLAY:
			if k == KEY_M: open_local()
			elif k == KEY_L: open_journal()
			else: return false
			return true
		G.State.BESTIARY:
			var n := entries.size()
			if k in [KEY_DOWN, KEY_S]: best_idx = (best_idx + 1) % n
			if k in [KEY_UP, KEY_W]: best_idx = (best_idx + n - 1) % n
			if k in [KEY_ESCAPE, KEY_BACKSPACE, KEY_Q]: G.state = G.State.TITLE
			return true
		G.State.MAP:
			if local:
				if k in [KEY_ESCAPE, KEY_Q, KEY_M]: G.state = G.State.PLAY
				elif k == KEY_TAB:
					if G.side_has("map_unlocked"): local = false; Audio.sfx("blip", -12.0, 1.1)
					else: Hud.msg = "You have no road map yet."; Hud.msg_t = 2.0
				elif k == KEY_L: local = false; journal = true
				return true
			if k in [KEY_ESCAPE, KEY_Q] or (k == KEY_M and not journal) or (k == KEY_L and journal):
				G.state = G.State.PLAY
			elif k == KEY_TAB or (k == KEY_L and not journal) or (k == KEY_M and journal):
				if journal and not G.side_has("map_unlocked"): Hud.msg = "You have no map yet."; Hud.msg_t = 2.0
				else:
					journal = not journal
					Audio.sfx("blip", -12.0, 1.1)
			elif k in [KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S]: sel = (sel + 1) % ROUTE.size()
			elif k in [KEY_LEFT, KEY_A, KEY_UP, KEY_W]: sel = (sel + ROUTE.size() - 1) % ROUTE.size()
			elif next and not journal and Engine.get_process_frames() > open_frame: _travel()
			return true
	return false

func click(at: Vector2) -> void:
	if G.state == G.State.BESTIARY:
		for i in entries.size():
			var y := 120.0 + i * 30.0 - best_scroll
			if y >= 100.0 and y + 28.0 <= 700.0 and D(60, y, 330, 28).has_point(at): best_idx = i
	elif G.state == G.State.MAP and not journal and not local:
		for i in ROUTE.size():
			if _pt(i).distance_to(at) < 22.0 * _s:
				if sel == i: _travel()
				sel = i

func _travel() -> void:
	var dest: Array = ROUTE[sel]
	if not at_troita: Hud.msg = "Find a troiță at a crossroads to travel."; Hud.msg_t = 2.5
	elif dest[1] == G.current: G.state = G.State.PLAY
	elif not reached(sel): Hud.msg = "You have not been to %s yet." % dest[0]; Hud.msg_t = 2.5
	else:
		G.state = G.State.PLAY
		Loader.goto_level(dest[1])

# ------------------------------------------------------------------ drawing

func D(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(_o.x + x * _s, _o.y + y * _s, w * _s, h * _s)

## Ink on parchment: no outline.
func ink(r: Rect2, s: String, size: float, c: Color, anchor := 0, wrap := false, f: Font = null) -> void:
	if s == "": return
	if f == null: f = Hud.font
	var fs := maxi(6, roundi(size * 1.12))
	var al: HorizontalAlignment = [HORIZONTAL_ALIGNMENT_LEFT, HORIZONTAL_ALIGNMENT_CENTER, HORIZONTAL_ALIGNMENT_RIGHT][anchor % 3]
	var y := r.position.y + f.get_ascent(fs)
	if anchor >= 3: y = r.position.y + (r.size.y - f.get_height(fs)) / 2.0 + f.get_ascent(fs)
	if wrap: Hud.cv.draw_multiline_string(f, Vector2(r.position.x, y), s, al, r.size.x, fs, -1, c)
	else: Hud.cv.draw_string(f, Vector2(r.position.x, y), s, al, r.size.x, fs, c)

func draw() -> void:
	if G.state != G.State.MAP and G.state != G.State.BESTIARY: return
	var sz: Vector2 = Hud.cv.size
	_s = minf(sz.x / 1280.0, sz.y / 720.0)
	_o = (sz - Vector2(1280, 720) * _s) / 2.0
	if G.state == G.State.BESTIARY:
		_bestiary(sz)
		return
	var s := _s
	Hud.box(Rect2(Vector2.ZERO, sz), Color(0.03, 0.02, 0.02, 0.72))
	if journal: _journal()
	else:
		_scroll()
		if local: _local()
		else: _map()
	if Hud.msg_t > 0.0:
		var w: float = Hud._w(Hud.font, Hud.msg, 19 * s) + 40 * s
		var mr := Rect2(sz.x / 2.0 - w / 2.0, D(0, 612, 0, 0).position.y, w, 34 * s)
		Hud.slip(mr, s); ink(mr, Hud.msg, 17 * s, RED, 4)

## The scroll: its rollers keep their shape, the sheet between them stretches. Writing area: x 168-1112, y 112-574.
func _scroll() -> void:
	if not _icons.has("scroll"): _icons["scroll"] = load("res://sprites/UI/scroll.png")
	var tex: Texture2D = _icons["scroll"]
	var k := 672.0 / 1208.0; var x0 := 50.0; var w := 1180.0; var l := 220.0; var r := 200.0
	Hud.cv.draw_texture_rect_region(tex, D(x0, 6, l * k, 672), Rect2(0, 0, l, 1208))
	Hud.cv.draw_texture_rect_region(tex, D(x0 + l * k - 0.5, 6, w - (l + r) * k + 1.0, 672), Rect2(l, 0, 1700 - l - r, 1208))
	Hud.cv.draw_texture_rect_region(tex, D(x0 + w - r * k, 6, r * k, 672), Rect2(1700 - r, 0, r, 1208))

func _hint(t: String) -> void: Hud.txt(D(0, 688, 1280, 24), t, 15 * _s, Color("d8c79c"), 1)

func _head(t: String, sub: String) -> void:
	ink(D(186, 112, 700, 40), t, 34 * _s, RED, 0, false, Hud.gothic)
	ink(D(188, 152, 700, 20), sub, 14 * _s, SOFT)

func _pt(i: int) -> Vector2:
	var kx := cos(deg_to_rad(46.15))
	return _o + Vector2(232.0 + (ROUTE[i][3] - 24.45) * kx * 1800.0, 196.0 + (46.24 - ROUTE[i][2]) * 1800.0) * _s

func _map() -> void:
	var s := _s
	_head("The road to Biertan", "drawn by Lorena")
	for i in 90:   # woods, thickest where there is no road
		var h := hash(i * 7919)
		var q := D(180 + h % 920, 190 + (h / 1000) % 380, 0, 0).position
		var near := INF
		for v in ROUTE.size():
			near = minf(near, q.distance_to(_pt(v)))
			if v > 0: near = minf(near, q.distance_to(Geometry2D.get_closest_point_to_segment(q, _pt(v - 1), _pt(v))) + 26 * s)
		if near > 66.0 * s: _icon("map_tree", q, (24.0 + h % 9) * s, 0.8)
	for i in ROUTE.size() - 1:   # the road, dotted, from village to village
		var a := _pt(i); var b := _pt(i + 1)
		var n := maxi(2, roundi(a.distance_to(b) / (8.0 * s)))
		var walked: bool = reached(i + 1) or (reached(i) and ROUTE[i + 1][1] == G.current)
		for k in range(0, n, 2):
			var u := (k + 0.5) / n
			Hud.disc(a.lerp(b, u) + (b - a).orthogonal().normalized() * sin(u * PI) * 14.0 * s, 2.4 * s, RED if walked else Color(0.3, 0.2, 0.12, 0.6))
	for i in ROUTE.size():
		var p := _pt(i)
		var chosen: bool = i == sel; var last: bool = ROUTE[i][0] == "Biertan"
		_icon("map_church" if last else "map_village", p + Vector2(0, 16) * s, (58.0 if last else 44.0) * s, 1.0 if reached(i) or last else 0.55)
		var nr := Rect2(p.x - 90 * s, p.y + 17 * s, 180 * s, 24 * s)
		if chosen:
			var w: float = Hud._w(Hud.bold, ROUTE[i][0], 19 * s) + 22 * s
			Hud.slip(Rect2(p.x - w / 2.0, nr.position.y - s, w, 27 * s), s)
		ink(nr, ROUTE[i][0], 17 * s, RED if chosen else INK, 4, false, Hud.bold)
		if ROUTE[i][1] == G.current: _icon("map_pin", p + Vector2(0, -20 + sin(Hud.t * 3.0) * 3.0) * s, 40 * s)
	_icon("map_compass", D(1064, 164, 0, 0).position, 74 * s, 0.9, false)
	var d: Array = ROUTE[sel]
	var what: String = "You are here." if d[1] == G.current else ("You haven't been there." if not reached(sel) else ("Enter: go there." if at_troita else "You can travel from a troiță."))
	ink(D(188, 546, 700, 26), "%s. %s" % [d[0], what], 18 * s, INK)
	_hint("A D  choose   ·   Tab  journal   ·   M  close")

## [word, colour] for how a village's job stands.
func _status(i: int) -> Array:
	var q: Array = QUESTS[i]
	if G.side_has(q[2]): return ["done", Color("2e5a2a")]
	if G.side_has(q[1]): return ["unfinished", Color("8a2a1a")]
	if reached(i): return ["not started", INK]
	return ["—", Color("6a553a")]

## A point of the book, in px of the design sheet's drawing.
func _bk(x: float, y: float, w := 0.0, h := 0.0) -> Rect2:
	var k := 672.0 / 265.0
	return D(640.0 - 195.0 * k + x * k, 6 + y * k, w * k, h * k)

func _journal() -> void:
	var s := _s
	if not _icons.has("book"): _icons["book"] = load("res://sprites/UI/book.png")
	Hud.cv.draw_texture_rect(_icons["book"], _bk(0, 0, 390, 265), false)
	for i in ROUTE.size():   # the left page: the villages, in the order of the road
		var r := _bk(44, 43.5 + i * 15.6, 124, 14.5)
		var chosen := i == sel
		var st: String = _status(i)[0]
		if chosen: Hud.box(r, Color(0.55, 0.16, 0.12, 0.13))
		var c := Vector2(r.position.x + 18 * s, r.get_center().y)
		if st == "done": _icon("seal", c + Vector2(0, 1) * s, 40 * s, 1.0, false)
		elif st == "unfinished": Hud.cv.draw_arc(c, 9 * s, 0, TAU, 24, RED, 2.5 * s, true)
		elif st == "not started": Hud.cv.draw_arc(c, 9 * s, 0, TAU, 24, SOFT, 1.5 * s, true)
		ink(Rect2(r.position.x + 42 * s, r.position.y, 200 * s, r.size.y), ROUTE[i][0], 20 * s, RED if chosen else (INK if st != "—" else Color(SOFT, 0.65)), 3, false, Hud.bold if chosen else Hud.font)
		if ROUTE[i][1] == G.current: _icon("map_pin", Vector2(r.end.x - 16 * s, r.end.y - 5 * s), 28 * s)
	var r: Array = ROUTE[sel]; var q: Array = QUESTS[sel]   # the right page: the chosen village
	ink(_bk(233, 41, 116, 16), r[0], 32 * s, RED, 0, false, Hud.gothic)
	var body := "You haven't been there."
	if reached(sel) or G.side_has(q[1]):
		ink(_bk(233, 58, 114, 30), q[0], 21 * s, INK, 0, true, Hud.bold)
		var st: String = _status(sel)[0]
		if st == "done": body = "Done."
		elif st == "not started": body = "Somebody here needs help. Ask around."
		elif r[1] == G.current and Quests.objective() != "": body = Quests.objective()
		else: body = "Not finished. Go back to %s." % r[0]
	ink(_bk(240, 104, 106, 60), body, 19 * s, INK, 0, true)
	if q[3] != "" and G.side_has(q[4]): ink(_bk(244, 158, 102, 30), "You carry: " + q[3], 17 * s, Color("7a5210"), 0, true)
	var have := 0; var all := 0
	for e in QUESTS:
		if e[4] != "":
			all += 1
			if G.side_has(e[4]): have += 1
	ink(_bk(240, 188, 108, 12), "%d of %d tokens for Biertan" % [have, all], 15 * s, SOFT, 4)
	_hint("W S  choose   ·   Tab  map   ·   L  close")

func _bestiary(sz: Vector2) -> void:
	var s := _s
	Hud.backdrop(0.45)
	var target := clampf(best_idx * 30.0 - 260.0, 0.0, maxf(0.0, entries.size() * 30.0 - 560.0))
	best_scroll = lerpf(best_scroll, target, 0.2)
	Hud.parchment(D(36, 24, 372, 652), 0.9 * s)
	ink(D(74, 54, 300, 44), "Bestiary", 36 * s, RED, 0, false, Hud.gothic)
	for i in entries.size():
		var y := 120.0 + i * 30.0 - best_scroll
		if y < 104.0 or y + 28.0 > 640.0: continue
		var chosen := i == best_idx
		if chosen: Hud.box(D(66, y, 312, 28), Color(0.55, 0.16, 0.12, 0.14))
		ink(D(76, y, 220, 28), entries[i].name, 17 * s, RED if chosen else INK, 3, false, Hud.bold if chosen else Hud.font)
		ink(D(272, y, 100, 28), entries[i].kind, 13 * s, SOFT, 5)
	var cur: Dictionary = entries[best_idx]
	Hud.parchment(D(424, 24, 820, 652), 1.0 * s)
	var pic := D(470, 72, 230, 230)
	Hud.box(pic, Color("15100c")); Hud.box(pic.grow(-2 * s), Hud.IRON); Hud.box(pic.grow(-6 * s), Color("2e2119"))
	var tex := _figure(cur.img)
	if tex != null:
		var kk := minf(206.0 / tex.get_width(), 206.0 / tex.get_height())
		Hud.cv.draw_texture_rect(tex, D(585 - tex.get_width() * kk / 2.0, 187 - tex.get_height() * kk / 2.0, tex.get_width() * kk, tex.get_height() * kk), false)
	if cur.kind == "Trail":   # a Via Transilvanica milestone
		Hud.box(D(550, 120, 70, 150), Color("8d877a"))
		Hud.txt(D(550, 156, 70, 34), "VT", 30 * s, Color("2a3a6a"), 4)
		Hud.box(D(565, 199, 40, 3), Color("c9a24a"))
	ink(D(726, 78, 470, 50), cur.name, 38 * s, RED, 0, false, Hud.gothic)
	ink(D(728, 130, 470, 28), cur.ro, 20 * s, INK, 0, false, Hud.bold)
	ink(D(728, 160, 470, 24), cur.kind, 16 * s, SOFT)
	ink(D(470, 326, 730, 220), cur.lore, 19 * s, INK, 0, true)
	Hud.box(D(470, 552, 730, 2), Color(0.55, 0.16, 0.12, 0.35))
	ink(D(470, 564, 730, 70), cur.tip, 17 * s, RED, 0, true)
	_hint("W S  choose   ·   Esc  back")

# ------------------------------------------------------------------ the village sheet

var _lk := 1.0; var _lo := Vector2.ZERO

func _lp(p: Vector2) -> Vector2: return _lo + p * _lk

## The block's four corners on the map (its front edge is b.c, turned by b.angle).
func _corners(b: Dictionary) -> PackedVector2Array:
	var r := deg_to_rad(b.angle)
	var up := Vector2(-sin(r), -cos(r)); var al := Vector2(cos(r), -sin(r))
	var hw: float = b.size.x / 2.0; var dp: float = b.size.y
	var c: Vector2 = b.c
	return PackedVector2Array([_lp(c - al * hw), _lp(c + al * hw), _lp(c + al * hw + up * dp), _lp(c - al * hw + up * dp)])

func _local() -> void:
	var s := _s
	var L: Level = G.level
	_hint("Tab  road map   ·   L  journal   ·   M  close")
	var pic := _place()
	if pic != null: _painted(L, pic)
	else: _sketched(L)

## A painted place: its own picture in ink, a pin for the hunter, wax for whoever is waiting.
func _painted(L: Level, pic: Texture2D) -> void:
	var s := _s
	var k := minf(944.0 / pic.get_width(), 466.0 / pic.get_height())
	var r := D(640 - pic.get_width() * k / 2.0, 344 - pic.get_height() * k / 2.0, pic.get_width() * k, pic.get_height() * k)
	Hud.cv.draw_texture_rect(pic, r, false)
	var at := func(p: Vector2) -> Vector2: return r.position + r.size * (p / L.size)
	for p in L.props:
		if not is_instance_valid(p) or p.id == "azorel": continue
		var q: Vector2 = at.call(p.pos)
		if not r.has_point(q) or not Events.marker_for(p.id): continue
		Hud.disc(q, 8 * s, Color("2a0808")); Hud.disc(q, 6.5 * s, Color("a62c28")); Hud.disc(q - Vector2(1.5, 1.5) * s, 3 * s, Color("c9514a"))
		var nm: String = Hud._name_of(p.display)
		if nm != "": _tag(q + Vector2(0, 12) * s, nm)
	var tg: Array = Quests.target()
	if not tg.is_empty() and G.level.size.x > 0.0:
		var q: Vector2 = at.call(tg[0])
		if r.has_point(q): Hud.cv.draw_arc(q, (13.0 + sin(Hud.t * 4.0) * 2.0) * s, 0, TAU, 28, RED, 2.5 * s, true)
	if is_instance_valid(G.player): _icon("map_pin", (at.call(G.player.pos) as Vector2) + Vector2(0, sin(Hud.t * 3.0) * 2.0 - 2.0) * s, 46 * s)
	var title: String = L.title.capitalize() if L.title == L.title.to_upper() else L.title
	var w: float = Hud._w(Hud.gothic, title, 30 * s) + 44 * s
	var tr := Rect2(_o.x + 640 * s - w / 2.0, D(0, 92, 0, 0).position.y, w, 42 * s)
	Hud.slip(tr, s); ink(tr, title, 26 * s, RED, 4, false, Hud.gothic)

func _tag(at: Vector2, t: String) -> void:
	var w: float = Hud._w(Hud.font, t, 15 * _s) + 14 * _s
	Hud.slip(Rect2(at.x - w / 2.0, at.y, w, 22 * _s), _s * 0.6)
	ink(Rect2(at.x - w / 2.0, at.y, w, 22 * _s), t, 13.4 * _s, INK, 4)

func _sketched(L: Level) -> void:
	var s := _s
	_head(L.title.capitalize() if L.title == L.title.to_upper() else L.title, L.subtitle)
	var area := D(190, 180, 900, 384)
	var view := Rect2(Vector2.ZERO, L.size)
	# frame the built part of the place, not the woods round it
	var lo := Vector2(INF, INF); var hi := -lo
	for b in L.blocks:
		if b.style in ["hidden"]: continue
		lo = lo.min(b.c); hi = hi.max(b.c)
	if lo.x < INF: view = Rect2(lo - Vector2(500, 500), hi - lo + Vector2(1000, 1000)).intersection(view)
	_lk = minf(area.size.x / view.size.x, area.size.y / view.size.y)
	_lo = area.position + (area.size - view.size * _lk) / 2.0 - view.position * _lk
	var cv: CanvasItem = Hud.cv
	var road_c := Color(0.55, 0.4, 0.22, 0.55)
	for r in L.roads: _clipped_line(r.pts, area, road_c, maxf(2.0, r.width * _lk))
	for c in L.curtains: _clipped_line(c.pts, area, Color(0.3, 0.2, 0.12, 0.8), maxf(1.0, c.thick * _lk * 0.8))
	for b in L.blocks:
		if b.style in ["hidden", "vine"] or not area.has_point(_lp(b.c)): continue
		var col := Color(0.42, 0.3, 0.18, 0.75)
		match b.style:
			"church", "clocktower": col = Color(0.48, 0.12, 0.08, 0.85)
			"tower": col = Color(0.35, 0.22, 0.12, 0.9)
			"wall", "stone", "ruin", "rock": col = Color(0.3, 0.22, 0.14, 0.6)
		var pts := _corners(b)
		for pi in pts.size(): pts[pi] = pts[pi].clamp(area.position, area.end)
		cv.draw_colored_polygon(pts, col)
	# people and places worth walking to
	var t := Time.get_ticks_msec() / 1000.0
	var used_rects: Array[Rect2] = []
	var place_label := func(qx: float, qy: float, text: String, col: Color):
		var w := clampf(float(text.length()) * 6.5 * s + 12.0 * s, 44.0 * s, 160.0 * s)
		var h := 13.0 * s
		var lx := clampf(qx - w / 2.0, area.position.x + 2.0, area.end.x - w - 2.0)
		var ly := clampf(qy + 4.0 * s, area.position.y + 2.0, area.end.y - h - 2.0)
		var box := Rect2(lx, ly, w, h)
		for step in 5:
			var hit := false
			for r in used_rects:
				if box.intersects(r): hit = true; break
			if not hit: break
			ly = qy - 16.0 * s if step == 0 else ly + h
			ly = clampf(ly, area.position.y + 2.0, area.end.y - h - 2.0)
			box = Rect2(lx, ly, w, h)
		used_rects.append(box)
		ink(Rect2(lx - 10.0 * s, ly, w + 20.0 * s, h + 1.0 * s), text, 13 * s, col, 1)
	for p in L.props:
		if not is_instance_valid(p) or not area.has_point(_lp(p.pos)): continue
		var q := _lp(p.pos)
		var marked: bool = Events.marker_for(p.id)
		if p.kind == "troita":
			Hud.box(Rect2(q.x - 1.5 * s, q.y - 7 * s, 3 * s, 14 * s), INK); Hud.box(Rect2(q.x - 5 * s, q.y - 3 * s, 10 * s, 3 * s), INK)
		elif p.kind == "npc" and p.display != "":
			Hud.disc(q, 4.0 * s, RED if marked else Color("2e4a5a"))
			if marked: place_label.call(q.x, q.y, p.display.get_slice(" · ", 0), RED)
		elif marked:
			Hud.disc(q, 5.0 * s, RED)
			if p.display != "": place_label.call(q.x, q.y, p.display, RED)
	if is_instance_valid(G.player):
		var pp := _lp(G.player.pos).clamp(area.position + Vector2(6, 6), area.end - Vector2(6, 6))
		_icon("map_pin", pp + Vector2(0, sin(t * 3.0) * 2.0) * s, 42 * s)

## A road or wall on the sheet, drawn only inside the sheet's frame.
func _clipped_line(pts: Array, area: Rect2, col: Color, w: float) -> void:
	for i in pts.size() - 1:
		var a := _lp(pts[i]); var b := _lp(pts[i + 1])
		if not area.has_point(a) and not area.has_point(b): continue
		if not area.has_point(a): a = _clip_to(b, a, area)
		if not area.has_point(b): b = _clip_to(a, b, area)
		Hud.cv.draw_line(a, b, col, w, true)

func _clip_to(inside: Vector2, outside: Vector2, area: Rect2) -> Vector2:
	var lo := 0.0; var hi := 1.0
	for k in 12:
		var m := (lo + hi) / 2.0
		if area.has_point(inside.lerp(outside, m)): lo = m
		else: hi = m
	return inside.lerp(outside, lo)
