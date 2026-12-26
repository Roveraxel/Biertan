## Builds the 3D world from what a level recorded: ground, roads, coloured patches, houses (Saxon and Romanian),
## churches, towers, ring walls with their gates, trees, and the dark forest beyond the map's edge.
## Geometry is written in the old build's space (x east, y up, z north); MeshBuilder mirrors it on the way out.
class_name WorldBuilder
extends RefCounted

const S := Fx.S
const HK := Fx.HK
const DARK := Color(0.03, 0.025, 0.02)

static var L: Level
static var root: Node3D
static var wall_ends: Array[Dictionary] = []
static var village_heart := Vector2.ZERO
static var romanian_from := INF
static var _feet: Array[Rect2] = []   # ground already covered by a house picture this build
static var _static := {}   # plain masonry (stones, rocks, low walls) merged by patch of ground

## A map point in the old build's 3D space.
static func u(p: Vector2, h := 0.0) -> Vector3:
	return Vector3(p.x * S, h, -p.y * S)

static func _yaw(deg: float) -> Basis:
	return MeshBuilder._yaw(deg)

static var _rebuilding := false

## Draw the world again after the layout editor changed something: the same build without the sky and lights.
static func rebuild(level: Level) -> void:
	var old := level.get_node_or_null("World")
	if old: old.free()
	for n in level.get_meta("wb_nodes", []):
		if is_instance_valid(n): n.free()
	for c in level.get_children():
		if c.has_meta("lk_block") and is_instance_valid(c): c.free()
	level.cutaways.clear()
	_rebuilding = true
	build(level)
	_rebuilding = false

static func build(level: Level) -> void:
	L = level
	_feet.clear()
	root = Node3D.new()
	root.name = "World"
	L.add_child(root)
	wall_ends.clear()
	if not _rebuilding: Atmosphere.build(L, L.id)
	var l_start := L.get_child_count()
	_ground()
	_roads()
	_decals()
	_prep_houses()
	_static.clear()
	for i in L.blocks.size():   # each block's own nodes are tagged, for LayoutScene.bake
		var n0 := root.get_child_count(); var l0 := L.get_child_count()
		_block(L.blocks[i])
		var lkb: String = L.blocks[i].get("lk", "")
		for k in range(n0, root.get_child_count()): root.get_child(k).set_meta("lk_block", i); root.get_child(k).set_meta("lk_b", lkb)
		for k in range(l0, L.get_child_count()): L.get_child(k).set_meta("lk_block", i); L.get_child(k).set_meta("lk_b", lkb)
	for k in _static: _static[k].commit(root, "Stones")
	for c in L.curtains: _curtain(c)
	_gates()
	for cw in L.covered: _covered_way(cw)
	_trees()
	_meadow()
	_cave_dressing()
	_wilds()
	var made := []
	for k in range(l_start, L.get_child_count()):
		if not L.get_child(k).has_meta("lk_block"): made.append(L.get_child(k))
	L.set_meta("wb_nodes", made)

static func _cut(node: MeshInstance3D) -> void:
	if node == null: return
	var bb := node.get_aabb()
	L.cutaways.append({"node": node, "centre": bb.get_center(), "half_w": bb.size.x / 2.0, "half_d": bb.size.z / 2.0, "faded": false})

# ------------------------------------------------------------------ light

## Scale the moon and the ambient light by the level's own brightness (caves are dark, villages bright).
static func apply_darkness(level: Level) -> void:
	var main := level.get_tree().current_scene
	# The level's ambient colour sets the hour. Its brightness runs from deep night through the overcast dusk the
	# villages were tuned at (k about 1.4, unchanged) up to plain day; its hue leans the light (a red eclipse, a storm).
	var a := level.ambient()
	var lum := a.r * 0.3 + a.g * 0.59 + a.b * 0.11
	var night := clampf((0.4 - lum) / 0.26, 0.0, 1.0)
	var day := clampf((lum - 0.58) / 0.22, 0.0, 1.0)
	var k := clampf(lum / 0.4, 1.0, 1.45)
	if lum < 0.4: k = lerpf(0.46, 1.0, pow(lum / 0.4, 1.2))
	k += day * 0.5
	var tint := Color.WHITE.lerp(Color(a.r, a.g, a.b) / maxf(lum, 0.06), 0.5)
	tint = Color(minf(tint.r, 1.6), minf(tint.g, 1.6), minf(tint.b, 1.6))
	Fx.ambient_k = k
	Fx.ambient_tint = tint
	var moon_col := Color(0.55, 0.62, 0.9); var moon_e := 1.7 * k; var shadow := 0.75
	var sky := Color(0.42, 0.44, 0.58) * k; var eq := Color(0.3, 0.29, 0.34) * k; var gnd := Color(0.16, 0.14, 0.12) * k
	var fog_d := 0.012; var fog_c := Color(0.05, 0.06, 0.09)
	if Mats.px():
		# a raw, overcast autumn dusk: cold grey light, the village sunk in damp haze
		moon_col = Color(0.66, 0.7, 0.78); moon_e = 1.9 * k; shadow = 0.45
		sky = Color(0.5, 0.53, 0.6) * k; eq = Color(0.36, 0.37, 0.4) * k; gnd = Color(0.13, 0.13, 0.12) * k
		fog_d = 0.026; fog_c = Color(0.16, 0.18, 0.2)
		if G.RECAP_AFTER.has(level.id) and G.side_has(G.RECAP_AFTER[level.id]):
			# freed village: lift the damp grey haze into warm golden autumn light
			k *= 1.15
			moon_col = moon_col.lerp(Color(1.0, 0.88, 0.68), 0.55)
			moon_e *= 1.15
			fog_d *= 0.65
			fog_c = fog_c.lerp(Color(0.32, 0.28, 0.24), 0.4)
			sky = sky.lerp(Color(0.68, 0.60, 0.48) * k, 0.35)
	# night: a thin blue moon and black haze. Day: a low warm sun, long soft shadows, the haze burnt off.
	moon_col = moon_col.lerp(Color(0.42, 0.52, 0.95), night * 0.7).lerp(Color(1.0, 0.9, 0.72), day)
	moon_e *= 1.0 + day * 0.35 + night * 0.75   # a clear moon: dark, but shapes still read
	shadow = lerpf(shadow, 0.6, day)
	fog_c = fog_c.lerp(Color(0.035, 0.045, 0.08), night).lerp(Color(0.5, 0.52, 0.5), day * 0.6)
	fog_d *= 1.0 - day * 0.55
	sky = sky.lerp(Color(0.62, 0.66, 0.72) * k, day * 0.6)
	if (level.id == "sighisoara" and day > 0.9) or level.get("painted") == true:
		# the town on a sunny afternoon (Alex's reference, 2026-12-18): warm sun, bright warm fill, almost no haze
		moon_col = Color(1.0, 0.9, 0.74); moon_e = 2.6 * k; shadow = 0.55
		sky = Color(0.78, 0.74, 0.66) * k; eq = Color(0.66, 0.6, 0.52) * k; gnd = Color(0.3, 0.27, 0.22) * k
		fog_d = 0.006; fog_c = Color(0.62, 0.56, 0.46)
	sky *= tint; eq *= tint
	if level.id == "sacristy":
		# inside the hall church: candlelight and stone, no moon
		moon_col = Color(0.8, 0.66, 0.52); moon_e = 0.8 * k; shadow = 0.6
		sky = Color(0.26, 0.24, 0.23) * k; eq = Color(0.2, 0.19, 0.18) * k   # window light through the tall lancets
		fog_c = Color(0.06, 0.05, 0.04)
	if level.id.ends_with("_church"):
		# a village church by day: window light and candles, no moon; balanced so white plaster/altars do not clip
		var mood: Array = {"viscri_church": [0.85, 0.42], "crit_church": [0.78, 0.38], "saschiz_church": [0.88, 0.42], "apold_church": [0.82, 0.42]}.get(level.id, [0.8, 0.36])
		moon_col = Color(1.0, 0.9, 0.76); moon_e = mood[0]; shadow = 0.55
		sky = Color(0.86, 0.82, 0.76) * mood[1]; eq = Color(0.76, 0.72, 0.66) * mood[1] * 0.82; gnd = Color(0.2, 0.18, 0.16)
		fog_d = 0.006; fog_c = Color(0.06, 0.05, 0.04)
	if level.id in Mats.BRICK_LEVELS or level.id in Mats.SALT_LEVELS:
		# cellars and caves: black but for pools of warm lamp and torch light, a little amber glow off the stone
		moon_col = Color(0.82, 0.76, 0.68); moon_e = 0.7; shadow = 0.6
		sky = Color(0.36, 0.33, 0.3); eq = Color(0.3, 0.27, 0.24); gnd = Color(0.11, 0.1, 0.09)
		fog_d = 0.035; fog_c = Color(0.025, 0.018, 0.014)
		if level.id in ["cellar", "cellar2", "cellar3"]:   # the smoke-cellar is lit enough to read: warm stone, amber glow
			moon_e = 1.5; sky = Color(0.68, 0.62, 0.55); eq = Color(0.57, 0.51, 0.44); gnd = Color(0.24, 0.2, 0.17); fog_d = 0.022   # brighter, still a cellar: Game_changes #3
		elif level.id == "tunnel":   # underground passage: moody, but walls and enemies still read
			moon_e = 1.05; sky = Color(0.46, 0.44, 0.44); eq = Color(0.38, 0.36, 0.36); gnd = Color(0.18, 0.17, 0.16); fog_d = 0.024
	main.set_light(moon_col, moon_e, shadow, sky, eq, gnd, fog_d, fog_c)

# ------------------------------------------------------------------ ground

static func _ground() -> void:
	# the ground runs well past the map's edges so the camera never looks into a void
	var m := Mats.ground_for(L.id, L)
	var x0 := -35.0; var x1 := L.size.x * S + 35.0; var z1 := 35.0; var z0 := -L.size.y * S - 35.0
	if L.id in Mats.BRICK_LEVELS or L.id in Mats.SALT_LEVELS:   # underground: nothing but black past the walls
		x0 = 0.0; z0 = -L.size.y * S; x1 = L.size.x * S; z1 = 0.0
	var step := 12.0
	var holder := Node3D.new()
	holder.name = "Ground"
	root.add_child(holder)
	var x := x0
	while x < x1:
		var z := z0
		while z < z1:
			var b := Batch.new()
			var xe := minf(x + step, x1); var ze := minf(z + step, z1)
			b.mb(m).quad(Vector3(x, 0, z), Vector3(x, 0, ze), Vector3(xe, 0, ze), Vector3(xe, 0, z))
			b.commit(holder, "G", false)
			z += step
		x += step
	if L.get("crisp") == true: return   # the picture is lit as drawn, nothing is laid over it
	if Mats.is_village(L.id) or L.id in ["stana", "forest", "critforest", "crisforest", "richisforest", "ieleridge", "uriasi", "hills", "vineyard", "walls", "biertanfort", "arena", "hollow"]:
		_macro_veil(Vector2(x1 - x0, z1 - z0), Vector3((x0 + x1) / 2.0, Fx.layer("veil"), (z0 + z1) / 2.0))

