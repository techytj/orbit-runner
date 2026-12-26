class_name PlayerSim
extends RefCounted
## The hero's movement. Units are metres and seconds; the hero is about 1.1 m tall.
## On the ground the hero rides a chain with a single speed, so loops, hills and planets
## all work the same way. In the air it is a circle with a velocity.

enum { GROUND, AIR, ORBIT, HOMING, POUND, WARP, ROPE }

const R := 0.45
# ground
const WALK_TOP := 8.5          # normal pace, for careful platforming
const RUN_TOP := 14.0          # with the dash button held
const RIDE_WALK := 10.0
const RIDE_RUN := 17.0
const RAM_SPEED := 27.0
const RAIL_SPEED := 18.0
const START_ACCEL := 72.0      # standing to walking pace: about a tenth of a second
const RUN_ACCEL := 32.0        # walking to sprinting
const BRAKE := 125.0           # turning round
const GRIP := 85.0             # letting go of the stick at running speed: stops in a step or two
const FRICTION := 24.0         # letting go when really flying, or on a steep hill
const OVERSPEED_DRAG := 1.6
const ROLL_DRAG := 3.2
const MAX_SPEED := 46.0
const SLOPE_UP := 0.28
const SLOPE_DOWN := 0.72
const ROLL_UP := 0.26
const ROLL_DOWN := 1.15
const LOOP_SPEED := 16.5      # slower than this and he walks past a loop, not into it
const STICK_SPEED := 6.0       # slower than this upside down and you fall
const CORNER := deg_to_rad(35.0)
const WALLRUN_SPEED := 10.5
# air
const GRAV_RISE := 38.0
const GRAV_FALL := 48.0
const FALL_MAX := 32.0
const AIR_ACCEL := 52.0
const AIR_GRIP := 30.0         # letting go of the stick in a jump
const JUMP_HEIGHTS: Array[float] = [3.3, 4.1, 5.8]
const JUMP_CUT := 6.0
const COYOTE := 0.10
const BUFFER := 0.13
const TRIPLE_WINDOW := 0.16
const GLIDE_FALL := 3.6
const GLIDE_TIME := 1.6
const WALL_SLIDE := 5.0
const POUND_SPEED := 42.0
# water
const SWIM_TOP := 8.0
const SWIM_FAST := 12.0
const STROKE := 8.6
const SINK := 4.0
# moves
const DASH_MIN := 21.0
const DASH_MAX := 36.0
const CHARGE_TIME := 0.7
const AIR_DASH := 24.0
const HOMING_SPEED := 46.0
const HOMING_REACH := 12.0
const ORBIT_MIN := 17.0
const ORBIT_MAX := 32.0
# the three gifts: Comet Fist, Starlight Steps, Little Moon
const WIND_UP := 0.32          # strike held this long and the fist is ready
const FIST_SPEED := 36.0
const FIST_OUT := 0.48         # seconds before it turns for home: a little under nine metres
const STEP_LEAP := 13.5

var world: WorldSim
var mode := AIR
var pos := Vector2.ZERO        # centre of the body circle
var vel := Vector2.ZERO
var up := Vector2(0, 1)        # away from gravity
var normal := Vector2(0, 1)    # surface normal, or up in the air
var facing := 1.0
var chain := -1
var u := 0.0
var gs := 0.0                  # speed along the chain
var z := 0.0
var rolling := false
var charging := false
var charge := 0.0
var wall_running := false
var gliding := false
var glide_left := GLIDE_TIME
var wall_t := 0.0
var wall_n := Vector2.ZERO
var jump_count := 0
var target := {}
var power := 0                 # 0 small, 1 star core, 2 solar, 3 magnet
var wet := false
var turned := false            # on a ceiling, or anywhere down is up
var rope := -1
var _rope_wait := 0.0
var reserve := 0               # spare power-up, drops in when you are hit
var carry := {}
var hurt_t := 0.0              # safe for a moment after a hit
var twirl := 0.0               # spin attack
var combo := 0                 # which blow of three this is; the third reaches far
var _combo_t := 0.0
var _again := false            # pressed again before the last blow was over
var chain_stomps := 0
var medals := 0
var bonus := 0
var sprint := false
var warp := {}
# riding
var ride := {}
var secret := false            # left by the hidden exit
var portal := -1               # level chosen in the hub
var leaps := 0                 # mid-air leaps left
var ram := 0.0                 # time left in a charge
var _ram_wait := 0.0
var warp_t := 0.0
var anchor := -1
var orbit_r := 0.0
var orbit_dir := 1.0
var orbit_speed := 0.0
var dust := 0
var deaths := 0
var air := 99.0            # breath left, under water
var gloom := 0.0           # how long he has been out of the light
var seen_t := 0.0          # how long the sleeper has watched him move
var finished := false
var spawn := Vector2.ZERO
var lead: PlayerSim            # set for the second player: the one they follow
var comet := 0.0               # second player flying back as a comet; seconds left
var sides := PackedInt32Array()
var wind := 0.0                # how long strike has been held
var fist := {}                 # the Comet Fist in flight: {pos, dir, t, back, met}
var moon := 0                  # -1 while he is the Little Moon
var full := false              # a slam with the whole weight of the moon behind it
var events: Array[StringName] = []   # for effects and sound; the view empties this

var _coyote := 0.0
var _buffer := 0.0
var _since_land := 9.0
var _cut_ok := false
var _air_dashed := false
var _lock := 0.0          # sideways control lock after wall jumps and slips
var _no_attach := 0.0
var _float := 0.0         # brief weightlessness in an air dash or pound wind-up
var _homing_t := 0.0
var _orbit_wait := 0.0
var _heavy := 0.0
var _kick := Vector2.ZERO      # the wall he last kicked off, since he last stood or was thrown
var _kick_at := Vector2.ZERO
var _was := PlayerInput.new()

func _init(w: WorldSim) -> void:
	world = w
	sides.resize(w.terrain.loops.size())
	spawn = w.start
	air = w.air
	pos = spawn

func right() -> Vector2:
	return Vector2(up.y, -up.x)

func speed() -> float:
	return absf(gs) if mode == GROUND else vel.length()

## The second player never sends the level back: they turn into a comet and fly to the first.
func become_comet() -> void:
	if comet > 0.0:
		return
	comet = 1.3
	_drop_all()
	events.append(&"comet")

func _drop_all() -> void:
	_let_go()
	if not ride.is_empty():
		_dismount(Vector2.ZERO)
	if not carry.is_empty():
		carry.state = "shell"
		carry.vel = Vector2.ZERO
	carry = {}
	warp = {}
	fist = {}
	wind = 0.0
	moon = 0
	full = false
	ram = 0.0
	power = 0
	gs = 0.0
	mode = AIR
	chain = -1
	rolling = false
	charging = false
	wall_running = false

func _fly_back(dt: float) -> void:
	comet -= dt
	var goal := lead.pos + Vector2(-1.2 * lead.facing, 2.0)
	pos = pos.lerp(goal, 1.0 - exp(-(3.0 + (1.3 - maxf(comet, 0.0)) * 8.0) * dt))
	vel = lead.vel
	if comet <= 0.0:
		if lead.mode == WARP or pos.distance_to(goal) > 3.0:
			comet = 0.05
			return
		comet = 0.0
		hurt_t = 1.5
		facing = lead.facing
		events.append(&"warp_in")

## What the second player picks up belongs to both.
func share(b: PlayerSim) -> void:
	dust += b.dust
	b.dust = 0
	medals += b.medals
	b.medals = 0
	if &"checkpoint" in b.events:
		spawn = b.spawn
	b.spawn = spawn
	if &"lost" in events:      # the level was put back: nothing held survives that
		b.ride = {}
		b.carry = {}
		b.become_comet()

