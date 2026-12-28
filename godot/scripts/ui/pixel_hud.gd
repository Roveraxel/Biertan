## Everything on the screen while the hunter walks, talks and fights, drawn on a small canvas of whole pixels and enlarged
## without smoothing, so that it is made of the same squares as the town: wood, iron, tallow and blood, and the Gothic
## letters cut to the grid. The printed pages (title, map, journal, story cards) stay with PrintPage.
class_name PixelHud
extends Control

const INK := Color("0c080c")
const LINEN := Color("e6dcc2")
const DIM := Color("a89878")
const RED := Color("b3383a")
const BOARD := Color("1d161a")
const WOOD := [Color("35231d"), Color("54382a"), Color("7a5438")]
const IRON := [Color("2c2d35"), Color("51585f"), Color("8d9997")]
const BLOOD := [Color("d0565199"), Color("b3383a"), Color("8a2528"), Color("5e171b")]
const TEXT := 14          # size of the letters, in small pixels
const PICTURES := {       # one letter = one pixel
	"coin": ["...kkkkk...", "..kyyyyyk..", ".kyYYYyyok.", "kyYyyoyyyok", "kyYyooyyyok", "kyyyyoyyyok", "kyyyyoyyook", "kyyyooooook", ".kyyyyyook.", "..koooook..", "...kkkkk..."],
	"flask": ["..kkkkk..", "..kwwbk..", "...kwk...", "...kgk...", "..kGggk..", ".kGgggdk.", "kGrrrrrdk", "kRRrrrrdk", "kRrrrrrdk", "krrrrrddk", ".krrrddk.", "..kkkkk.."],
	"salt": ["..kk.kk..", ".kttktbk.", "..kbbbk..", "..kwwwk..", ".kttttbk.", "kttttttbk", "kttttttbk", "ktttttbbk", "ktttttbbk", ".kbbbbbk.", "..kkkkk.."],
	"mark": ["...k...", "..kRk..", ".kRrrk.", "kRrrrdk", ".krrdk.", "..kdk..", "...k..."],
}
const DYE := {"k": Color("0c080c"), "y": Color("c79a3c"), "Y": Color("ecd07c"), "o": Color("8a6225"), "w": Color("a08a62"), "g": Color("8fa39c"),
	"G": Color("d4dfd4"), "r": Color("a5333a"), "R": Color("dc6a62"), "d": Color("6d1d26"), "t": Color("cdbf9d"), "b": Color("94845f")}

var hud                    # GameHud: toasts, banner and helpers live there
var u := 2                 # screen pixels to one of ours
var text: FontFile
var name_font: FontFile
var _icons := {}
var _faces := {}
var _hp := 1.0             # the pale part of the bar that lags behind a blow

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	text = _cut(PrintPage.text_font); name_font = _cut(PrintPage.textura)
	for n in PICTURES:
		var rows: Array = PICTURES[n]
		var img := Image.create((rows[0] as String).length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in (rows[y] as String).length():
				if DYE.has(rows[y][x]): img.set_pixel(x, y, DYE[rows[y][x]])
		_icons[n] = ImageTexture.create_from_image(img)

static func _cut(f: FontFile) -> FontFile:   # the same letters, every pixel either ink or not
	var c := f.duplicate() as FontFile
	c.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	c.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	c.generate_mipmaps = false
	c.fallbacks = [ThemeDB.fallback_font]
	return c

# ------------------------------------------------------------------ the stuff it is made of

func wide(s: String, sz := TEXT, f: FontFile = null) -> float:
	return (f if f else text).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

## Letters with a line of ink round them, so they stand on any ground. y is the line they stand on.
func say(at: Vector2, s: String, c := LINEN, sz := TEXT, f: FontFile = null, a := 1.0) -> void:
	var g := f if f else text
	at = at.floor()
	for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 1), Vector2(0, 2)]:
		draw_string(g, at + d, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(INK, a))
	draw_string(g, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(c, a))