## A faint dark veil over the ground: shadowy hollows and paler stretches at a scale far larger than the
## texture's repeat, so its tiles don't line up into visible stripes.
static func _macro_veil(sz: Vector2, centre: Vector3) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.fractal_octaves = 4
	noise.frequency = 0.012
	var n := 256
	var img := noise.get_seamless_image(n, n)
	var veil := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := clampf((0.62 - img.get_pixel(x, y).r) * 1.6, 0.0, 1.0)
			veil.set_pixel(x, y, Color(0.02, 0.025, 0.02, d * 0.55))
	veil.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = ImageTexture.create_from_image(veil)
	mat.uv1_scale = Vector3(sz.x / 22.0, sz.y / 22.0, 1)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = sz
	mi.mesh = pm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.position = Vector3(centre.x, centre.y, -centre.z)

static func _roads() -> void:
	var lawns = L.get("lawns")
	if lawns is Array and not lawns.is_empty():   # tended grass between cobbled paths (Sighișoara's square)
		var lb := Batch.new()
		var lm: MeshBuilder = lb.mb(Mats.mat("px_meadow", 2.6, Color(0.6, 0.76, 0.48), 0.1))
		for r in lawns:
			var par := (int(roundf(r.position.x / maxf(r.size.x - 4.0, 1.0))) & 1) + 2 * (int(roundf(r.position.y / maxf(r.size.y - 4.0, 1.0))) & 1)
			lm.flat_rect(u(r.get_center(), Fx.layer("yard", par * 10)), r.size.x * S, r.size.y * S)
		lb.commit(root, "Lawns", false)
	var yards = L.get("yards")
	if yards is Array and not yards.is_empty():   # earth yards between the streets, under the cobbled lanes
		var yb := Batch.new()
		var ym: MeshBuilder = yb.mb(Mats.mat("px_mud", 2.2, Color(0.62, 0.55, 0.46), 0.1))
		for r in yards:   # neighbouring cells overlap by a few px: each of four parities gets its own height, so the overlaps never z-fight
			var par := (int(roundf(r.position.x / maxf(r.size.x - 4.0, 1.0))) & 1) + 2 * (int(roundf(r.position.y / maxf(r.size.y - 4.0, 1.0))) & 1)
			ym.flat_rect(u(r.get_center(), Fx.layer("yard", par * 10)), r.size.x * S, r.size.y * S)   # above the macro veil (0.02), which flickered against it
		yb.commit(root, "Yards", false)
	for r in L.cobbles:
		var b := Batch.new()
		var cpar := (int(roundf(r.position.x / maxf(r.size.x - 4.0, 1.0))) & 1) + 2 * (int(roundf(r.position.y / maxf(r.size.y - 4.0, 1.0))) & 1)   # paved cells overlap like yards
		b.mb(Mats.cobble()).flat_rect(u(r.get_center(), Fx.layer("cobble", cpar * 10)), r.size.x * S, r.size.y * S)
		b.commit(root, "Cobbles", false)
	for road in L.roads:
		var cob: bool = road.cobble
		var b := Batch.new()
		var mb := b.mb(Mats.cobble() if cob else Mats.road())
		var pts: Array = road.pts
		var w: float = road.width * S
		for i in pts.size():
			var a: Vector2 = pts[i]
			mb.disc(u(a, Fx.layer("road_cobble" if cob else "road_dirt")), w * 0.5, w * 0.5, 0.0, 16)
			if i == pts.size() - 1: break
			var c: Vector2 = pts[i + 1]
			var ang := rad_to_deg(atan2(-(c.y - a.y), c.x - a.x))
			mb.flat_rect(u((a + c) / 2.0, Fx.layer("road_cobble" if cob else "road_dirt", 10)), a.distance_to(c) * S, w, -ang)
		b.commit(root, "Road", false)

## Flat ground features (lakes, yards, carpets, graves, clearings): coloured shapes, one mesh per colour.
static func _decals() -> void:
	var groups := {}
	var n_patch := 0; var n_decal := 0
	var by_order := L.decals.duplicate()
	by_order.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.order < y.order)   # lower order lies lower, as before
	for d in by_order:
		var sz: Vector2 = d.size
		if d.has("tex"):   # textured ground patch
			var tb := Batch.new()
			var tm: MeshBuilder = tb.mb(Mats.mat(d.tex, d.tile, d.col, 0.05))
			n_patch += 1
			var ta := u(d.c, Fx.layer("patch", n_patch))   # every patch its own height: overlapping patches no longer fight
			if d.disc: tm.disc(ta, sz.x * S / 2.0, sz.y * S / 2.0, d.rot, 40)
			else: tm.flat_rect(ta, sz.x * S, sz.y * S, d.rot)
			tb.commit(root, "Patch", false)
			continue
		if absf(sz.x) < 14.0 and absf(sz.y) < 14.0: continue   # ground specks: the texture covers them
		var c: Color = d.col
		if c.a < 0.5: continue   # faint shading: the lighting does this job now
		var faint := c.a < 1.0   # scattered blots of grass and moss: they only mottle the ground
		c = Color(roundf(c.r * 40.0) / 40.0, roundf(c.g * 40.0) / 40.0, roundf(c.b * 40.0) / 40.0, 0.3 if faint else 1.0)
		if not groups.has(c): groups[c] = Batch.new()
		var water := c.b > c.r * 1.25 and c.b > 0.15
		var mb: MeshBuilder = groups[c].mb(Mats.fade(c) if faint else Mats.plain(c, 0.85 if water else 0.1))
		n_decal += 1
		var at := u(d.c, Fx.layer("decal", n_decal))
		if d.disc: mb.disc(at, sz.x * S / 2.0, sz.y * S / 2.0, d.rot, 24)
		else: mb.flat_rect(at, sz.x * S, sz.y * S, d.rot)
	for c in groups: groups[c].commit(root, "Decal", false)
	for w in L.walls:
		var b := Batch.new()
		b.mb(Mats.stone()).box(u(w.c + Vector2(-w.size.x, w.size.y) / 2.0), u(w.c + Vector2(w.size.x, -w.size.y) / 2.0, 1.2), true)
		b.commit(root, "Wall")

# ------------------------------------------------------------------ houses

## Romanian families lived at the edges of the Saxon villages: the outer houses get the Romanian build.
static func _prep_houses() -> void:
	romanian_from = INF
	if L.id in ["sighisoara", "cellar", "cellar2", "cellar3", "crypt", "malcrypt", "tunnel", "sacristy", "stana"]: return
	var c := Vector2.ZERO; var n := 0
	for b in L.blocks:
		if b.style in ["church", "tower", "model"]:
			c += b.c; n += 1
	village_heart = c / n if n > 0 else L.size / 2.0
	var dists: Array[float] = []
	for b in L.blocks:
		if b.style == "house": dists.append(b.c.distance_to(village_heart))
	if dists.size() < 6: return
	dists.sort()
	romanian_from = dists[int(dists.size() * (0.45 if L.id in ["cris", "sapartoc"] else 0.65))]   # Criș and Șapartoc were more Romanian than most

# ------------------------------------------------------------------ buildings shaped from models

## Old church plaster: weathered, warm grey-ochre, never fresh white.
static func _old_plaster() -> Material:
	return Mats.mat("px_plaster0", 1.8, Color(0.74, 0.69, 0.6))

static func _church_model(b: Dictionary) -> String:
	if not b.get("big", true): return "chapel"
	var nm: String = str(b.get("name", "")).to_lower()
	match L.id:
		"saschiz": return "saschiz_church"
		"viscri": return "viscri_church"
		"apold": return "apold_church"
		"biertanfort": return "biertan_church"
		"hillchurch": return "hill_church"
		"sighisoara": return "hill_church" if nm.contains("deal") else "village_church"   # the Church on the Hill
		"malancrav", "richisvillage": return "basilica"
		"sapartoc":
			if nm.contains("orto") or nm.contains("orth") or nm == "": return "orthodox"   # the map leaves the Orthodox one unnamed
			if nm.contains("reform"): return "reformed"
			return "village_church"
	return "village_church"