## Losing a life takes a moment: he is thrown up (or swallowed by the clouds), bursts into
## stardust, and only then does the level go back to the last checkpoint.
const FAREWELL := 0.72
var dead_t := 0.0          # 0 while alive
var cause: StringName
var burst := false         # he has turned to stardust

func die(why: StringName) -> void:
	if dead_t > 0.0 or finished:
		return
	if lead:
		become_comet()
		return
	_drop_all()
	dead_t = 0.0001
	cause = why
	burst = false
	normal = Vector2(0, 1)
	vel = Vector2(clampf(vel.x * 0.15, -2.0, 2.0) - facing * 2.5, 17.0) if why != &"fall" else Vector2(vel.x * 0.2, -9.0)
	events.append(&"death")

func _farewell(jump_down: bool, dt: float) -> void:
	dead_t += dt
	if not burst:
		vel.y -= 60.0 * dt
		pos += vel * dt
		if dead_t > (0.05 if cause == &"fall" else 0.21):
			burst = true
			vel = Vector2.ZERO
			events.append(&"burst")
	if dead_t >= FAREWELL or (jump_down and dead_t > 0.40):      # jump again to hurry back
		respawn()

func respawn() -> void:
	world.phase = 0
	dead_t = 0.0
	_let_go()
	turned = false
	wet = false
	burst = false
	if lead:
		become_comet()
		return
	deaths += 1
	events.append(&"lost")
	power = 0
	carry = {}
	warp = {}
	ride = {}
	ram = 0.0
	fist = {}
	wind = 0.0
	moon = 0
	full = false
	hurt_t = 1.0
	world.back_at = spawn
	world.reset()
	world.watch = spawn.x
	air = world.air
	gloom = 0.0
	seen_t = 0.0
	if not world.echo.is_empty(): world.echo.trail = PackedVector2Array()
	pos = spawn
	if not world.chase.is_empty():
		world.chase.x = spawn.x - 26.0
	vel = Vector2.ZERO
	gs = 0.0
	mode = AIR
	chain = -1
	rolling = false
	charging = false
	wall_running = false
	facing = 1.0

func step(inp: PlayerInput, dt: float) -> void:
	var had := events.size()
	_step(inp, dt)
	if not world.locks.is_empty() and world.locks[0].has("what"): Lessons.watch(self, events.slice(had))

func _step(inp: PlayerInput, dt: float) -> void:
	if lead and comet <= 0.0 and not finished and mode != WARP and pos.distance_to(lead.pos) > 26.0:
		become_comet()
	if comet > 0.0:
		_fly_back(dt)
		_was = inp
		return
	var jump_down := inp.jump and not _was.jump
	if dead_t > 0.0:
		_farewell(jump_down, dt)
		_was = inp
		return
	var strike_down := inp.strike and not _was.strike
	var dash_down := inp.dash and not _was.dash
	var pound_down := inp.down and not _was.down
	_buffer = BUFFER if jump_down else maxf(_buffer - dt, 0.0)
	_coyote = maxf(_coyote - dt, 0.0)
	_lock = maxf(_lock - dt, 0.0)
	_no_attach = maxf(_no_attach - dt, 0.0)
	_float = maxf(_float - dt, 0.0)
	_orbit_wait = maxf(_orbit_wait - dt, 0.0)
	wall_t = maxf(wall_t - dt, 0.0)
	_since_land += dt
	_rope_wait = maxf(_rope_wait - dt, 0.0)
	var over := world.flipped(pos, power == 3)
	if over != turned:
		turned = over
		facing = -facing
		gs = -gs if mode == GROUND and normal.y > 0.5 == over else gs
		events.append(&"flip")
	if turned:      # left on the stick is still left on the screen
		var same := inp
		inp = PlayerInput.new()
		inp.x = -same.x; inp.down = same.down; inp.jump = same.jump; inp.strike = same.strike; inp.dash = same.dash; inp.orbit = same.orbit
	up = -world.down_at(pos, power == 3)
	var soaked := not world.zones.is_empty() and not world.zone(pos, "water").is_empty()
	if soaked != wet:
		wet = soaked
		events.append(&"splash" if wet else &"surface")
		if wet: vel *= 0.55
		elif mode == AIR and vel.y > 2.0: vel.y = 17.0 if inp.jump else 9.0      # leap clear of the surface
	if lead == null:
		world.watch = pos.x
	hurt_t = maxf(hurt_t - dt, 0.0)
	_combo_t = maxf(_combo_t - dt, 0.0)
	if twirl > 0.0:
		twirl = maxf(twirl - dt, 0.0)
		if twirl == 0.0 and _again and carry.is_empty() and ride.is_empty() and mode in [GROUND, AIR]: _punch()
	sprint = inp.dash
	if not ride.is_empty() and mode != WARP:
		if _riding(inp, jump_down, strike_down, dt):
			jump_down = false
			pound_down = false
		strike_down = false
		dash_down = false
	if mode != WARP and _hands(inp, strike_down):
		strike_down = false

	_wax(inp)
	_wind(inp, dt)
	if not world.fences.is_empty():
		_edges(dt)
	match mode:
		GROUND: _ground(inp, dash_down, dt)
		AIR: _air(inp, jump_down, strike_down, dash_down, pound_down, dt)
		ORBIT: _orbit(inp, dt)
		HOMING: _homing(dt)
		POUND: _pound(inp, dt)
		WARP: _warp(dt)
		ROPE: _swing(inp, jump_down, dt)
	if not world.zones.is_empty() and mode in [AIR, GROUND]: _blown(dt)
	for q in world.warps:
		if q.has("home"): q.shut = spawn.y < q.pos.y + q.home
	_loop_sides()
	if not world.sky.is_empty() and mode in [AIR, ORBIT, HOMING] and not turned: _ceil()
	if mode != WARP:
		_objects()
		_meet(inp)
	if not ride.is_empty():
		ride.pos = pos
		ride.dir = facing
	if mode != WARP:
		_danger()
		if dead_t <= 0.0 and not finished: Devices.touch(self, inp, dt)
	if pos.y < world.kill_y or pos.y > world.kill_top:
		die(&"fall")
	_was.x = inp.x; _was.down = inp.down; _was.jump = inp.jump
	_was.strike = inp.strike; _was.dash = inp.dash; _was.orbit = inp.orbit

# ---------------------------------------------------------------- ground

