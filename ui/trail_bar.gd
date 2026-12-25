class_name TrailBar
extends Control
## How far the next checkpoint is: the level as one fine line, a lantern for each checkpoint,
## filling as he goes. Levels that double back are measured along the way through, not left to right.

const WIDE := 460.0
const GOLD := Color(1.0, 0.82, 0.46)
const ICE := Color(0.70, 0.88, 1.0)
var _w: WorldSim
var _pts: Array[Dictionary] = []    # {pos, stop, at, id, need, done}: stop is a checkpoint or the goal
var _long := 1.0
var _fill := 0.0
var _glow := 0.0
var _last := 0                      # the furthest point reached
var goal_in := 0.0                  # metres to the next stop
var stops := 0
var passed := 0
var _font: Font

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_font = get_theme_default_font()

func _chart(w: WorldSim) -> void:
	_w = w
	_pts.clear()
	_last = 0; _fill = 0.0; _glow = 0.0; passed = 0
	if w.goal_x == INF: return
	_pts.append({pos = w.start, stop = false, id = "", need = 0, done = true})
	if w.trail:      # measured along the real way through
		_pts[0].at = 0.0
		for q in w.trail.stops: _pts.append({pos = q.pos, stop = true, id = "", need = 0, done = false, at = q.s})
		_long = w.trail.long
		stops = _pts.size() - 1
		return
	if w.way.is_empty():
		var by_x := w.checkpoints.duplicate()
		by_x.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.x < b.pos.x)
		for c: Dictionary in by_x: _pts.append({pos = c.pos, stop = true, id = "", need = 0, done = false})
	else:
		for v in w.way:
			var stop := false
			for c in w.checkpoints:
				if (c.pos as Vector2).distance_to(v.pos) < 3.5: stop = true
			_pts.append({pos = v.pos, stop = stop and v.id == "", id = v.id, need = v.need, done = false})
	_pts.append({pos = Vector2(w.goal_x, w.goal_y), stop = true, id = "", need = 0, done = false})
	# a stop where he begins says nothing
	if _pts.size() > 2 and (_pts[1].pos as Vector2).distance_to(w.start) < 4.0: _pts.remove_at(1)
	var s := 0.0
	for i in _pts.size():
		if i > 0: s += maxf((_pts[i].pos as Vector2).distance_to(_pts[i - 1].pos), 1.0)
		_pts[i].at = s
	_long = maxf(s, 1.0)
	stops = _pts.filter(func(q: Dictionary) -> bool: return q.stop).size()

func follow(p: PlayerSim) -> void:
	if p.world != _w: _chart(p.world)
	if _pts.is_empty(): return
	for i in range(1, _pts.size()):
		var q := _pts[i]
		if q.done: continue
		var there: bool = p.pos.distance_to(q.pos) < 3.5 if q.id == "" else int(_w.dials.get(q.id, 0)) >= q.need
		if q.stop and q.id == "":      # the lantern itself is the judge
			for c in _w.checkpoints:
				if c.lit and (c.pos as Vector2).distance_to(q.pos) < 3.6: there = true
		if there:
			q.done = true
			_last = maxi(_last, i)
			if q.stop: _glow = 1.0
	if p.finished: _last = _pts.size() - 1
	passed = 0
	for i in _last + 1: passed += int(_pts[i].stop)
	if _last == _pts.size() - 1:
		goal_in = 0.0; _fill = 1.0
		return
	var next := _pts[_last + 1]
	if _w.trail:
		goal_in = maxf(next.at - _w.trail.s, minf(p.pos.distance_to(next.pos), 8.0))
		_fill = lerpf(_fill, clampf(minf(_w.trail.s, next.at) / _long, _pts[_last].at / _long - 0.02, 1.0), 0.12)
		return
	var leg: float = next.at - _pts[_last].at
	var left := minf(p.pos.distance_to(next.pos), leg)
	var want: float = (next.at - left) / _long
	_fill = lerpf(_fill, want, 0.12)
	goal_in = p.pos.distance_to(next.pos)
	var k := _last + 1
	while not _pts[k].stop:
		goal_in += _pts[k + 1].at - _pts[k].at
		k += 1

func _process(dt: float) -> void:
	_glow = move_toward(_glow, 0.0, dt * 0.9)
	if visible: queue_redraw()

func _draw() -> void:
	if _pts.is_empty(): return
	var x0 := -WIDE * 0.5
	draw_line(Vector2(x0, 1.5), Vector2(-x0, 1.5), Color(0, 0, 0, 0.35), 7.0, true)
	draw_line(Vector2(x0, 0), Vector2(-x0, 0), Color(1, 1, 1, 0.22), 3.0, true)
	var here := x0 + WIDE * clampf(_fill, 0.0, 1.0)
	if _fill > 0.002: draw_line(Vector2(x0, 0), Vector2(here, 0), ICE, 3.0, true)
	for i in range(1, _pts.size()):
		if not _pts[i].stop: continue
		var at := Vector2(x0 + WIDE * _pts[i].at / _long, 0)
		var lit := i <= _last
		var r := 6.5 if i < _pts.size() - 1 else 9.0
		if lit and i == _last and _glow > 0.0: draw_circle(at, r + 14.0 * _glow, Color(GOLD, 0.35 * _glow), true, -1.0, true)
		draw_circle(at, r + 2.0, Color(0.03, 0.05, 0.12, 0.85), true, -1.0, true)
		if i == _pts.size() - 1:      # the way out is a star
			var star := PackedVector2Array()
			for k in 10: star.append(at + Vector2.from_angle(-PI * 0.5 + k * PI / 5.0) * (r if k % 2 == 0 else r * 0.45))
			draw_colored_polygon(star, GOLD if lit else Color(1, 1, 1, 0.55))
		elif lit: draw_circle(at, r, GOLD, true, -1.0, true)
		else: draw_arc(at, r - 1.0, 0, TAU, 24, Color(1, 1, 1, 0.6), 2.0, true)
	draw_circle(Vector2(here, 0), 9.0, Color(ICE, 0.30), true, -1.0, true)
	draw_circle(Vector2(here, 0), 5.0, Color.WHITE, true, -1.0, true)
	if _last < _pts.size() - 1:
		var words := "%d m to %s" % [roundi(goal_in), "the finish" if passed >= stops - 1 else "checkpoint %d of %d" % [passed + 1, stops - 1]]
		draw_string_outline(_font, Vector2(x0, 32), words, HORIZONTAL_ALIGNMENT_CENTER, WIDE, 20, 6, Color(0, 0, 0, 0.55))
		draw_string(_font, Vector2(x0, 32), words, HORIZONTAL_ALIGNMENT_CENTER, WIDE, 20, Color(0.90, 0.95, 1.0, 0.92))