## A church, tower or house drawn from its model (ModelKit) in the materials its box would have had.
## False when there is no model for it, and the box is built as before.
static func _modelled(b: Dictionary, base: Transform3D, w: float, d: float, h: float, p: Vector2) -> bool:
	var style: String = b.style
	# blocks are laid out in the old build's space (north-south flipped, which the mesh builder undoes): bring the
	# block's frame into game space, where models are placed; there its footprint runs along local -z
	var F := Basis.from_scale(Vector3(1, 1, -1))
	base = Transform3D(F * base.basis * F, Vector3(base.origin.x, base.origin.y, -base.origin.z))
	var west := base.basis.inverse() * Vector3(-1, 0, 0)   # the tower end of a Saxon church
	if (L.id in SPRITE_TOWNS or b.get("sprite", "") != "") and _sprite_building(b, base, w, d, p): return true
	match style:
		"church":
			var m := _church_model(b)
			if not ModelKit.exists(m): return false
			var orth := m == "orthodox"
			ModelKit.place(L, base, w, d, m, Mats.mat("px_planks", 0.7, Color(0.7, 0.66, 0.6), 0.05) if orth else Mats.roof_at(p), _old_plaster(), 12.0, "long", west)
			return true
		"tower":
			if b.get("church_tower", false) and ModelKit.exists(_church_model({"big": true})): return true   # the church model has it
			var m := "gate_tower" if (L.id == "viscri" and not b.solid) else "guild_tower"
			if L.id in ["uriasi"] or not ModelKit.exists(m): return false   # the giant's fortress is a ruin
			ModelKit.place(L, base, w, d, m, Mats.roof(), _old_plaster() if m == "gate_tower" else Mats.stone(), h * 1.3)
			return true
		"cellartower":   # a stout stone tower with the cellar's arched double doors built into its front
			if not ModelKit.exists("cellar_tower"): return false
			ModelKit.place(L, base, w, d, "cellar_tower", Mats.roof_at(p), Mats.mat("px_stone", 1.5, Color(1.3, 1.27, 1.23), 0.25), maxf(h * 1.35, 7.0))
			return true
		"cellarhatch":   # the cellar's way down: a stone-framed hatch with sloped plank doors, in front of its tower
			if not ModelKit.exists("cellar_hatch"): return false
			var lit := Mats.mat("px_stone", 1.5, Color(1.35, 1.32, 1.28), 0.25)
			ModelKit.place(L, base, w, d, "cellar_hatch", lit, lit, 1.7)
			return true
		"clocktower":
			if not ModelKit.exists("clocktower"): return false
			ModelKit.place(L, base, w, d, "clocktower", Mats.roof(), Mats.stone(), h * 1.1)
			return true
		"house":
			var roof_h := minf(minf(w, d) * 0.95, 3.8)
			if b.get("timber", false): return false   # a shepherds' hut: the plain timber box
			if b.c.distance_to(village_heart) >= romanian_from:
				if not ModelKit.exists("house_ro"): return false
				ModelKit.place(L, base, w, d, "house_ro", _ro_roof(p), _ro_wall(p), h + roof_h)
				return true
			if b.get("dracul", false) and ModelKit.exists("house_big"):   # Casa Vlad Dracul: ochre, as it is painted now
				ModelKit.place(L, base, w, d, "house_big", Mats.mat("px_roof", 1.2, Color(0.55, 0.4, 0.38), 0.05), Mats.mat("px_plaster0", 1.8, Color(1.0, 0.74, 0.32)), h + roof_h)
				return true
			if b.get("inn", false) and ModelKit.exists("inn_2story"):
				ModelKit.place(L, base, w, d, "inn_2story", Mats.roof_at(p), Mats.saxon_plaster(p), h + roof_h)
				return true
			var m := "barn" if b.h >= 58.0 else ("house_town_2story" if (L.id == "sighisoara" or b.h >= 48.0) and ModelKit.exists("house_town_2story") else ("house_big" if w * d > 70.0 else ("house_saxon_halfhip" if absi(int(p.x * 0.19) + int(p.y * 0.23)) % 2 == 0 and ModelKit.exists("house_saxon_halfhip") else "house_saxon")))
			if not ModelKit.exists(m): return false
			var wm2: Material = Mats.mat("px_planks", 1.1, Color(0.55, 0.45, 0.36), 0.04) if m == "barn" else Mats.saxon_plaster(p)
			ModelKit.place(L, base, w, d, m, Mats.roof_at(p), wm2, h + roof_h)
			if m != "barn":
				var wbt := Batch.new(); wbt.xf = base
				var wmn := Vector3(-w * 0.5, 0.0, -d); var wmx := Vector3(w * 0.5, h, 0.0)
				_windows(wbt, wmn, wmx, false, Mats.shutter(p))
				wbt.mb(Mats.wood()).cube(Vector3(0.0, minf(0.95, h * 0.42), -d - 0.02), Vector3(0.56, minf(1.85, h * 0.8), 0.06))
				wbt.commit(root, "HouseTrim", false)
			return true
		"portal_wall":
			if not ModelKit.exists("portal_wall_arched"): return false
			ModelKit.place(L, base, w, d, "portal_wall_arched", Mats.roof_at(p), Mats.saxon_plaster(p), maxf(h, 2.8))
			return true
		"street_bench":
			if not ModelKit.exists("street_bench_wood"): return false
			ModelKit.place(L, base, w, d, "street_bench_wood", Mats.wood(), Mats.wood(), maxf(h, 0.9))
			return true
		"fence_rail":
			# a post-and-rail yard fence of weathered wood: a post at each end and two rails between, so the
			# pieces of one fence line meet post to post
			var fbt := Batch.new(); fbt.xf = base
			var fw := fbt.mb(Mats.mat("px_planks", 1.1, Color(0.5, 0.41, 0.32), 0.04))
			var zc := -d * 0.5
			for px: float in [-w * 0.5, w * 0.5]:
				fw.box(Vector3(px - 0.07, 0.0, zc - 0.07), Vector3(px + 0.07, 1.15, zc + 0.07), true)
			for ry: float in [0.42, 0.88]:
				fw.box(Vector3(-w * 0.5, ry, zc - 0.035), Vector3(w * 0.5, ry + 0.09, zc + 0.035), true)
			fbt.commit(root, "Fence", false)
			return true
		"culvert_bridge":
			if not ModelKit.exists("culvert_bridge"): return false
			ModelKit.place(L, base, w, d, "culvert_bridge", Mats.wood(), Mats.stone(), maxf(h, 0.8))
			return true
		"stork_pole":
			if not ModelKit.exists("stork_nest_pole"): return false
			ModelKit.place(L, base, w, d, "stork_nest_pole", Mats.wood(), Mats.stone(), maxf(h, 7.5))
			return true
	return false


## Pixel-art world: a building is one hand-pixelled sprite standing on its footprint, facing the camera.
## Towns drawn with pixel-art building and tree sprites instead of modelled ones.
const SPRITE_TOWNS := ["sighisoara", "crit", "viscri", "saschiz", "sapartoc", "apold", "malancrav", "richisvillage", "cris"]
const _HOUSE_POOL := ["h_saxon", "h_v1", "h_v2", "h_v3", "h_v6"]

static func _sprite_building(b: Dictionary, base: Transform3D, w: float, d: float, p: Vector2) -> bool:
	var style: String = b.style
	var name := ""
	var h := int(absf(p.x * 7.0 + p.y * 13.0))
	if style == "house":
		if b.get("timber", false) and L.id == "sighisoara": return false
		if b.get("inn", false): name = _pick(["h_v1", "h_big"], 0)   # an inn: the long white house, drawn wide
		elif b.c.distance_to(village_heart) >= romanian_from and (h % 3 == 0 or L.id in ["cris", "sapartoc"]): name = _pick(["h_ro", "h_ro2", "h_ro3"], h)   # a few Romanian houses at the edge
		elif b.get("dracul", false) or w * d > 70.0: name = _pick(["h_big", "h_v5"], h)
		elif b.h >= 58.0: name = _pick(["h_barn", "h_big", "h_v5"], h)   # barns: the big farmhouses until a barn sprite exists
		else: name = _pick(_HOUSE_POOL, h)
	elif style == "cellartower": name = "tower_cellar"
	elif style == "clocktower": name = "clock_tower" if Mats.tex("res://sprites/World/clock_tower.png") else "gate_tower"
	elif style == "tower": name = "gate_tower" if not b.get("church_tower", false) else ""
	else: return false
	if style == "house" and b.get("sprite", "") != "": name = b.sprite   # chosen in the layout editor
	if name == "": return false
	if style == "house" and L.id == "sighisoara" and b.get("sprite", "") == "":
		# Sighișoara's painted façades (Alex's reference): blue, yellow, red, green, ochre plaster, now and then the plain one
		var cn: String = ["blue", "yellow", "red", "green", "ochre", "", "red", "green"][(h / 3) % 8]
		if cn != "" and ResourceLoader.exists("res://sprites/World/%s_%s.png" % [name, cn]): name = "%s_%s" % [name, cn]
	if style == "house": b["picked"] = name   # the layout editor keeps a moved house looking the same
	if style == "clocktower" and ResourceLoader.exists("res://models/clock_tower_3d.glb"):
		_clock_tower_3d(b, base)   # a real model, so it has depth from every side like the walls around it
		return true
	var tex: Texture2D = Mats.tex("res://sprites/World/%s.png" % name)
	if tex == null: return false
	var pic_at: Vector2 = b.c
	# a wide block is a terrace: as many facades side by side as fit across it, each a normal house's width,
	# so the row meets wall to wall without any one house growing huge
	var ar := deg_to_rad(float(b.get("angle", 0.0)))
	var across := absf(w * cos(ar)) + absf(d * sin(ar))
	var count := 1
	var width := clampf(maxf(w, d) * 0.85, 4.2, 7.0 if name != "h_big" else 6.2)
	if style == "house" and name != "h_big" and not name.begins_with("h_ro"):
		count = maxi(1, ceili(across / 5.4))
		width = clampf(across / count * 1.1, 4.2, 5.8)
	if b.get("inn", false): count = 1; width = 8.5
	if name.begins_with("h_ro"): width = clampf(maxf(w, d), 6.2, 7.6)   # the long low prispă house: drawn wide, it stands lower than the Saxon houses
	if name == "h_stana": count = 1; width = 5.8   # a shepherds' coliba: a third smaller than before (Alex, testing list)
	if style == "clocktower": width = 5.0 if name == "clock_tower" else 9.0
	if name == "tower_cellar": width = clampf(maxf(w, d), 2.4, 3.4)
	# where the picture stands on the ground: square to the camera, front edge at the sprite's base
	var front: Vector3 = base.origin + Vector3(0, 0, minf(w, d) * 0.25)
	if style == "clocktower": front += _gate_out(b) * 1.0
	var span := across * 1.05 if count > 1 else width
	var deep := minf(span, 6.5) * 1.15   # a picture covers about its own height of ground behind it at this camera
	var rr := deg_to_rad(float(b.get("angle", 0.0)))
	var bc: Vector2 = pic_at   # where the picture is drawn
	# the ground the picture covers: its width, and its depth back from where it stands (up the screen)
	var foot := Rect2(bc.x - span / S / 2.0, bc.y - deep / S * FOOT_BACK, span / S, deep / S)
	var manual: bool = b.get("manual", false)   # placed by hand in the layout editor: stays exactly where it was put
	if style == "house" and not manual and L.has_method("near_wall") and (L.near_wall(foot.get_center(), maxf(foot.size.x, foot.size.y) * 0.5 + 60.0)):
		if b.has("shape") and is_instance_valid(b.shape): b.shape.queue_free()
		b.solid = false
		return true   # a house this close to the town wall leans its picture through it
	if style == "house" and not manual and L.id != "sighisoara" and _foot_on_road(foot):
		# a village plot that would stand its picture on the street: nudge it back off the road, down the
		# screen or to the side, before giving the plot up (Sighișoara is laid out by hand instead)
		for v: Vector2 in [Vector2(0, 80), Vector2(0, 160), Vector2(0, 240), Vector2(110, 0), Vector2(-110, 0), Vector2(0, 320), Vector2(220, 80), Vector2(-220, 80)]:
			var f2 := Rect2(foot.position + v, foot.size)
			if not _foot_on_road(f2) and not _feet_overlap(f2) and not (L.has_method("near_wall") and L.near_wall(f2.get_center(), maxf(f2.size.x, f2.size.y) * 0.5 + 60.0)):
				foot = f2
				base.origin += Vector3(v.x * S, 0, v.y * S)
				break
	if style == "house" and not manual and L.id != "sighisoara" and _foot_on_road(foot):   # Sighișoara: its plots are off the streets; a picture may cover the lane behind it
		if b.has("shape") and is_instance_valid(b.shape): b.shape.queue_free()
		b.solid = false
		return true   # this plot would put a house on a street: leave it empty
	if style == "house" and b.has("shape") and is_instance_valid(b.shape):
		b.shape.queue_free()   # the surveyed plot's box, turned with the street: swap it for the picture's own footprint
		b.shape = L.solid_box(foot.get_center() + Vector2(0, foot.size.y * 0.27), foot.size * Vector2(0.9, 0.46), 0.0)   # the base of the picture, not the ground its roof hides
	if style == "house": _feet.append(foot)
	if style == "house": _house_shadow(foot)
	for k in count:
		var sp := Sprite3D.new()
		if k > 0:   # the next house in the terrace: another facade from the same list
			var nm2 := name if style != "house" else _pick(_HOUSE_POOL if name in _HOUSE_POOL else [name], h + k * 3)
			var t2: Texture2D = Mats.tex("res://sprites/World/%s.png" % nm2)
			if t2: tex = t2
		sp.texture = tex
		sp.pixel_size = width / tex.get_width()
		sp.centered = false
		sp.offset = Vector2(-tex.get_width() / 2.0, 0)
		sp.shaded = false
		sp.modulate = Color(0.97, 0.94, 0.92) if L.id == "crit" else Color(1.05, 1.02, 1.0)
		sp.flip_h = false if name == "h_stana" else ((h + k) % 2) == 1
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.rotation.x = -deg_to_rad(Fx.PITCH * 0.55)
		sp.add_to_group("ybill")   # the Clock Tower's turn to meet the wall is in its picture (rendered turned in Blender)
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # a tilted card's shadow is a long band that shimmers as the camera moves
		sp.position = base.origin + Vector3((k - (count - 1) / 2.0) * across / count, 0, minf(w, d) * 0.25)
		if style == "clocktower": sp.position += _gate_out(b) * 1.0   # stands out past the wall line, so the wall runs into its sides
		# pictures in one row stand in the same plane: a tiny, unique step in depth so overlaps never flicker
		sp.position.z += 0.004 * float(absi(int(p.x * 3.0 + p.y * 7.0)) % 37) + 0.15 * k / maxf(1.0, count)
		root.add_child(sp)
	return true

