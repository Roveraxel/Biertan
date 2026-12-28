## One long recording playing: a tune, the bed of a place, the fire, Lorena's voice. In the browser the page itself plays it
## from sound/ (tools/web_shell.html, biertanTape), a little at a time: Godot's web build unpacks a whole tune into memory each
## time it starts, 60 MB and more, and never lets go of it (found 2026-12-28). Elsewhere it is an ordinary player.
class_name Tape
extends Node

static var _count := 0
static var _known := {}

var id := 0
var playing := false
var what := ""           # "music_sat", "voice/saschiz_0"
var _own: AudioStreamPlayer
var _told := -1.0        # the loudness the page was last told
var _look := 0.0

func _init() -> void:
	id = _count
	_count += 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"): return
	_own = AudioStreamPlayer.new()
	add_child(_own)

static func path(name: String) -> String:
	for ext in ["ogg", "mp3"]:
		if ResourceLoader.exists("res://audio/%s.%s" % [name, ext]): return "res://audio/%s.%s" % [name, ext]
	return ""

static func has(name: String) -> bool:
	if not OS.has_feature("web"): return path(name) != ""
	if _known.is_empty():
		for n: String in ScenePacks._build().get("sound", []): _known[n] = true
	return _known.has(name)

## anywhere: start at some point of it, so that a bed does not always open the same way.
func play(name: String, loop: bool, anywhere := false) -> void:
	what = name; playing = true; _told = -1.0
	if _own == null:
		JavaScriptBridge.eval("window.biertanTape.play(%d,'%s','%s',%s,%s)" % [id, name, ScenePacks._build().get("v", "0"), str(loop).to_lower(), str(anywhere).to_lower()])
		return
	var clip: AudioStream = load(path(name))
	clip.set("loop", loop)
	_own.stream = clip
	_own.play(randf() * clip.get_length() if anywhere else 0.0)

func stop() -> void:
	if not playing: return
	playing = false
	if _own: _own.stop()
	else: JavaScriptBridge.eval("window.biertanTape.stop(%d)" % id)

func loudness(v: float) -> void:
	if _own: _own.volume_db = linear_to_db(maxf(v, 0.0001)); return
	if absf(v - _told) < 0.004 and not (v == 0.0 and _told > 0.0): return
	_told = v
	JavaScriptBridge.eval("window.biertanTape.loud(%d,%.3f)" % [id, v])

func _process(dt: float) -> void:
	if not playing: return
	if _own:
		playing = _own.playing
		return
	_look -= dt
	if _look > 0.0: return
	_look = 0.15
	playing = bool(JavaScriptBridge.eval("window.biertanTape.on(%d)" % id))
