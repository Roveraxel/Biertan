## A village built house by house in Blender (tools/blender/town/<id>.py, kit in vkit.py): one crisp picture in four
## tiles, its walk mask and its cut-outs, all in sprites/Scenes/<id>/. Places are written on the plan, half the size of
## the picture; at() turns them into map units.
class_name ModelledVillage
extends PaintedLevel

const K := 1.025    # map units per picture pixel: one pixel of the picture is one pixel of a figure
const PLAN := 2.0

var arrive_flag := ""   # set: the quest's arrive() scene plays once, when the picture has faded in
var _arrive_t := 0.0

## Lays the picture w x h px of sprites/Scenes/<name>.
func lay(name: String, w := 5152.0, h := 2898.0) -> void:
	var dir := "res://sprites/Scenes/%s/" % name
	crisp = true
	paint_setup("", dir + "walk.png", w, h, K)
	for t in [["tl", 0, 0], ["tr", 1, 0], ["bl", 0, 1], ["br", 1, 1]]:
		tiles.append([dir + "tiles/%s_%s.png" % [name, t[0]], Rect2(t[1] * PW / 2.0, t[2] * PH / 2.0, PW / 2.0, PH / 2.0)])
	occ_dir = dir + "occ/"

## A point of the plan, as map units.
func at(x: float, y: float) -> Vector2: return pp(x * PLAN, y * PLAN)
## The same, before the level is built (for doors other levels send the hunter back to).
static func plan_spot(x: float, y: float) -> Vector2: return PaintedLevel.spot(x * PLAN, y * PLAN, K)
## A rectangle of the plan, as map units.
func area(x0: float, y0: float, x1: float, y1: float) -> Rect2: return Rect2(at(x0, y0), at(x1 - x0, y1 - y0))

## Windows that glow after dark, chimneys that smoke: plan points.
func lit(points: Array, r := 60.0) -> void:
	for p in points: glows.append([p * PLAN, r])
func smoking(points: Array) -> void:
	for i in points.size(): smokes.append([points[i] * PLAN, 0.7 + 0.1 * (i % 4)])

func _process(dt: float) -> void:
	super(dt)
	if arrive_flag == "" or G.side_has(arrive_flag) or G.state != G.State.PLAY or G.transitioning:
		_arrive_t = 0.0
		return
	_arrive_t += dt
	if _arrive_t > 0.8: quest.arrive()
