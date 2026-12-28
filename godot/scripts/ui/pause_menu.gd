## Esc: the hunt stands still. Back to it, write the journey down on one of three leaves, open an older one, or go to the
## title. The leaves live in the player's own browser (user://), nothing is sent anywhere. The title opens the same leaves.
extends Node

enum Page { MENU, SAVE, LOAD }
const MENU := ["Back to the hunt", "Save", "Load", "Play on another device", "Main menu"]
const GIVEN := "Link ready. Open it on the other device."

var page := Page.MENU
var from_title := false
var sel := 0
var sure := -1        # a leaf already written on, or a hunt about to be left: asked for twice
var note := ""
var _rects: Array[Rect2] = []
var _leaves: Array[Dictionary] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Hud.pages.append(self)

func covers() -> bool: return G.state == G.State.PAUSE and from_title

func _turn(to: Page) -> void:
	page = to; sel = 0; sure = -1; note = ""
	_leaves.clear()
	if _new_first(): _leaves.append(JourneyLink.brought)
	for i in range(-1 if to == Page.LOAD else 0, G.SLOTS): _leaves.append(G.read_save(i))
	Audio.sfx("blip", -12.0, 0.9)

func open() -> void:
	if G.state != G.State.PLAY or G.transitioning: return
	from_title = false
	G.state = G.State.PAUSE
	_turn(Page.MENU)

func open_title() -> void:
	from_title = true
	G.state = G.State.PAUSE
	_turn(Page.LOAD)

func _back() -> void:
	if page != Page.MENU and not from_title: _turn(Page.MENU)
	else: G.state = G.State.TITLE if from_title else G.State.PLAY

## A journey that came in a link lies on top of the others.
func _new_first() -> bool: return page == Page.LOAD and not JourneyLink.brought.is_empty()

func _slot(i: int) -> int: return (i - 1 - int(_new_first())) if page == Page.LOAD else i   # the first leaf to open is the one that writes itself

func _items() -> Array:
	return MENU if page == Page.MENU else range(_leaves.size()) + ["back"]

func key(k: int, next: bool) -> bool:
	if G.state == G.State.PLAY and k == KEY_ESCAPE:
		open()
		return true
	if G.state != G.State.PAUSE: return false
	var n := _items().size()
	if k in [KEY_ESCAPE, KEY_BACKSPACE, KEY_Q]: _back()
	elif k in [KEY_DOWN, KEY_S]: sel = (sel + 1) % n; sure = -1; note = ""
	elif k in [KEY_UP, KEY_W]: sel = (sel + n - 1) % n; sure = -1; note = ""
	elif k == KEY_C and page == Page.LOAD and sel < _leaves.size():
		if _leaves[sel].is_empty(): note = "Nothing is written here."
		else: JourneyLink.hand_over(_leaves[sel]); note = GIVEN
	elif next: _choose(sel)
	return true

func click(at: Vector2) -> void:
	if G.state != G.State.PAUSE: return
	for i in _rects.size():
		if _rects[i].has_point(at):
			if sel != i: sure = -1
			sel = i
			_choose(i)
			return

func _choose(i: int) -> void:
	if page == Page.MENU:
		match i:
			0: G.state = G.State.PLAY; G.input_block = 0.3
			1: _turn(Page.SAVE)
			2: _turn(Page.LOAD)
			3:
				var here := G.exact_spot()
				JourneyLink.hand_over(G.journey())
				Audio.sfx("coin", -8.0)
				note = GIVEN if here else "Link ready. There you wake in %s." % G.home_name()
			4:
				G.save_game()
				G.to_title()
		return
	if i >= _leaves.size():
		_back()
		return
	var leaf := _leaves[i]
	if page == Page.SAVE:
		if not leaf.is_empty() and sure != i:
			sure = i; note = "There is a journey on this leaf. Once more to write over it."
			return
		if not G.save_game(i):
			note = "The browser would not keep it. (A private window forgets everything.)"
			return
		var here := G.exact_spot()
		_turn(Page.SAVE)
		sel = i
		note = "Written down." if here else "Written down. You will wake in %s." % G.home_name()
		Audio.sfx("coin", -8.0)
	elif leaf.is_empty(): note = "Nothing is written here."
	elif not from_title and sure != i:
		sure = i; note = "This leaves the hunt you are on. Once more to open it."
	else:
		G.state = G.State.PLAY
		if _new_first() and i == 0: G.open_brought()
		else: G.continue_game(_slot(i))

