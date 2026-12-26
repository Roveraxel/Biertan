## The inside of a Saxon village church. One generator (tools/blender/town/halls.py), five churches, each after the real one
## it stands for: subclasses call hall() and add people, things to read and what happens there. Places are metres of the
## model, the middle of the nave in the origin, y to the north; m() turns them into map units.
class_name ChurchHall
extends PaintedLevel

const K := 1.025
static var back_at := Vector2.ZERO   # where the church door stood outside
var ext := ""                        # the village this church belongs to
var _dy := 0.0                       # how far the model was moved south in its picture

func m(x: float, y: float) -> Vector2: return pp(PW / 2.0 + x * 39.6, PH / 2.0 - (y + _dy) * 19.8)

## Lays the picture of a hall, w x h px; `south` is the y of the front wall with the door in it.
func hall(who: String, w: float, h: float, dy: float, south: float) -> void:
	var dir := "res://sprites/Scenes/halls/%s/" % who
	crisp = true
	cam_size = 740.0 * Fx.S
	occ_dir = dir
	_dy = dy
	paint_setup(dir + "picture.png", dir + "walk.png", w, h, K)
	spawn = m(0, south + 1.3)
	var a := m(-1.2, south - 0.35); var b := m(1.2, south - 1.0)
	add_trigger(Rect2(a, b - a), _leave)

func _leave() -> void:
	Loader.goto_level(ext, back_at if back_at != Vector2.ZERO else null)

func lore(id: String, name: String, at: Vector2, lines: Array) -> void:
	add_prop("task", id, name, at, "E   Look at the " + name.to_lower())
	_lore[id] = [name, lines]

var _lore := {}
func use(p: Prop) -> void:
	if _lore.has(p.id): G.start_dialogue(_lore[p.id][0], _lore[p.id][1])

func line() -> String: return "Quiet. Somebody still sweeps here on Saturdays."