func _ground(inp: PlayerInput, dash_down: bool, dt: float) -> void:
	var c := world.terrain.chains[chain]
	if not c.solid:      # it fell away or blinked out
		_leave(vel)
		_coyote = COYOTE
		return
	world.step_on(chain)
	var t := c.tangent(c.seg_at(u))
	if c.kind == "rail":      # rails carry you along
		var way := signf(gs) if absf(gs) > 0.5 else facing
		gs = move_toward(gs, way * RAIL_SPEED, 30.0 * dt) if absf(gs) < RAIL_SPEED else gs
		rolling = false
		charging = false
		facing = way
	normal = Vector2(-t.y, t.x)
	var starry := c.kind == "starry"      # these stones hold him whichever way up he is
	var steep := 1.0 if starry else normal.dot(up)
	var ix := 0.0 if _lock > 0.0 else inp.x

	# charge dash: hold while standing, let go to launch. While moving the same button sprints.
	if dash_down and not charging:
		if absf(gs) < 4.0 and ix == 0.0 and carry.is_empty():
			charging = true
			charge = 0.0
			events.append(&"charge")
	if charging:
		if ix != 0.0:
			facing = signf(ix)
		charge = minf(charge + dt / CHARGE_TIME, 1.0)
		gs = move_toward(gs, 0.0, FRICTION * dt)
		if not inp.dash:
			charging = false
			rolling = true
			gs = facing * lerpf(DASH_MIN, DASH_MAX, charge)
			events.append(&"dash")
	elif inp.down and _wormhole():
		return
	elif inp.down and absf(gs) > 4.0 and carry.is_empty() and ride.is_empty():
		rolling = true
	if rolling and absf(gs) < 3.0 and not charging:
		rolling = false
	if rolling and not inp.down and absf(gs) <= RUN_TOP:
		rolling = false

	# hills
	var pull := 0.0 if starry else (-up).dot(t) * GRAV_RISE
	if absf(steep) < 0.999:
		var climbing := pull * gs < 0.0
		var k := (ROLL_UP if climbing else ROLL_DOWN) if rolling else (SLOPE_UP if climbing else SLOPE_DOWN)
		if absf(gs) > 0.5 or steep < 0.8:
			gs += pull * k * dt

	var top := (RUN_TOP if sprint else WALK_TOP) * (0.72 if wet else 1.0)
	if not ride.is_empty():
		top = RIDE_RUN if sprint else RIDE_WALK
	if not charging and c.kind != "rail":
		if ix != 0.0 and not rolling:
			if gs * ix < -0.5:
				gs = move_toward(gs, 0.0, BRAKE * _grip(steep) * dt)
			elif absf(gs) < top * absf(ix):
				# legs only help while there is ground under them
				gs = move_toward(gs, top * ix, (START_ACCEL if absf(gs) < WALK_TOP else RUN_ACCEL) * clampf(steep, 0.0, 1.0) * dt)
			elif absf(gs) > top:
				# above sprint speed you coast; easing off the button slows you to a walk
				gs = move_toward(gs, 0.0, (OVERSPEED_DRAG if sprint or absf(gs) > RUN_TOP + 0.5 or steep < 0.95 else 30.0) * dt)
			facing = signf(ix) if absf(gs) < 1.0 or gs * ix > 0.0 else facing
		elif rolling:
			gs = move_toward(gs, 0.0, (ROLL_DRAG + (BRAKE * 0.4 if gs * ix < 0.0 else 0.0)) * dt)
		else:
			gs = move_toward(gs, 0.0, lerpf(FRICTION, GRIP, _grip(steep)) * dt)
	gs = clampf(gs, -MAX_SPEED, MAX_SPEED)
	if absf(gs) > 1.0:
		facing = signf(gs)

	# too slow to hold on
	var need := 0.0
	if steep < -0.15:
		need = STICK_SPEED
	elif steep < 0.35:
		need = 2.5
	if absf(gs) < need:
		_leave(t * gs + normal * 2.0)
		_no_attach = 0.22
		_lock = 0.12
		return

	if _buffer > 0.0:
		if starry and normal.dot(up) < 0.6: _step_off(t)
		else: _jump(t)
		return
	_ride((gs + c.drift) * dt, inp)
	if not world.steps.is_empty() and mode == GROUND and up.y > 0.99: _step_up()

## A thin platform lying close over the ground: he steps onto it instead of wading through it.
func _step_up() -> void:
	if chain in world.steps or world.terrain.chains[chain].one_way: return
	var x := pos.x + 0.25 * signf(gs)
	for i in world.steps:
		var c := world.terrain.chains[i]
		if not c.solid or x < c.pts[0].x or x > c.pts[-1].x: continue
		var rise := c.pts[0].y - (pos.y - R)
		if rise < 0.05 or rise > Bounds.STEP: continue
		var keep := gs + world.terrain.chains[chain].drift
		chain = i
		u = clampf(x - c.pts[0].x, 0.01, c.pts[-1].x - c.pts[0].x - 0.01)
		normal = Vector2.UP * -1.0
		gs = keep - c.drift
		pos = c.point(u) + normal * R
		return

## How well his feet bite, 0 to 1: fully at running speed on walkable ground, hardly at all
## when he is flying along or on a steep hill, so real speed still carries.
func _grip(steep: float) -> float:
	return smoothstep(0.74, 0.90, steep) * (1.0 - smoothstep(RUN_TOP + 0.5, RUN_TOP + 5.0, absf(gs)))

## The edges of a level are open country, not walls. Past the edge the going gets heavier
## until he can go no further, and then the slope brings him back.
func _edges(dt: float) -> void:
	for f in world.fences:
		if pos.y < f.y0 or pos.y > f.y1:
			continue
		var deep: float = (pos.x - f.x) * f.dir
		if deep <= 0.0:
			continue
		var most := MAX_SPEED * maxf(1.0 - deep / world.FENCE_DEEP, 0.0)
		if deep > world.FENCE_DEEP: most = -6.0
		var out: float = vel.x * f.dir
		if out > most:
			var now := move_toward(out, most, 260.0 * dt)
			if mode == GROUND:
				var t := world.terrain.chains[chain].tangent(world.terrain.chains[chain].seg_at(u))
				if absf(t.x) > 0.2: gs = now * f.dir / t.x
			else:
				if mode in [HOMING, ORBIT]: mode = AIR
				vel.x = now * f.dir

## Over the course the air grows thin: what carries him up fades away, and he comes back down.
func _ceil() -> void:
	var high := pos.y - Bounds.over(world, pos.x)
	if high <= 0.0: return
	if mode != AIR: _leave(vel)
	vel.y = minf(vel.y, 14.0 * (1.0 - high / 4.0))

## Move along the chain, dealing with corners, ends and other solids.
func _ride(dist: float, inp: PlayerInput) -> void:
	var c := world.terrain.chains[chain]
	var dir := signf(dist)
	var left := absf(dist)
	var i := c.seg_at(u)
	while left > 0.0:
		var edge := c.cum[i + 1] if dir > 0.0 else c.cum[i]
		var room := absf(edge - u)
		if left < room:
			u += dir * left
			break
		left -= room
		var j := i + int(dir)
		if j < 0 or j >= c.seg_count():
			if c.closed and c.kind != "block":
				j = posmod(j, c.seg_count())
			else:
				u = edge
				if _step_across(edge, dir):
					return
				_leave(c.tangent(i) * (gs + c.drift))
				_coyote = COYOTE
				return
		var a := c.tangent(i)
		var b := c.tangent(j)
		var turn := a.angle_to(b) * dir
		if turn > CORNER:
			if absf(gs) >= WALLRUN_SPEED and turn < deg_to_rad(100.0) and inp.x * dir > 0.0:
				gs *= 0.94
				wall_running = true
				events.append(&"wallrun")
			else:
				u = edge - dir * 0.01
				gs = 0.0
				break
		elif turn < -CORNER:
			u = edge
			if _step_across(edge, dir):
				return
			var v := a * gs
			if (a * dir).dot(up) > 0.7 and Vector2(-b.y, b.x).dot(up) > 0.7:
				v += b * dir * 5.0   # over the top of a wall and onto the ledge
				v += up * 4.0
			_leave(v)
			_coyote = COYOTE
			return
		for l in c.loops:      # too slow to get round: walk on past the foot of it
			if absf(gs) < LOOP_SPEED and (dir > 0.0 and i < c.seg_at(l.u0 + 0.01) and j >= c.seg_at(l.u0 + 0.01) and j < c.seg_at(l.u1 + 0.01) or dir < 0.0 and i >= c.seg_at(l.u1 + 0.01) and j < c.seg_at(l.u1 + 0.01)):
				j = c.seg_at(l.u1 + 0.01) if dir > 0.0 else c.seg_at(l.u0 + 0.01) - 1
		i = j
		u = c.cum[i] + (0.0001 if dir > 0.0 else c.cum[i + 1] - c.cum[i] - 0.0001)
	var before := pos
	i = c.seg_at(u)
	var t := c.tangent(i)
	normal = Vector2(-t.y, t.x)
	pos = c.point(u) + normal * R
	z = c.z_at(u)
	vel = t * gs
	if wall_running and normal.dot(up) > 0.6:
		wall_running = false
	for l in c.loops:
		if u > l.u0 and u < l.u1:
			sides[l.id] = 1 if u > l.um else 0
	for hit in world.terrain.contacts(pos, R - 0.03, sides, chain):
		var other := world.terrain.chains[hit.chain]
		if vel.dot(hit.n) >= -0.01 or other.one_way or moon < 0 and other.kind == "burrow":
			continue
		if other.kind == "starry" or c.kind == "starry" and hit.n.dot(up) > 0.7:      # up onto the starlit stone, or off it at the foot
			var keep := absf(gs)
			_attach(hit)
			if other.kind == "starry": gs = signf(inp.x if inp.x != 0.0 else gs) * minf(keep, RUN_TOP); events.append(&"starstep")
			return
		if hit.n.dot(normal) > 0.5:
			_attach(hit)
		elif _smash(hit):
			continue
		else:
			gs = 0.0
			pos = before
			u = clampf(u - dist, 0.0, c.length)
		return

