## The printed page: rag paper with an uneven edge, black ink, one crimson block. Everything the interface draws
## goes through here, so that every screen comes off the same press. Static: the caller owns the canvas.
class_name PrintPage
extends RefCounted

const INK := Color("1a1618")
const RED := Color("961c1e")
const CREAM := Color("ede2cc")

static var paper: Texture2D = preload("res://sprites/UI/print/paper.jpg")
static var text_font: FontFile = preload("res://fonts/BiertanText.ttf")
static var textura: FontFile = preload("res://fonts/BiertanTextura.ttf")

static func _wobble(i: int, salt: int) -> float: return float(hash(i * 7919 + salt) % 1000) / 1000.0

## A sheet of paper lying on the picture. The edge is torn by a hair, always in the same places.
static func sheet(cv: CanvasItem, r: Rect2, k: float, a := 1.0) -> void:
	var step := 11.0 * k
	var cut := 2.2 * k
	var salt := roundi(r.size.x / k) * 31 + roundi(r.size.y / k)
	var pts := PackedVector2Array()
	var nx := maxi(2, roundi(r.size.x / step))
	var ny := maxi(2, roundi(r.size.y / step))
	for i in nx: pts.append(r.position + Vector2(r.size.x * i / nx, _wobble(i, salt) * cut))
	for i in ny: pts.append(Vector2(r.end.x - _wobble(i, salt + 1) * cut, r.position.y + r.size.y * i / ny))
	for i in nx: pts.append(Vector2(r.end.x - r.size.x * i / nx, r.end.y - _wobble(i, salt + 2) * cut))
	for i in ny: pts.append(Vector2(r.position.x + _wobble(i, salt + 3) * cut, r.end.y - r.size.y * i / ny))
	var shade := PackedVector2Array()
	for p in pts: shade.append(p + Vector2(2.0, 4.0) * k)
	cv.draw_colored_polygon(shade, Color(0.03, 0.02, 0.03, 0.5 * a))
	var uv := PackedVector2Array()
	var full := Vector2(1400.0, 900.0) * k
	for p in pts: uv.append(((p - r.position) / full).clamp(Vector2.ZERO, Vector2.ONE))
	cv.draw_colored_polygon(pts, Color(1, 1, 1, a), uv, paper)

## The thin red lines a scribe rules before he writes.
static func rules(cv: CanvasItem, r: Rect2, k: float, xs: Array, ys: Array) -> void:
	var c := Color(RED, 0.42)
	for x: float in xs: cv.draw_rect(Rect2(x, r.position.y + 3 * k, maxf(1.0, 1.3 * k), r.size.y - 6 * k), c)
	for y: float in ys: cv.draw_rect(Rect2(r.position.x + 3 * k, y, r.size.x - 6 * k, maxf(1.0, 1.3 * k)), c)

## The mark of the broad pen, the same as the dot on a textura i.
static func lozenge(cv: CanvasItem, c: Vector2, r: float, col := RED) -> void:
	cv.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.12, -0.72) * r, c + Vector2(1.0, -0.06) * r, c + Vector2(0.12, 0.72) * r, c + Vector2(-1.0, 0.06) * r]), col)

static func width(f: Font, s: String, size: float) -> float:
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size)).x

## A name in textura, its capitals in red.
static func rubric(cv: CanvasItem, at: Vector2, s: String, size: float, a := 1.0) -> float:
	var fs := roundi(size)
	var x := at.x
	var y := at.y + textura.get_ascent(fs)
	for word in s.split(" ", false):
		var first := word.substr(0, 1)
		cv.draw_string(textura, Vector2(x, y), first, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(RED if first != first.to_lower() else INK, a))
		x += width(textura, first, size)
		cv.draw_string(textura, Vector2(x, y), word.substr(1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, a))
		x += width(textura, word.substr(1), size) + size * 0.24
	return x - at.x - size * 0.24

## Running text that begins with a red initial three lines high. Returns the height used.
static func paragraph(cv: CanvasItem, r: Rect2, s: String, size: float, line: float, initial := true) -> float:
	var fs := roundi(size)
	var words := s.split(" ", false)
	var inset := 0.0
	var rows := 0
	if initial and s.length() > 90:
		var cap := s.substr(0, 1)
		var cs := line * 3.25
		inset = width(textura, cap, cs) + size * 0.35
		rows = 3
		cv.draw_string(textura, r.position + Vector2(0, line * 2.72), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(cs), RED)
		words[0] = words[0].substr(1)
	var row := 0
	var acc := ""
	for i in words.size() + 1:
		var room := r.size.x - (inset if row < rows else 0.0)
		var next: String = words[i] if i < words.size() else ""
		var trial := next if acc == "" else acc + " " + next
		if i == words.size() or (acc != "" and width(text_font, trial, size) > room):
			cv.draw_string(text_font, r.position + Vector2(inset if row < rows else 0.0, line * row + text_font.get_ascent(fs)), acc, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INK)
			row += 1
			acc = next
		else: acc = trial
	return maxf(row, rows) * line

## A cut block with one letter: who is speaking. Red for the others, black for the hunter.
static func block(cv: CanvasItem, r: Rect2, letter: String, col: Color, k: float) -> void:
	cv.draw_rect(r, INK)
	cv.draw_rect(r.grow(-3.0 * k), CREAM)
	cv.draw_rect(r.grow(-5.0 * k), col)
	var inner := r.grow(-5.0 * k)
	var n := roundi(inner.size.y / (7.0 * k))
	for i in range(1, n):   # the cutter's gouge marks, left standing in the ground of the block
		var y := inner.position.y + inner.size.y * i / n
		var l := (5.0 + 9.0 * _wobble(i, 5)) * k
		cv.draw_line(Vector2(inner.position.x + 2 * k, y), Vector2(inner.position.x + 2 * k + l, y), CREAM, 1.2 * k)
		l = (5.0 + 9.0 * _wobble(i, 9)) * k
		cv.draw_line(Vector2(inner.end.x - 2 * k - l, y), Vector2(inner.end.x - 2 * k, y), CREAM, 1.2 * k)
	var fs := roundi(r.size.y * 0.86)
	var w := width(textura, letter, fs)
	cv.draw_string(textura, Vector2(r.get_center().x - w / 2.0, r.get_center().y + textura.get_ascent(fs) * 0.5 - textura.get_descent(fs) * 0.62), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CREAM)

## A measure ruled in ink and filled with the red block, hatched; what is lost is bare paper.
static func measure(cv: CanvasItem, r: Rect2, frac: float, k: float, col := RED) -> void:
	cv.draw_rect(r, INK)
	var inner := r.grow(-2.0 * k)
	cv.draw_rect(inner, CREAM)
	var w := inner.size.x * clampf(frac, 0.0, 1.0)
	if w < 1.0: return
	cv.draw_rect(Rect2(inner.position, Vector2(w, inner.size.y)), col)
	var x := inner.position.x
	var h := inner.size.y
	while x + h * 0.6 < inner.position.x + w:
		cv.draw_line(Vector2(x, inner.end.y), Vector2(x + h * 0.6, inner.position.y), Color(INK, 0.55), 1.1 * k)
		x += 6.0 * k
	cv.draw_rect(Rect2(inner.position.x + w, inner.position.y, 2.0 * k, h), INK)
