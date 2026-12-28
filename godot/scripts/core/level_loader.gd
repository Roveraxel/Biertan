## Moves between levels with a fade and sets each one up: camera, music, the hour, the market stall, autosave.
## Autoloaded as Loader.
extends Node

const MUSIC := {
	"music_hub": ["hub", "richis", "mosna", "sighisoara", "viscri", "crit", "saschiz", "sapartoc", "apold", "cris", "malancrav", "richisvillage", "copsa"],
	"music_forest": ["forest", "critforest", "crisforest", "richisforest", "ieleridge", "uriasi", "walls", "biertanfort", "hillchurch", "cloasterf"],
	"music_boss": ["arena"], "music_hills": ["hills"], "music_cave": ["caves", "cellar", "cellar2", "cellar3", "crypt", "malcrypt", "tunnel"],
	"music_muma": ["hollow"], "music_vineyard": ["vineyard"], "music_balaur": ["gorge"],
	"music_biertan": ["biertan"], "music_vlad": ["church", "sacristy"],
}

## True while the level the game opens with is being built: a test drop, not an arrival by road.
var direct_start := false

func exists(level_id: String) -> bool:
	return ResourceLoader.exists("res://scripts/levels/%s.gd" % level_id)

## Go to a level; `at` (map pixels) overrides its own spawn point.
func goto_level(level_id: String, at = null) -> void:
	if G.transitioning: return
	if not exists(level_id):
		Hud.toast("The road to '%s' is not open yet." % level_id)
		return
	G.transitioning = true
	await Hud.fade_to(1.0, 0.35)
	var from := G.current
	var side_door: bool = level_id in ["hillchurch"] or level_id.ends_with("_church") or G.ROAD.get(level_id, level_id) == from   # a church, cellar or house of the same place: no recap yet
	if not side_door and G.RECAP_AFTER.has(from) and G.side_has(G.RECAP_AFTER[from]) and not G.side_has("recap_" + from) and not G.instant:
		G.side_add("recap_" + from)
		await G.show_story("recap_" + from)   # the story so far, on the road between villages
	var act := _act_card(level_id)
	if act != "" and not G.instant:
		G.side_add(act)
		await G.show_story(act)   # a new act begins: its title card
	var dest := level_id
	if at == null and not G.instant and from != "road_stretch":
		var route := "%s_%s" % [from, level_id]
		if route in ["sighisoara_viscri", "viscri_crit", "crit_saschiz", "saschiz_sapartoc", "sapartoc_apold", "apold_cris"] and not G.side_has("road_" + level_id):
			var rs: GDScript = load("res://scripts/levels/road_stretch.gd")
			rs.set("route_key", route)
			rs.set("next_dest", level_id)
			dest = "road_stretch"
	unload()
	if card != "": Hud.loading(card)   # a level asked for its own line on the black screen (a stair, a door)
	elif dest == "road_stretch": Hud.loading("On the road...", "%s to %s" % [_pretty(from), _pretty(level_id)], "The road", "road")
	else: Hud.loading("On the road...", _pretty(from), _pretty(level_id), level_id)
	card = ""
	await get_tree().process_frame   # let the old level go
	await get_tree().process_frame   # and let the line reach the screen before the build blocks it
	_from_p = 0.0
	if not await ScenePacks.need(dest, func(k: float): _from_p = 0.7; Hud.load_progress(k * 0.7)):
		if from == "" or not exists(from) or not await ScenePacks.need(from):   # nowhere to put him: back to the title page, which says so
			Hud.loading("")
			G.state = G.State.TITLE
			Hud.msg = "The pictures of this place did not arrive. Check the connection and try again."; Hud.msg_t = 12.0
			await Hud.fade_to(0.0, 0.35)
			G.transitioning = false
			return
		Hud.toast("The road was washed out. Try again.")
		dest = from; at = null
	_gen += 1
	var gen := _gen
	_progress_ms = Time.get_ticks_msec()
	_watchdog(gen, from)
	await enter(dest, at, true)
	_done_gen = gen
	Hud.loading("")
	G.state = G.State.PLAY
	await Hud.fade_to(0.0, 0.35)
	G.transitioning = false

## A line for the next loading screen instead of the road card; cleared once used.
var card := ""
var _gen := 0
var _from_p := 0.0   # how much of the bar the download took
var _done_gen := 0
var _progress_ms := 0

