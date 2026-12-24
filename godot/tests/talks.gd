## Plays every conversation of Sighișoara act I out loud, first topic first, in several states of the quest. -s tests/talks.gd
extends SceneTree
func _initialize() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main); current_scene = main
	_run()
func chat(id: String, avoid := "") -> void:
	print("== ", id)
	var p = root.get_node("G").level.prop_by_id(id)
	if p == null: print("   MISSING"); return
	load("res://scripts/core/events.gd").prop_used(p)
	var g = root.get_node("G"); var n := 0
	while g.state == g.State.DIALOGUE and n < 200:
		n += 1
		if g.choosing_now():
			print("   ", g.dlg_lines[g.dlg_idx]); print("      ", g.dlg_choices)
			g.dlg_sel = 0
			while avoid != "" and avoid in g.dlg_choices[g.dlg_sel] and g.dlg_sel < g.dlg_choices.size() - 1: g.dlg_sel += 1
		else: print("   ", g.dlg_lines[g.dlg_idx])
		g.advance_dialogue()
		if g.transitioning: return
	if n >= 200: print("   ENDLESS")
func _run() -> void:
	await process_frame
	var g = root.get_node("G"); g.instant = true
	for i in 5: await process_frame
	g.state = g.State.PLAY
	root.get_node("Loader").enter("sighisoara")
	for i in 60: await process_frame
	g.state = g.State.PLAY
	g.side_add("sig_notice")
	for id in ["azorel", "folk_1", "folk_2", "folk_4", "vlad", "butcher"]: chat(id)
	print("coins ", g.player.coins)
	for c in ["flour", "grating", "hook", "smoke"]: g.side_add("sig_c_" + c)
	g.side_add("sig_keys")
	for id in ["folk_1", "butcherwife", "child", "child", "folk_1"]: chat(id)
	var sq = load("res://scripts/quests/sig_quest.gd").new()
	sq.talk("captain"); g.dlg_sel = 0
	var n := 0
	while g.state == g.State.DIALOGUE and n < 80: n += 1; print("   ", g.dlg_lines[g.dlg_idx]); g.advance_dialogue()
	for id in ["butcher", "butcher", "butcherwife", "child"]: chat(id)
	print("coins ", g.player.coins, " potions ", g.player.potions, " deal ", g.side_has("sig_deal"), " due ", load("res://scripts/quests/sig_quest.gd").pay_due())
	chat("vlad", "Viscri")
	quit()