## Rows of blocks are separate solids: walk over the joins as if they were one floor.
func _step_across(edge: float, dir: float) -> bool:
	var t := Vector2(normal.y, -normal.x)
	var at := world.terrain.chains[chain].point(edge) + normal * (R - 0.02) + t * dir * 0.06
	for hit in world.terrain.contacts(at, R, sides, chain):
		if hit.n.dot(normal) > 0.98:
			_attach(hit)
			return true
	return false

func _jump(t: Vector2) -> void:
	var climb := _since_land < TRIPLE_WINDOW and absf(gs) > 6.0
	jump_count = (jump_count + 1) % 3 if climb and carry.is_empty() else 0
	# a running start jumps a little higher
	var lift := 1.0 + 0.14 * clampf((absf(gs) - WALK_TOP) / (RUN_TOP - WALK_TOP), 0.0, 1.0)
	var v0 := sqrt(2.0 * GRAV_RISE * JUMP_HEIGHTS[jump_count] * lift)
	var was_rolling := rolling
	var base := t * (gs + world.terrain.chains[chain].drift if chain >= 0 else gs)
	# jump away from the surface, but never lose height on gentle downhills
	if normal.dot(up) > 0.7:
		base -= up * minf(base.dot(up), 0.0)
	_leave(base + normal * v0)
	rolling = was_rolling
	_buffer = 0.0
	_cut_ok = true
	_no_attach = 0.05
	events.append(&"jump3" if jump_count == 2 else &"jump")
	if world.swaps:      # every jump changes which platforms are there
		world.phase = 1 - world.phase
		events.append(&"swap")

## Off a wall or a ceiling of starlit stone.
func _step_off(t: Vector2) -> void:
	var out := normal * (12.0 if normal.dot(up) > -0.5 else 5.0)
	_leave(t * gs * 0.6 + out + (up * STEP_LEAP if normal.dot(up) > -0.5 else Vector2.ZERO))
	facing = signf(normal.dot(right())) if absf(normal.dot(right())) > 0.4 else facing
	_buffer = 0.0
	_cut_ok = true
	_no_attach = 0.16
	_lock = 0.12
	jump_count = 0
	events.append(&"walljump")

func _leave(v: Vector2) -> void:
	mode = AIR
	vel = v
	chain = -1
	_kick = Vector2.ZERO
	charging = false
	wall_running = false
	gliding = false
	glide_left = GLIDE_TIME
	_air_dashed = false
	_cut_ok = false

func _attach(hit: Dictionary) -> void:
	var c := world.terrain.chains[hit.chain]
	var t := c.tangent(hit.seg)
	var fall := -vel.dot(hit.n)
	var fresh := mode != GROUND
	chain = hit.chain
	u = hit.u
	normal = hit.n
	gs = vel.dot(t) - c.drift
	# planets are forgiving: a head-on landing keeps most of your speed
	if fresh and c.kind == "planet" and mode != POUND:
		gs = (signf(gs) if absf(gs) > 2.0 else facing) * maxf(absf(gs), minf(vel.length() * 0.6, RUN_TOP))
	pos = c.point(u) + normal * R
	mode = GROUND
	gliding = false
	if fresh:
		_since_land = 0.0
		events.append(&"land_hard" if fall > 24.0 else &"land")

# ---------------------------------------------------------------- air

func _air(inp: PlayerInput, jump_down: bool, strike_down: bool, dash_down: bool, pound_down: bool, dt: float) -> void:
	normal = up
	var r := right()
	if _buffer > 0.0:
		if _coyote > 0.0:
			var along := vel.dot(r)
			gs = along
			_jump(r)
			_coyote = 0.0
			return
		if wall_t > 0.0:
			# up between two walls, never up one alone: a second kick off the same wall has no spring in it
			var again := _kick.dot(wall_n) > 0.5 and absf((pos - _kick_at).dot(wall_n)) < 1.5
			vel = wall_n * 12.5 + up * (6.0 if again else 15.5)
			facing = signf(wall_n.dot(r))
			_lock = 0.16
			wall_t = 0.0
			_buffer = 0.0
			_cut_ok = true
			if not again:
				_air_dashed = false
				glide_left = GLIDE_TIME
			_kick = wall_n
			_kick_at = pos
			events.append(&"walljump")
			return
	if _rope_wait <= 0.0 and ride.is_empty() and not world.ropes.is_empty() and _catch():
		return
	if inp.orbit and _orbit_wait <= 0.0 and ride.is_empty():
		var a := world.find_anchor(pos)
		if a >= 0:
			_start_orbit(a)
			return
	if strike_down:
		var look := vel.normalized() if vel.length() > 4.0 else r * facing
		var tg := world.find_target(pos, (look + r * facing).normalized(), HOMING_REACH)
		if not tg.is_empty():
			target = tg
			mode = HOMING
			_homing_t = 0.45
			events.append(&"homing")
			return
	if wet and ride.is_empty():
		_swim(inp, jump_down, dt)
		return
	if dash_down and not _air_dashed and carry.is_empty():
		_air_dashed = true
		if inp.x != 0.0:
			facing = signf(inp.x)
		vel = r * facing * maxf(AIR_DASH, vel.dot(r) * facing) + up * 1.5
		_float = 0.14
		rolling = true
		events.append(&"airdash")
	if pound_down:
		mode = POUND
		_float = 0.13
		rolling = true
		events.append(&"pound")
		return

	var vy := vel.dot(up)
	var vx := vel.dot(r)
	if _lock <= 0.0 and inp.x != 0.0:
		var pace := RUN_TOP if sprint else WALK_TOP
		if not ride.is_empty():
			pace = RIDE_RUN if sprint else RIDE_WALK
		var top := maxf(pace * absf(inp.x), absf(vx) if vx * inp.x > 0.0 else 0.0)
		vx = move_toward(vx, top * signf(inp.x), AIR_ACCEL * dt)
		facing = signf(inp.x)
	elif _lock <= 0.0:
		vx = move_toward(vx, 0.0, (AIR_GRIP if absf(vx) < RUN_TOP + 0.5 else 7.0) * dt)
	if _cut_ok and not inp.jump and vy > JUMP_CUT:
		vy = JUMP_CUT
		_cut_ok = false
	if jump_down and glide_left > 0.0 and _buffer > 0.0 and ride.is_empty():
		gliding = true
		events.append(&"glide")
	if not inp.jump or glide_left <= 0.0:
		gliding = false
	if _float <= 0.0:
		vy -= (GRAV_RISE if vy > 0.0 else GRAV_FALL) * world.pull * dt
	vy = maxf(vy, -FALL_MAX * sqrt(world.pull))
	if gliding and vy < 0.0:
		glide_left -= dt
		vy = maxf(vy, -GLIDE_FALL)
	if wall_t > 0.0 and inp.x * wall_n.dot(r) < 0.0 and vy < -WALL_SLIDE:
		vy = -WALL_SLIDE
	vel = r * vx + up * vy
	z = move_toward(z, 0.0, 3.0 * dt)
	_sweep(dt)

