## Ink and cream over the picture: the keys, and a word now and then.
class_name Hud
extends Control
const CREAM := Color("ece2cd"); const INK := Color("1a1512"); const RED := Color("a3252b")
var text := _f("BiertanText"); var head := _f("BiertanTextura")
var task := ""; var key := ""; var line := ""; var recipe: Array = []; var gauge := {}; var note := ""; var note_t := 0.0; var help_t := 14.0; var paused := true; var help := "WASD walk    Shift run    Mouse look    Wheel nearer or farther"
var life := -1.0; var life_slow := 1.0; var foe := ""; var foe_life := 0.0; var foe_slow := 1.0; var hint := ""; var title := ""; var sub := ""; var title_t := 0.0; var black := 0.0; var hurt := 0.0

func _f(n: String) -> Font:
	var v := FontVariation.new(); v.base_font = load("res://assets/fonts/%s.ttf" % n); v.spacing_space = 4; return v

func _ready() -> void: set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
func banner(a: String, b: String, t := 4.5) -> void: title = a; sub = b; title_t = t
func _process(dt: float) -> void: title_t -= dt; hurt = maxf(0.0, hurt - dt * 1.6); life_slow = move_toward(life_slow, maxf(life, 0.0), dt * 0.35); foe_slow = move_toward(foe_slow, foe_life, dt * 0.35); note_t -= dt; help_t -= dt; queue_redraw()
func say(s: String, t := 4.0) -> void: note = s; note_t = t

func put(f: Font, s: String, at: Vector2, size: int, c: Color, mid := false) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at - Vector2(w / 2.0 if mid else 0.0, 0)
	if c != RED and Color(c, 1.0) != INK: draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 7, Color(0.05, 0.04, 0.03, 0.55 * c.a))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)

func _bar(r: Rect2, v: float, slow: float) -> void:
	draw_rect(r.grow(3), Color(INK, 0.9)); draw_rect(r.grow(3), Color(CREAM, 0.7), false, 1.5); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(slow, 0, 1), r.size.y)), Color("c9b48c")); draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v, 0, 1), r.size.y)), RED)

func _draw() -> void:
	var z := get_viewport_rect().size
	if paused:
		draw_rect(Rect2(Vector2.ZERO, z), Color(0.05, 0.04, 0.03, 0.55))
		put(head, "Sighișoara", Vector2(z.x / 2, z.y * 0.42), 74, CREAM, true); put(text, "Click to walk", Vector2(z.x / 2, z.y * 0.42 + 54), 28, CREAM, true); put(text, help, Vector2(z.x / 2, z.y - 60), 20, CREAM, true)
		return
	if hurt > 0.0:
		for i in 9: draw_rect(Rect2(Vector2.ONE * i * 9.0, z - Vector2.ONE * i * 18.0), Color(0.35, 0.02, 0.02, hurt * 0.5 * (1.0 - i / 9.0)), false, 9.0)
	if black > 0.0: draw_rect(Rect2(Vector2.ZERO, z), Color(0.03, 0.025, 0.02, black))
	if life >= 0.0: _bar(Rect2(40, z.y - 84, 270, 13), life, life_slow); put(text, "Hunter", Vector2(40, z.y - 94), 22, CREAM)
	if foe != "":
		_bar(Rect2(z.x / 2 - 230, 62, 460, 11), foe_life, foe_slow); put(head, foe, Vector2(z.x / 2, 50), 34, CREAM, true)
		if hint != "": put(text, hint, Vector2(z.x / 2, 104), 24, CREAM, true)
	if title_t > 0.0:
		var a := clampf(title_t, 0.0, 1.0); put(head, title, Vector2(z.x / 2, z.y * 0.36), 68, Color(CREAM, a), true); put(text, sub, Vector2(z.x / 2, z.y * 0.36 + 46), 27, Color(CREAM, a), true)
	if task != "": draw_rect(Rect2(36, 31, 5, 24), RED); put(text, task, Vector2(52, 51), 24, CREAM)
	if key != "":
		var w := text.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x; var x := z.x / 2 - (w + 44) / 2
		draw_rect(Rect2(x, z.y * 0.74 - 25, 32, 34), CREAM); put(text, "E", Vector2(x + 16, z.y * 0.74), 25, INK, true); put(text, key, Vector2(x + 44, z.y * 0.74), 25, CREAM)
	if line != "": put(text, line, Vector2(z.x / 2, z.y - 54), 27, CREAM, true)
	if note_t > 0.0: put(text, note, Vector2(z.x / 2, z.y * 0.24), 30, Color(CREAM, clampf(note_t, 0, 1)), true)
	if help_t > 0.0 and line == "": put(text, help, Vector2(z.x / 2, z.y - 30), 19, Color(CREAM, clampf(help_t, 0, 1) * 0.85), true)
	if not recipe.is_empty():
		var h := 62 + recipe.size() * 30; draw_rect(Rect2(34, 84, 318, h), Color("e6d9ba")); draw_rect(Rect2(39, 89, 308, h - 10), Color(RED, 0.7), false, 1.5)
		put(head, "Hunter's tincture", Vector2(56, 123), 27, RED)
		for i in recipe.size(): put(text, recipe[i][0], Vector2(56, 154 + i * 30), 21, Color(INK, 0.45 if recipe[i][1] else 1.0)); if recipe[i][1]: draw_line(Vector2(54, 148 + i * 30), Vector2(60 + text.get_string_size(recipe[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x, 146 + i * 30), RED, 2.0, true)
	if not gauge.is_empty():
		var r := Rect2(z.x / 2 - 190, z.y - 122, 380, 20); draw_rect(r.grow(4), Color(INK, 0.85)); draw_rect(r, Color("6b5d49"))
		if gauge.has("band"): draw_rect(Rect2(r.position.x + r.size.x * gauge.band.x, r.position.y, r.size.x * (gauge.band.y - gauge.band.x), 20), Color("b7a06a"))
		if gauge.has("fill"): draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(gauge.fill, 0, 1), 20)), RED)
		if gauge.has("at"): draw_rect(Rect2(r.position.x + r.size.x * clampf(gauge.at, 0, 1) - 3, r.position.y - 7, 6, 34), CREAM)