func px(x: float, y: float, w: float, h: float, c: Color) -> void: draw_rect(Rect2(floorf(x), floorf(y), floorf(w), floorf(h)), c)

func icon(n: String, x: float, y: float, a := 1.0) -> void: draw_texture(_icons[n], Vector2(floorf(x), floorf(y)), Color(1, 1, 1, a))

## A board: ink outside, a wooden edge lit from above, iron on the corners.
func board(r: Rect2, iron := true, a := 1.0) -> void:
	var x := floorf(r.position.x); var y := floorf(r.position.y); var w := floorf(r.size.x); var h := floorf(r.size.y)
	px(x + 1, y, w - 2, h, Color(INK, a)); px(x, y + 1, w, h - 2, Color(INK, a))
	px(x + 1, y + 1, w - 2, h - 2, Color(WOOD[1], a)); px(x + 1, y + 1, w - 2, 1, Color(WOOD[2], a)); px(x + 1, y + h - 2, w - 2, 1, Color(WOOD[0], a))
	px(x + 3, y + 3, w - 6, h - 6, Color(INK, a)); px(x + 4, y + 4, w - 8, h - 8, Color(BOARD, a * 0.97))
	if not iron: return
	for cx in [x, x + w - 7]:
		for cy in [y, y + h - 7]:
			px(cx, cy, 7, 7, INK); px(cx + 1, cy + 1, 5, 5, IRON[1]); px(cx + 1, cy + 1, 5, 1, IRON[2]); px(cx + 1, cy + 5, 5, 1, IRON[0])
			px(cx + 3, cy + 3, 1, 1, INK)

## A small tag: ink, no frame.
func tag(r: Rect2) -> void:
	px(r.position.x + 1, r.position.y, r.size.x - 2, r.size.y, INK); px(r.position.x, r.position.y + 1, r.size.x, r.size.y - 2, INK)
	px(r.position.x + 1, r.position.y + 1, r.size.x - 2, r.size.y - 2, BOARD); px(r.position.x + 1, r.position.y + 1, r.size.x - 2, 1, WOOD[0])

## A vessel of blood between two iron caps.
func vessel(x: float, y: float, w: float, h: float, share: float, was := 0.0) -> void:
	x = floorf(x); y = floorf(y); w = floorf(w)
	px(x, y, w, h, INK); px(x + 3, y + 1, w - 6, h - 2, Color("2b1417")); px(x + 3, y + 1, w - 6, 1, Color("190b0e"))
	var n := floorf((w - 6) * clampf(share, 0.0, 1.0)); var l := floorf((w - 6) * clampf(was, 0.0, 1.0))
	if l > n: px(x + 3 + n, y + 1, l - n, h - 2, Color("d9c39a"))
	if share > 0.0: n = maxf(n, 1.0)
	px(x + 3, y + 1, n, h - 2, BLOOD[1]); px(x + 3, y + 1, n, 1, Color("d96a60")); px(x + 3, y + h - 3, n, 2, BLOOD[2])
	for q in [0.25, 0.5, 0.75]: px(x + 3 + floorf((w - 6) * q), y + h - 3, 1, 2, INK)
	for cx in [x - 1, x + w - 4]:
		px(cx, y - 1, 5, h + 2, INK); px(cx + 1, y, 3, h, IRON[1]); px(cx + 1, y, 3, 1, IRON[2]); px(cx + 1, y + h - 1, 3, 1, IRON[0])

# ------------------------------------------------------------------ the screen

func _process(dt: float) -> void:
	if is_instance_valid(G.player): _hp = maxf(G.player.hp / G.player.max_hp, _hp - dt * 0.35)
	queue_redraw()

