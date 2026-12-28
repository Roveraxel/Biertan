## The sheet Lorena drew: the road map (travel from a troiță), the journal on its back, and the bestiary.
## Autoloaded as HudMap; registers itself with the HUD as a page that draws and takes keys while open.
extends Node

const ROUTE := [   # name, level, lat, lon
	["Sighișoara", "sighisoara", 46.2202, 24.7934], ["Viscri", "viscri", 46.0567, 25.0974], ["Criț", "crit", 46.1212, 25.0202],
	["Saschiz", "saschiz", 46.1941, 24.9619], ["Șapartoc", "sapartoc", 46.1721, 24.8564], ["Apold", "apold", 46.1274, 24.8204],
	["Criș", "cris", 46.1436, 24.6938], ["Mălâncrav", "malancrav", 46.1112, 24.6484], ["Richiș", "richisvillage", 46.0979, 24.4818],
	["Biertan", "biertanfort", 46.1363, 24.5210]]
const STOPS := [["Cloașterf", "cloasterf", 46.155, 24.951, 2], ["Copșa Mare", "copsa", 46.1318, 24.563, 8]]   # Copșa Mare drawn a little east of its real place (46.1336, 24.5506), clear of Biertan; small places the road goes through, after which village; the map does not offer travel to them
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
const INK := PrintPage.INK
const SOFT := Color("6b5f58")
const RED := PrintPage.RED
const BELOW := [1, 5, 7, 8, 9]   # villages labelled under their dot

var sel := 0
var at_troita := false
var journal := false
var local := false   # the sheet shows the village the hunter is in, not the road
var open_frame := 0
var best_idx := 0
var best_scroll := 0.0
var entries: Array[BestiaryEntry] = []
var _known := {}   # what has been met, read from the save when the book is opened from the title
var _s := 1.0; var _o := Vector2.ZERO
var _icons := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f in ResourceLoader.list_directory("res://data/bestiary"):
		if f.ends_with(".tres"): entries.append(load("res://data/bestiary/" + f) as BestiaryEntry)
	entries.sort_custom(func(a: BestiaryEntry, b: BestiaryEntry) -> bool: return a.order < b.order)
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
	_known = {}
	if FileAccess.file_exists(G.SAVE_PATH):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(G.SAVE_PATH))
		if data is Dictionary:
			for k: String in data.get("side", []): _known[k] = true
	G.state = G.State.BESTIARY

## The painted places have their own ink drawing (tools/ui_sheet_cut.py.txt).
func _place() -> Texture2D:
	var p := "res://sprites/UI/print/place_%s.png" % G.current
	return _keep(p) if ResourceLoader.exists(p) else null

## A picture drawn by hand must be held on to, or it is gone before the frame is shown.
func _keep(p: String) -> Texture2D:
	if not _icons.has(p): _icons[p] = load(p)
	return _icons[p]

func _icon(n: String, at: Vector2, h: float, a := 1.0, foot := true) -> void:
	if not _icons.has(n): _icons[n] = load("res://sprites/UI/print/%s.png" % n)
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
			if _line(i).has_point(at): best_idx = i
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
	var fs := maxi(6, roundi(size * 1.1))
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
		PrintPage.sheet(Hud.cv, D(60, 22, 1160, 652), s)
		if local: _local()
		else: _map()
	if Hud.msg_t > 0.0:
		var w: float = Hud._w(Hud.font, Hud.msg, 19 * s) + 40 * s
		var mr := Rect2(sz.x / 2.0 - w / 2.0, D(0, 626, 0, 0).position.y, w, 34 * s)
		Hud.slip(mr, s); ink(mr, Hud.msg, 17 * s, RED, 4)

func _hint(t: String, x := 0.0, w := 1280.0) -> void: ink(D(x, 640, w, 26), t, 16 * _s, SOFT, 4)

func _head(t: String, sub: String) -> void:
	PrintPage.rubric(Hud.cv, D(104, 38, 0, 0).position, t, 48 * _s)
	ink(D(106, 98, 700, 24), sub, 19 * _s, RED)

func _pt(i: int) -> Vector2:
	return _place_pt(ROUTE[i])

func _place_pt(r: Array) -> Vector2:
	var kx := cos(deg_to_rad(46.15))
	return _o + Vector2(178.0 + (r[3] - 24.45) * kx * 2040.0, 166.0 + (46.24 - r[2]) * 2040.0) * _s

func _seen_stop(i: int) -> bool:
	for st in STOPS:
		if st[4] == i and G.side_has("seen_" + st[1]): return true
	return false