const NAMES := {"stana": "The stână", "sighisoara": "Sighișoara", "viscri": "Viscri", "crit": "Criț", "saschiz": "Saschiz", "sapartoc": "Șapartoc",
	"apold": "Apold", "cris": "Criș", "malancrav": "Mălâncrav", "richisvillage": "Richiș", "biertanfort": "Biertan", "road_stretch": "The road",
	"critforest": "The forest above Criț", "crisforest": "The forest of Criș", "richisforest": "The wood above Richiș", "uriasi": "The giants’ fortress",
	"ieleridge": "The ridge", "gorge": "The gorge", "vineyard": "The vineyards", "forest": "The Wolf Forest", "tunnel": "Under the hills",
	"hillchurch": "The Church on the Hill", "draculhouse": "Casa Vlad Dracul", "sacristy": "The church of Biertan", "crypt": "Under the churchyard", "malcrypt": "The crypt",
	"cellar": "The smoke-cellar", "cellar2": "The burrows", "cellar3": "The captain’s hall", "viscri_church": "The church of Viscri", "crit_church": "The church of Criț",
	"saschiz_church": "The church of Saschiz", "apold_church": "The church of Apold", "winter1507": "Apold, 1507", "tintower": "The Tinsmiths’ Tower", "belltower": "The church tower", "cloasterf": "The inn at Cloașterf", "copsa": "Copșa Mare"}

func _pretty(id: String) -> String:
	if id == "": return ""
	return NAMES.get(id, id.capitalize())

func _stage(p: float) -> void:
	if G.side_has("test_slowload"): await get_tree().create_timer(2.5).timeout   # testing: hold each stage so the loading screen can be looked at
	_progress_ms = Time.get_ticks_msec()
	Hud.load_progress(_from_p + (1.0 - _from_p) * p)

## If a level's build errors out, the script stops half way and the screen would stay black on "On the road...".
## This notices, puts the hunter back where he came from and lets the game go on.
func _watchdog(gen: int, from: String) -> void:
	while true:
		await get_tree().create_timer(8.0, true, false, true).timeout
		if _done_gen == gen or _gen != gen: return
		if Time.get_ticks_msec() - _progress_ms < 7000: continue   # still moving: a slow machine is not a broken level
		break
	push_warning("Level build did not finish; returning to " + from)
	unload()
	if from != "" and exists(from): enter(from, null)
	Hud.loading("")
	G.state = G.State.PLAY
	Hud.toast("The road was washed out. Try again.")
	await Hud.fade_to(0.0, 0.35)
	G.transitioning = false

func unload() -> void:
	if is_instance_valid(G.level):
		G.level.get_parent().remove_child(G.level)
		G.level.queue_free()
	G.level = null
	G.boss = null
	G.current = ""

func enter(level_id: String, at = null, staged := false) -> void:
	var script: GDScript = load("res://scripts/levels/%s.gd" % level_id)
	var level: Level = script.new()
	level.id = level_id
	level.name = "Level " + level_id
	G.current = level_id
	G.side_add("seen_" + level_id)   # the map lets him travel back to places he has been
	G.level = level
	G.midnight_done = false
	get_tree().current_scene.add_child(level)
	if staged: await _stage(0.05); await get_tree().process_frame
	level.build()
	if staged: await _stage(0.45); await get_tree().process_frame
	_add_stall(level)
	Road.dress(level)
	_clear_quest_spots(level)
	if level is Village: level.compact()
	LayoutEdit.stamp_solids(level)
	LayoutScene.apply(level)   # a hand-arranged layout (levels/layout/<id>.scn) overrules the generator
	LayoutEdit.apply(level)   # the player's own edits (F4 layout editor) go on top
	if level.has_method("after_layout"): level.after_layout()   # things placed in final coordinates (after compact and the baked layout)
	if staged: await _stage(0.6); await get_tree().process_frame
	_tidy(level)
	WorldBuilder.build(level)
	if staged: await _stage(0.95); await get_tree().process_frame
	level.built = true

	var p: Player = G.player
	p.pos = at if at != null else level.spawn
	p.vel = Vector2.ZERO
	p.madness = 0.0; p.blood = 0.0; p.vamp_t = 0.0; p.haste_t = 0.0
	get_tree().current_scene.snap_camera()

	for track in MUSIC:
		if level_id in MUSIC[track]: Audio.set_music(track, -9.0)
	if level_id == "richis": G.visited_richis = true
	if level_id == "mosna": G.visited_mosna = true
	if level_id == "biertan": G.visited_biertan = true
	if Mats.is_village(level_id):
		G.dusk = 0.45
		G.save_game()
	elif level_id == "hills" and G.dusk < 0.2: G.dusk = 0.2
	elif level_id == "vineyard" and G.dusk < 0.45: G.dusk = 0.45
	elif level_id == "forest" and G.dusk < 0.15: G.dusk = 0.15
	WorldBuilder.apply_darkness(level)
	if is_instance_valid(G.player): G.player.unarmed = false; G.player.guise = ""
	level.on_enter()
	_azorel_at_heel(level)
	Hud.banner(level.title, level.subtitle)
	Narration.arrive(level_id)
	ScenePacks.ahead(level_id)

