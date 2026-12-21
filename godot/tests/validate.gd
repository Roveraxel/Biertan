## godot --headless -s tests/validate.gd -- [<level> ...] : builds each level (all of them when none is named),
## runs LayoutCheck on it and prints one line per issue plus a summary. Exit code = number of levels with issues.
extends SceneTree

const ALL := ["stana", "hillchurch", "forest", "road_stretch", "sighisoara", "cellar", "cellar2", "cellar3", "viscri", "viscri_church", "crit", "crit_church",
	"critforest", "saschiz", "saschiz_church", "uriasi", "sapartoc", "apold", "apold_church", "cris", "crisforest", "malancrav",
	"malcrypt", "richisvillage", "richisforest", "ieleridge", "vineyard", "gorge", "tunnel", "crypt", "draculhouse",
	"biertanfort", "sacristy"]

func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	_run()

func _run() -> void:
	var G = root.get_node("G"); var Loader = root.get_node("Loader")
	G.instant = true
	await process_frame
	var ids: Array = OS.get_cmdline_user_args()
	if ids.is_empty(): ids = ALL
	var bad := 0; var total := 0
	for l in load("res://scripts/core/fx.gd").layer_problems():   # the ground-layer table itself
		print("LAYERS ", l); total += 1; bad += 1
	for id in ids:
		G.state = G.State.PLAY
		Loader.unload()
		Loader.enter(id)
		for i in 20: await process_frame
		var lines: Array = load("res://scripts/core/layout_check.gd").run(G.level)
		var n := lines.size() - 1   # the last line is the summary
		total += n
		if n > 0: bad += 1
		for l in lines: print(l)
	print("VALIDATE: %d issues in %d of %d levels" % [total, bad, ids.size()])
	quit(bad)
