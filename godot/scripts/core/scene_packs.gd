## The big modelled pictures travel apart from the game: one scene_<name>.pck per act beside index.pck, fetched the first
## time the hunter goes there (and quietly ahead of time, while he is still one place behind). Built by
## tools/pack_scenes.gd. Away from the web everything is on the disk already and this does nothing.
class_name ScenePacks
extends RefCounted

const OF := {"stana": "stana", "road_stretch": "road", "sighisoara": "sig_city", "viscri": "viscri", "crypt": "viscri", "crit": "crit", "critforest": "crit", "saschiz": "saschiz", "uriasi": "saschiz", "cloasterf": "saschiz",
	"sapartoc": "sapartoc", "apold": "sapartoc", "cris": "cris", "crisforest": "cris", "malancrav": "cris", "belltower": "cris",
	"richisvillage": "richis", "richisforest": "richis", "ieleridge": "richis", "copsa": "copsa",
	"biertanfort": "biertan", "gorge": "biertan", "vineyard": "wolf", "forest": "wolf", "tunnel": "wolf", "winter1507": "winter"}
## Which folders of sprites/Scenes each pack holds. The insides of the churches (halls) stay in the game itself.
const HOLDS := {"stana": ["stana"], "road": ["road"], "sig_city": ["sig_city"], "viscri": ["viscri"], "crit": ["crit", "critforest"], "saschiz": ["saschiz", "uriasi", "cloasterf"],
	"sapartoc": ["sapartoc", "apold"], "cris": ["cris", "crisforest", "malancrav", "belltower"], "richis": ["richisvillage", "richisforest", "ieleridge"], "copsa": ["copsa"],
	"biertan": ["biertanfort", "gorge"], "wolf": ["vineyard", "forest", "tunnel"],
	"winter": ["apoldw"]}
const AHEAD := {"stana": ["sig_city"], "sighisoara": ["road", "viscri"], "viscri": ["road", "crit"], "crit": ["road", "saschiz"], "saschiz": ["road", "sapartoc"],
	"sapartoc": ["road"], "apold": ["road", "cris"], "cris": ["richis"], "richisvillage": ["copsa", "biertan"], "biertanfort": ["wolf"], "hillchurch": ["winter"]}

## Not a place: the music (all but the title's), the beds and the narrator. Fetched while the hunter reads the menu.
const SOUND := "sound"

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
	if await _fetch(SOUND, Callable()): Audio.sound_came()

static func ahead(level_id: String) -> void:
	if not OS.has_feature("web"): return
	if not _have.has(SOUND) and await _fetch(SOUND, Callable()): Audio.sound_came()
	for pack: String in AHEAD.get(level_id, []): await _fetch(pack, Callable())

static func _fetch(pack: String, progress: Callable) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if _have.has(pack): return true
	if _busy.has(pack):   # already on its way: wait for it
		while _busy.has(pack):
			_tell(pack, progress)
			await tree.create_timer(0.1).timeout
		return _have.has(pack)
	_busy[pack] = null
	await tree.process_frame   # the game may still be setting itself up
	var file := "scene_%s.pck" % pack
	# ?v=: the browser must not pair a new game with a pack it kept from the last one
	var url := str(JavaScriptBridge.eval("new URL('%s?v=%s', window.location.href).href" % [file, _build().get("v", "0")]))
	for attempt in 3:
		var http := HTTPRequest.new()
		http.download_chunk_size = 1 << 21
		http.accept_gzip = false   # GitHub sends the packs gzipped and the browser has already unpacked them: a second time fails (2026-12-27)
		tree.root.add_child(http)
		_busy[pack] = http
		var answer := [-1, 0, PackedByteArray()]
		http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray): answer[0] = result; answer[1] = code; answer[2] = body)
		if http.request(url) == OK:
			var got := 0; var still := 0.0
			while answer[0] == -1 and still < 25.0:   # nothing for 25 s: hang up and ask again
				_tell(pack, progress)
				await tree.create_timer(0.1).timeout
				still = still + 0.1 if http.get_downloaded_bytes() == got else 0.0
				got = http.get_downloaded_bytes()
		http.queue_free()
		if answer[0] == HTTPRequest.RESULT_SUCCESS and answer[1] == 200:
			var path := "/tmp/" + file   # in memory: the browser keeps its own copy of the download
			var f := FileAccess.open(path, FileAccess.WRITE)
			if f:
				f.store_buffer(answer[2]); f.close()
				if ProjectSettings.load_resource_pack(path): _have[pack] = true
		if _have.has(pack): break
		await tree.create_timer(1.0).timeout
	_busy.erase(pack)
	if not _have.has(pack): push_warning("could not fetch " + file)
	return _have.has(pack)

## data/build.json, written by tools/pack_scenes.gd: {"v": which build this is, "sizes": {pack: bytes}}.
static func _build() -> Dictionary:
	if _about.is_empty() and FileAccess.file_exists("res://data/build.json"): _about = JSON.parse_string(FileAccess.get_file_as_string("res://data/build.json"))
	return _about

static func _tell(pack: String, progress: Callable) -> void:
	var http: HTTPRequest = _busy.get(pack)
	if not progress.is_valid() or not is_instance_valid(http): return
	var whole := float(_build().get("sizes", {}).get(pack, 0))   # the server only tells the size of the squeezed file
	if whole > 0.0: progress.call(minf(1.0, http.get_downloaded_bytes() / whole))