static var _blob_tex: GradientTexture2D
static var _blob_mat: StandardMaterial3D

## A soft dark patch under a picture house, so pale walls stand off the grass.
static func _house_shadow(foot: Rect2) -> void:
	if _blob_tex == null:
		_blob_tex = GradientTexture2D.new()
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0.7)); g.set_color(1, Color(0, 0, 0, 0))
		g.add_point(0.6, Color(0, 0, 0, 0.55))
		_blob_tex.gradient = g; _blob_tex.fill = GradientTexture2D.FILL_RADIAL
		_blob_tex.fill_from = Vector2(0.5, 0.5); _blob_tex.fill_to = Vector2(1.0, 0.5)
		_blob_tex.width = 64; _blob_tex.height = 64
		_blob_mat = StandardMaterial3D.new()
		_blob_mat.albedo_texture = _blob_tex
		_blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(foot.size.x * 1.5, foot.size.y * 1.05) * S
	q.orientation = PlaneMesh.FACE_Y
	mi.mesh = q; mi.material_override = _blob_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c := foot.get_center() + Vector2(0, foot.size.y * 0.3)
	mi.position = Vector3(c.x * S, 0.03, c.y * S)
	root.add_child(mi)

## The angle of the wall running through a gate tower, folded to within 45 degrees of facing the camera.
static func _gate_turn(b: Dictionary) -> float:
	var c := b.c as Vector2
	var best := INF; var dir := Vector2.RIGHT
	for w in (L.get("m") as MapData).lines("walls"):
		for i in w.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(c, w[i], w[i + 1]).distance_to(c)
			if d < best and (w[i + 1] - w[i]).length_squared() > 1.0: best = d; dir = (w[i + 1] - w[i]).normalized()
	var a := rad_to_deg(atan2(-dir.y, dir.x))
	while a > 45.0: a -= 90.0
	while a < -45.0: a += 90.0
	return clampf(a * 0.4, -14.0, 14.0)   # a slight turn toward the wall: more skews the flat image

## Unit vector (world, flat) from a gate tower out of the town, across the wall.
static func _gate_out(b: Dictionary) -> Vector3:
	var c := b.c as Vector2
	var poly = L.get("_citadel")
	var mid := Vector2.ZERO
	if poly is Array and not poly.is_empty():
		for q in poly: mid += q
		mid /= poly.size()
	var best := INF; var dir := Vector2.RIGHT
	for w in (L.get("m") as MapData).lines("walls"):
		for i in w.size() - 1:
			var d := Geometry2D.get_closest_point_to_segment(c, w[i], w[i + 1]).distance_to(c)
			if d < best and (w[i + 1] - w[i]).length_squared() > 1.0: best = d; dir = (w[i + 1] - w[i]).normalized()
	var n := Vector2(-dir.y, dir.x)
	if n.dot(c - mid) < 0.0: n = -n
	return -Vector3(n.x, 0, -n.y).normalized()   # map y runs to world -z (see u()); the citadel outline runs the other way round

## A drawn street (cobbles or path, at its drawn width) runs through this ground rect (map px).
## Sighișoara's Clock Tower as a 3D model: straightened and proportioned in tools/straighten_tower.py, decimated in
## tools/tower_to_game.py. CLOCK_HEIGHT metres tall; it is turned square to the town wall.
const CLOCK_HEIGHT := 13.5   # metres to the tip; the fixed camera cannot take a taller one
static func _clock_tower_3d(b: Dictionary, base: Transform3D) -> void:
	var holder := Node3D.new(); holder.name = "ClockTower"
	root.add_child(holder)
	var t: Node3D = load("res://models/clock_tower_3d.glb").instantiate()
	holder.add_child(t)
	var inv := holder.global_transform.affine_inverse()
	var box := AABB(); var first := true
	for n in t.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var bb: AABB = (inv * m.global_transform) * m.get_aabb()
		box = bb if first else box.merge(bb); first = false
		var mm := StandardMaterial3D.new()   # the texture ships beside the model: an image packed inside the GLB is dropped on import
		mm.albedo_texture = load("res://models/clock_tower_3d_albedo.png")
		mm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST   # crisp texels, like the pixel art around it
		mm.albedo_color = Color(0.52, 0.48, 0.45)   # the town's light is tuned for pre-shaded pictures: a lit model needs it toned down
		mm.roughness = 1.0; mm.metallic_specular = 0.0
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, mm)
	var k := CLOCK_HEIGHT / maxf(0.01, box.size.y)
	t.scale *= k
	t.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
	holder.position = Vector3(base.origin.x, 0.0, base.origin.z) + _gate_out(b) * 1.0
	holder.rotation.y = deg_to_rad(_gate_turn(b) / 0.4) + float(b.get("layout_yaw", 0.0))   # the full wall angle, plus any hand turn

const FOOT_BACK := 1.0
static func _feet_overlap(r: Rect2) -> bool:
	var core := r.grow(-minf(r.size.x, r.size.y) * 0.2)
	for f in _feet:
		if core.intersects(f.grow(-minf(f.size.x, f.size.y) * 0.2)): return true
	return false

static func _foot_on_road(r: Rect2) -> bool:
	for road in L.roads:
		var half: float = float(road.width) / 2.0 * 0.6   # the cobbles' middle, not their ragged edge
		var core := r.grow_individual(-r.size.x * 0.15, -r.size.y * 0.15, -r.size.x * 0.15, -r.size.y * 0.15)
		var g := core.grow(half)
		var pts: Array = road.pts
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]; var bb: Vector2 = pts[i + 1]
			var n := maxi(1, ceili(a.distance_to(bb) / 20.0))
			for j in n + 1:
				if g.has_point(a.lerp(bb, j / float(n))): return true
	return false

static func _pick(list: Array, h: int) -> String:
	for n in list:
		if Mats.tex("res://sprites/World/%s.png" % n) != null:
			var avail: Array = list.filter(func(x): return Mats.tex("res://sprites/World/%s.png" % x) != null)
			return avail[h % avail.size()]
	return ""

## A Romanian house's walls: mostly lime-washed white, some washed the old blue, a few of bare timber.
static func _ro_wall(p: Vector2) -> Material:
	match absi(int(p.x * 0.21) + int(p.y * 0.17)) % 6:
		0: return Mats.mat("px_planks", 1.1, Color(0.72, 0.6, 0.48), 0.04)
		1, 2: return Mats.mat("px_plaster0", 1.8, Color(0.72, 0.84, 0.95))
		_: return Mats.mat("px_plaster0", 1.8, Color(1.0, 0.98, 0.94))

## Its roof: silvered shingle or, on the newer ones, the same red tile as the Saxons'.
static func _ro_roof(p: Vector2) -> Material:
	if absi(int(p.x * 0.13) + int(p.y * 0.29)) % 2 == 0: return Mats.roof_at(p)
	return Mats.mat("px_planks", 0.7, Color(1.0, 0.97, 0.92), 0.05)

