class_name ChaseCamera
extends Camera3D
## Side-on camera that looks ahead with speed, pulls back when fast, and turns with the course.

var path: CoursePath
var focus := Vector2.ZERO
var _look := Vector2.ZERO
var _dist := 15.0
var _shake := 0.0
var _duel := 0.0
var _pair := Vector2.ZERO      # half-way offset towards the second player
var friend: PlayerSim
var _floor_y := 0.0
var _room := 0.0               # 1 while a room holds the camera
var _room_at := Vector2.ZERO
var _room_dist := 15.0
var shake_scale := 1.0
static var close := false
var stage := 0.0           # 1 behind the title screen: further back, drifting
var on_stage := false
var _drift := 0.0
var film := 0.0            # 1 while a scene has the camera, looking from film_at to film_to
var film_at := Vector3.ZERO
var film_to := Vector3.ZERO
var _film_at := Vector3.INF
var _film_to := Vector3.ZERO

func snap(p: PlayerSim) -> void:
	focus = p.pos
	_look = Vector2.ZERO
	_dist = minf(_dist, 11.5)
	_floor_y = p.pos.y

func bump(amount: float) -> void:
	_shake = maxf(_shake, amount)

func update(p: PlayerSim, at: Vector2, dt: float) -> void:
	var v := p.vel
	_look.x = lerpf(_look.x, clampf(v.x * 0.24, -7.5, 7.5), 1.0 - exp(-2.6 * dt))
	_look.y = lerpf(_look.y, clampf(v.y * 0.10, -4.0, 2.5), 1.0 - exp(-3.0 * dt))
	focus.x = lerpf(focus.x, at.x, 1.0 - exp(-14.0 * dt))
	# small hops don't move the camera; landings, climbs and long falls do
	var grounded := p.mode == PlayerSim.GROUND or p.mode == PlayerSim.ORBIT
	if grounded:
		_floor_y = lerpf(_floor_y, at.y, 1.0 - exp(-9.0 * dt))
	else:
		_floor_y = clampf(_floor_y, at.y - 3.2, at.y + 0.8)
	focus.y = lerpf(focus.y, _floor_y, 1.0 - exp(-11.0 * dt))
	var near_planet := 0.0
	for pl in p.world.planets:
		if at.distance_to(pl.pos) < pl.r + pl.reach:
			near_planet = pl.r
			focus = focus.lerp(pl.pos * 0.45 + at * 0.55, 1.0 - exp(-4.0 * dt))
	for l in p.world.terrain.loops:
		if absf(at.x - l.x) < l.r + 14.0 and absf(at.y - l.y) < l.r + 6.0:
			near_planet = l.r * 1.5
			var mid := Vector2(l.x, l.y)
			focus = focus.lerp(mid * 0.5 + at * 0.5, 1.0 - exp(-4.0 * dt))
	if p.dead_t > 0.0:      # hold still and lean in; over a drop, look down from above the clouds
		focus = focus.lerp(p.pos + Vector2(0, 5.5 if p.cause == &"fall" else 0.0), 1.0 - exp(-24.0 * dt))
		_look = _look.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * dt))
	var want := 11.5 + clampf(p.speed() - 10.0, 0.0, 28.0) * 0.38 + near_planet * 0.7
	if p.mode == PlayerSim.ORBIT:
		want += 2.5
	var b := p.world.boss
	var duel: bool = not b.is_empty() and not b.state in ["sleep", "dead"]
	if duel:      # keep both of you in the picture
		want = maxf(want, 1.3 * maxf(absf(b.pos.y - at.y) + 7.0, absf(b.pos.x - at.x) * 0.58 + 6.0))
	var gap := Vector2.ZERO
	if friend and friend.comet <= 0.0 and friend.mode != PlayerSim.WARP:
		gap = friend.pos - at
	_pair = _pair.lerp((gap * 0.45).limit_length(9.0), 1.0 - exp(-3.0 * dt))
	want = maxf(want, 11.5 + maxf(absf(gap.x) * 0.50, absf(gap.y) * 0.9))
	_duel = lerpf(_duel, 1.0 if duel else 0.0, 1.0 - exp(-3.0 * dt))
	if p.dead_t > 0.0:
		want = 14.0 if p.cause == &"fall" else 5.6
	var inside := 0.0
	for f in p.world.frames:      # a room is shown whole, and the camera keeps still in it
		var r: Rect2 = f.rect
		if r.has_point(at) and p.dead_t <= 0.0:
			inside = 1.0
			_room_at = r.get_center() if _room < 0.02 else _room_at.lerp(r.get_center(), 1.0 - exp(-5.0 * dt))
			_room_dist = maxf(r.size.y * 0.5 / tan(deg_to_rad(21.0)), r.size.x * 0.5 / (tan(deg_to_rad(21.0)) * 1.7778)) * 0.98
	_room = lerpf(_room, inside, 1.0 - exp(-4.0 * dt))
	want = lerpf(want, _room_dist, _room)
	_dist = lerpf(_dist, want, 1.0 - exp(-(20.0 if p.dead_t > 0.0 else 2.2) * dt))
	fov = 42.0

	var c := focus + _look + Vector2(0, 1.5) + _pair
	if _duel > 0.01:
		c = c.lerp((focus + Vector2(b.pos)) * 0.5 + Vector2(0, 0.6), _duel * 0.8)
	c = c.lerp(_room_at, _room)
	if close:
		c = at + Vector2(0, 0.15)
		_dist = 4.2
		_look = Vector2.ZERO
	_drift += dt
	stage = move_toward(stage, 1.0 if on_stage else 0.0, dt * 0.8)
	var wide := stage * stage * (3.0 - 2.0 * stage)
	c += Vector2(10.5 + sin(_drift * 0.11) * 3.0, 3.4 + sin(_drift * 0.17) * 0.4) * wide
	var target := path.to3(c)
	var back := path.side(c.x)
	position = target + back * (_dist + 9.0 * wide) + Vector3(0, _dist * 0.13 * (1.0 - 1.5 * wide), 0)
	# lead the view slightly into bends
	position -= path.dir3(Vector2(1, 0), c.x) * _look.x * 0.12
	look_at(target, Vector3.UP)
	if film > 0.0:
		if _film_at == Vector3.INF:      # glide there from wherever it was, or start there if it has it all
			_film_at = film_at if film >= 1.0 else position
			_film_to = film_to if film >= 1.0 else target
		_film_at = _film_at.lerp(film_at, 1.0 - exp(-6.0 * dt))
		_film_to = _film_to.lerp(film_to, 1.0 - exp(-7.0 * dt))
		var k := smoothstep(0.0, 1.0, film)
		position = position.lerp(_film_at, k)
		look_at(target.lerp(_film_to, k), Vector3.UP)
	else:
		_film_at = Vector3.INF
	_shake = move_toward(_shake, 0.0, dt * 1.6)
	var s := _shake * _shake * shake_scale
	h_offset = s * sin(Time.get_ticks_msec() * 0.071)
	v_offset = s * sin(Time.get_ticks_msec() * 0.093 + 1.0)
