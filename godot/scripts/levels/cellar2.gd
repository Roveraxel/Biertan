## The spiriduși's burrows under the butchers' cellar, Sighișoara: the second cellar floor, one painted picture
## (sprites/Scenes/cellar/floor2, from tools/blender/town/cellar2.py). A forgotten Saxon wine cellar, a maze of earth tunnels with their little doors
## and stolen goods, and a cistern crossed by a rope bridge. The big fight: the whole band is down here.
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

func build() -> void:
	title = "THE BURROWS"
	subtitle = "Under the smoke-cellar"
	quest = SigQuest.new()
	rng = NetRandom.new(1522)
	crisp = true
	cam_size = 740.0 * Fx.S
	occ_dir = DIR + "floor2/"
	paint_setup(occ_dir + "picture.png", occ_dir + "walk.png", 1960, 1000, K)
	spawn = at(230, 800)
	spots["up"] = at(165, 715); spots["down"] = at(2215, 810); spots["out"] = spots["up"]
	add_torch(at(170, 640), 251.0, Color(0.85, 0.82, 0.92), 1.2)   # grey light down the hole
	add_torch(at(560, 800), 294.0, Color(1, 0.6, 0.35), 0.9)
	add_torch(at(1170, 1010), 266.0, Color(1, 0.75, 0.45), 1.0)
	add_torch(at(1640, 840), 266.0, Color(1, 0.75, 0.45), 1.1)
	add_torch(at(1960, 550), 266.0, Color(1, 0.75, 0.45), 1.1)
	add_torch(at(1960, 1050), 251.0, Color(1, 0.75, 0.45), 1.1)
	add_torch(at(2410, 640), 266.0, Color(1, 0.7, 0.4), 1.3)
	if not G.side_has("sig_cellar"):
		for p in [Vector2(660, 770), Vector2(580, 900), Vector2(720, 840)]: spawn_enemy("spiridus", at(p.x, p.y)).aggro = 160.0   # the wine cellar: lookouts
		for p in [Vector2(1020, 640), Vector2(990, 850), Vector2(1150, 560), Vector2(1020, 980), Vector2(1260, 790), Vector2(1360, 620),   # the tunnels
				Vector2(1080, 370), Vector2(1350, 430), Vector2(960, 1200), Vector2(1290, 1120),   # the little chambers
				Vector2(1640, 700), Vector2(1650, 900), Vector2(1850, 1115), Vector2(2060, 760), Vector2(2090, 960), Vector2(2080, 830)]:   # the cistern
			spawn_enemy("spiridus", at(p.x, p.y))
	if not G.side_has("sig_stash"):   # what the band hoarded by the cistern: buttons, coins, keys, and a tincture
		add_prop("task", "stash", "Stolen goods", at(1230, 795), "E   Search the stolen goods")
	add_trigger(area(110, 690, 220, 760), func(): Loader.goto_level("cellar", load("res://scripts/levels/cellar.gd").arrive(2250, 830)))
	add_trigger(area(2195, 730, 2410, 890), func(): Loader.goto_level("cellar3"))
