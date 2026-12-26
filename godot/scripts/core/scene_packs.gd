## The big modelled pictures travel apart from the game: one scene_<name>.pck per act beside index.pck, fetched the first
## time the hunter goes there (and quietly ahead of time, while he is still one place behind). Built by
## tools/pack_scenes.gd. Away from the web everything is on the disk already and this does nothing.
class_name ScenePacks
extends RefCounted

const OF := {"stana": "stana", "road_stretch": "road", "sighisoara": "sig_city", "viscri": "viscri", "crypt": "viscri", "crit": "crit", "critforest": "crit", "saschiz": "saschiz", "uriasi": "saschiz",
	"sapartoc": "sapartoc", "apold": "sapartoc", "cris": "cris", "crisforest": "cris", "malancrav": "cris",
	"richisvillage": "richis", "richisforest": "richis", "ieleridge": "richis",
	"biertanfort": "biertan", "gorge": "biertan", "vineyard": "wolf", "forest": "wolf", "tunnel": "wolf"}
## Which folders of sprites/Scenes each pack holds. The insides of the churches (halls) stay in the game itself.
const HOLDS := {"stana": ["stana"], "road": ["road"], "sig_city": ["sig_city"], "viscri": ["viscri"], "crit": ["crit", "critforest"], "saschiz": ["saschiz", "uriasi"],
	"sapartoc": ["sapartoc", "apold"], "cris": ["cris", "crisforest", "malancrav"], "richis": ["richisvillage", "richisforest", "ieleridge"],
	"biertan": ["biertanfort", "gorge"], "wolf": ["vineyard", "forest", "tunnel"]}
const AHEAD := {"stana": ["sig_city"], "sighisoara": ["road", "viscri"], "viscri": ["road", "crit"], "crit": ["road", "saschiz"], "saschiz": ["road", "sapartoc"],
	"sapartoc": ["road"], "apold": ["road", "cris"], "cris": ["richis"], "richisvillage": ["biertan"], "biertanfort": ["wolf"]}

static var _have := {}
static var _busy := {}

## True once the pictures of this level can be loaded. `progress` is told how far the fetching is, 0..1.
static func need(level_id: String, progress := Callable()) -> bool:
	if not OS.has_feature("web") or not OF.has(level_id): return true
	return await _fetch(OF[level_id], progress)

static func ahead(level_id: String) -> void:
	if not OS.has_feature("web"): return
	for pack: String in AHEAD.get(level_id, []): await _fetch(pack, Callable())

static func _fetch(pack: String, progress: Callable) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if _have.has(pack): return true
	if _busy.has(pack):   # already on its way: wait for it
		while _busy.has(pack):
			_tell(_busy[pack], progress)
			await tree.create_timer(0.1).timeout
		return _have.has(pack)
	_busy[pack] = null
	await tree.process_frame   # the game may still be setting itself up
	var file := "scene_%s.pck" % pack
	var url := str(JavaScriptBridge.eval("new URL('%s', window.location.href).href" % file))
	for attempt in 3:
		var http := HTTPRequest.new()
		http.download_chunk_size = 1 << 21
		tree.root.add_child(http)
		_busy[pack] = http
		var answer := [-1, 0, PackedByteArray()]
		http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray): answer[0] = result; answer[1] = code; answer[2] = body)
		if http.request(url) == OK:
			while answer[0] == -1:
				_tell(http, progress)
				await tree.create_timer(0.1).timeout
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

static func _tell(http, progress: Callable) -> void:
	if not progress.is_valid() or not is_instance_valid(http): return
	var whole: int = http.get_body_size()
	if whole > 0: progress.call(http.get_downloaded_bytes() / float(whole))
