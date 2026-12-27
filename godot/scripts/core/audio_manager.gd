## Sound. Autoloaded as Audio: one-shot effects (with several takes each), sounds heard from somewhere in the
## world, music that crossfades, an ambient bed under it, footsteps, creature cries and far-off calls.
extends Node

const FADE := 1.6
const UNDER := ["caves", "cellar", "cellar2", "cellar3", "crypt", "malcrypt", "gorge", "tunnel"]
const HALLS := ["church", "sacristy", "hillchurch", "draculhouse"]
const WOODS := ["forest", "critforest", "crisforest", "richisforest", "hollow", "arena"]
const HIGH := ["stana", "ieleridge", "uriasi", "hills"]

## The bed of each kind of place, and how loud it lies under the music (the beds are all mastered at -30 LUFS).
const BEDS := {
	"village": ["amb_village", -4.0], "evening": ["amb_evening", -4.0], "woods": ["amb_forest", -2.0],
	"high": ["amb_ridge", -2.0], "under": ["amb_cave", -1.0], "hall": ["amb_church", -5.0],
}
## What is heard far off in each kind of place: sound, loudness, how often against the others.
const FAR := {
	"village": [["far_dog", -7.0, 3], ["far_rooster", -9.0, 2], ["crow", -15.0, 2], ["far_cow", -9.0, 1], ["far_bell", -9.0, 1]],
	"evening": [["far_dog", -6.0, 4], ["far_cow", -10.0, 1], ["far_bell", -9.0, 1], ["far_wolf", -11.0, 1]],
	"woods": [["crow", -13.0, 3], ["far_wolf", -9.0, 1], ["creak", -11.0, 2]],
	"high": [["far_sheep", -8.0, 3], ["crow", -15.0, 2], ["far_dog", -9.0, 2], ["far_wolf", -10.0, 1]],
	"under": [["drip", -6.0, 5], ["creak", -13.0, 1]],
	"hall": [["creak", -10.0, 1]],
}
## Places with a tune of their own, by the track they are asked for: [tune, extra dB]. "" is the title page.
const TUNES := {
	"music_hub": {
		"": ["music_doina", 1.5], "stana": ["music_doina", 1.5],
		"viscri": ["music_sat", 2.5], "crit": ["music_sat", 2.5], "sapartoc": ["music_sat", 2.5], "cris": ["music_sat", 2.5], "richisvillage": ["music_sat", 2.5],
	},
	"music_forest": {"ieleridge": ["music_iele", 3.0]},
}

var _clips := {}
var _takes := {}
var _music: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _amb: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []
var _vol := {}                 # player -> linear volume (players keep decibels)
var _music_target := 1.0
var _fire: AudioStreamPlayer       # the nearest burning brazier
var _amb_target := 0.0
var _amb_name := ""
var _step_t := 0.0
var _vocal_t := 0.0
var _far_t := 8.0
var _last := {}                # sound -> the take it played last
var muted := false

func set_muted(on: bool) -> void:
	muted = on
	AudioServer.set_bus_mute(0, on)

func toggle_mute() -> void:
	set_muted(not muted)
	Hud.toast("Sound muted" if muted else "Sound on")

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_N, KEY_F8]:
		toggle_mute()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = _player(); _music_b = _player(); _amb = _player(); _fire = _player()
	for i in 14: _pool.append(_player())
	if OS.has_feature("web") and JavaScriptBridge.eval("window.location.search.indexOf('mute=1') >= 0"):
		set_muted(true)

func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	add_child(p)
	_set_vol(p, 0.0)
	return p

func _set_vol(p: AudioStreamPlayer, v: float) -> void:
	_vol[p] = v
	p.volume_db = linear_to_db(maxf(v, 0.0001))

func _load(snd: String) -> AudioStream:
	if _clips.has(snd): return _clips[snd]
	var clip: AudioStream = null
	for ext in ["ogg", "mp3", "wav"]:
		var path := "res://audio/%s.%s" % [snd, ext]
		if ResourceLoader.exists(path):
			clip = load(path)
			break
	if clip or not OS.has_feature("web"): _clips[snd] = clip   # on the web it may still be on its way
	return clip

## The pack with the music and the voices has arrived: start what was asked for before it was here.
func sound_came() -> void:
	_amb_name = ""
	if _wanted[0] != "": set_music(_wanted[0], _wanted[1])

