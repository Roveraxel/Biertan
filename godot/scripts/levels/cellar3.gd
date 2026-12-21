## The hall of the Spiriduș-căpitan, the deepest cellar under the Butchers' Tower: the third cellar floor, one painted
## picture (sprites/Scenes/cellar/cellar3.png). A round vaulted hall, a throne of stolen hams with a copper pot for a
## seat and the red cap on top. The captain and his guard; more run in from the holes in the walls. Behind the hall an
## old stair goes back up and comes out behind the salt crate in the Butchers' Tower yard: the spiriduși's own way.
extends PaintedLevel

var captain_down := false
var _rushed := false

func build() -> void:
	title = "THE CAPTAIN'S HALL"
	subtitle = "The deepest cellar"
	quest = SigQuest.new()
	rng = NetRandom.new(1523)
	paint_setup("res://sprites/Scenes/cellar/cellar3.png", "res://sprites/Scenes/cellar/walk3.png", 2576, 1449, 0.7)
	art = Rect2(-198.3, -177.3, 2983.7, 1812.3)   # where the pixel-art picture lies, measured against the first painting (tools/cellar_pixel_art.md)
	tint = Color(0.86, 0.85, 0.86)
	OCC = [[1065, 480, 1145, 690], [1600, 480, 1680, 690], [1065, 870, 1145, 1060], [1600, 870, 1680, 1060]]
	spawn = pp(360, 765)
	spots["up"] = pp(255, 575); spots["boss"] = pp(1360, 640); spots["out"] = pp(2410, 360)
	add_torch(pp(520, 620), 251.0, Color(1, 0.65, 0.35), 1.2)
	add_torch(pp(1360, 600), 364.0, Color(1, 0.7, 0.42), 1.3)
	add_torch(pp(1880, 560), 336.0, Color(1, 0.52, 0.22), 1.8)   # the cauldron fire
	add_torch(pp(1000, 1100), 294.0, Color(1, 0.75, 0.45), 1.0)
	add_torch(pp(2230, 640), 266.0, Color(1, 0.65, 0.35), 1.3)
	if not G.side_has("sig_cellar"):
		spawn_enemy("spiridus_cap", pp(1360, 640)).died.connect(func(_e): _on_captain())
		for p in [Vector2(1200, 660), Vector2(1520, 660), Vector2(1300, 820), Vector2(1440, 820), Vector2(1000, 900), Vector2(1720, 900)]:
			spawn_enemy("spiridus", pv(p))
		add_trigger(pr(760, 650, 800, 830), _rush)
	else:
		_captain_prop()
	add_trigger(pr(180, 560, 330, 625), func(): Loader.goto_level("cellar2", PaintedLevel.spot(2200, 800, 0.7)))
	add_trigger(pr(2340, 320, 2490, 390), _leave)

## Into the hall: the rest of the band pours out of the holes in the walls.
func _rush() -> void:
	if _rushed or captain_down: return
	_rushed = true
	Audio.sfx("cackle", -8.0, 1.2)
	Hud.banner("THE CAPTAIN'S HALL", "They come out of every hole in the walls.")
	for p in [Vector2(800, 1150), Vector2(1700, 1180), Vector2(790, 470), Vector2(1960, 720), Vector2(1150, 1200)]:
		spawn_enemy("spiridus", pv(p))

## The captain faints with the rest; when the hunter has him, he comes round to apologise.
func _on_captain() -> void:
	if captain_down: return
	captain_down = true
	Audio.sfx("bell", -14.0, 1.3)
	Hud.banner("THE CAPTAIN FAINTS", "Stars circle over his little red cap.")
	_captain_prop()

func _captain_prop() -> void:
	add_prop("npc", "captain", "Spiriduș-căpitan", pp(1360, 640), "E   Wake the captain" if not G.side_has("sig_cellar") else "E   The captain", Color("8a2a22"))

## The old stair comes out behind the salt crate in the Butchers' Tower yard.
func _leave() -> void:
	var hole: Vector2 = load("res://scripts/levels/sighisoara.gd").crate_hole
	Loader.goto_level("sighisoara", hole if hole != Vector2.ZERO else null)