func _dots(a: Vector2, b: Vector2, col: Color) -> void:
	var n := maxi(2, roundi(a.distance_to(b) / (8.0 * _s)))
	for k in range(0, n, 2):
		var u := (k + 0.5) / n
		Hud.disc(a.lerp(b, u) + (b - a).orthogonal().normalized() * sin(u * PI) * 14.0 * _s, 2.4 * _s, col)

func _map() -> void:
	var s := _s
	_head("The road to Biertan", "drawn by Lorena")
	for i in 120:   # woods, thickest where there is no road
		var h := hash(i * 7919)
		var q := D(110 + h % 1060, 160 + (h / 1300) % 420, 0, 0).position
		var near := INF
		for v in ROUTE.size():
			near = minf(near, q.distance_to(_pt(v)))
			if v > 0: near = minf(near, q.distance_to(Geometry2D.get_closest_point_to_segment(q, _pt(v - 1), _pt(v))) + 26 * s)
		for st in STOPS: near = minf(near, q.distance_to(_place_pt(st) + Vector2(45, 0) * s))
		if near > 74.0 * s and q.y > D(0, 150 if q.x > D(620, 0, 0, 0).position.x else 176, 0, 0).position.y: _icon("fir", q, (30.0 + h % 9) * s)
	for i in ROUTE.size() - 1:   # the road, dotted, from village to village
		var walked: bool = reached(i + 1) or (reached(i) and ROUTE[i + 1][1] == G.current)
		var way: Array[Vector2] = [_pt(i), _pt(i + 1)]
		for st in STOPS:
			if st[4] == i: way.insert(1, _place_pt(st))
		for w in way.size() - 1:
			_dots(way[w], way[w + 1], RED if walked or (w == 0 and way.size() > 2 and _seen_stop(i)) else INK)
	for st in STOPS:
		var p := _place_pt(st)
		var seen: bool = G.side_has("seen_" + st[1])
		_icon("village", p + Vector2(0, 11) * s, 40.0 * s, 1.0 if seen else 0.5)
		ink(Rect2(p.x + 22 * s, p.y - 9 * s, 160 * s, 20 * s), st[0], 17 * s, INK, 3, false, Hud.gothic)
		if st[1] == G.current: _pin(p + Vector2(0, -38 + sin(Hud.t * 3.0) * 3.0) * s)
	for i in ROUTE.size():
		var p := _pt(i)
		var chosen: bool = i == sel; var last: bool = ROUTE[i][0] == "Biertan"
		_icon("biertan" if last else "village", p + Vector2(0, 16) * s, (76.0 if last else 60.0) * s, 1.0 if reached(i) or last else 0.5)
		var nr := Rect2(p.x - 90 * s, p.y + 17 * s, 180 * s, 24 * s)
		var nw := PrintPage.width(Hud.gothic, ROUTE[i][0], 25 * s)
		if chosen: PrintPage.lozenge(Hud.cv, Vector2(p.x - nw / 2.0 - 13 * s, nr.get_center().y + 2 * s), 7 * s)
		ink(nr, ROUTE[i][0], 25 * s / 1.1, RED if chosen else INK, 4, false, Hud.gothic)
		if ROUTE[i][1] == G.current: _pin(p + Vector2(0, -54 + sin(Hud.t * 3.0) * 3.0) * s)
	_icon("rose", D(1130, 108, 0, 0).position, 104 * s, 1.0, false)
	var d: Array = ROUTE[sel]
	var what: String = "You are here." if d[1] == G.current else ("You haven't been there." if not reached(sel) else ("Enter: go there." if at_troita else "You can travel from a troiță."))
	ink(D(106, 600, 700, 30), "%s. %s" % [d[0], what], 22 * s, INK)
	_hint("A D  choose          Tab  journal          M  close")

## [word, colour] for how a village's job stands.
func _status(i: int) -> Array:
	var q: Array = QUESTS[i]
	if G.side_has(q[2]): return ["done", INK]
	if G.side_has(q[1]): return ["unfinished", RED]
	if reached(i): return ["not started", INK]
	return ["—", SOFT]

## Where the hunter is: a red lozenge standing on its point.
func _pin(at: Vector2) -> void:
	var s := _s
	Hud.cv.draw_colored_polygon(PackedVector2Array([at + Vector2(-9, -8) * s, at + Vector2(0, -20) * s, at + Vector2(9, -8) * s, at + Vector2(0, 12) * s]), INK)
	Hud.cv.draw_colored_polygon(PackedVector2Array([at + Vector2(-6.5, -8) * s, at + Vector2(0, -16.5) * s, at + Vector2(6.5, -8) * s, at + Vector2(0, 7) * s]), RED)