static func _block(b: Dictionary) -> void:
	var style: String = b.style
	if style in ["hidden", "vine", "model"]: return   # a "model" block is drawn by its 3D model
	if style == "wall" and not b.get("user", false): _note_wall(b)   # hand-laid pieces are not gate ends
	if style == "wall" and maxf(b.size.x, b.size.y) > 120.0:
		_ring_wall(b)
		return
	var p := Vector2(b.c.x, -b.c.y)   # where the block stood in the old build's 2D space: seeds its colours
	var w: float = b.size.x * S; var d: float = b.size.y * S; var h: float = maxf(0.25, b.h * S * HK)
	# keep rock and walls low enough to see over from the camera
	if style == "rock": h = minf(h, 1.3)
	elif style in ["wall", "stone", "ruin"]: h = minf(h, 2.2)
	var base := Transform3D(_yaw(-b.angle), u(b.c))
	var merged: bool = style in ["stone", "rock", "ruin", "pew", "wall"] and not b.get("user", false)   # pieces laid by hand each keep their own angle
	var bt: Batch = _chunk(_static, u(b.c)) if merged else Batch.new()
	bt.xf = base
	var mn := Vector3(-w / 2.0, 0, 0); var mx := Vector3(w / 2.0, h, d)
	var wall_mat: Material = Mats.stone(); var roof_mat: Material = Mats.roof()
	if _modelled(b, base, w, d, h, p): return
	match style:
		"house":
			if b.c.distance_to(village_heart) >= romanian_from:
				# a Carpathian mountain house: dark weathered timber (a few whitewashed), a tall hipped roof of
				# silvered shingles reaching out over the prispa, the porch on carved posts, a stone chimney
				wall_mat = _ro_wall(p)
				roof_mat = _ro_roof(p)
				bt.mb(wall_mat).box(mn, mx, false)
				_stone_base(bt, mn, mx)
				# the prispa runs along a long side: a deep house is built turned a quarter, porch to the west
				var turn := d > w * 1.1
				bt.xf = base * Transform3D(_yaw(90.0 if turn else 0.0), Vector3(0, 0, d / 2.0))
				var lw := d if turn else w; var ld := w if turn else d
				var lmn := Vector3(-lw / 2.0, 0, -ld / 2.0); var lmx := Vector3(lw / 2.0, h, ld / 2.0)
				var porch := minf(1.1, ld * 0.45)
				var rise := minf(minf(lw, ld) * 1.05, 3.8)
				bt.mb(roof_mat).hip(lmn, lmx, rise, 0.35, porch, 0.35)
				_chimney(bt, Vector3(lw * 0.18, h, ld * 0.12), rise * 0.75, p)
				_prispa(bt, lmn, lmx, porch)
				bt.xf = base
			else:
				# a Saxon street house: plaster in the family's colour, a steep red tile gable to the street
				wall_mat = Mats.saxon_plaster(p); roof_mat = Mats.roof_at(p)
				bt.mb(wall_mat).box(mn, mx, false)
				var rise := minf(minf(w, d) * 1.1, 3.8)
				bt.mb(roof_mat).gable(mn, mx, rise, 0.36)
				_chimney(bt, Vector3(w * 0.22, h, d / 2.0), rise * 0.7, p)
				if L.id == "sighisoara": _beams(bt, mn, mx)
				else: _stone_base(bt, mn, mx)
		"church":
			wall_mat = Mats.plaster()
			bt.mb(wall_mat).box(mn, mx, false)
			bt.mb(roof_mat).gable(mn, mx, minf(w, d) * 0.85, 0.2)
		"tower":
			wall_mat = Mats.plaster()
			mx.y = maxf(mx.y, 4.2)   # towers stand well above the 2.9 m ring wall
			bt.mb(wall_mat).box(mn, mx, false)
			bt.mb(roof_mat).pyramid(mn, mx, maxf(w, d) * 1.25, 0.12)
			_slits(bt, mn, mx)
		"clocktower":
			# Sighișoara's Clock Tower: a tall stone shaft, a timber gallery, a steep spire and four corner turrets
			wall_mat = Mats.mat("px_stone2", 1.6, Color(0.7, 0.68, 0.65), 0.2) if Mats.px() else Mats.plaster()
			if Mats.px(): roof_mat = Mats.mat("px_roof2", 1.2, Color(0.9, 0.82, 0.7), 0.35)
			bt.mb(Mats.mat("px_planks", 1.2, Color(0.6, 0.55, 0.5)) if Mats.px() else Mats.wood()).box(Vector3(mn.x - 0.35, mx.y - 1.1, mn.z - 0.35), Vector3(mx.x + 0.35, mx.y - 0.2, mx.z + 0.35), true, true)
			bt.mb(wall_mat).box(mn, mx, false)
			var sp := maxf(w, d)
			bt.mb(roof_mat).pyramid(mn, mx, sp * 2.6, 0.25)
			var tt := sp * 0.2
			for cx in [mn.x, mx.x]:
				for cz in [mn.z, mx.z]:
					var tmn := Vector3(cx - tt / 2.0, mx.y - 0.3, cz - tt / 2.0); var tmx := Vector3(cx + tt / 2.0, mx.y + tt * 1.1, cz + tt / 2.0)
					bt.mb(wall_mat).box(tmn, tmx, false)
					bt.mb(roof_mat).pyramid(tmn, tmx, tt * 2.2, 0.06)
			_slits(bt, mn, mx)
		"wall":
			bt.mb(wall_mat).box(mn, mx, true)
			bt.mb(wall_mat).merlons(mn, mx)
		"pew":
			bt.mb(Mats.wood()).box(mn, Vector3(mx.x, minf(mx.y, 0.5), mx.z), true)
		"ruin":
			bt.mb(wall_mat).ruin_box(mn, mx, int(p.x * 7 + p.y * 3))
		_:   # stone, rock
			if style == "rock": wall_mat = Mats.mat("castle_wall_slates", 2.4, Color(0.42, 0.4, 0.38))
			var uw := Mats.under_wall(L.id)
			var is_church_int: bool = L.id in ["sacristy", "hillchurch"] or L.id.ends_with("_church")
			if uw != null and (is_church_int or maxf(b.size.x, b.size.y) < 120.0):   # church walls and free-standing pillars: dressed all round
				bt.mb(uw).box(mn, mx, true)
			elif uw != null:
				# underground: only the face toward the room is seen, the rock's top is a uniform dark slate cap
				bt.mb(uw).box(mn, mx, false)
				var dark := bt.mb(Mats.plain(Color(0.05, 0.045, 0.042), 0.0))
				dark.quad(Vector3(mn.x, mx.y, mn.z), Vector3(mn.x, mx.y, mx.z), Vector3(mx.x, mx.y, mx.z), Vector3(mx.x, mx.y, mn.z))
			else:
				bt.mb(wall_mat).box(mn, mx, true)
	if style in ["house", "church"]:
		_windows(bt, mn, mx, style == "church", Mats.shutter(p) if style == "house" and L.id != "sighisoara" else null)
	if style == "house":
		bt.mb(Mats.wood()).cube(Vector3(0, 0.55, mn.z - 0.02), Vector3(0.6, 1.1, 0.05))   # the door
	if merged: return
	var node := bt.commit(root, "Block " + style)
	b.node = node
	if style in ["house", "tower", "church", "clocktower"]: _cut(node)

## A rubble-stone base under the wall, a little proud of it, as the mountain houses stand on.
static func _stone_base(bt: Batch, mn: Vector3, mx: Vector3) -> void:
	bt.mb(Mats.stone()).cube(Vector3((mn.x + mx.x) / 2.0, mn.y + 0.3, (mn.z + mx.z) / 2.0), Vector3(mx.x - mn.x + 0.12, 0.6, mx.z - mn.z + 0.12))

## A rough stone chimney poking through the roof of about half the houses, a lip of stone on top.
static func _chimney(bt: Batch, at: Vector3, up: float, seed_at: Vector2) -> void:
	if absi(int(seed_at.x * 0.31) * 5 + int(seed_at.y * 0.23)) % 2 != 0: return
	var mb := bt.mb(Mats.stone())
	mb.cube(at + Vector3(0, (up + 0.9) / 2.0, 0), Vector3(0.5, up + 0.9, 0.5))
	mb.cube(at + Vector3(0, up + 0.95, 0), Vector3(0.66, 0.14, 0.66))

## The prispa: a raised clay porch along the front, wooden posts holding up the long eave, and the blue band
## painted round the foot of the walls.
static func _prispa(bt: Batch, mn: Vector3, mx: Vector3, depth: float) -> void:
	var wood := bt.mb(Mats.plain(Color(0.32, 0.22, 0.14), 0.12))
	var w := mx.x - mn.x; var h := mx.y - mn.y
	var cx := (mn.x + mx.x) / 2.0
	bt.mb(Mats.plain(Color(0.18, 0.38, 0.78), 0.1)).cube(Vector3(cx, mn.y + 0.74, (mn.z + mx.z) / 2.0), Vector3(w + 0.04, 0.28, mx.z - mn.z + 0.04))
	bt.mb(Mats.plain(Color(0.55, 0.45, 0.36), 0.05)).cube(Vector3(cx, 0.12, mn.z - depth / 2.0), Vector3(w, 0.24, depth))
	var posts := maxi(3, int(w / 1.3) + 1)
	var ph := h - 0.3
	for i in posts:
		wood.cube(Vector3(mn.x + 0.1 + i * (w - 0.2) / (posts - 1), 0.24 + ph / 2.0, mn.z - depth + 0.12), Vector3(0.13, ph, 0.13))
	wood.cube(Vector3(cx, 0.24 + ph, mn.z - depth + 0.12), Vector3(w, 0.12, 0.14))   # the beam the eave rests on
	wood.cube(Vector3(cx, 0.55, mn.z - depth + 0.12), Vector3(w, 0.06, 0.05))        # a low rail between the posts

static func _windows(bt: Batch, mn: Vector3, mx: Vector3, church: bool, shutter) -> void:
	var w := mx.x - mn.x; var h := mx.y - mn.y
	var n := maxi(1, int(w / 1.3))
	var glow := bt.mb(Mats.plain(Color(0.2, 0.12, 0.05), 0.6, Color(1.4, 0.75, 0.25)))
	for i in n:
		if not church and n > 1 and i == n / 2: continue   # the door goes here
		var at := Vector3(mn.x + (i + 0.5) * w / n, mn.y + h * (0.55 if church else 0.6), mn.z - 0.01)
		glow.cube(at, Vector3(0.22 if church else 0.3, minf(1.1, h * 0.35) if church else 0.38, 0.04))
		if shutter != null and not church:
			for sx in [-0.26, 0.26]:
				bt.mb(Mats.plain(shutter, 0.15)).cube(at + Vector3(sx, 0, -0.01), Vector3(0.2, 0.44, 0.04))

