## The big modelled pictures travel apart from the game: one scene_<name>.pck for each place beside index.pck, fetched when
## the hunter goes there (or quietly ahead of time, while he is one place behind) and let go when he has left. Built by
## tools/pack_scenes.gd. Away from the web everything is on the disk already and this does nothing.
class_name ScenePacks
extends RefCounted

const OF := {"stana": "stana", "road_stretch": "road", "sighisoara": "sig_city", "viscri": "viscri", "crypt": "viscri", "crit": "crit", "critforest": "critforest", "saschiz": "saschiz", "uriasi": "uriasi", "cloasterf": "cloasterf",
	"sapartoc": "sapartoc", "apold": "apold", "cris": "cris", "crisforest": "crisforest", "malancrav": "malancrav", "belltower": "belltower",
	"richisvillage": "richisvillage", "richisforest": "richisforest", "ieleridge": "ieleridge", "copsa": "copsa",
	"biertanfort": "biertanfort", "gorge": "gorge", "vineyard": "vineyard", "forest": "forest", "tunnel": "tunnel", "winter1507": "apoldw"}
## One pack for each folder of sprites/Scenes named here. The insides of the churches (halls) stay in the game itself.
const HOLDS := ["stana", "road", "sig_city", "viscri", "crit", "critforest", "saschiz", "uriasi", "cloasterf", "sapartoc", "apold", "cris", "crisforest", "malancrav", "belltower",
	"richisvillage", "richisforest", "ieleridge", "copsa", "biertanfort", "gorge", "vineyard", "forest", "tunnel", "apoldw"]
## Where he can go on to from a place: fetched quietly while he is still here.
const AHEAD := {"stana": ["sig_city"], "sighisoara": ["road", "viscri"], "viscri": ["road", "crit"], "crit": ["critforest", "road", "saschiz"], "saschiz": ["uriasi", "road", "sapartoc"],
	"sapartoc": ["road", "apold"], "apold": ["road", "cris"], "cris": ["crisforest", "malancrav"], "malancrav": ["belltower", "richisvillage"], "richisvillage": ["richisforest", "ieleridge", "copsa"],
	"copsa": ["biertanfort"], "biertanfort": ["gorge"], "gorge": ["vineyard"], "vineyard": ["forest"], "forest": ["tunnel"], "hillchurch": ["apoldw"]}

## Not a place: the drawings of the map, the loading screens and the bestiary.
const BOOK := "book"

## A picture of a scene. In the web build it is one webp without its shrunken copies; those are made here.
static func picture(path: String) -> Texture2D:
	if not FileAccess.file_exists(path.get_basename() + ".webp"): return load(path)
	var im := pixels(path)
	im.generate_mipmaps()
	var tex := ImageTexture.create_from_image(im)
	tex.set_meta("path", path)
	return tex

static func pixels(path: String) -> Image:
	var im := Image.new()
	im.load_webp_from_buffer(FileAccess.get_file_as_bytes(path.get_basename() + ".webp"))
	if im.detect_alpha() != Image.ALPHA_NONE: im.fix_alpha_edges()
	return im

static var _before := ""   # the place he came from: he may step back

## Lets go of the packs of places left behind. The browser still has the download, so coming back is quick.
static func _tidy(level_id: String) -> void:
	if not OF.has(level_id) or level_id == "road_stretch": return   # indoors or on the way: he may step back, or on
	var keep: Array = [OF[level_id], _before, BOOK] + AHEAD.get(level_id, [])
	_before = OF[level_id]
	for pack: String in _have.keys():
		if pack in keep: continue
		var f := FileAccess.open(_path(pack), FileAccess.WRITE)
		if f: f.close()
		_have.erase(pack)

static func _path(pack: String) -> String: return "/tmp/" + _file(pack)
static func _file(pack: String) -> String: return "scene_%s.pck" % pack

static var _have := {}
static var _busy := {}
static var _about := {}

## True once the pictures of this level can be loaded. `progress` is told how far the fetching is, 0..1.
static func need(level_id: String, progress := Callable()) -> bool:
	if not OS.has_feature("web") or not OF.has(level_id): return true
	return await _fetch(OF[level_id], progress)

## While the title page is up: the place he will go on from (or the first one), then the sound. Whatever is asked for meanwhile goes first.
static func at_title(saved: String) -> void:
	if not OS.has_feature("web"): return
	await _fetch(OF.get(saved, "stana"), Callable())
	await _fetch(BOOK, Callable())

static func ahead(level_id: String) -> void:
	if not OS.has_feature("web"): return
	_tidy(level_id)
	await _fetch(BOOK, Callable())
	for pack: String in AHEAD.get(level_id, []): await _fetch(pack, Callable())

static func _fetch(pack: String, progress: Callable) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if _have.has(pack): return true
	if _busy.has(pack):   # already on its way: wait for it
		while _busy.has(pack):
			_tell(pack, progress)
			await tree.create_timer(0.1).timeout
		return _have.has(pack)
	_busy[pack] = 0.0
	await tree.process_frame   # the game may still be setting itself up
	# ?v=: the browser must not pair a new game with a pack it kept from the last one
	for attempt in 3:
		var file := _file(pack); var path := _path(pack)
		var url := str(JavaScriptBridge.eval("new URL('%s?v=%s', window.location.href).href" % [file, _build().get("v", "0")]))
		var whole := int(_build().get("sizes", {}).get(file, 0))
		JavaScriptBridge.eval("window.biertanPack.ask('%s', '%s', %d)" % [url, path, whole])
		var got := 0; var still := 0.0
		while got >= 0 and still < 25.0:   # nothing for 25 s: hang up and ask again
			await tree.create_timer(0.1).timeout
			var now := int(JavaScriptBridge.eval("window.biertanPack.got['%s']" % path))
			still = still + 0.1 if now == got else 0.0
			got = now
			_busy[pack] = 1.0 if got < 0 else got / maxf(1.0, whole)
			_tell(pack, progress)
		if got == -2 and ProjectSettings.load_resource_pack(path): _have[pack] = true
		if _have.has(pack): break
		await tree.create_timer(1.0).timeout
	_busy.erase(pack)
	if not _have.has(pack): push_warning("could not fetch " + _file(pack))
	return _have.has(pack)

## data/build.json, written by tools/pack_scenes.gd: {"v": which build this is, "sizes": {pack: bytes}}.
static func _build() -> Dictionary:
	if _about.is_empty() and FileAccess.file_exists("res://data/build.json"): _about = JSON.parse_string(FileAccess.get_file_as_string("res://data/build.json"))
	return _about

static func _tell(pack: String, progress: Callable) -> void:
	if progress.is_valid(): progress.call(float(_busy.get(pack, 0.0)))