## A sound and its other takes: name, name_2, name_3 ...
func _variants(snd: String) -> Array:
	if _takes.has(snd): return _takes[snd]
	var list := []
	var first := _load(snd)
	if first: list.append(first)
	for i in range(2, 9):
		var c := _load("%s_%d" % [snd, i])
		if c == null: break
		list.append(c)
	_takes[snd] = list
	return list

func _free_player() -> AudioStreamPlayer:
	for p in _pool:
		if not p.playing: return p
	return null

func _looped(clip: AudioStream) -> AudioStream:
	if clip is AudioStreamOggVorbis or clip is AudioStreamMP3: clip.loop = true
	elif clip is AudioStreamWAV: clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return clip

## One of the takes, never the same one twice running.
func _take(snd: String, takes: Array) -> AudioStream:
	var i := randi() % takes.size()
	if takes.size() > 1 and i == _last.get(snd, -1): i = (i + 1 + randi() % (takes.size() - 1)) % takes.size()
	_last[snd] = i
	return takes[i]

func sfx(snd: String, db := 0.0, pitch := 1.0) -> void:
	var takes := _variants(snd)
	var p := _free_player()
	if takes.is_empty() or p == null: return
	p.stream = _take(snd, takes)
	# recorded sounds with several takes also vary their pitch and weight a touch, so repeats don't sound canned
	p.pitch_scale = pitch * randf_range(0.94, 1.06) if takes.size() > 1 else pitch
	p.volume_db = db + (randf_range(-1.5, 0.5) if takes.size() > 1 else 0.0)
	p.play()

## A sound heard from somewhere in the world: quieter with distance from the hunter. Silent past about 900 px.
func sfx_at(snd: String, at: Vector2, db := 0.0, pitch := 1.0) -> void:
	if not is_instance_valid(G.player):
		sfx(snd, db, pitch)
		return
	var dist: float = (at - G.player.pos).length()
	if dist > 900.0: return
	var takes := _variants(snd)
	var p := _free_player()
	if takes.is_empty() or p == null: return
	var fall := clampf(1.0 - (dist - 150.0) / 750.0, 0.0, 1.0)
	p.stream = _take(snd, takes)
	p.pitch_scale = pitch * randf_range(0.94, 1.06)
	p.volume_db = db + linear_to_db(maxf(fall * fall, 0.0001))
	p.play()

var track := ""         # the tune playing now, to come back to after an interlude
var track_db := -9.0

var _wanted := ["", 0.0]

func set_music(name: String, db := 0.0) -> void:
	_wanted = [name, db]
	var own: Array = TUNES.get(name, {}).get(G.current, [])
	if not own.is_empty(): name = own[0]; db += own[1]
	var clip := _load(name)
	if clip == null:
		_music_target = 0.0
		return
	track = name; track_db = db
	_music_target = db_to_linear(db)
	if _music.stream == clip and _music.playing: return
	# the old tune hands over to a second player and fades out while the new one fades in
	if _music.playing:
		_music_b.stream = _music.stream
		_set_vol(_music_b, _vol[_music])
		_music_b.play(_music.get_playback_position())
	_music.stream = _looped(clip)
	_set_vol(_music, 0.0)
	_music.play()

var _voice: AudioStreamPlayer

## Lorena's voice telling the story; null stops her. The music sinks under her while she speaks.
func voice(clip: AudioStream) -> void:
	if _voice == null:
		_voice = AudioStreamPlayer.new()
		_voice.bus = "Master"
		_voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_voice)
	_voice.stop()
	if clip == null: return
	_voice.stream = clip
	_voice.volume_db = 1.0
	_voice.play()

func speaking() -> bool:
	return _voice != null and _voice.playing

## A creature's cry; first = it has just caught the hunter's scent.
func vocal(e: Enemy, first: bool) -> void:
	match e.kind:
		"wolf":
			if first and randf() < 0.5: sfx_at("howl", e.pos, -10.0, randf_range(0.95, 1.15))
			else: sfx_at("growl", e.pos, -8.0, randf_range(0.9, 1.1))
		"pricolici": sfx_at("roar_wolf" if first else "growl", e.pos, -6.0 if first else -5.0, 0.9 if first else randf_range(0.7, 0.8))
		"strigoi": sfx_at("hiss", e.pos, -9.0, randf_range(0.8, 0.95))
		"moroi": sfx_at("whisper", e.pos, -10.0, randf_range(0.85, 1.0))