# ------------------------------------------------------------------ drawing

static func _hours(sec: float) -> String:
	var m := int(sec / 60.0)
	return "%d min" % m if m < 60 else "%d h %02d" % [m / 60, m % 60]

func draw() -> void:
	if G.state != G.State.PAUSE: return
	var cv: Control = Hud.cv
	var W := cv.size.x; var H := cv.size.y; var s := minf(W / 1440.0, H / 810.0)
	if from_title: Hud.image(PrintPage.paper, Rect2(0, 0, W, H), true)
	else: cv.draw_rect(Rect2(0, 0, W, H), Color(PrintPage.INK, 0.55))
	var leaves := page != Page.MENU
	var n := _items().size()
	var row := 74.0 if leaves else 62.0
	var pw := 760.0 if leaves else 520.0
	var ph := 210.0 + n * row
	var r := Rect2(W / 2.0 - pw * s / 2.0, H / 2.0 - ph * s / 2.0, pw * s, ph * s)
	PrintPage.sheet(cv, r, s)
	PrintPage.rules(cv, r, s, [r.position.x + 66 * s, r.end.x - 66 * s], [r.position.y + 100 * s])
	PrintPage.rubric(cv, r.position + Vector2(92, 30) * s, ["The hunt waits", "Save", "Load"][page], 52 * s)
	_rects.clear()
	for i in n:
		var q := Rect2(r.position.x + 92 * s, r.position.y + (118.0 + i * row) * s, (pw - 170.0) * s, row * s)
		_rects.append(q)
		if i == sel: PrintPage.lozenge(cv, Vector2(r.position.x + 40 * s, q.get_center().y), 11 * s)
		if not leaves:
			Hud.ink(q, MENU[i], 36 * s, PrintPage.INK, Hud.font, 3)
			continue
		if i >= _leaves.size():
			Hud.ink(q, "Back", 30 * s, PrintPage.INK, Hud.font, 3)
			continue
		var leaf := _leaves[i]
		var k := _slot(i)
		var head: String = "From the link" if k < -1 else ("The last hunt" if k < 0 else "Leaf %s" % ["I", "II", "III"][k])
		Hud.ink(Rect2(q.position, Vector2(170 * s, q.size.y)), head, 24 * s, PrintPage.RED, Hud.font, 3)
		var body := Rect2(q.position.x + 178 * s, q.position.y, q.size.x - 178 * s, q.size.y)
		if leaf.is_empty(): Hud.ink(body, "empty", 26 * s, Color(PrintPage.INK, 0.4), Hud.font, 3)
		else:
			Hud.ink(Rect2(body.position + Vector2(0, 8 * s), body.size), str(G.NAMES.get(str(leaf.get("road", "")), "On the road")), 30 * s, PrintPage.INK, Hud.gothic)
			Hud.ink(Rect2(body.position + Vector2(0, 42 * s), body.size), "%s    %s" % [str(leaf.get("when", "")), _hours(float(leaf.get("played", 0.0)))], 19 * s, Color(PrintPage.INK, 0.65), Hud.font)
	var foot := note if note != "" else ("C  copy a link for another device          Esc  back" if page == Page.LOAD else "Esc back" if leaves or from_title else "The hunt also saves itself in every village.")
	Hud.ink(Rect2(r.position.x + 92 * s, r.end.y - 62 * s, (pw - 170.0) * s, 30 * s), foot, 20 * s, PrintPage.RED if note != "" else Color(PrintPage.INK, 0.6), Hud.font)
