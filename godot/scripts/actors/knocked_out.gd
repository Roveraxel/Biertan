## What shows that somebody is out cold: sparrows round his head, stars, or a bump that comes up. One of the
## three, by chance. Modelled in Blender (tools/blender/town/knock.py.txt). It hangs on the body and goes away with it.
class_name KnockedOut
extends Node3D

enum Sign { SPARROWS, STARS, BUMP }

const TURN := {Sign.SPARROWS: 3.4, Sign.STARS: 2.6}   # radians in a second
const ROUND := 0.36                                   # how wide they fly
const PX := 0.0125
const BUMPS := 5

var sign := Sign.SPARROWS
var _t := 0.0
static var _last := 0
var _ring: Array[Sprite3D] = []
var _bump: Sprite3D

## `body` is the figure that lies on its back: its head is to the left.
static func over(body: Node3D, on: Node3D) -> KnockedOut:
	var k := KnockedOut.new()
	k.sign = (_last + 1 + randi() % 2) % Sign.size() as Sign   # never the same one twice running
	_last = k.sign
	k._t = randf() * TAU
	var tall: float = body.height
	k.position = Vector3(-tall * 0.82, 0.0, 0.0)
	on.add_child(k)
	return k

func _ready() -> void:
	match sign:
		Sign.BUMP:
			_bump = _picture("knock_bump", BUMPS, 1)
			_bump.offset.y = _bump.texture.get_height() / 2.0   # it grows from its foot
			_bump.position = Vector3(-0.08, 0.1, 0.02)
			_t = 0.0
		Sign.SPARROWS:
			for i in 3: _ring.append(_picture("sparrow", 8, 3))
		Sign.STARS:
			for i in 3: _ring.append(_picture("knock_star", 8, 1))

func _picture(named: String, across: int, down: int) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load("res://sprites/FX/%s.png" % named)
	s.hframes = across; s.vframes = down
	s.pixel_size = PX
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	s.rotation.x = -deg_to_rad(Fx.PITCH)
	s.add_to_group("ybill")
	add_child(s)
	return s

func _process(dt: float) -> void:
	_t += dt
	if sign == Sign.BUMP:   # up with a jump, then it throbs
		_bump.frame = mini(int(_t / 0.09), 2) if _t < 0.4 else (3 if fmod(_t, 0.7) < 0.35 else 4)
		return
	for i in _ring.size():
		var a := _t * float(TURN[sign]) + TAU * i / _ring.size()
		var s := _ring[i]
		s.position = Vector3(cos(a) * ROUND, 0.5 + 0.04 * sin(_t * 5.0 + i * 2.0), sin(a) * ROUND * 0.7)
		if sign == Sign.SPARROWS:   # beak first: the sheet has eight headings and three wing beats
			var heading := posmod(roundi(atan2(-cos(a), -sin(a)) / (TAU / 8.0)), 8)
			s.frame_coords = Vector2i(heading, [0, 1, 2, 1][(int(_t * 14.0) + i) % 4])
		else:
			s.frame = (int(_t * 9.0) + i * 3) % 8