## Two facing pages, ruled in red.
func _spread() -> void:
	var s := _s
	var page := D(60, 22, 1160, 652)
	PrintPage.sheet(Hud.cv, page, s)
	PrintPage.rules(Hud.cv, page, s, [D(100, 0, 0, 0).position.x, D(492, 0, 0, 0).position.x, D(560, 0, 0, 0).position.x, D(1172, 0, 0, 0).position.x], [D(0, 112, 0, 0).position.y])
	Hud.box(D(525, 28, 1.4, 640), Color(INK, 0.35))   # the fold

func _journal() -> void:
	var s := _s
	_spread()
	PrintPage.rubric(Hud.cv, D(114, 40, 0, 0).position, "The road", 50 * s)
	for i in ROUTE.size():   # the left page: the villages, in the order of the road
		var r := D(114, 124 + i * 47, 372, 44)
		var chosen := i == sel
		var st: String = _status(i)[0]
		if chosen: PrintPage.lozenge(Hud.cv, Vector2(D(81, 0, 0, 0).position.x, r.get_center().y), 10 * s)
		ink(r, ROUTE[i][0], 28 * s, RED if chosen else Color(INK, 1.0 if st != "—" else 0.45), 3, false, Hud.gothic)
		if st != "—": ink(r, st, 17 * s, SOFT if st == "not started" else _status(i)[1], 5)
		if st == "done": Hud.box(Rect2(r.position.x - 3 * s, r.get_center().y + 3 * s, PrintPage.width(Hud.gothic, ROUTE[i][0], 31 * s) + 6 * s, 1.6 * s), RED)
	var r: Array = ROUTE[sel]
	var q: Array = QUESTS[sel]   # the right page: the chosen village
	PrintPage.rubric(Hud.cv, D(578, 40, 0, 0).position, r[0], 50 * s)
	var body := "You haven’t been there."
	var y := 132.0
	if reached(sel) or G.side_has(q[1]):
		ink(D(578, y, 580, 34), q[0], 27 * s, RED)
		y += 52.0
		var st: String = _status(sel)[0]
		if st == "done": body = "Done."
		elif st == "not started": body = "Somebody here needs help. Ask around."
		elif r[1] == G.current and Quests.objective() != "": body = Quests.objective()
		else: body = "Not finished. Go back to %s." % r[0]
	ink(D(578, y, 580, 200), body, 24 * s, INK, 0, true)
	if q[3] != "" and G.side_has(q[4]): ink(D(578, 500, 580, 30), "You carry " + q[3] + ".", 22 * s, INK)
	var have := 0
	var all := 0
	for e: Array in QUESTS:
		if e[4] != "":
			all += 1
			if G.side_has(e[4]): have += 1
	for i in all: PrintPage.lozenge(Hud.cv, D(588 + i * 26, 562, 0, 0).position, 9 * s, RED if i < have else Color(INK, 0.22))
	ink(D(578, 578, 580, 28), "%d of %d tokens for Biertan" % [have, all], 19 * s, SOFT)
	_hint("W S  choose          Tab  map          L  close", 578, 580)

func _line(i: int) -> Rect2: return D(114, 122 + i * 31.5, 372, 31)

func _bestiary(sz: Vector2) -> void:
	var s := _s
	Hud.cv.draw_texture_rect(PrintPage.paper, Rect2(Vector2.ZERO, sz), false, Color(0.62, 0.6, 0.58))
	_spread()
	PrintPage.rubric(Hud.cv, D(114, 40, 0, 0).position, "Bestiary", 50 * s)
	for i in entries.size():
		var r := _line(i)
		if i == best_idx: PrintPage.lozenge(Hud.cv, Vector2(D(81, 0, 0, 0).position.x, r.get_center().y), 9 * s)
		ink(r, entries[i].title, 23 * s, RED if i == best_idx else INK, 3, false, Hud.gothic)
	var e := entries[best_idx]
	PrintPage.rubric(Hud.cv, D(578, 40, 0, 0).position, e.title, 50 * s)
	ink(D(578, 70, 580, 30), e.folk_name, 21 * s, RED, 2)
	if e.engraving != null:
		var k := minf(316.0 / e.engraving.get_height(), 520.0 / e.engraving.get_width())
		var w := e.engraving.get_width() * k
		var h := e.engraving.get_height() * k
		Hud.cv.draw_texture_rect(e.engraving, D(866 - w / 2.0, 118 + (316.0 - h) / 2.0, w, h), false)
	ink(D(578, 438, 580, 20), e.print_from, 15 * s, Color(INK, 0.6), 1)
	var used := PrintPage.paragraph(Hud.cv, D(578, 468, 580, 0), e.said, 21 * s, 26 * s) / s
	if _known.has(e.met_flag): ink(D(578, 476 + used, 580, 60), e.learned, 19 * s, RED, 0, true)
	_hint("W S  choose          Esc  back", 578, 580)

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
	_hint("Tab  road map          L  journal          M  close")
	var pic := _place()
	if pic != null: _painted(L, pic)
	else: _sketched(L)