## Saxon half-timbering: dark beams over the plaster of the street front.
static func _beams(bt: Batch, mn: Vector3, mx: Vector3) -> void:
	var mb := bt.mb(Mats.plain(Color(0.12, 0.08, 0.05), 0.15))
	var w := mx.x - mn.x; var h := mx.y - mn.y
	var z := mn.z - 0.03
	mb.cube(Vector3((mn.x + mx.x) / 2.0, mx.y - 0.06, z), Vector3(w, 0.12, 0.06))
	mb.cube(Vector3((mn.x + mx.x) / 2.0, mn.y + 0.1, z), Vector3(w, 0.14, 0.06))
	var posts := maxi(2, int(w / 1.1) + 1)
	var bw := (w - 0.1) / (posts - 1)
	for i in posts:
		var x := mn.x + 0.05 + i * bw
		mb.cube(Vector3(x, (mn.y + mx.y) / 2.0, z), Vector3(0.1, h, 0.06))
		if i < posts - 1 and i % 2 == 0:   # a diagonal brace in every other bay
			mb.cube(Vector3(x + bw / 2.0, mn.y + h * 0.45, z), Vector3(sqrt(bw * bw + h * h * 0.36), 0.08, 0.05), rad_to_deg(atan2(h * 0.6, bw)))

## A stone footing and dark arrow slits on every face of a defence tower.
static func _slits(bt: Batch, mn: Vector3, mx: Vector3) -> void:
	bt.mb(Mats.mat("castle_wall_slates", 2.4, Color(0.62, 0.6, 0.56))).box(mn - Vector3(0.08, 0, 0.08), Vector3(mx.x + 0.08, 0.7, mx.z + 0.08), true)
	var slit := bt.mb(Mats.plain(DARK, 0.0))
	var c := (mn + mx) / 2.0
	for f in [[Vector3(0, 0, 1), (mx.z - mn.z) / 2.0], [Vector3(0, 0, -1), (mx.z - mn.z) / 2.0], [Vector3(1, 0, 0), (mx.x - mn.x) / 2.0], [Vector3(-1, 0, 0), (mx.x - mn.x) / 2.0]]:
		var dir: Vector3 = f[0]
		for y in [0.55, 0.8]:
			slit.cube(Vector3(c.x, mn.y + (mx.y - mn.y) * y, c.z) + dir * (f[1] + 0.01), Vector3(0.04, 0.5, 0.12) if dir.x != 0.0 else Vector3(0.12, 0.5, 0.04))

# ------------------------------------------------------------------ walls and gates

static func _note_wall(b: Dictionary) -> void:
	var w: float = b.size.x * S; var d: float = b.size.y * S
	var along_x := w >= d
	var rot := _yaw(-b.angle)
	var c := u(b.c) + rot * Vector3(0, 0, d / 2.0)
	var axis := rot * (Vector3.RIGHT if along_x else Vector3(0, 0, 1))
	var length := w if along_x else d; var thick := d if along_x else w
	var h := 2.9 if maxf(b.size.x, b.size.y) > 120.0 else minf(2.2, maxf(0.25, b.h * S * HK))
	var seg := wall_ends.size()
	wall_ends.append({"end": c - axis * length / 2.0, "out": -axis, "thick": thick, "h": h, "seg": seg})
	wall_ends.append({"end": c + axis * length / 2.0, "out": axis, "thick": thick, "h": h, "seg": seg})

## A village ring wall as the Saxons built them: tall rubble-stone walls under a little tiled roof that
## sheltered the defenders' walkway, with buttresses stepping out on the field side. Built in short pieces
## so the ones between the camera and the hunter can turn see-through.
static func _ring_wall(b: Dictionary) -> void:
	var w: float = b.size.x * S; var d: float = b.size.y * S; var H := 2.9
	var along_x := w >= d
	var length := w if along_x else d; var thick := d if along_x else w
	var start := u(b.c) + Vector3(-w / 2.0, 0, 0)
	var axis := Vector3.RIGHT if along_x else Vector3(0, 0, 1)
	var across := Vector3(0, 0, 1) if along_x else Vector3.RIGHT
	var lvl_mid := u(L.size / 2.0)
	var wall_mid := start + axis * length / 2.0 + across * thick / 2.0
	var out_sign := 1.0 if (wall_mid - lvl_mid).dot(across) > 0.0 else -1.0
	var n := maxi(1, roundi(length / 3.0))
	var seg := length / n
	for i in n:
		var a := start + axis * (i * seg) + across * (thick / 2.0)
		var e := a + axis * seg
		var bt := Batch.new()
		bt.mb(Mats.rubble()).oriented_box(a - axis * 0.02, e + axis * 0.02, thick, H)
		bt.mb(Mats.roof()).oriented_gable(a - axis * 0.02, e + axis * 0.02, thick + 0.5, H, 0.5)
		if i % 2 == 0:   # a buttress leaning on the field side
			var c := (a + e) / 2.0 + across * out_sign * (thick / 2.0 + 0.3)
			bt.mb(Mats.rubble()).oriented_box(c - axis * 0.3, c + axis * 0.3, 0.6, H * 0.7)
		_cut(bt.commit(root, "RingWall"))

## A curved fortification wall, one piece per segment: pale stone-and-plaster wall, a tiled roof over its
## walkway, buttress piers on the inside of the middle ring, plain timber for the stairway's sides.
static func _curtain(cw: Dictionary) -> void:
	var pts: Array = cw.pts
	var gallery: bool = cw.style == "gallery"
	var t: float = cw.thick * S
	var H: float = 1.1 if gallery else cw.h * S * HK * 1.6
	if not gallery and pts.size() > 1:
		var seg := wall_ends.size()
		var p0 := u(pts[0]); var p1 := u(pts[1]); var q0 := u(pts[-1]); var q1 := u(pts[-2])
		wall_ends.append({"end": p0, "out": (p0 - p1).normalized(), "thick": t, "h": H, "seg": seg})
		wall_ends.append({"end": q0, "out": (q0 - q1).normalized(), "thick": t, "h": H, "seg": seg})
	var old_town: bool = L != null and L.id == "sighisoara"
	var wall_mat: Material = Mats.wood() if gallery else (Mats.mat("px_stone", 1.5, Color(0.46, 0.46, 0.42), 0.25) if old_town else Mats.stone())
	var centroid := Vector2.ZERO
	for p in pts: centroid += p
	centroid /= maxi(1, pts.size())
	for i in pts.size() - 1:
		if pts[i].distance_to(pts[i + 1]) < 1.0: continue
		var a := u(pts[i]); var b := u(pts[i + 1]); var mid := (a + b) / 2.0
		var dir := (b - a).normalized()
		a -= dir * t * 0.35; b += dir * t * 0.35   # overlap the joints
		var bt := Batch.new()
		bt.mb(wall_mat).oriented_box(a, b, t, H)
		if not gallery:
			bt.mb(Mats.mat("px_roof", 1.5, Color(0.3, 0.26, 0.25), 0.32) if old_town else Mats.roof()).oriented_gable(a, b, t + 0.35, H, 0.45)
			if cw.style == "arches" and i % 2 == 0:
				var inward := u(centroid) - mid; inward.y = 0; inward = inward.normalized()
				var n := Vector3.UP.cross(dir)
				if n.dot(inward) < 0.0: n = -n
				var c := mid + n * (t / 2.0 + 0.25)
				bt.mb(Mats.stone()).oriented_box(c - dir * 0.25, c + dir * 0.25, 0.5, H * 0.82)
		_cut(bt.commit(root, "Curtain"))

## The building (other than walls) whose footprint covers a point on the ground, if any.
static func _occupied(pt: Vector3) -> Variant:
	for b in L.blocks:
		if b.style in ["wall", "hidden", "vine", "pew"]: continue
		var w: float = b.size.x * S; var d: float = b.size.y * S; var m := 0.3
		var local := _yaw(-b.angle).inverse() * (Vector3(pt.x, 0, pt.z) - u(b.c))
		if absf(local.x) < w / 2.0 + m and local.z > -m and local.z < d + m: return b
	return null

## Where two walls stop facing each other across a short gap, that gap is a way through: give it a gatehouse.
static func _gates() -> void:
	var used := {}
	var passaged := []
	for i in wall_ends.size():
		if used.has(i): continue
		var ea: Dictionary = wall_ends[i]
		var best := -1; var bd := INF
		for j in wall_ends.size():
			if j == i or used.has(j): continue
			var eb: Dictionary = wall_ends[j]
			if eb.seg == ea.seg: continue
			var g: Vector3 = eb.end - ea.end; g.y = 0
			var dist := g.length()
			if dist < 1.0 or dist > 7.6: continue
			var gn := g / dist
			if rad_to_deg(ea.out.angle_to(gn)) > 28.0 or rad_to_deg(eb.out.angle_to(-gn)) > 28.0: continue
			if dist < bd:
				bd = dist; best = j
		if best < 0: continue
		used[i] = true; used[best] = true
		var e2: Dictionary = wall_ends[best]
		var in_gap = _occupied((ea.end + e2.end) / 2.0)
		if in_gap != null:
			# a gate tower stands in the gap: if it can be walked through, cut a passage through it
			if not in_gap.solid and not passaged.has(in_gap):
				passaged.append(in_gap)
				_passage(in_gap, (e2.end - ea.end).normalized())
			continue
		_gatehouse(ea.end, e2.end, maxf(ea.thick, e2.thick), maxf(ea.h, e2.h))
	# walk-through gate towers the pairing missed (a wide gap): the passage runs across the nearest wall
	for b in L.blocks:
		if not b.style in ["tower", "clocktower"] or b.solid or passaged.has(b): continue
		var c3 := u(b.c)
		var bd2 := INF; var dir := Vector3.RIGHT
		for we in wall_ends:
			var d2: float = (we.end - c3).length_squared()
			if d2 < bd2:
				bd2 = d2; dir = we.out
		if bd2 > 15.0 * 15.0: continue
		passaged.append(b)
		_passage(b, dir)
	# Old town: close the curtain wall right up to the clock tower so the gate reads as part of the wall
	if L != null and L.id == "sighisoara":
		for b in L.blocks:
			if b.style != "clocktower": continue
			var c3 := u(b.c)
			var tw := root.get_node_or_null("ClockTower") as Node3D   # the 3D tower, set out past the wall line
			if tw: c3 = Vector3(tw.position.x, 0.0, -tw.position.z)   # block transforms run z the other way from u()
			for we in wall_ends:
				var gv: Vector3 = we.end - c3; gv.y = 0
				var gd := gv.length()
				if gd < 1.0 or gd > 12.0: continue   # only the two runs cut for the gate; farther ends are other openings
				var tgt: Vector3 = c3 + gv.normalized() * 1.2   # into the tower's flank, so no gap shows
				var bt := Batch.new()
				bt.mb(Mats.mat("px_stone", 1.5, Color(0.46, 0.46, 0.42), 0.25)).oriented_box(we.end, tgt, we.thick, we.h)
				bt.mb(Mats.mat("px_roof", 1.5, Color(0.3, 0.26, 0.25), 0.32)).oriented_gable(we.end, tgt, we.thick + 0.35, we.h, 0.45)
				_cut(bt.commit(root, "GateWall"))