func _draw() -> void:
	if not is_instance_valid(G.player) or G.state in [G.State.TITLE, G.State.STORY, G.State.ENDING]: return
	for p in hud.pages:
		if p.covers(): return
	var W := size.x; var H := size.y; var p: Player = G.player
	vessel(10, 9, 112, 9, p.hp / p.max_hp, _hp)
	var x := 9.0
	for it in [["coin", p.coins, true], ["flask", p.potions, true], ["salt", p.salt, p.salt_unlocked]]:
		if not it[2]: continue
		var urgent: bool = it[0] == "flask" and thirsty(p)   # badly hurt with a tincture left: the flask hops and shows its key
		icon(it[0], x, 23 - (1 if urgent and fmod(Time.get_ticks_msec() / 1000.0, 0.7) < 0.35 else 0)); say(Vector2(x + 13, 33), str(it[1])); x += 24 + wide(str(it[1]))
		if urgent: x += _key("Q", x - 6, 22) + 4; say(Vector2(x - 4, 33), "heal", Color("d96a60")); x += wide("heal") + 8
	if p.haste_t > 0.0: say(Vector2(x, 33), "swift", DIM)
	var y := 51.0
	var extra: Array = []   # [share, words]
	if G.current in ["forest", "hills", "vineyard"]: extra = [G.dusk, "dusk" if G.dusk < 0.85 else ("night falls" if G.dusk < 1.0 else "midnight")]
	elif G.current == "hollow": extra = [p.madness / (p.max_hp * 2.0), "madness"]
	elif G.current == "church": extra = [p.vamp_t / 18.0, "tinctures burn"] if p.vamp_t > 0.0 else [p.blood / 5.0, "blood"]
	if not extra.is_empty():
		px(10, y - 6, 62, 5, INK); px(11, y - 5, 60, 3, Color("2a2530")); px(11, y - 5, 60.0 * clampf(extra[0], 0.0, 1.0), 3, Color("9a86b0"))
		say(Vector2(78, y), extra[1], DIM); y += 15
	var ql: String = hud._short_objective(Quests.objective())
	if ql != "": icon("mark", 10, y - 8); say(Vector2(22, y), ql)
	if hud.show_pointer and G.state == G.State.PLAY:
		var tg := Quests.target()
		if not tg.is_empty(): _pointer(p, tg[0])
	var ty := 18.0
	for t in hud.toasts:
		var a := minf(1.0, t[1]); var w := wide(t[0])
		icon("mark", W - w - 23, ty - 8, a); say(Vector2(W - w - 11, ty), t[0], LINEN, TEXT, null, a); ty += 17
	if hud.banner_t > 0.0:
		var a := minf(1.0, hud.banner_t) * minf(1.0, (3.6 - hud.banner_t) * 3.0)
		var w := wide(hud.banner_text, 34, name_font)
		say(Vector2((W - w) / 2, 88), hud.banner_text, LINEN, 34, name_font, a)
		px((W - w) / 2, 96, w, 3, Color(INK, a)); px((W - w) / 2 + 1, 97, w - 2, 1, Color(RED, a))
		say(Vector2((W - wide(hud.banner_sub)) / 2, 113), hud.banner_sub, Color("d9a99a"), TEXT, null, a)
	var bs = G.boss
	if bs != null and is_instance_valid(bs) and bs.max_hp > 0.0:
		var title: String = bs.hud_name()
		if title == title.to_upper(): title = title.capitalize()
		say(Vector2((W - wide(title, 20, name_font)) / 2, 20), title, LINEN, 20, name_font)
		vessel(W / 2 - 120, 28, 240, 9, bs.hp / bs.max_hp)
		say(Vector2((W - wide(bs.hud_hint())) / 2, 52), bs.hud_hint(), Color("d9a99a"))
	if G.state == G.State.PLAY:
		var near := Interact.nearest(p.pos)
		if near and not (near is Prop and near.id == "azorel"): _prompt(near)   # he is always at your heel: E still works, no tag
		if hud.play_time < 14.0: _keys(H, clampf(14.0 - hud.play_time, 0.0, 1.0))
	if G.state == G.State.DIALOGUE and G.dlg_idx < G.dlg_lines.size(): _talk(W, H)
	if G.state == G.State.DEAD:
		var s := "You have fallen"
		say(Vector2((W - wide(s, 40, name_font)) / 2, H / 2), s, Color("d96a60"), 40, name_font)
		var e: String = "get up in " + G.home_name(); var w := wide(e) + 17
		_key("E", (W - w) / 2, H / 2 + 14); say(Vector2((W - w) / 2 + 17, H / 2 + 25), e)