## In water he sinks slowly, each press is a stroke upwards, and down dives.
func _swim(inp: PlayerInput, jump_down: bool, dt: float) -> void:
	gliding = false
	rolling = false
	_air_dashed = false
	_cut_ok = false
	_kick = Vector2.ZERO
	glide_left = GLIDE_TIME
	if jump_down:
		vel.y = maxf(vel.y * 0.4, 0.0) + STROKE
		_buffer = 0.0
		events.append(&"stroke")
	var top := SWIM_FAST if inp.dash else SWIM_TOP
	if inp.x != 0.0:
		vel.x = move_toward(vel.x, top * inp.x, (34.0 if absf(vel.x) < top or vel.x * inp.x < 0.0 else 8.0) * dt)
		facing = signf(inp.x)
	else:
		vel.x = move_toward(vel.x, 0.0, 12.0 * dt)
	var low := -11.0 if inp.down else -SINK
	vel.y = move_toward(vel.y, low, (42.0 if inp.down else 13.0 if vel.y > low else 30.0) * dt)
	z = move_toward(z, 0.0, 3.0 * dt)
	_sweep(dt)

## Wind and currents carry him up to their own speed, whatever he is doing.
func _blown(dt: float) -> void:
	for q in world.zones:
		if q.push == Vector2.ZERO or not (q.rect as Rect2).has_point(pos): continue
		var way: Vector2 = q.push.normalized()
		var most: float = q.push.length()
		if mode == GROUND:
			if way.dot(normal) > 0.8 and most > 8.0:      # lifted off his feet
				_leave(vel + way * 5.0)
			elif chain >= 0 and absf(way.dot(normal)) < 0.5:
				var t := Vector2(normal.y, -normal.x)
				var s := way.dot(t)
				if gs * s < most * 0.7: gs += s * 34.0 * dt
			continue
		var now := vel.dot(way)
		if now < most: vel += way * minf((105.0 if way.y > 0.5 else 46.0) * dt, most - now)

# ---------------------------------------------------------------- ropes

func _bob(r: Dictionary) -> Vector2:
	return r.pos + Vector2(sin(r.ang), -cos(r.ang)) * r.hold

## Anywhere on the lower half will do.
func _catch() -> bool:
	for i in world.ropes.size():
		var r := world.ropes[i]
		if r.held: continue
		var way := Vector2(sin(r.ang), -cos(r.ang))
		var down := clampf((pos - r.pos).dot(way), r.len * 0.5, r.len)
		var off: Vector2 = pos - (r.pos + way * down)
		if off.length_squared() > (2.2 if down > r.len - 0.01 else 0.9): continue
		rope = i
		mode = ROPE
		r.held = true
		r.hold = down
		r.off = off      # drawn in to it over the next moment, not all at once
		r.spin = clampf(vel.dot(Vector2(cos(r.ang), sin(r.ang))) / down, -2.8, 2.8)
		gliding = false
		rolling = false
		_air_dashed = false
		events.append(&"rope")
		return true
	return false

func _let_go() -> void:
	if rope >= 0 and rope < world.ropes.size(): world.ropes[rope].held = false
	rope = -1

func _swing(inp: PlayerInput, jump_down: bool, dt: float) -> void:
	var r := world.ropes[rope]
	var was: float = r.hold      # he slides down to the knot, and slows as he goes, as a longer pendulum does
	r.hold = move_toward(r.hold, r.len, 2.6 * dt)
	r.spin *= was * was / (r.hold * r.hold)
	r.spin += (-34.0 * world.pull * sin(r.ang) + inp.x * 9.0 * (1.0 if r.spin * inp.x >= 0.0 else 0.4)) / r.hold * dt
	if inp.x == 0.0: r.spin -= r.spin * 0.12 * dt
	if absf(r.ang) > 1.05:      # near the top his weight goes light and the swing dies by itself
		r.spin -= signf(r.ang) * (absf(r.ang) - 1.05) * 60.0 * dt
		if r.spin * r.ang > 0.0: r.spin -= r.spin * 7.0 * dt
	r.ang += r.spin * dt
	r.off *= exp(-13.0 * dt)
	pos = _bob(r) + r.off
	vel = Vector2(cos(r.ang), sin(r.ang)) * r.spin * r.hold
	normal = Vector2(-sin(r.ang), cos(r.ang))
	if absf(vel.x) > 1.5: facing = signf(vel.x)
	if jump_down or inp.down and not _was.down:
		var v := vel * 1.15 + (Vector2(0, 11.0) if jump_down else Vector2.ZERO)
		_let_go()
		_leave(v)
		_buffer = 0.0
		_cut_ok = false
		_rope_wait = 0.35
		events.append(&"sling")

func _sweep(dt: float) -> void:
	var steps := ceili(vel.length() * dt / 0.18)
	for k in maxi(steps, 1):
		pos += vel * dt / maxi(steps, 1)
		_heads()
		for hit in world.terrain.contacts(pos, R, sides):
			var into: float = (vel - world.terrain.chains[hit.chain].vel).dot(hit.n)
			if into > -0.01:
				continue
			var facing_up: float = hit.n.dot(up)
			var c := world.terrain.chains[hit.chain]
			if moon < 0 and c.kind == "burrow": continue
			if c.kind == "starry" and _no_attach <= 0.0 and mode == AIR and not wet:
				var climb := vel.dot(up)
				_attach(hit)
				if absf(facing_up) < 0.5: gs = clampf(climb, -4.0, RUN_TOP) * signf(c.tangent(hit.seg).dot(up))
				events.append(&"starstep")
				return
			var tang := absf(vel.dot(c.tangent(hit.seg)))
			var curved: bool = world.terrain.loop_half(c, hit.seg)[0] != 0 and tang > STICK_SPEED + 3.0
			if (facing_up > 0.5 or curved) and _no_attach <= 0.0:
				_attach(hit)
				return
			if c.one_way or _smash(hit):
				continue
			pos += hit.n * (R - hit.d)
			vel -= hit.n * into
			if absf(facing_up) <= 0.5:
				wall_t = 0.12
				wall_n = hit.n

func _homing(dt: float) -> void:
	_homing_t -= dt
	var tg := target
	var to: Vector2 = tg.pos - pos
	var hop := HOMING_SPEED * dt
	if to.length() <= hop + 0.6:
		tg.alive = false
		tg.back = 3.0
		pos = tg.pos
		_bounce(facing)
		events.append(&"hit")
		return
	if _homing_t <= 0.0 or not tg.alive:
		_leave(vel * 0.5)
		return
	vel = to.normalized() * HOMING_SPEED
	if absf(vel.dot(right())) > 1.0:
		facing = signf(vel.dot(right()))
	pos += vel * dt
	for hit in world.terrain.contacts(pos, R, sides):      # no homing through floors
		if vel.dot(hit.n) < -0.01 and not world.terrain.chains[hit.chain].one_way:
			pos += hit.n * (R - hit.d)
			_leave(vel.slide(hit.n) * 0.4)
			return