## A gate tower you can walk through gets a dark vaulted passage across it and open oak doors.
static func _passage(tower: Dictionary, wall_dir: Vector3) -> void:
	if tower.style == "clocktower" and ModelKit.exists("clocktower"): return
	var c := u(tower.c) + _yaw(-tower.angle) * Vector3(0, 0, tower.size.y * S / 2.0)
	wall_dir.y = 0; wall_dir = wall_dir.normalized()
	var across := wall_dir.cross(Vector3.UP)
	var reach: float = maxf(tower.size.x, tower.size.y) * S * 0.5 + 0.06
	var bt := Batch.new()
	bt.mb(Mats.plain(DARK, 0.0)).oriented_box(c - across * reach, c + across * reach, 1.7, 2.3)
	for side in [-1.0, 1.0]:
		for lr in [-1.0, 1.0]:
			var hinge: Vector3 = c + across * side * reach + wall_dir * lr * 0.85
			var dir: Vector3 = (across * side * 0.95 - wall_dir * lr * 0.3).normalized()
			bt.mb(Mats.wood()).oriented_box(hinge, hinge + dir * 0.8, 0.08, 2.0)
	bt.commit(root, "Gate passage", false)

## Two stone posts, a lintel under a little tiled roof and two oak leaves standing open toward the fields.
static func _gatehouse(a: Vector3, b: Vector3, thick: float, h: float) -> void:
	a.y = 0; b.y = 0
	var dir := (b - a).normalized()
	var mid := (a + b) / 2.0
	var across := dir.cross(Vector3.UP)
	if (mid - u(L.size / 2.0)).dot(across) < 0.0: across = -across   # the field side
	var post := 0.55; var top := maxf(h + 0.5, 2.6); var pt := thick + 0.3
	var bt := Batch.new()
	var stone := bt.mb(Mats.rubble())
	stone.oriented_box(a - dir * post * 0.5, a + dir * post * 0.5, pt, top)
	stone.oriented_box(b - dir * post * 0.5, b + dir * post * 0.5, pt, top)
	var keep := bt.xf
	bt.xf = Transform3D(Basis(), Vector3.UP * (top - 0.45))
	stone.oriented_box(a, b, pt, 0.45)   # the lintel
	bt.xf = keep
	bt.mb(Mats.roof()).oriented_gable(a - dir * post, b + dir * post, pt + 0.6, top, 0.55)
	var leaf := maxf(0.3, (a.distance_to(b) - post) / 2.0); var lh := minf(top - 0.5, 2.1)
	for hs in [[a + dir * post * 0.5, 1.0], [b - dir * post * 0.5, -1.0]]:
		var ld: Vector3 = (dir * hs[1] * 0.25 + across * 0.97).normalized()
		var hinge: Vector3 = hs[0] + across * (pt * 0.5)
		bt.mb(Mats.wood()).oriented_box(hinge, hinge + ld * leaf, 0.09, lh)
	_cut(bt.commit(root, "Gatehouse"))

## The covered wooden stairway: posts down both sides and a tiled roof over the passage.
static func _covered_way(cw: Dictionary) -> void:
	var H := 1.9
	var posts := Batch.new()
	var roof := Batch.new()
	var pm := posts.mb(Mats.wood())
	if cw.width > 0.0:
		var a := u(cw.a); var b := u(cw.b)
		var dir := (b - a).normalized()
		var n := Vector3.UP.cross(dir)
		var half: float = cw.width * S / 2.0
		var s := 0.3
		while s < a.distance_to(b):
			for side in [-1.0, 1.0]:
				var c: Vector3 = a + dir * s + n * side * (half - 0.1)
				pm.box(c - Vector3(0.09, 0, 0.09), c + Vector3(0.09, H, 0.09), true)
			s += 1.6
		roof.mb(Mats.roof()).oriented_gable(a, b, cw.width * S + 0.3, H, 0.8)
	else:
		var r: Rect2 = cw.rect
		var x0 := r.position.x * S; var x1 := r.end.x * S; var z0 := -r.end.y * S; var z1 := -r.position.y * S
		var z := z0 + 0.3
		while z < z1:
			for x in [x0 + 0.1, x1 - 0.1]:
				pm.box(Vector3(x - 0.09, 0, z - 0.09), Vector3(x + 0.09, H, z + 0.09), true)
			z += 1.6
		roof.mb(Mats.roof()).gable(Vector3(x0 - 0.1, 0, z0), Vector3(x1 + 0.1, H, z1), 0.8, 0.25)
	posts.commit(root, "CoveredWay")
	cw.roof = roof.commit(root, "CoveredRoof")

# ------------------------------------------------------------------ trees

static func _tree_parts(bt: Batch, bark: Color, leaf_a: Color, leaf_b: Color) -> Dictionary:
	return {
		"bark": bt.mb(Mats.plain(bark, 0.05)), "leaves": bt.mb(Mats.plain(leaf_a, 0.08)), "leaves2": bt.mb(Mats.plain(leaf_b, 0.08)),
		"ground": bt.mb(Mats.plain(Color(0.13, 0.19, 0.1), 0.05)), "stone": bt.mb(Mats.plain(Color(0.33, 0.33, 0.31), 0.15)),
	}

static func _chunk(chunks: Dictionary, at: Vector3) -> Batch:
	var key := Vector2i(floori(at.x / 12.0), floori(at.z / 12.0))
	if not chunks.has(key): chunks[key] = Batch.new()
	return chunks[key]

## The sprite-world town: trees as pixel-art sprites like the houses, not modelled ones.
static func _sprite_trees() -> bool:
	return L.id in SPRITE_TOWNS

const _TREE_SPRITES := ["tree_oak_autumn", "tree_beech_autumn", "tree_birch_autumn", "tree_chestnut"]
static func _tree_sprite(at: Vector3, sc: float, pine: bool, seed_v: int) -> void:
	var nm: String = "tree_fir" if pine else _TREE_SPRITES[seed_v % _TREE_SPRITES.size()]
	var tex: Texture2D = Mats.tex("res://sprites/Props/%s.png" % nm)
	if tex == null: return
	var sp := Sprite3D.new()
	sp.texture = tex
	var h := (5.2 if nm != "tree_birch_autumn" else 5.6) * sc
	sp.pixel_size = h / tex.get_height()
	sp.centered = false
	sp.offset = Vector2(-tex.get_width() / 2.0, 0)
	sp.shaded = false
	sp.flip_h = (seed_v / 7) % 2 == 1
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.rotation.x = -deg_to_rad(Fx.PITCH * 0.55)
	sp.add_to_group("ybill")
	sp.position = at
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sp)

static func _trees() -> void:
	var deep := L.id in Mats.WOODS
	var village := Mats.is_village(L.id)
	var chunks := {}
	for t in L.trees:
		var at := u(t.p)
		var seed_v := absi(int(t.p.x * 13 - t.p.y * 7))
		var rnd := NetRandom.new(seed_v)
		if _sprite_trees():
			_tree_sprite(at, t.sc, t.pine, seed_v)
			continue
		var bt := _chunk(chunks, at)
		bt.xf = Transform3D(Basis(), at)
		var dead: bool = not t.pine and deep and rnd.f() < 0.14
		var bark := Color(0.27, 0.26, 0.24) if dead else Color(0.2, 0.15, 0.11)
		if t.pine:
			Trees.spruce(_tree_parts(bt, bark, Trees.SPRUCE_A, Trees.SPRUCE_B), Vector3.ZERO, t.sc, rnd)
		else:
			Trees.broadleaf(_tree_parts(bt, bark, Trees.leaf_color(seed_v, 0), Trees.leaf_color(seed_v, 1)), Vector3.ZERO, t.sc, rnd, dead)
		if not village: Trees.undergrowth(_tree_parts(bt, bark, Color.BLACK, Color.BLACK), Vector3.ZERO, t.sc, rnd)
	for k in chunks: chunks[k].commit(root, "Trees")

## The world doesn't stop at the map's edge: beyond it grows thick, dark forest (thinning to a meadow strip
## around the villages). Roads that leave the map keep a clear lane through it. Scenery only.
static func _wilds() -> void:
	if L.get("painted") == true: return   # a painted scene is the whole picture
	if L.id in ["", "caves", "cellar", "crypt", "malcrypt", "tunnel", "gorge", "church", "sacristy", "draculhouse", "hillchurch", "viscri_church", "crit_church", "saschiz_church", "apold_church"]: return
	var village := Mats.is_village(L.id)
	var deep := L.id in Mats.WOODS
	var map_m := L.size * S
	var margin := 15.0
	var spacing := 2.4 if village else 1.9
	# exits: triggers near an edge, each keeps a lane open straight out of the map
	var lanes := []
	for e in L.exits:
		var m: Vector2 = e * S
		var dl := m.x; var dr := map_m.x - m.x; var dt := m.y; var db := map_m.y - m.y
		var best := minf(minf(dl, dr), minf(dt, db))
		if best > 4.0: continue
		lanes.append([m, Vector2.LEFT if best == dl else (Vector2.RIGHT if best == dr else (Vector2.UP if best == dt else Vector2.DOWN))])
	var bark := Color(0.13, 0.1, 0.08)
	var chunks := {}
	var rnd := NetRandom.new(hash(L.id) & 0x7fffffff)
	var x := -margin
	while x < map_m.x + margin:
		var z := -margin
		while z < map_m.y + margin:
			var px := x + (rnd.f() - 0.5) * spacing * 0.8
			var pz := z + (rnd.f() - 0.5) * spacing * 0.8
			z += spacing
			var ox := maxf(0.0, maxf(-px, px - map_m.x)); var oz := maxf(0.0, maxf(-pz, pz - map_m.y))
			var outside := sqrt(ox * ox + oz * oz)
			if outside < (4.5 if village else 0.8): continue
			if village and outside < 8.0 and rnd.f() < 0.6: continue   # a ragged forest edge
			var in_lane := false
			for ln in lanes:
				var rel: Vector2 = Vector2(px, pz) - ln[0]
				var along := rel.dot(ln[1])
				if along > -2.0 and absf(rel.x * ln[1].y - rel.y * ln[1].x) < 3.2 + along * 0.05:
					in_lane = true
					break
			if in_lane: continue
			var at := Vector3(px, 0, -pz)
			var bt := _chunk(chunks, at)
			var sc := 0.85 + rnd.f() * 0.5
			if _sprite_trees():
				_tree_sprite(at, sc, rnd.f() < 0.3, int(absf(px) * 97.0 + absf(pz) * 31.0))
				continue
			if rnd.f() < (0.5 if deep else 0.3):
				Trees.spruce(_tree_parts(bt, bark, Trees.SPRUCE_A, Trees.SPRUCE_B), at, sc, rnd, true)
			else:
				var seed_w: int = int(absf(px) * 97.0 + absf(pz) * 31.0)
				var ca: Color = Trees.leaf_color(seed_w, 0) * (0.8 if deep else 1.0)
				var cb: Color = Trees.leaf_color(seed_w, 1) * (0.8 if deep else 1.0)
				ca.a = 1.0; cb.a = 1.0
				Trees.broadleaf(_tree_parts(bt, bark, ca, cb), at, sc, rnd, false, true)
		x += spacing
	var _t0 := Time.get_ticks_msec()
	for k in chunks: chunks[k].commit(root, "Wilds")
	if OS.has_environment("PROF"): print("wilds commit ms ", Time.get_ticks_msec() - _t0, " chunks ", chunks.size())


