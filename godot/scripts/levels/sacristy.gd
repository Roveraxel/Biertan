## The hall church of Biertan and the sacristy door of 1515 with its nineteen bolts, shot from the inside.
## The nine things carried from the road draw eighteen; the baron draws the last himself. He fights as the
## lord with the old bell rope, breaks into wolves and bats, and is gone down the tunnel under his own tomb.
extends ChurchHall

var altar_foot := Vector2.ZERO

var phase := 0              # 0 locked, 1 lord, 2 swarm, 3 mort, 4 done
var lord: VampireBoss
var mort_b: VampireBoss
var swarm: Array[Enemy] = []
var allies: Array[Dictionary] = []
var stake_prop: Prop

func build() -> void:
	title = "THE CHURCH OF BIERTAN"
	subtitle = "The nineteen bolts, 1515"
	quest = BtQuest.new()
	rng = NetRandom.new(1515)
	ground = Color("0c0b10")
	hall("biertan", 1290, 928, -9.0584, -12.5)
	altar_foot = m(0, 13.4)
	add_torch(m(0, 14.0), 380.0, Color(1, 0.65, 0.35), 0.7)
	add_torch(m(0, 0), 620.0, Color(1, 0.78, 0.55), 0.3)
	spots["out"] = m(0, -11.4)
	spots["altar"] = m(0, 5.0)   # where the hunter stops in the nave, short of the baron's reach
	if G.side_has("bt_fled"):
		phase = 4
		_stair()
		return
	# the baron waits at the altar until the hunter has come up the nave
	lord = spawn_enemy("vampire", m(0, 11.6), VampireBoss)
	lord.face = Vector2.DOWN
	lord.dormant = true; G.boss = null

## The flagstone before the altar, pushed aside.
func _stair() -> void:
	add_decor(altar_foot, "trapdoor")
	add_prop("task", "trapdoor", "The stair under the altar", altar_foot + Vector2(0, 50), "E   Follow him down")

func line() -> String:
	match phase:
		0: return "The baron waits at the altar."
		1: return "The baron. Keep moving; he is faster than he looks."
		2: return "He has broken into wolves and bats. (%d left)" % _swarm_left()
	return "He is gone, down the tunnel under his own tomb. Out, and after him."

func _swarm_left() -> int:
	var n := 0
	for e in swarm:
		if is_instance_valid(e) and e.hp > 0.0 and not e.fleeing: n += 1
	return n

func stake_ready() -> bool: return phase == 3 and is_instance_valid(mort_b) and mort_b.hp <= 1.0

# ------------------------------------------------------------------ the baron wakes

## The baron, who has been standing at the altar all this time, turns round.
func _wake() -> void:
	phase = 1
	Audio.sfx("shriek", -2.0, 0.5)
	Hud.banner("THE BARON OF BIERTAN", "Midnight. He is not the man who carved your supper.")
	if is_instance_valid(lord):
		lord.dormant = false
		if G.side_has("test_weak"): lord.hp = lord.max_hp * 0.62   # testing: one hit from the shatter
		if G.side_has("test_god"): G.player.hp = 99999.0; G.player.max_hp = 99999.0
		G.boss = lord

func call_thralls(at: Vector2) -> void:
	for o in [Vector2(-160, -40), Vector2(160, -40)]:
		var e := spawn_enemy("thrall", at + o)
		e.state = "chase"; e.aggro = 3000.0

# ------------------------------------------------------------------ the swarm, and Muma's animals

func _scatter_at(at: Vector2, r: float) -> Vector2:
	return at + Vector2.from_angle(randf() * TAU) * sqrt(randf()) * r

func shatter(v: VampireBoss) -> void:
	if phase != 1: return
	phase = 2
	var at := v.pos
	Fx.ring(at, Color(0.3, 0.05, 0.08, 0.9), 200.0, 0.8)
	Audio.sfx("shriek", 0.0, 0.7)
	G.boss = null
	get_tree().create_timer(0.05, false).timeout.connect(v.queue_free)
	Hud.banner("HE BREAKS APART", "Wolves out of his coat, bats out of his mouth.")
	for i in 5: _add("wolf", _scatter_at(at, 150.0))
	for i in 8: _add("bat", _scatter_at(at, 190.0))

func _add(kind: String, at: Vector2) -> void:
	var e := spawn_enemy(kind, at)
	e.state = "chase"; e.aggro = 3000.0
	e.died.connect(func(_e): _swarm_check())
	swarm.append(e)

func _allies() -> void:
	Hud.banner("THE OATH HOLDS", "Through the church door: a fox, a deer, an owl, and a bear with a bandaged leg.")
	Audio.sfx("boss_roar", -6.0, 1.1)
	for it in [["ally_fox", "The fox"], ["ally_deer", "The deer"], ["ally_owl", "The owl"], ["mbear", "The bear"]]:
		allies.append({p = add_prop("npc", it[0], it[1], spawn + Vector2(randf_range(-200.0, 200.0), 30), "", Color.WHITE), cd = 0.0})