## A painted place: its own picture in ink, a pin for the hunter, wax for whoever is waiting.
func _painted(L: Level, pic: Texture2D) -> void:
	var s := _s
	var k := minf(1090.0 / pic.get_width(), 570.0 / pic.get_height())
	var r := D(640 - pic.get_width() * k / 2.0, 346 - pic.get_height() * k / 2.0, pic.get_width() * k, pic.get_height() * k)
	Hud.cv.draw_texture_rect(pic, r, false)
	var at := func(p: Vector2) -> Vector2: return r.position + r.size * (p / L.size)
	for p in L.props:
		if not is_instance_valid(p) or p.id == "azorel": continue
		var q: Vector2 = at.call(p.pos)
		if not r.has_point(q) or not Events.marker_for(p.id): continue
		PrintPage.lozenge(Hud.cv, q, 13 * s, INK); PrintPage.lozenge(Hud.cv, q, 9.5 * s)
		var nm: String = Hud._name_of(p.display)
		if nm != "": _tag(q + Vector2(0, 12) * s, nm)
	var tg: Array = Quests.target()
	if not tg.is_empty() and G.level.size.x > 0.0:
		var q: Vector2 = at.call(tg[0])
		if r.has_point(q): Hud.cv.draw_arc(q, (13.0 + sin(Hud.t * 4.0) * 2.0) * s, 0, TAU, 28, RED, 2.5 * s, true)
	if is_instance_valid(G.player): _pin((at.call(G.player.pos) as Vector2) + Vector2(0, sin(Hud.t * 3.0) * 2.0 - 12.0) * s)
	var title: String = L.title.capitalize() if L.title == L.title.to_upper() else L.title
	var w := PrintPage.width(Hud.gothic, title, 40 * s)
	var tr := Rect2(D(640, 0, 0, 0).position.x - w / 2.0 - 34 * s, D(0, 6, 0, 0).position.y, w + 68 * s, 58 * s)
	PrintPage.sheet(Hud.cv, tr, s)
	PrintPage.rubric(Hud.cv, tr.position + Vector2(34, 3) * s, title, 40 * s)

func _tag(at: Vector2, t: String) -> void:
	var w: float = Hud._w(Hud.font, t, 17 * _s) + 16 * _s
	Hud.slip(Rect2(at.x - w / 2.0, at.y, w, 22 * _s), _s * 0.6)
	ink(Rect2(at.x - w / 2.0, at.y, w, 22 * _s), t, 17 * _s, INK, 4)

func _sketched(L: Level) -> void:
	var s := _s
	_head(L.title.capitalize() if L.title == L.title.to_upper() else L.title, L.subtitle)
	var area := D(110, 140, 1060, 480)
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
	var road_c := Color(INK, 0.16)
	for r in L.roads: _clipped_line(r.pts, area, road_c, maxf(2.0, r.width * _lk))
	for c in L.curtains: _clipped_line(c.pts, area, Color(0.3, 0.2, 0.12, 0.8), maxf(1.0, c.thick * _lk * 0.8))
	for b in L.blocks:
		if b.style in ["hidden", "vine"] or not area.has_point(_lp(b.c)): continue
		var col := PrintPage.CREAM
		match b.style:
			"church", "clocktower": col = RED
			"tower": col = RED
			"wall", "stone", "ruin", "rock": col = Color(INK, 0.55)
		var pts := _corners(b)
		for pi in pts.size(): pts[pi] = pts[pi].clamp(area.position, area.end)
		cv.draw_colored_polygon(pts, col)
		pts.append(pts[0])
		cv.draw_polyline(pts, INK, 1.6 * s, true)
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
			Hud.disc(q, 4.0 * s, RED if marked else INK)
			if marked: place_label.call(q.x, q.y, p.display.get_slice(" · ", 0), RED)
		elif marked:
			Hud.disc(q, 5.0 * s, RED)
			if p.display != "": place_label.call(q.x, q.y, p.display, RED)
	if is_instance_valid(G.player):
		var pp := _lp(G.player.pos).clamp(area.position + Vector2(6, 6), area.end - Vector2(6, 6))
		_pin(pp + Vector2(0, sin(t * 3.0) * 2.0 - 12.0) * s)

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
