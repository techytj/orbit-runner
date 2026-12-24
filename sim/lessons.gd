class_name Lessons
extends RefCounted
## The tutorial's rules. Each lesson ends at a veil, which opens once the move has been done.
## Lessons live in world.locks as {what, title, pad, keys, need, count} beside the usual fields.

## Called at the end of every player step with the events that step made.
static func watch(p: PlayerSim, new: Array) -> void:
	var l := now(p.world, p.pos.x)
	if l.is_empty() or l.count >= l.need: return
	var did := 0
	match l.what:
		"run": did = 1 if p.mode == PlayerSim.GROUND and p.gs > PlayerSim.WALK_TOP + 1.5 else 0
		"power": did = 1 if p.power > 0 else 0
		"stomp":
			did = new.count(&"stomp")
			if p.world.creatures.all(func(c: Dictionary) -> bool: return not c.alive or c.pos.x < l.x0 or c.pos.x > l.x):
				l.rest = l.get("rest", 0.0) + 1.0 / 120.0
				if l.rest > 1.5 and p.world.creatures.size() < 40:
					l.rest = 0.0
					p.world.spawn("trundler", Vector2(l.x - 7.0, l.y + 0.5), -1.0, false)
		"jump": did = new.count(&"jump") + new.count(&"jump3")
		"strike": did = new.count(&"hit")
		_: did = new.count(StringName(l.what))
	if did > 0:
		l.count = mini(l.count + did, l.need)
		p.events.append(&"moonstone")
		if l.count == l.need: part(p.world, l)

static func part(w: WorldSim, l: Dictionary) -> void:
	l.open = true
	l.count = l.need
	w.terrain.chains[l.chain].solid = false
	w.events.append([&"veil", Vector2(l.x, l.y + 2.5)])

## The lesson under way: the first closed veil ahead, or the one just opened until he walks through.
static func now(w: WorldSim, x: float) -> Dictionary:
	for l in w.locks:
		if l.has("what") and x < l.x + 1.0: return l
	return {}

## Skip the one in front of him.
static func skip(w: WorldSim, x: float) -> void:
	var l := now(w, x)
	if not l.is_empty() and not l.open: part(w, l)