func _bounce(dir: float) -> void:
	_leave(right() * dir * 11.0 + up * 13.5)
	_no_attach = 0.05

func _pound(inp: PlayerInput, dt: float) -> void:
	if inp.orbit and not full and ride.is_empty():
		full = true
		events.append(&"fullmoon")
	if _float > 0.0:
		vel = up * 1.0
		pos += vel * dt
		return
	vel = -up * POUND_SPEED * (1.2 if full else 1.0)
	_sweep(dt)
	if mode == GROUND and full and world.terrain.chains[chain].kind == "crack":      # through it, and on down
		var c := world.terrain.chains[chain]
		c.solid = false
		world.events.append([&"crumble", (c.pts[0] + c.pts[2]) * 0.5])
		events.append(&"smash")
		mode = POUND
		chain = -1
		return
	if mode != POUND: _heavy = 0.35 if full else 0.0
	if mode == GROUND:
		events.append(&"slam")
		var block := world.terrain.chains[chain].block
		if block >= 0:
			world.bump(block, true)
			if world.blocks[block].kind == "gone":
				_leave(up * 5.0)
		for c in world.creatures:      # the shock flips anything close by
			if c.alive and not c.kind in WorldSim.FRIENDLY and c.state != "held" and c.pos.distance_squared_to(pos) < (16.0 if full else 5.0):
				world.defeat(c)
		rolling = false
		# slamming a slope turns the fall into speed
		if absf(gs) > 8.0:
			rolling = true

# ---------------------------------------------------------------- orbit

func _start_orbit(a: int) -> void:
	anchor = a
	mode = ORBIT
	var from: Vector2 = pos - world.anchors[a].pos
	orbit_r = clampf(from.length(), 2.2, world.anchors[a].reach)
	var ccw := Vector2(-from.y, from.x).normalized()
	var spin := vel.dot(ccw)
	# a clear sideways pass keeps its direction; flying straight in swings under and forward
	orbit_dir = signf(spin) if absf(spin) > 0.75 * vel.length() and vel.length() > 3.0 else facing
	orbit_speed = clampf(vel.length(), ORBIT_MIN, ORBIT_MAX)
	rolling = false
	gliding = false
	events.append(&"orbit")

func _orbit(inp: PlayerInput, dt: float) -> void:
	var at: Vector2 = world.anchors[anchor].pos
	var ang := (pos - at).angle() + orbit_dir * orbit_speed / orbit_r * dt
	orbit_speed = move_toward(orbit_speed, ORBIT_MAX, 7.0 * dt)
	orbit_r = move_toward(orbit_r, 3.6, 5.0 * dt)
	var next := at + Vector2.from_angle(ang) * orbit_r
	vel = Vector2(-sin(ang), cos(ang)) * orbit_dir * orbit_speed
	normal = (at - next).normalized()
	facing = signf(vel.dot(right())) if absf(vel.dot(right())) > 1.0 else facing
	var blocked := false
	for hit in world.terrain.contacts(next, R, sides):
		if vel.dot(hit.n) < -0.01 and not world.terrain.chains[hit.chain].one_way:
			blocked = true
	if not blocked:
		pos = next
	z = move_toward(z, 0.0, 3.0 * dt)
	if not inp.orbit or blocked:
		_leave(vel * (0.0 if blocked else 1.12))
		_orbit_wait = 0.35
		if not blocked:
			events.append(&"sling")

# ---------------------------------------------------------------- the rest

func _loop_sides() -> void:
	for l in world.terrain.loops:
		if pos.x < l.x - l.r - 1.0:
			sides[l.id] = 0
		elif pos.x > l.x + l.r + 1.0:
			sides[l.id] = 1

func _objects() -> void:
	for i in world.targets.size():
		var t: Dictionary = world.targets[i]
		if t.alive and mode != HOMING and pos.distance_squared_to(t.pos) < 1.1:
			if mode == POUND or rolling or (mode == AIR and vel.dot(up) < 0.0):
				t.alive = false
				t.back = 3.0
				events.append(&"hit")
				if mode != GROUND:
					_bounce(signf(vel.dot(right())) if absf(vel.dot(right())) > 2.0 else 0.0)
	for s in world.springs:
		if pos.distance_squared_to(s.pos) < 1.2 and vel.dot(s.vel) < 0.9 * s.vel.length_squared():
			_leave(s.vel)
			_no_attach = 0.08
			events.append(&"spring")
	if mode == GROUND:
		for b in world.boosters:
			if pos.distance_squared_to(b.pos) < 1.6 and gs * signf(b.speed) < absf(b.speed):
				if absf(gs) < absf(b.speed) * 0.9:
					events.append(&"boost")
				gs = b.speed
	for d in world.dust:
		if not d.taken and pos.distance_squared_to(d.pos) < 1.0:
			d.taken = true
			dust += 1
			events.append(&"dust")
	for c in world.checkpoints:
		if not c.lit and absf(pos.x - c.pos.x) < 1.0 and pos.y > c.pos.y - 0.2 and pos.y < c.pos.y + 7.0:
			c.lit = true
			spawn = c.pos + Vector2(0, 0.6)
			events.append(&"checkpoint")
	if world.light_stone(pos):
		events.append(&"moonstone")
	for m in world.medals:
		if not m.taken and pos.distance_squared_to(m.pos) < 1.7:
			m.taken = true
			medals += 1
			events.append(&"medal")
	if pos.x > world.goal_x and not finished and (world.way.is_empty() or pos.y > world.goal_y - 4.0):      # not by falling past it
		finished = true
		# catch the sliding star for the big bonus
		bonus = 50 if absf(pos.y - world.goal_bar) < 1.0 else 10
		dust += bonus
		events.append(&"finish")

# ---------------------------------------------------------------- blocks, creatures, items

## Bumping blocks with your head.
func _heads() -> void:
	if vel.y <= 0.0 or up.y < 0.9:
		return
	var tall := 0.62 if power == 0 else 0.80
	if not ride.is_empty():
		tall += 0.75
	var best := -1
	var near := 0.95
	for i in world.blocks.size():
		var b: Dictionary = world.blocks[i]
		if b.kind == "gone":
			continue
		var rect: Rect2 = b.rect
		if pos.y + tall < rect.position.y or pos.y > rect.position.y - 0.2:
			continue
		var off := absf(pos.x - rect.get_center().x)
		if off < near:
			near = off
			best = i
	if best < 0:
		return
	var hit: Dictionary = world.blocks[best]
	pos.y = hit.rect.position.y - tall
	vel.y = -2.0
	_cut_ok = false
	if hit.kind == "pod" and hit.done > 0 and hit.item == "dust":
		dust += 1
	world.bump(best, power > 0 or not ride.is_empty())
	for c in world.creatures:
		if c.has("fresh"):
			c.erase("fresh")
			c.kind = "core" if power == 0 else "solar"

