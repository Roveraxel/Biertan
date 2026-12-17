## Routes talk, use, markers and the objective line to whoever runs the job where the hunter stands:
## the level itself, or the quest script its village shares between its places.
class_name Quests
extends RefCounted

static func _q() -> Object:
	if not is_instance_valid(G.level): return null
	return G.level.quest if G.level.get("quest") != null else G.level

static func talk(npc: String) -> bool:
	var q := _q()
	return q.talk(npc) if q else false

static func use(p: Prop) -> void:
	if p.has_meta("goto"):   # a church door: the way into a village church
		ChurchHall.back_at = p.get_meta("back", Vector2.ZERO)
		Loader.goto_level(p.get_meta("goto"))
		return
	var q := _q()
	if q: q.use(p)

static func marker(npc: String) -> bool:
	var q := _q()
	return q.marker(npc) if q else false

static func pending(p: Prop) -> bool:
	var q := _q()
	return q.pending(p) if q else false

## [Vector2 where, String label], or [] when the job points nowhere.
static var _hold: Array = []
static var _hold_level := ""
static var _hold_until := 0

## Several clues at similar distances make the nearest one flip back and forth: once the pointer picks one it
## keeps it for a few seconds, unless the hunter has reached it.
static func target() -> Array:
	var q := _q()
	var t: Array = q.target() if q else []
	if t.is_empty() and is_instance_valid(G.level) and G.level.has_method("exit_spot"):   # the goal is outside this room: show the door (audit 2026-12-17)
		var ex = G.level.exit_spot()
		if ex is Vector2: t = [ex, "The way back out"]
	var now := Time.get_ticks_msec()
	if t.is_empty() or G.player == null:
		_hold = []
		return t
	if _hold_level == G.current and not _hold.is_empty() and now < _hold_until and t[0] != _hold[0]  \
			and G.player.pos.distance_to(_hold[0]) > 160.0:
		return _hold
	if _hold.is_empty() or t[0] != _hold[0] or _hold_level != G.current:
		_hold_until = now + 3000
	_hold = t; _hold_level = G.current
	return t

static func objective() -> String:
	var q := _q()
	return q.objective() if q else ""
