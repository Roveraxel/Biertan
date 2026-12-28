## The hall of the Spiriduș-căpitan, the deepest cellar under the Butchers' Tower: the third cellar floor, one painted
## picture (sprites/Scenes/cellar/floor3, from tools/blender/town/cellar3.py). A round vaulted hall, a throne of stolen hams with a copper pot for a
## seat and the red cap on top. The captain and his guard; more run in from the holes in the walls. Behind the hall an
## old stair goes back up and comes out behind the salt crate in the Butchers' Tower yard: the spiriduși's own way.
extends PaintedLevel

const DIR := "res://sprites/Scenes/cellar/"
const K := 1.025   # map units per picture pixel (one pixel of a figure)

## Places below are written in the numbers of the first drawing of this floor; this carries them to the model's picture.
static func to_picture(x: float, y: float) -> Vector2: return Vector2((x - 1288.0) * 0.681 + 980.0, (y - 760.0) * 0.519 + 500.0)
func at(x: float, y: float) -> Vector2: return pv(to_picture(x, y))
func area(x0: float, y0: float, x1: float, y1: float) -> Rect2: return Rect2(at(x0, y0), at(x1, y1) - at(x0, y0))
## Where somebody coming from another floor arrives.
static func arrive(x: float, y: float) -> Vector2:
	var p := to_picture(x, y)
	return PaintedLevel.spot(p.x, p.y, K)

var captain_down := false
var _rushed := false

func build() -> void:
	title = "THE CAPTAIN'S HALL"
	subtitle = "The deepest cellar"
	quest = SigQuest.new()
	rng = NetRandom.new(1523)
	crisp = true
	cam_size = 740.0 * Fx.S
	occ_dir = DIR + "floor3/"
	paint_setup(occ_dir + "picture.png", occ_dir + "walk.png", 1960, 1000, K)
	spawn = at(360, 765)
	spots["up"] = at(255, 575); spots["boss"] = at(1360, 640); spots["out"] = at(2410, 360)
	add_torch(at(520, 620), 251.0, Color(1, 0.65, 0.35), 1.2)
	add_torch(at(1360, 600), 364.0, Color(1, 0.7, 0.42), 1.3)
	add_torch(at(1880, 560), 336.0, Color(1, 0.52, 0.22), 1.8)   # the cauldron fire
	add_torch(at(1000, 1100), 294.0, Color(1, 0.75, 0.45), 1.0)
	add_torch(at(2230, 640), 266.0, Color(1, 0.65, 0.35), 1.3)
	if G.side_has("test_hurt"): G.player.hp = 35.0   # testing: the flask calls
	if G.side_has("test_ko"):   # testing: ?level=cellar3&flags=test_ko lays three of them out cold, one with each sign
		for i in 3:
			var e := spawn_enemy("spiridus", at(980 + i * 130, 820)); e.hurt(999.0, Vector2.RIGHT)
	if not G.side_has("sig_cellar"):
		spawn_enemy("spiridus_cap", at(1360, 640)).died.connect(func(_e): _on_captain())
		for p in [Vector2(1200, 660), Vector2(1520, 660), Vector2(1300, 820), Vector2(1440, 820), Vector2(1000, 900), Vector2(1720, 900)]:
			spawn_enemy("spiridus", at(p.x, p.y))
		add_trigger(area(760, 650, 800, 830), _rush)
	else:
		_captain_prop()
	add_trigger(area(180, 560, 330, 625), func(): Loader.goto_level("cellar2", load("res://scripts/levels/cellar2.gd").arrive(2170, 800)))
	add_trigger(area(2340, 320, 2490, 390), _leave)

## Into the hall: the rest of the band pours out of the holes in the walls.
func _rush() -> void:
	if _rushed or captain_down: return
	_rushed = true
	Audio.sfx("cackle", -8.0, 1.2)
	Hud.banner("THE CAPTAIN'S HALL", "They come out of every hole in the walls.")
	for p in [Vector2(800, 1150), Vector2(1700, 1180), Vector2(790, 470), Vector2(1960, 720), Vector2(1150, 1200)]:
		spawn_enemy("spiridus", at(p.x, p.y))

## The captain faints with the rest; when the hunter has him, he comes round to apologise.
func _on_captain() -> void:
	if captain_down: return
	captain_down = true
	Audio.sfx("bell", -14.0, 1.3)
	Hud.banner("THE CAPTAIN FAINTS", "Stars circle over his little red cap.")
	_captain_prop()

func _captain_prop() -> void:
	add_prop("npc", "captain", "Spiriduș-căpitan", at(1360, 640), "E   Wake the captain" if not G.side_has("sig_cellar") else "E   The captain", Color("8a2a22"))

## The old stair comes out behind the salt crate in the Butchers' Tower yard.
func _leave() -> void:
	var hole: Vector2 = load("res://scripts/levels/sighisoara.gd").crate_hole
	Loader.goto_level("sighisoara", hole if hole != Vector2.ZERO else null)