func _swarm_check() -> void:
	if phase != 2 or _swarm_left() > 0: return
	phase = 4
	G.boss = null
	for e in Enemy.all.duplicate():
		if is_instance_valid(e) and e.hp > 0.0: e.queue_free()   # his servants drop where they stand
	G.start_dialogue("The sacristy", [
		"(The last bat goes up into the vault, thinks better of it, and leaves by the window.)",
		"(In front of the altar one of the flags has been pushed aside. There's a stair under it, older than the church.)",
		"(On the flag there's half a name, and 1321, and a wreath. They'd started on the wreath first. It's the kind a bridegroom gets.)",
		"(A long way down, something small is barking.)",
		"(The stair goes east. East is Criț. East is Viscri. Lorena leaves the gate shut and the back door open.)",
	], func():
		G.side_add("bt_fled")
		_stair()
		G.player.coins += 60
		Audio.sfx("bell", -2.0, 0.8)
		Hud.banner("HE HAS FLED", "Outside, Toma has hung the tongue back in the bell. Biertan is waking up." if G.side_has("cm_done") else "Outside, somebody has found the bell rope. Biertan is waking up.")
		Hud.toast("Quest complete: The Locked Door.  Follow him down the stair under the tomb."))

func _process(dt: float) -> void:
	super(dt)
	if not is_instance_valid(G.player) or G.state != G.State.PLAY: return
	if phase == 0 and is_instance_valid(lord) and lord.dormant and G.player.pos.y < m(0, -7.0).y: _wake()
	for a in allies:
		var p: Prop = a.p
		if not is_instance_valid(p): continue
		a.cd -= dt
		var best: Enemy = null; var bd := INF
		var pp := p.pos
		for e in Enemy.all:
			if is_instance_valid(e) and e.hp > 0.0 and not e is VampireBoss and pp.distance_to(e.pos) < bd:
				bd = pp.distance_to(e.pos); best = e
		if best:
			var sp := 280.0 if p.id == "ally_owl" else (150.0 if p.id == "mbear" else 220.0)
			if bd > 70.0: p.pos = pp.move_toward(best.pos, sp * dt)
			elif a.cd <= 0.0:
				a.cd = 3.0 if p.id == "mbear" else 2.0   # they help; the hunter still does the work
				best.hurt(8.0 if p.id == "mbear" else 3.0, (best.pos - pp).normalized())
				if randf() < 0.4: Fx.text(pp, {"mbear": "GRRAWR", "ally_owl": "HOO!", "ally_fox": "yip!"}.get(p.id, "(a kick)"), Fx.AMBER, 70.0)
		elif pp.distance_to(G.player.pos) > 160.0:
			p.pos = pp.move_toward(G.player.pos, 160.0 * dt)

# ------------------------------------------------------------------ the bell and the stake

func mort_down(v: VampireBoss) -> void:
	if is_instance_valid(stake_prop): return
	v.fainted = true   # laid out on his back, waiting for the stake
	Fx.ring(v.pos, Color(0.9, 0.85, 0.7, 0.9), 140.0, 0.6)
	Hud.banner("HE FALLS", "Not dead. He's never been alive. Muma's stake, now.")
	stake_prop = add_prop("task", "stake", "The strigoi mort", v.pos + Vector2(0, 90), "E   Drive Muma's oak stake into his heart")

func stake() -> void:
	if not stake_ready(): return
	G.start_dialogue("The sacristy", [
		"(You take the oak branch from your belt. A tree that gave itself. It is warm in your hand.)",
		"(He looks up at you with old, old eyes, and says something in the Saxon of two hundred years ago. It might be \"thank you\". It might not.)",
		"(You drive it home.)",
		"(The strigoi mort goes to ash in one long breath, and the ash goes out under the door like a draught.)",
		"(In the tower, the great bell starts to ring on its own. Then, from far off down the valley, Mălâncrav's answers. Then Richiș's. Then all of them.)",
		"(Outside, doors are opening. Lanterns in the street. Somebody laughing, somebody crying. A dog barks, and another answers.)",
		"(The nineteen bolts hang open. They can stay that way.)",
	], func():
		G.side_add("bt_done")
		G.boss = null
		if is_instance_valid(mort_b): mort_b.queue_free()
		for a in allies:
			if is_instance_valid(a.p): remove_prop(a.p)
		if is_instance_valid(stake_prop): remove_prop(stake_prop)
		phase = 4
		add_decor(altar_foot, "ash_stake")
		G.player.coins += 100
		Hud.banner("THE BELLS OF BIERTAN", "It's over. Go home, hunter, you and Azorel. Viscri, and Lorena.")
		Hud.toast("Quest complete: The Locked Door. Walk home to Viscri."))

func _leave() -> void: leave()

func leave() -> void:
	if G.state != G.State.PLAY or G.transitioning: return
	if phase in [1, 2, 3]:
		Hud.toast("Not with him behind you.")
		return
	Loader.goto_level("biertanfort", load("res://scripts/levels/biertanfort.gd").C + Vector2(0, 210))
