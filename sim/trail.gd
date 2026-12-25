class_name Trail
extends RefCounted
## One good way through a level, as a line he can be measured against: how far along he is, how far the next
## checkpoint is, and whether he looks lost. Made from the finished play-throughs by tools/trails.gd.

const STILL := 16.0        # seconds without getting any further before he is shown the way
const BACK := 20.0         # metres in the wrong direction
const ASTRAY := 15.0       # metres off the line
static var _all := {}
var pts := PackedVector2Array()
var cum := PackedFloat32Array()
var tasks: Array[Dictionary] = []      # {s, id, n, till} or {s, lock, stone, till}: what has to be done here, and until where it matters
var stops: Array[Dictionary] = []      # {s, pos}: checkpoints in the order they are met, then the goal
var long := 1.0
var s := 0.0
var best := 0.0
var lost := false
var ahead := PackedVector2Array()      # empty when there is nothing to show
var _way := 1.0
var _left := 0.0
var _still := 0.0
var _off := 0.0
var _tick := 0
var _here := Vector2.ZERO
var _found := false

static func of(level: int) -> Trail:
	if _all.is_empty():
		var f := FileAccess.get_file_as_string("res://levels/trails.json")
		if f != "": _all = JSON.parse_string(f)
	if not _all.has(str(level)): return null
	var d: Dictionary = _all[str(level)]
	var t := Trail.new()
	var far := 0.0
	for i in range(0, d.line.size(), 2):
		var p := Vector2(d.line[i], d.line[i + 1])
		if i > 0: far += _gap(t.pts[-1], p)
		t.pts.append(p); t.cum.append(far)
	t.long = maxf(far, 1.0)
	for q: Array in d.tasks:
		if q[0] == "dial": t.tasks.append({s = t.cum[int(q[1])], id = q[2], n = int(q[3]), till = t.cum[int(q[4])]})
		else: t.tasks.append({s = t.cum[int(q[1])], lock = int(q[2]), stone = int(q[3]), till = INF})
	for q: Array in d.stops: t.stops.append({s = t.cum[int(q[0])], pos = Vector2(q[1], q[2])})
	return t

## A long gap is a flower or a seam that carries him over, not a walk.
static func _gap(a: Vector2, b: Vector2) -> float:
	var d := a.distance_to(b)
	return d if d < 7.0 else 1.0

func _undone(w: WorldSim, q: Dictionary) -> bool:
	if q.has("id"): return int(w.dials.get(q.id, 0)) < q.n
	return not w.locks[q.lock].open and not w.locks[q.lock].stones[q.stone].lit

func follow(p: PlayerSim, dt: float) -> void:
	if pts.size() < 2: return
	_tick += 1
	if _tick % 6 != 1: return
	dt *= 6.0
	_here = p.pos
	var top := INF
	var i0 := 0
	for i in pts.size():
		var c := pts[i].distance_to(p.pos) + (minf(absf(cum[i] - s) * 0.08, 14.0) if _found else cum[i] * 0.02)
		if c < top: top = c; i0 = i
	_found = true
	s = cum[i0]
	var off := pts[i0].distance_to(p.pos)
	# past something he has not done yet: it is behind him
	var goal := long
	_way = 1.0
	for q in tasks:
		if q.s < s - 2.0 and s < q.till + 3.0 and _undone(p.world, q):
			goal = q.s; _way = -1.0
			break
	_left = absf(goal - s)
	var on: bool = p.dead_t <= 0.0 and not p.finished and p.world.boss.get("state", "sleep") in ["sleep", "dead"]
	if not on:
		_still = 0.0; _off = 0.0; lost = false
		return
	var gain := s > best + 4.0 if _way > 0.0 else false
	if gain:
		best = s; _still = 0.0; _off = 0.0
	else: _still += dt
	if (_way > 0.0 and s < best - BACK) or off > ASTRAY: _off += dt
	else: _off = 0.0
	if gain: lost = false
	elif _still > STILL or _off > 3.5: lost = true
	elif _still < STILL * 0.5 and _off == 0.0: lost = false
	ahead = pts if _left > 2.0 or off > 3.0 else PackedVector2Array()

## A place d metres on from him along the way, starting where he is.
func at(d: float) -> Vector2:
	var q := _on(clampf(s + d * _way, 0.0, long))
	return _here.lerp(q, smoothstep(0.0, 6.0, d))

func _on(x: float) -> Vector2:
	var i := clampi(cum.bsearch(x), 1, pts.size() - 1)
	if pts[i].distance_to(pts[i - 1]) >= 7.0: return pts[i - 1] if x < cum[i] - 0.5 else pts[i]
	return pts[i - 1].lerp(pts[i], clampf((x - cum[i - 1]) / maxf(cum[i] - cum[i - 1], 0.01), 0.0, 1.0))