func thirsty(p: Player) -> bool: return p.potions > 0 and p.hp > 0.0 and p.hp <= p.max_hp * 0.4 and p.vamp_t <= 0.0

func _key(k: String, x: float, y: float) -> float:   # a letter on a worn bone cap; returns its width
	var w := maxf(13.0, wide(k) + 7); x = floorf(x); y = floorf(y)
	px(x + 1, y, w - 2, 15, INK); px(x, y + 1, w, 13, INK); px(x + 1, y + 1, w - 2, 11, Color("cfc09c")); px(x + 1, y + 1, w - 2, 1, Color("efe6cc")); px(x + 1, y + 11, w - 2, 2, Color("8f7c58"))
	draw_string(text, Vector2(x + floorf((w - wide(k)) / 2), y + 11), k, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT, INK)
	return w

func _keys(H: float, a: float) -> void:
	if a < 1.0: draw_set_transform(Vector2(0, roundf((1.0 - a) * 30.0)))
	var x := 10.0
	for it in [["WASD", "walk"], ["click", "strike"], ["Space", "dodge"], ["Q", "heal"], ["M", "map"], ["Esc", "save, menu"]]:
		x += _key(it[0], x, H - 24) + 4; say(Vector2(x, H - 13), it[1], DIM); x += wide(it[1]) + 11
	draw_set_transform(Vector2.ZERO)

func _at(world: Vector3) -> Vector2: return Fx.cam.unproject_position(world) / u if Fx.cam != null and not Fx.cam.is_position_behind(world) else size / 2

## A red arrowhead beside the hunter, turned toward where the job sends him.
func _pointer(p: Player, at: Vector2) -> void:
	if (at - p.pos).length() * Fx.S < 2.5 or Fx.cam == null: return
	var dir: Vector2 = (hud._road_aim(p.pos, at) - p.pos).normalized()
	dir = Vector2.from_angle(snappedf(dir.angle(), TAU / 32.0))
	var o := (_at(Fx.to3(p.pos, 0.7)) + dir * 44.0).floor(); var side := dir.orthogonal()
	for y in range(-9, 10):   # filled pixel by pixel: no slanted edge is ever half a pixel
		for x in range(-9, 10):
			var q := Vector2(x, y); var f := q.dot(dir); var s := absf(q.dot(side))
			var inside := func(g: float) -> bool: return f < 6.5 + g and f > -5.0 - g + s * -0.0 and s < (6.5 + g - f) * 0.48 and not (f < -2.0 - g and s < (-2.0 - g - f) * 1.3)
			if inside.call(0.0): px(o.x + x, o.y + y, 1, 1, Color("d96a60") if q.dot(side) < 0.0 else RED)
			elif inside.call(1.7): px(o.x + x, o.y + y, 1, 1, INK)

func _prompt(near: Node) -> void:
	var s: String = near.prompt_text()
	if s == "": return
	var key := s.begins_with("E  ")
	if key: s = s.substr(1).strip_edges()
	var at := _at(Fx.to3(near.pos, 1.75 if near is Prop and near.kind == "npc" else 1.2))
	var w := wide(s) + (28.0 if key else 12.0)
	var head := _at(Fx.to3(G.player.pos, 2.3))   # never across the hunter's face
	if absf(head.x - at.x) < w / 2 + 10 and at.y > head.y and at.y - 20 < _at(Fx.to3(G.player.pos)).y: at.y = head.y
	var r := Rect2(floorf(clampf(at.x - w / 2, 4, size.x - w - 4)), floorf(clampf(at.y - 20, 64, size.y - 32)), w, 19)
	tag(r)
	var x := r.position.x + 6
	if key: x = r.position.x + 3 + _key("E", r.position.x + 2, r.position.y + 2) + 4
	draw_string(text, Vector2(x, r.position.y + 13), s, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT, LINEN)