## Azorel goes everywhere with the hunter after the high pasture (unless a place walks him itself).
## Last pass before the world is drawn (audit 2026-12-17): no tree or grave on a road, no tree crowding a prop, no house inside another.
func _tidy(level: Level) -> void:
	if not level.has_method("near_road"): return
	level.trees.assign(level.trees.filter(func(t: Dictionary) -> bool: return not level.near_road(t.p, 40.0)))
	for d in level.decors.duplicate():
		if is_instance_valid(d) and str(d.sprite_name).begins_with("grave") and level.near_road(d.pos, 30.0):
			level.decors.erase(d)
			d.queue_free()
	# no tree crowding something the hunter has to walk up to
	var reach: Array = level.props.filter(func(p: Prop) -> bool: return is_instance_valid(p) and p.kind in ["npc", "task", "clue"])
	level.trees.assign(level.trees.filter(func(t: Dictionary) -> bool:
		for p in reach:
			if p.pos.distance_to(t.p) < 11.0 * t.sc + 30.0: return false
		return true))
	# a house standing wholly inside another one (source maps have a few): keep the bigger
	var LC = load("res://scripts/core/layout_check.gd")
	var houses: Array = level.blocks.filter(func(b: Dictionary) -> bool: return b.solid and b.style == "house")
	for i in houses.size():
		for j in houses.size():
			if i == j: continue
			var a: Dictionary = houses[i]; var c: Dictionary = houses[j]
			if not level.blocks.has(a) or not level.blocks.has(c): continue
			if a.size.x * a.size.y > c.size.x * c.size.y: continue
			if a.c.distance_to(c.c) > (a.size.length() + c.size.length()) * 0.6: continue
			var inside := 0
			for q in LC._corners(a):
				if LC._solid_at_block(c, q): inside += 1
			if inside >= 4:
				if a.has("shape") and is_instance_valid(a.shape): a.shape.queue_free()
				level.blocks.erase(a)

func _azorel_at_heel(level: Level) -> void:
	if level.id in ["stana", "hillchurch", "winter1507", "tintower", "belltower"] or ("follower" in level and level.follower != null): return
	var a := level.prop_by_id("azorel")
	if a == null: a = level.add_prop("npc", "azorel", "Azorel", level.spawn + Vector2(-60, 40), "E   Azorel", Color("d8d0c0"))
	a.pos = G.player.pos + Vector2(-60, 40)
	a.follow(true)

## A market stall by the troiță of every village on the road: the shop sits where people already stop.
func _add_stall(level: Level) -> void:
	if not Shop.STALLS.has(level.id): return
	var st: Dictionary = Shop.STALLS[level.id]
	var c := level.spawn
	for p in level.props:
		if p.kind == "troita":
			c = p.pos
			break
	var at := c + Vector2(150, 40)
	for i in 40:
		var a := i * PI / 8.0; var r := 360.0 + (i / 16) * 140.0   # near the troiță, but with room between them
		var q := c + Vector2(cos(a), -sin(a)) * r
		if level.is_free(q, 170.0) and level.is_free(q + Vector2(0, -40), 90.0) and level.is_free(q + Vector2(0, 110), 60.0) and not level.hidden_by_building(q) and not _on_road(level, q, 130.0) and not _near_cellar(level, q, 340.0):
			at = q
			break
	if at == c + Vector2(150, 40):   # nothing roomy: take the first spot that is merely free and clear of the cellar
		for i in 72:
			var a2 := i * PI / 12.0; var r2 := 300.0 + (i / 24) * 250.0
			var q2 := c + Vector2(cos(a2), -sin(a2)) * r2
			if level.is_free(q2, 100.0) and not _near_cellar(level, q2, 300.0) and not _on_road(level, q2, 100.0):
				at = q2
				break
	if level.spots.has("shop"): at = level.spots["shop"]   # a level that knows where its stall goes
	if not level.spots.has("shop_painted"): level.add_decor(at + Vector2(0, -34), "stall", 30.0)
	level.add_prop("npc", "shop_" + level.id, st.keeper, at, "E   Trade with " + st.keeper.split(",")[0])

func _near_cellar(level: Level, p: Vector2, d: float) -> bool:
	for b in level.blocks:
		if str(b.get("style", "")).begins_with("cellar") and b.c.distance_to(p) < d: return true
	return false

## A drawn road (cobbles or path) runs within pad of p: stalls keep off them.
func _on_road(level: Level, p: Vector2, pad: float) -> bool:
	for r in level.roads:
		var pts: Array = r.pts
		for i in pts.size() - 1:
			if Level.dist_to_segment(p, pts[i], pts[i + 1]) < float(r.width) / 2.0 + pad: return true
	return false

## Clutter never boxes in something you have to use: decorations standing on top of a person, a clue or a task
## keep their looks but lose their collision, so the spot can be walked up to from any side.
func _clear_quest_spots(level: Level) -> void:
	for d in level.decors:
		for p in level.props:
			if p.kind in ["npc", "task", "clue", "troita"] and d.pos.distance_to(p.pos) < 60.0:
				d.set_solid(false)
				break

## The title card of the act that starts on arriving at level_id, once each.
func _act_card(level_id: String) -> String:
	if level_id == "biertanfort" and not G.side_has("bt_arrive") and not G.side_has("act_2"): return "act_2"
	if level_id == "gorge" and G.side_has("bt_fled") and not G.side_has("act_3"): return "act_3"
	if level_id == "viscri" and VisQuest.taken() and not G.side_has("act_4"): return "act_4"
	return ""
