## The inside of a Saxon fortified church other than Biertan's. One shell, four churches: each subclass picks its own plan,
## altar, pews, piers and light from the real village church it stands for. Nothing here fights; the hunter looks around.
class_name ChurchHall
extends Level

const SPAWN_AT := Vector2(1200, 1440)
static var back_at := Vector2.ZERO   # where the church door stood outside
var ext := ""                        # the village this church belongs to

func _glb(name: String, p: Vector2, sc: float = 1.0, up: float = 0.0, yaw: float = 0.0) -> void:
	var ps := load("res://models/interior/%s.glb" % name) as PackedScene
	if ps == null: return
	var n := ps.instantiate() as Node3D
	n.position = Fx.to3(p, up)
	n.rotation.y = yaw
	n.scale = Vector3.ONE * sc
	add_child(n)

## Walls round a nave and an optional narrower chancel at its north end; the south wall leaves the door gap.
func shell(nave: Rect2, chancel := Rect2()) -> void:
	size = Vector2(2400, 1600)
	var top := nave.position.y
	if chancel.size != Vector2.ZERO:
		top = chancel.position.y
		add_block(Rect2(-200, chancel.position.y - 600, 2800, 600), "stone", 90.0)
		add_block(Rect2(-200, chancel.position.y, chancel.position.x + 200, nave.position.y - chancel.position.y), "stone", 90.0)
		add_block(Rect2(chancel.end.x, chancel.position.y, 2600 - chancel.end.x, nave.position.y - chancel.position.y), "stone", 90.0)
	else:
		add_block(Rect2(-200, nave.position.y - 600, 2800, 600), "stone", 90.0)
	add_block(Rect2(-200, nave.position.y, nave.position.x + 200, 1800 - nave.position.y), "stone", 90.0)
	add_block(Rect2(nave.end.x, nave.position.y, 2600 - nave.end.x, 1800 - nave.position.y), "stone", 90.0)
	add_block(Rect2(-200, nave.end.y, 1310, 60), "stone", 14.0)
	add_block(Rect2(1290, nave.end.y, 1310, 60), "stone", 14.0)
	add_trigger(Rect2(1100, nave.end.y - 20, 200, 20), _leave)

func _leave() -> void:
	Loader.goto_level(ext, back_at if back_at != Vector2.ZERO else null)

## Rows of benches: `cols` are the x centres, `rows` the y of each row.
func pews(kind: String, cols: Array, rows: Array) -> void:
	for cx in cols:
		for py in rows:
			add_block(Rect2(cx - 72, py, 144, 34), "hidden", 0.0)
			_glb(kind, Vector2(cx, py + 40))

func pier(kind: String, p: Vector2, r := 40.0) -> void:
	add_block(Rect2(p.x - r, p.y - r, r * 2, r * 2), "hidden", 0.0)
	_glb(kind, p)

func altar(kind: String, p: Vector2, sc: float, w: float) -> void:
	_glb(kind, p, sc)
	add_block(Rect2(p.x - w / 2.0, p.y - 90.0, w, 150.0), "hidden", 0.0)

func lore(id: String, name: String, at: Vector2, lines: Array) -> void:
	add_prop("task", id, name, at, "E   Look at the " + name.to_lower())
	_lore[id] = [name, lines]

var _lore := {}
func use(p: Prop) -> void:
	if _lore.has(p.id): G.start_dialogue(_lore[p.id][0], _lore[p.id][1])

func line() -> String: return "Quiet. Somebody still sweeps here on Saturdays."