func _process(dt: float) -> void:
	var k := dt / maxf(Engine.time_scale, 0.01) / FADE
	var duck := 0.35 if speaking() else 1.0   # under Lorena's voice
	_set_vol(_music, move_toward(_vol[_music], _music_target * duck, k * maxf(_music_target, 0.3)))
	_set_vol(_music_b, move_toward(_vol[_music_b], 0.0, k * 0.6))
	if _music_b.playing and _vol[_music_b] <= 0.0: _music_b.stop()
	_set_vol(_amb, move_toward(_vol[_amb], _amb_target, k * 0.5))
	_ambient()
	_hearth(k)
	if G.state != G.State.PLAY or not is_instance_valid(G.player): return
	_vocals(dt)
	_far_calls(dt)
	# footsteps, by what is underfoot
	var speed: float = G.player.vel.length()
	if speed < 60.0:
		_step_t = 0.05
		return
	_step_t -= dt * clampf(speed / 200.0, 0.6, 1.6)
	if _step_t > 0.0: return
	_step_t = 0.34
	sfx(_step(), -9.0)

## Which steps the ground gives: flagstones, cobbles, bare earth, dry leaves or grass.
func _step() -> String:
	var c: String = G.current
	if c == "draculhouse": return "step_wood"
	if c in ["caves", "tunnel", "gorge", "road_stretch", "vineyard"]: return "step_earth"
	if c in UNDER or _hall(c): return "step_stone"
	if Mats.is_village(c) or c in ["biertanfort", "walls"]: return "step_cobble"
	return "step_leaves" if c in WOODS else "step_grass"

func _hall(c: String) -> bool:
	return c in HALLS or c.ends_with("_church")

## The kind of place the hunter stands in, for the bed and the far-off sounds; "" when there is none.
func _place() -> String:
	var c: String = G.current
	if c == "": return ""
	if c in UNDER: return "under"
	if _hall(c): return "hall"
	if c in WOODS: return "woods"
	if c in HIGH: return "high"
	if Mats.is_village(c) and G.dusk < 0.6: return "village"
	return "evening"

## The bed of sound under the music, changed for the place and, in the villages, for the hour.
func _ambient() -> void:
	var want := ""; var db := -60.0
	if G.state == G.State.PLAY or G.state == G.State.DIALOGUE:
		var bed: Array = BEDS.get(_place(), [])
		if not bed.is_empty(): want = bed[0]; db = bed[1]
	if want != _amb_name:
		_amb_target = 0.0   # fade the old bed down before swapping it
		if _vol[_amb] > 0.01 and _amb.playing: return
		_amb_name = want
		_amb.stop()
		if want == "": return
		var clip := _load(want)
		if clip == null: return
		_amb.stream = _looped(clip)
		_amb.play(randf() * clip.get_length())
	_amb_target = 0.0 if want == "" else db_to_linear(db) * (0.6 if speaking() else 1.0)

## The crackle of the nearest burning brazier, louder as the hunter comes up to it.
func _hearth(k: float) -> void:
	var near := 420.0
	if G.state == G.State.PLAY and is_instance_valid(G.player):
		for b: Brazier in Brazier.all:
			if b.lit: near = minf(near, (b.pos - G.player.pos).length())
	var want := pow(1.0 - near / 420.0, 1.5) * 1.6
	if want > 0.0 and not _fire.playing:
		_fire.stream = _looped(_load("amb_fire"))
		_fire.play(randf() * 20.0)
	_set_vol(_fire, move_toward(_vol[_fire], want, k * 1.5))
	if want <= 0.0 and _vol[_fire] <= 0.0 and _fire.playing: _fire.stop()

## Hunting creatures now and then give voice, heard from where they are.
func _vocals(dt: float) -> void:
	_vocal_t -= dt
	if _vocal_t > 0.0: return
	_vocal_t = 0.5
	for e in Enemy.all:
		if not is_instance_valid(e) or e.hp <= 0.0 or e.state in ["idle", "dormant"]: continue
		if randf() > 0.06: continue   # about one cry every eight seconds each
		vocal(e, false)

## Now and then something is heard from far away: a dog across the valley, a rooster, a bell; water underground.
func _far_calls(dt: float) -> void:
	_far_t -= dt
	if _far_t > 0.0: return
	var place := _place()
	_far_t = randf_range(5.0, 16.0) if place == "under" else randf_range(16.0, 48.0)
	var calls: Array = FAR.get(place, [])
	var total := 0
	for c: Array in calls: total += c[2]
	if total == 0 or speaking(): return
	var r := randi() % total
	for c: Array in calls:
		r -= c[2]
		if r < 0:
			sfx(c[0], c[1] + randf_range(-4.0, 0.0))
			return
