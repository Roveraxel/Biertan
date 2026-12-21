## Collision for painted maps. A walk mask is square cells, so its edge is a staircase: boxes on the cells catch the
## hunter on every step when he walks along a slanted wall. Here the edge is traced, run through the middles of the cell
## sides (a staircase becomes a slope), thinned, and laid with narrow turned boxes standing on the wall side.
class_name MaskWalls

const THIN := 0.55    # cells a thinned line may stray from the traced one
const DEPTH := 10.0   # map units the boxes reach into the wall

## open: 1 = floor, w*h cells; cell: size of one in map units. Edges of the picture count as wall.
static func lay(L: Level, open: PackedByteArray, w: int, h: int, cell: Vector2) -> int:
	var next: Dictionary = {}   # corner -> [corner, ...], floor always on the right hand going along (y down)
	for y in h:
		for x in w:
			if open[y * w + x] == 0: continue
			if y == 0 or open[(y - 1) * w + x] == 0: _add(next, Vector2i(x, y), Vector2i(x + 1, y))
			if x == w - 1 or open[y * w + x + 1] == 0: _add(next, Vector2i(x + 1, y), Vector2i(x + 1, y + 1))
			if y == h - 1 or open[(y + 1) * w + x] == 0: _add(next, Vector2i(x + 1, y + 1), Vector2i(x, y + 1))
			if x == 0 or open[y * w + x - 1] == 0: _add(next, Vector2i(x, y + 1), Vector2i(x, y))
	var n := 0
	for start in next.keys():
		while not next[start].is_empty():
			var ring := PackedVector2Array()
			var at: Vector2i = start
			while next.has(at) and not next[at].is_empty():
				var to: Vector2i = next[at].pop_back()
				ring.append((Vector2(at) + Vector2(to)) / 2.0)
				at = to
				if at == start: break
			if ring.size() < 3: continue
			var half := ring.size() / 2
			var line := _thin(ring.slice(0, half + 1))
			var tail := ring.slice(half); tail.append(ring[0])
			line.append_array(_thin(tail).slice(1))
			for i in line.size() - 1:
				var a := line[i] * cell; var b := line[i + 1] * cell
				var d := b - a
				if d.length() < 0.5: continue
				var out := Vector2(d.y, -d.x).normalized()   # away from the floor
				L.solid_box((a + b) / 2.0 + out * DEPTH / 2.0, Vector2(d.length(), DEPTH), rad_to_deg(-d.angle()))
				n += 1
	return n

static func _add(next: Dictionary, a: Vector2i, b: Vector2i) -> void:
	if not next.has(a): next[a] = []
	next[a].append(b)

static func _thin(p: PackedVector2Array) -> PackedVector2Array:
	if p.size() < 3: return p
	var a := p[0]; var b := p[p.size() - 1]
	var far := 0.0; var at := 0
	for i in range(1, p.size() - 1):
		var d := p[i].distance_to(Geometry2D.get_closest_point_to_segment(p[i], a, b))
		if d > far: far = d; at = i
	if far <= THIN: return PackedVector2Array([a, b])
	var l := _thin(p.slice(0, at + 1))
	l.append_array(_thin(p.slice(at)).slice(1))
	return l