## The face of whoever speaks, cut from his own figure.
func _face(fig: PixelFigure) -> Texture2D:
	if fig == null: return null
	if _faces.has(fig.fig_name): return _faces[fig.fig_name]
	var still: Texture2D = fig._stills.get("south")
	var out: Texture2D = null
	if still != null:
		var img := still.get_image()
		if img.is_compressed(): img.decompress()
		var r := img.get_used_rect()
		var top := Rect2i(r.position.x, r.position.y, r.size.x, mini(18, r.size.y)); var sx := 0.0; var n := 0
		for y in range(top.position.y, top.end.y):
			for x in range(top.position.x, top.end.x):
				if img.get_pixel(x, y).a > 0.5: sx += x; n += 1
		var cx := int(sx / maxi(n, 1))
		var dog := fig.fig_name.begins_with("dog_") or fig.fig_name == "npc_azorel"   # seen from the front his tail stands above his head
		var cut := Image.create(32, 32, false, img.get_format())
		cut.blit_rect(img, Rect2i(cx - 16, r.position.y - 3 + (roundi(r.size.y * 0.3) if dog else 0), 32, 32), Vector2i.ZERO)
		out = ImageTexture.create_from_image(cut)
	_faces[fig.fig_name] = out
	return out

func _speaker(who: String) -> PixelFigure:
	for n in get_tree().get_nodes_in_group("interact"):
		if n is Prop and n.kind == "npc" and n.fig != null and hud._name_of(n.display) == hud._name_of(who): return n.fig
	return null

## A line that starts with "> " is the hunter speaking; a line in brackets is what happens.
func _talk(W: float, H: float) -> void:
	var line: String = G.dlg_lines[G.dlg_idx]
	var mine := line.begins_with("> ")
	if mine: line = line.substr(2)
	var act := line.begins_with("(") and line.ends_with(")") and line.count("(") == 1
	if act: line = line.substr(1, line.length() - 2)
	var w := minf(W - 24, 470.0); var x := floorf((W - w) / 2)
	var fig: PixelFigure = G.player.fig if mine else _speaker(G.dlg_speaker)
	var face := _face(fig)
	var tx := x + (90.0 if face else 16.0); var tw := x + w - 14 - tx
	var th := text.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, tw, TEXT).y
	var h := maxf(84.0, th + 40.0); var y := H - h - 10
	board(Rect2(x, y, w, h))
	if face:
		px(x + 11, y + 9, 68, 66, INK); px(x + 12, y + 10, 66, 64, Color("4a3d38")); px(x + 12, y + 10, 66, 20, Color("3d3230"))
		draw_texture_rect_region(face, Rect2(x + 13, y + 10, 64, 64), Rect2(0, 0, 32, 32))
	say(Vector2(tx, y + 24), "The hunter" if mine else hud._name_of(G.dlg_speaker), Color("d9a99a") if mine else Color("e0a24a"), 20, name_font)
	draw_multiline_string(text, Vector2(tx, y + 43), line, HORIZONTAL_ALIGNMENT_LEFT, tw, TEXT, -1, DIM if act else LINEN)
	if not G.choosing_now():
		if fmod(hud.t, 1.0) < 0.6: icon("mark", x + w - 17, y + h - 16)
		return
	var n: int = G.dlg_choices.size(); var ch := n * 17.0 + 14.0; var cy := y - ch - 3
	board(Rect2(x, cy, w, ch), false)
	hud._choice_rects.clear()
	for i in n:
		var ry := cy + 7 + i * 17
		if i == G.dlg_sel: px(x + 5, ry, w - 10, 17, Color("3a2a28")); icon("mark", x + 11, ry + 5)
		draw_string(text, Vector2(x + 24, ry + 12), G.dlg_choices[i], HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT, LINEN if i == G.dlg_sel else DIM)
		hud._choice_rects.append(Rect2(Vector2(x + 5, ry) * u, Vector2(w - 10, 17) * u))