## Hold orbit away from a ring and he curls up small, to go where he otherwise could not.
func _wax(inp: PlayerInput) -> void:
	_heavy = maxf(_heavy - 1.0 / 120.0, 0.0)
	if mode != POUND and _heavy <= 0.0: full = false
	var want := inp.orbit and ride.is_empty() and carry.is_empty() and rope < 0 and mode in [GROUND, AIR]
	if want and mode == AIR and moon == 0 and world.find_anchor(pos) >= 0: want = false
	if want and moon == 0:
		moon = -1
		charging = false
		events.append(&"shrink")
	elif not want and moon < 0 and not (mode in [GROUND, AIR] and _low()):
		moon = 0
		events.append(&"grow")

## No room to stand up in.
func _low() -> bool:
	for hit in world.terrain.contacts(pos + up * 0.4, R + 0.05, sides):
		var c := world.terrain.chains[hit.chain]
		if c.kind == "burrow" or not c.one_way and hit.n.dot(up) < -0.5: return true
	return false

## Hold strike, let go: a fist of light flies out, knocks down what it meets, and comes home.
func _wind(inp: PlayerInput, dt: float) -> void:
	if not fist.is_empty():
		wind = 0.0
		_fly_fist(dt)
		return
	if inp.strike and carry.is_empty() and ride.is_empty() and mode in [GROUND, AIR]:
		if wind < WIND_UP and wind + dt >= WIND_UP: events.append(&"fist_ready")
		wind += dt
		return
	if wind >= WIND_UP and not inp.strike and mode in [GROUND, AIR]:
		var way := right() if mode != GROUND or world.terrain.chains[chain].kind != "starry" else Vector2(normal.y, -normal.x)
		fist = {pos = pos + way * facing * 0.7 + up * 0.1, dir = way * facing, t = 0.0, back = false, met = []}
		twirl = 0.0
		events.append(&"fist")
	wind = 0.0

func _fly_fist(dt: float) -> void:
	fist.t += dt
	if fist.back:
		fist.pos = (fist.pos as Vector2).move_toward(pos, (16.0 + 70.0 * (fist.t - fist.turn) + vel.length()) * dt)
		if pos.distance_to(fist.pos) < 0.8 or fist.t > 4.0:
			fist = {}
			events.append(&"fist_home")
			return
	else:
		fist.pos += fist.dir * FIST_SPEED * maxf(1.0 - 0.75 * fist.t / FIST_OUT, 0.0) * dt
		var stop: bool = fist.t >= FIST_OUT
		for hit in world.terrain.contacts(fist.pos, 0.36, sides):
			var c := world.terrain.chains[hit.chain]
			if c.one_way or hit.n.dot(fist.dir) > -0.35: continue
			if c.block >= 0: world.bump(c.block, true)
			world.events.append([&"spark", fist.pos])
			stop = true
			break
		if stop: fist.back = true; fist.turn = fist.t
	var at: Vector2 = fist.pos
	for c in world.creatures:
		if c.alive and c.state != "held" and not c.kind in WorldSim.FRIENDLY and c.pos.distance_squared_to(at) < 1.5:
			world.defeat(c)
			events.append(&"hit")
	_rescue(at, 0.8)
	if not world.boss.is_empty(): Duel.blow(world, at, 1.0, signf((fist.dir as Vector2).x))
	for t: Dictionary in world.targets:
		if t.alive and at.distance_squared_to(t.pos) < 1.6:
			t.alive = false; t.back = 3.0
			events.append(&"hit")
	for d in world.dust:
		if not d.taken and at.distance_squared_to(d.pos) < 1.4:
			d.taken = true
			dust += 1
			events.append(&"dust")
	for i in world.switches.size():      # each once a throw; what has to be found has to be fetched
		var s := world.switches[i]
		if s.kind == "key" or fist.met.has(i) or at.distance_squared_to(s.pos) > 1.8: continue
		fist.met.append(i)
		s.near = false
		Devices.use(self, s)
		s.near = pos.distance_squared_to(s.pos) < 1.5

func _rescue(at: Vector2, near: float) -> void:
	if world.set_free(at, near):
		dust += 25
		events.append(&"rescue")

## Carrying, throwing, fire and the spin attack. True if the press was used up.
func _hands(inp: PlayerInput, pressed: bool) -> bool:
	if not carry.is_empty():
		if inp.strike:
			carry.pos = pos + right() * facing * 0.75 + up * 0.1
			return true
		var c := carry
		carry = {}
		c.dir = facing
		c.grace = 0.3
		c.vel = Vector2.ZERO
		c.state = "shell" if inp.down else "slide"
		events.append(&"throw")
		return true
	if not pressed or charging:
		return false
	if Duel.toss(self): return true
	for c in world.creatures:
		if c.alive and c.kind == "shellback" and c.state == "shell" and c.pos.distance_squared_to(pos) < 2.6:
			carry = c
			c.state = "held"
			events.append(&"grab")
			return true
	if mode == AIR and power != 2 and not world.find_target(pos, right() * facing, HOMING_REACH).is_empty():
		return false
	if mode == GROUND or mode == AIR:
		if power == 2:
			if world.shots.size() < 3:
				world.shots.append({pos = pos + right() * facing * 0.6 + up * 0.2, vel = right() * facing * maxf(17.0, vel.dot(right()) * facing + 8.0) + up * -2.0, t = 0.0})
				events.append(&"fire")
			return true
		if power == 4 and world.hold_back(): events.append(&"timehold")
		if twirl > 0.0:
			_again = combo < 3
			return true
		_punch()
		return true
	return false

## One, two, and a burst of starlight. Each has to follow close on the last.
func _punch() -> void:
	combo = combo + 1 if _combo_t > 0.0 and combo < 3 else 1
	twirl = 0.32
	_combo_t = 0.62
	_again = false
	events.append(&"nova" if combo == 3 else &"twirl")

func _meet(inp: PlayerInput) -> void:
	if mode == GROUND:
		chain_stomps = 0
	if not world.boss.is_empty():
		Duel.touch(self)
		if twirl > 0.0 or mode == POUND or ram > 0.0: Duel.blow(world, pos, 2.3 if twirl > 0.0 and combo == 3 else 1.3, facing)
	if not world.captive.is_empty() and (twirl > 0.0 or mode == POUND or rolling or ram > 0.0 or mode == AIR and vel.dot(up) < 0.0): _rescue(pos, 1.0)
	for c in world.creatures:
		if not c.alive or c.state == "held":
			continue
		var gap: Vector2 = pos - c.pos
		var reach := (2.7 if combo == 3 else 1.5) if twirl > 0.0 else 0.92
		if gap.length_squared() > reach * reach:
			continue
		if c.kind == "ride":
			if ride.is_empty() and c.grace <= 0.0 and mode == AIR and vel.dot(up) < 0.0 and carry.is_empty():
				_mount(c)
			continue
		if c.kind in WorldSim.FRIENDLY:
			if c.state == "rise":
				continue
			c.alive = false
			c.back = INF
			var worth: int = {"core": 1, "solar": 2, "magnet": 3, "chrono": 4}[c.kind]
			if power == 0 or worth > power:
				if power > 0:
					reserve = maxi(reserve, power)
				power = worth
			else:
				reserve = maxi(reserve, worth)
			events.append(&"power")
			continue
		if mode == HOMING:
			continue
		if ram > 0.0 or rolling or twirl > 0.0 or mode == POUND or mode == ORBIT:
			world.defeat(c)
			events.append(&"hit")
			if mode == AIR and ram <= 0.0:      # keep your own direction, just pop up
				vel = right() * vel.dot(right()) + up * (16.0 if inp.jump else 11.5)
				_cut_ok = inp.jump
				_air_dashed = false
			continue
		if c.grace > 0.0:
			continue
		if mode == AIR and vel.dot(up) < 0.5 and gap.dot(up) > 0.22:
			_stomp(c, inp)
			continue
		if c.state == "shell":        # walk into a still shell and you kick it
			c.state = "slide"
			c.dir = signf(-gap.x) if absf(gap.x) > 0.05 else facing
			c.grace = 0.3
			events.append(&"kick")
			continue
		_hurt(signf(gap.x))
		return