## Grass tufts and wildflowers scattered over open ground, kept off roads, buildings and trees (a coarse grid of
## occupied cells is marked first, so this stays cheap).
static func _meadow() -> void:
	if L.get("painted") == true: return
	if L.id == "sighisoara": return
	if not (Mats.is_village(L.id) or L.id in ["stana", "vineyard", "hills", "ieleridge", "biertanfort"]): return
	var cell := 1.45
	var map_m := L.size * S
	var nx := int(map_m.x / cell) + 1; var nz := int(map_m.y / cell) + 1
	var taken := PackedByteArray(); taken.resize(nx * nz)
	var mark := func(cx: float, cz: float, r: float) -> void:   # metres
		for i in range(maxi(0, int((cx - r) / cell)), mini(nx, int((cx + r) / cell) + 1)):
			for j in range(maxi(0, int((cz - r) / cell)), mini(nz, int((cz + r) / cell) + 1)):
				taken[i * nz + j] = 1
	for b in L.blocks:
		var rad := (maxf(b.size.x, b.size.y) * 0.5 + 24.0) * S
		mark.call(b.c.x * S, b.c.y * S - b.size.y * S * 0.5, rad)
	for t in L.trees: mark.call(t.p.x * S, t.p.y * S, 9.0 * t.sc * S)
	for r in L.cobbles: mark.call(r.get_center().x * S, r.get_center().y * S, (maxf(r.size.x, r.size.y) * 0.5 + 10.0) * S)
	for road in L.roads:
		var pts: Array = road.pts
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]; var c: Vector2 = pts[i + 1]
			var n := maxi(1, int(a.distance_to(c) * S / (cell * 0.6)))
			for k in n + 1:
				var q: Vector2 = a.lerp(c, k / float(n))
				mark.call(q.x * S, q.y * S, road.width * 0.5 * S + 0.5)
	for d in L.decors:
		if is_instance_valid(d): mark.call(d.pos.x * S, d.pos.y * S, maxf(d.radius, 14.0) * S + 0.3)
	for pr in L.props:
		if is_instance_valid(pr): mark.call(pr.pos.x * S, pr.pos.y * S, 0.9)
	var is_autumn := L.id == "apold"
	var greens := [Color(0.46, 0.44, 0.18), Color(0.55, 0.46, 0.20), Color(0.38, 0.40, 0.16), Color(0.58, 0.42, 0.18)] if is_autumn else [Color(0.2, 0.36, 0.13), Color(0.27, 0.45, 0.16), Color(0.36, 0.5, 0.2), Color(0.45, 0.5, 0.24)]
	var flowers := [Color(0.88, 0.86, 0.78), Color(0.62, 0.48, 0.72), Color(0.82, 0.68, 0.3)]   # late October: yarrow, autumn crocus, the last hawkweed
	var rnd := NetRandom.new(hash(L.id + "meadow") & 0x7fffffff)
	var chunks := {}
	for i in nx:
		for j in nz:
			if taken[i * nz + j] != 0: continue
			if rnd.f() < 0.25: continue
			var at := Vector3((i + rnd.f()) * cell, 0.0, -(j + rnd.f()) * cell)
			var bt := _chunk(chunks, at)
			bt.xf = Transform3D(Basis(), at)
			var gc: Color = greens[int(rnd.f() * greens.size()) % greens.size()]
			var m := bt.mb(Mats.plain(gc, 0.0))
			var blades := 4 + int(rnd.f() * 4.0)
			for k in blades:
				var ang := rnd.f() * TAU
				var dir := Vector3(cos(ang), 0, sin(ang))
				var side := Vector3(-dir.z, 0, dir.x) * 0.06
				var base := dir * (0.05 + rnd.f() * 0.24)
				var h := 0.28 + rnd.f() * 0.28
				var tip := base + dir * (0.05 + rnd.f() * 0.08) + Vector3(0, h, 0)
				m.tri(base - side, base + side, tip)
			if not is_autumn and rnd.f() < 0.035:
				var fc: Color = flowers[int(rnd.f() * flowers.size()) % flowers.size()]
				var fp := Vector3((rnd.f() - 0.5) * 0.4, 0, (rnd.f() - 0.5) * 0.4)
				var fh := 0.18 + rnd.f() * 0.08
				var stem := bt.mb(Mats.plain(Color(0.22, 0.38, 0.14), 0.0))
				stem.tri(fp + Vector3(-0.01, 0, 0), fp + Vector3(0.01, 0, 0), fp + Vector3(0, fh, 0))
				var pm := bt.mb(Mats.plain(fc, 0.0))
				var ctr := fp + Vector3(0, fh, 0)
				for p_idx in 5:
					var pa := (p_idx / 5.0) * TAU + rnd.f() * 0.3
					var pdir := Vector3(cos(pa), 0, sin(pa))
					var pside := Vector3(-pdir.z, 0, pdir.x) * 0.025
					var ptip := ctr + pdir * 0.065 + Vector3(0, 0.022, 0)
					pm.tri(ctr - pside, ctr + pside, ptip)
	for k in chunks: chunks[k].commit(root, "Meadow", false)


## Salt-mine caves (Salina Turda): stalagmites and pale salt-crystal clusters standing along the walls, loose chips
## and pebbles on the floor.
static func _cave_dressing() -> void:
	if not L.id in Mats.SALT_LEVELS or L is PaintedLevel: return
	var cell := 1.2
	var map_m := L.size * S
	var nx := int(map_m.x / cell) + 1; var nz := int(map_m.y / cell) + 1
	var wall := PackedByteArray(); wall.resize(nx * nz)
	var near := PackedByteArray(); near.resize(nx * nz)
	for b in L.blocks:
		if not b.solid: continue
		var x0: float = (b.c.x - b.size.x * 0.5) * S; var x1: float = (b.c.x + b.size.x * 0.5) * S
		var z1: float = b.c.y * S; var z0: float = (b.c.y - b.size.y) * S
		for i in range(maxi(0, int(x0 / cell)), mini(nx, int(x1 / cell) + 1)):
			for j in range(maxi(0, int(z0 / cell)), mini(nz, int(z1 / cell) + 1)): wall[i * nz + j] = 1
	for i in nx:
		for j in nz:
			if wall[i * nz + j] == 0: continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var a: int = i + d.x; var c: int = j + d.y
				if a >= 0 and c >= 0 and a < nx and c < nz and wall[a * nz + c] == 0: near[a * nz + c] = 1
	var taken := {}
	for pr in L.props:
		if is_instance_valid(pr): taken[Vector2i(int(pr.pos.x * S / cell), int(pr.pos.y * S / cell))] = 1
	for d in L.decors:
		if is_instance_valid(d): taken[Vector2i(int(d.pos.x * S / cell), int(d.pos.y * S / cell))] = 1
	var rnd := NetRandom.new(hash(L.id + "cave") & 0x7fffffff)
	var chunks := {}
	var salts := [Color(0.62, 0.55, 0.46), Color(0.55, 0.48, 0.4), Color(0.66, 0.5, 0.36), Color(0.7, 0.64, 0.56)]
	for i in nx:
		for j in nz:
			if wall[i * nz + j] != 0 or taken.has(Vector2i(i, j)): continue
			var at := Vector3((i + rnd.f()) * cell, 0.0, -(j + rnd.f()) * cell)
			var is_near := near[i * nz + j] != 0
			var bt := _chunk(chunks, at)
			bt.xf = Transform3D(Basis(), at)
			var r := rnd.f()
			if is_near and r < 0.22:   # stalagmites, a tall one among smaller
				var sc: Color = salts[int(rnd.f() * salts.size()) % salts.size()]
				var m := bt.mb(Mats.plain(sc, 0.1))
				m.cone(Vector3(0, 0, 0), 0.22 + rnd.f() * 0.16, 0.7 + rnd.f() * 0.9, 7)
				m.cone(Vector3(0.3, 0, 0.12), 0.14, 0.35 + rnd.f() * 0.3, 6)
				m.cone(Vector3(-0.22, 0, -0.18), 0.12, 0.3 + rnd.f() * 0.3, 5)
			elif is_near and r < 0.3:   # a cluster of pale salt crystals, faintly glowing
				var cm := bt.mb(Mats.plain(Color(0.8, 0.72, 0.62), 0.5, Color(0.2, 0.15, 0.1)))
				for k in 4:
					cm.cone(Vector3((rnd.f() - 0.5) * 0.45, 0, (rnd.f() - 0.5) * 0.45), 0.07 + rnd.f() * 0.05, 0.25 + rnd.f() * 0.3, 4)
			elif r < 0.07:   # chips and pebbles
				var pm := bt.mb(Mats.plain(salts[int(rnd.f() * salts.size()) % salts.size()] * 0.8, 0.05))
				for k in 3 + int(rnd.f() * 3.0):
					pm.cone(Vector3((rnd.f() - 0.5) * 0.7, 0, (rnd.f() - 0.5) * 0.7), 0.05 + rnd.f() * 0.07, 0.05 + rnd.f() * 0.06, 5)
	for k in chunks: chunks[k].commit(root, "CaveDressing", false)
