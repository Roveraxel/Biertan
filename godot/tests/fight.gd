## godot --headless --fixed-fps 60 -s tests/fight.gd -- <level> <end_level> [masher|careful] [flags] [max_frames] [hp] [potions]
## Plays painted floors as a person would: walks the mask with the movement keys, swings when something is in reach,
## drinks when low, no god mode. Prints health on each floor, falls, and time taken. masher stands and swings;
## careful steps back between swings and dodges when crowded.
extends SceneTree
var G; var Loader
var grid := AStarGrid2D.new(); var grid_for := ""
func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	_run()
func _keys(v: Vector2) -> void:
	for a in [["move_left", -v.x], ["move_right", v.x], ["move_up", -v.y], ["move_down", v.y]]:
		if a[1] > 0.05: Input.action_press(a[0], minf(1.0, a[1]))
		else: Input.action_release(a[0])
## The cells a hunter 16 units round covers.
func _body(L) -> Array:
	var out := [Vector2i.ZERO]
	for i in 16:
		var a := TAU * i / 16.0
		out.append(Vector2i(roundi(cos(a) * 16.0 / L.SX / L.CELL), roundi(sin(a) * 16.0 / L.SY / L.CELL)))
	return out
func _grid(L) -> void:
	var body := _body(L)
	grid_for = L.painting
	var img: Image = (load(L.mask) as Texture2D).get_image()
	if img.is_compressed(): img.decompress()
	img_m = img
	grid = AStarGrid2D.new()
	grid.region = Rect2i(0, 0, img.get_width(), img.get_height()); grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in img.get_height():
		for x in img.get_width():
			var ok := true
			for d in body:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x < 0 or q.y < 0 or q.x >= img.get_width() or q.y >= img.get_height() or img.get_pixelv(q).r < 0.5: ok = false
			if not ok: grid.set_point_solid(Vector2i(x, y))
var img_m: Image
func _clear(L, a: Vector2, b: Vector2) -> bool:   # no wall between
	for i in 13:
		var q := a.lerp(b, i / 12.0)
		var c := Vector2i(int(q.x / L.SX / L.CELL), int(q.y / L.SY / L.CELL)).clamp(Vector2i.ZERO, img_m.get_size() - Vector2i.ONE)
		if img_m.get_pixelv(c).r < 0.5: return false
	return true
## Keep only the floor joined to where he stands, so _cell() never picks a pocket he cannot leave.
func _flood(from: Vector2i) -> void:
	var seen := {from: true}; var q := [from]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if grid.region.has_point(n) and not grid.is_point_solid(n) and not seen.has(n): seen[n] = true; q.append(n)
	for y in grid.region.size.y:
		for x in grid.region.size.x:
			if not seen.has(Vector2i(x, y)): grid.set_point_solid(Vector2i(x, y))
func _cell(L, p: Vector2) -> Vector2i:
	var c := Vector2i(int(p.x / L.SX / L.CELL), int(p.y / L.SY / L.CELL))
	for r in 40:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r: continue
				var q := c + Vector2i(dx, dy)
				if grid.region.has_point(q) and not grid.is_point_solid(q): return q
	return c