func _stomp(c: Dictionary, inp: PlayerInput) -> void:
	chain_stomps += 1
	dust += chain_stomps
	events.append(&"stomp")
	if c.kind == "shellback":
		c.state = "shell" if c.state != "shell" else "slide"
		c.dir = signf(c.pos.x - pos.x) if absf(c.pos.x - pos.x) > 0.05 else facing
		c.grace = 0.2
	else:
		world.defeat(c)
	# holding jump springs you higher, so stomps can be chained upwards
	vel = right() * vel.dot(right()) + up * (18.5 if inp.jump else 11.5)
	_cut_ok = inp.jump
	gliding = false
	glide_left = GLIDE_TIME
	_air_dashed = false
	_kick = Vector2.ZERO

func _hurt(away: float) -> void:
	if hurt_t > 0.0 or finished:
		return
	if not ride.is_empty():      # the ride takes the hit and bolts: catch it again
		var r := ride
		_dismount(up * 13.0 + right() * -facing * 3.0)
		r.state = "flee"
		r.dir = facing
		hurt_t = 1.4
		events.append(&"hurt")
		return
	if power == 0:
		die(&"hit")
		return
	_let_go()
	power = 0
	hurt_t = 1.8
	events.append(&"hurt")
	if reserve > 0:      # the spare one floats down to you
		var it := world.spawn(["", "core", "solar", "magnet", "chrono"][reserve], pos + up * 5.0, facing, false)
		it.vel = Vector2.ZERO
		reserve = 0
	_leave(right() * (away if away != 0.0 else -facing) * 7.0 + up * 9.0)
	_lock = 0.25

## Standing on a wormhole and pressing down takes you through it.
func _wormhole() -> bool:
	for q in world.portals:
		if lead == null and q.open and pos.distance_to(q.pos) < 1.7:
			portal = q.level
			events.append(&"warp")
			if q.get("secret", false):      # a hidden way out counts as finishing
				secret = true
				finished = true
				events.append(&"finish")
			return true
	for w in world.warps:
		if w.get("shut", false): continue
		if pos.distance_squared_to(w.pos) < 1.3 and not _was.down:
			warp = w
			warp_t = 0.0
			mode = WARP
			gs = 0.0
			vel = Vector2.ZERO
			chain = -1
			events.append(&"warp")
			return true
	return false

func _warp(dt: float) -> void:
	var before := warp_t
	warp_t += dt / 0.9
	if warp_t < 0.5:
		pos = pos.lerp(warp.pos - Vector2(0, 0.5), 1.0 - exp(-12.0 * dt))
	elif before < 0.5:
		pos = (spawn if warp.has("home") else warp.to + Vector2(0, 0.6))
		events.append(&"warp_out")
	elif warp_t >= 1.0:
		_leave(Vector2(0, 9.0))

# ---------------------------------------------------------------- riding

func _mount(c: Dictionary) -> void:
	ride = c
	c.state = "held"
	pos = c.pos
	rolling = false
	gliding = false
	twirl = 0.0
	leaps = 1
	vel = right() * vel.dot(right()) - up * 2.0
	events.append(&"mount")

func _dismount(v: Vector2) -> void:
	ride.state = "idle"
	ride.grace = 0.45
	ride.vel = Vector2.ZERO
	ride = {}
	ram = 0.0
	_leave(v)
	_no_attach = 0.05

## Leap again in the air, charge with strike, hop off with down + jump. True if the jump was used.
func _riding(inp: PlayerInput, jump_down: bool, strike_down: bool, dt: float) -> bool:
	rolling = false
	charging = false
	_ram_wait = maxf(_ram_wait - dt, 0.0)
	if mode == GROUND:
		leaps = 1
	if jump_down and inp.down:
		pos += up * 0.8
		_buffer = 0.0
		_dismount(right() * vel.dot(right()) + up * 19.0)
		_cut_ok = true
		events.append(&"jump3")
		return true
	if strike_down and _ram_wait <= 0.0 and (mode == GROUND or mode == AIR):
		ram = 0.42
		_ram_wait = 0.75
		events.append(&"ram")
	if ram > 0.0:
		ram -= dt
		if mode == GROUND:
			gs = facing * maxf(absf(gs), RAM_SPEED)
		elif mode == AIR:
			vel = right() * facing * maxf(vel.dot(right()) * facing, RAM_SPEED) + up * maxf(vel.dot(up), -2.0)
		if ram <= 0.0:
			gs = clampf(gs, -RIDE_RUN, RIDE_RUN)
			if mode == AIR:
				vel = right() * clampf(vel.dot(right()), -RIDE_RUN, RIDE_RUN) + up * vel.dot(up)
	if jump_down and mode == AIR and leaps > 0 and _coyote <= 0.0 and wall_t <= 0.0:
		leaps -= 1
		vel = right() * vel.dot(right()) + up * 16.5
		_cut_ok = true
		_buffer = 0.0
		events.append(&"leap")
		return true
	return false

## A charge goes straight through breakable blocks.
func _smash(hit: Dictionary) -> bool:
	var block := world.terrain.chains[hit.chain].block
	if ram <= 0.0 or block < 0 or world.blocks[block].kind != "brick":
		return false
	world.blocks[block].bump = 0.0
	world.bump(block, true)
	return true

# ---------------------------------------------------------------- dangers

func _danger() -> void:
	for h in world.hazards:
		if pos.distance_to(h.pos) < h.r + R * (0.6 if moon == 0 else 0.35):
			_hurt(signf(pos.x - h.pos.x))
			return
	for b in world.bolts:
		if pos.distance_squared_to(b.pos) < 0.72 and b.t >= b.wait:
			_hurt(signf(pos.x - b.pos.x))
			return
	for v in world.waves:
		if absf(pos.x - v.pos.x) < 0.6 and pos.y < v.pos.y + 0.75 and pos.y > v.pos.y - 0.8:
			_hurt(v.dir)
			return
	for q in world.roots:
		if q.t > 0.05 and q.t < 0.85 and absf(pos.x - q.x) < 0.85 and pos.y > q.y - 0.5 and pos.y < q.y + 2.3:
			_hurt(signf(pos.x - q.x + 0.01))
			return
	if not world.chase.is_empty() and world.watch > world.chase.from and pos.x < world.chase.x and not finished:
		die(&"burn")
		return
	if world.boss.is_empty() or world.boss.state in ["dead", "sleep", "hit"] or (world.boss.state == "hover" and world.boss.t < 0.6):
		return
	var b := world.boss
	if pos.distance_to(b.pos) > b.r + R:
		return
	if b.state == "open" and mode != GROUND and pos.y > b.pos.y + b.r * 0.35:
		world.hit_boss()
		_leave(Vector2(signf(pos.x - b.pos.x + 0.01) * 5.0, 21.0))
		hurt_t = maxf(hurt_t, 0.7)
		events.append(&"stomp")
	elif b.state == "open" or b.state == "rest" and pos.y < b.pos.y + b.r * 0.5:      # its sides are safe while it lies there, just solid
		var side := signf(pos.x - b.pos.x + 0.001)
		if mode == GROUND: gs = side * 4.0
		else: vel.x = side * maxf(absf(vel.x) * 0.4, 3.0)
	else:
		_hurt(signf(pos.x - b.pos.x))