func _run() -> void:
	G = root.get_node("G"); Loader = root.get_node("Loader")
	var Enemy = load("res://scripts/actors/enemy.gd"); var Interact = load("res://scripts/actors/interact.gd"); var Quests = load("res://scripts/core/quests.gd")
	var a := OS.get_cmdline_user_args()
	var careful: bool = a.size() > 2 and a[2] == "careful"
	G.instant = true
	await process_frame
	if a.size() > 3:
		for f in a[3].split(",", false): G.side_add(f)
	var max_f := int(a[4]) if a.size() > 4 else 30000
	G.state = G.State.PLAY
	Loader.enter(a[0])
	await process_frame
	if a.size() > 5: G.player.hp = float(a[5])
	if a.size() > 6: G.player.potions = int(a[6])
	var level := ""; var low := 100.0; var last := Vector2.ZERO; var still := 0; var path := PackedVector2Array(); var t0 := 0; var was := 0.0
	for f in max_f:
		await physics_frame
		if not is_instance_valid(G.level) or not is_instance_valid(G.player): continue
		var p = G.player
		if f % 900 == 0: print("   ..%ds %s px %d,%d hp %d state %s trans %s left %d dlg %s" % [f / 60, G.current, p.pos.x / 0.7, p.pos.y / 0.888, p.hp, G.state, G.transitioning, Enemy.all.size(), [G.dlg_speaker, G.dlg_idx, G.dlg_lines.size(), G.dlg_choices] if G.state == G.State.DIALOGUE else Quests.target()])
		if G.current != level:
			print("[%5.1fs] %s hp %d tinctures %d coins %d enemies %d" % [f / 60.0, G.current, p.hp, p.potions, p.coins, Enemy.all.size()])
			level = G.current; path = PackedVector2Array(); still = 0
			if level == a[1]: break
		if p.hp <= 0.0 or G.state not in [G.State.PLAY, G.State.DIALOGUE]:
			if p.hp <= 0.0:
				print("[%5.1fs] FELL in %s at px %d,%d, enemies left %d" % [f / 60.0, G.current, p.pos.x / G.level.SX, p.pos.y / G.level.SY, Enemy.all.size()])
				break
			continue
		if G.state == G.State.DIALOGUE:
			_keys(Vector2.ZERO)
			if f % 20 == 0:
				if G.choosing_now(): G.dlg_sel = 0
				G.advance_dialogue()
			continue
		if G.transitioning or not "painting" in G.level: continue
		if grid_for != G.level.painting:
			_grid(G.level); _flood(_cell(G.level, p.pos))
		if p.hp < 40.0 and p.potions > 0:
			print("[%5.1fs]   drinks at hp %d in %s" % [f / 60.0, p.hp, G.current]); p.drink()
		# nearest standing enemy
		var e = null; var ed := 1e9; var close := 0
		for x in Enemy.all:
			if not is_instance_valid(x) or x.hp <= 0.0 or x.state in ["idle", "dormant"] and x.pos.distance_to(p.pos) > 90.0: continue
			var d: float = x.pos.distance_to(p.pos)
			if d < 160.0 and not _clear(G.level, x.pos, p.pos): continue
			if d < 75.0: close += 1
			if d < ed: ed = d; e = x
		Input.action_release("attack"); Input.action_release("dodge")
		if e and ed < 150.0:
			var to: Vector2 = (e.pos - p.pos).normalized()
			if careful and close >= 3 and p.dodge_cd <= 0.0:
				_keys(-to); Input.action_press("dodge")
			elif ed < 88.0 and p.attack_cd <= 0.0:
				_keys(to); Input.action_press("attack")
			elif careful and ed < 70.0: _keys(-to)
			else: _keys(to if ed > 80.0 else to * 0.1)
			continue
		var goal: Vector2 = p.pos
		var tg: Array = Quests.target()
		if not tg.is_empty(): goal = tg[0]
		var st = null
		for n in get_nodes_in_group("interact"):
			if "id" in n and n.id == "stash": st = n
		if st and p.pos.x > st.pos.x - 420.0: goal = st.pos
		if p.pos.distance_to(goal) < 70.0 and f % 15 == 0:
			var n = Interact.nearest(p.pos)
			if n and not ("id" in n and n.id == "azorel"): n.interact()   # he would chat with the dog for ever
		if f % 12 == 0 or path.is_empty(): path = grid.get_point_path(_cell(G.level, p.pos), _cell(G.level, goal))
		var aim: Vector2 = goal
		if path.size() > 3: aim = Vector2((path[2].x + 0.5) * G.level.CELL * G.level.SX, (path[2].y + 0.5) * G.level.CELL * G.level.SY)
		if OS.has_environment("TRACE") and f % 20 == 0: print("T %d pos %d,%d goal %d,%d n %d aim %d,%d e %s ed %.0f" % [f, p.pos.x / G.level.SX, p.pos.y / G.level.SY, goal.x / G.level.SX, goal.y / G.level.SY, path.size(), aim.x / G.level.SX, aim.y / G.level.SY, e.state if e else "-", ed])
		_keys((aim - p.pos).normalized())
		if p.pos.distance_to(last) < 0.3: still += 1
		else: still = 0
		last = p.pos
		if still == 200: print("   dbg vel %s aim %s pos %s path %d cell %s goalcell %s frozen %s root %.1f e %s ed %.0f" % [p.vel, aim, p.pos, path.size(), _cell(G.level, p.pos), _cell(G.level, goal), p.frozen, p.root_t, e, ed], path.slice(0, 6))
		if still == 600: print("[%5.1fs] STUCK in %s at px %d,%d going to %s" % [f / 60.0, G.current, p.pos.x / G.level.SX, p.pos.y / G.level.SY, tg])
		if still > 600: break
	_keys(Vector2.ZERO)
	quit()
