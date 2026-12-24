class_name WorldSim
extends RefCounted
## Everything the game logic knows about a level. No graphics here.

const FRIENDLY: Array[String] = ["core", "solar", "ride"]   # never a target

var terrain := Terrain.new()
var planets: Array[Dictionary] = []   # {pos, r, reach, chain}
var anchors: Array[Dictionary] = []   # {pos, reach}
var targets: Array[Dictionary] = []   # {pos, alive, back}
var springs: Array[Dictionary] = []   # {pos, vel}
var boosters: Array[Dictionary] = []  # {pos, speed}
var dust: Array[Dictionary] = []      # {pos, taken}
var checkpoints: Array[Dictionary] = [] # {pos, lit}
var blocks: Array[Dictionary] = []    # {rect, kind, item, chain, done, bump}
var creatures: Array[Dictionary] = [] # {kind, pos, vel, dir, state, alive, home, back, t, r}
var movers: Array[Dictionary] = []    # {chain, a, b, secs, half}
var warps: Array[Dictionary] = []     # {pos, to}
var medals: Array[Dictionary] = []    # {pos, taken}
var shots: Array[Dictionary] = []     # {pos, vel, t}
var events: Array = []                # [name, position] for effects and sound
var watch := 0.0                      # creatures only wake up near this x
var goal_x := INF
var goal_y := 0.0
var goal_bar := 0.0                   # height of the sliding star at the goal
var kill_y := -30.0
var start := Vector2(2, 0.5)
var bends: Array[Dictionary] = []     # {x0, x1, turn}: where the course curves through 3D
var signs: Array[Dictionary] = []     # {pos, text}
var time := 0.0

## Gravity direction at a point (unit length).
func down_at(p: Vector2) -> Vector2:
	var best := Vector2.DOWN * -1.0   # y is up here, so down is (0, -1)
	best = Vector2(0, -1)
	var near := INF
	for pl in planets:
		var d: float = p.distance_to(pl.pos) - pl.r
		if d < pl.reach and d < near:
			near = d
			best = (pl.pos - p).normalized()
	return best

func step(dt: float) -> void:
	time += dt
	goal_bar = goal_y + 3.4 - 2.6 * cos(time * 1.9)
	for m in movers:
		var c := terrain.chains[m.chain]
		var k: float = 0.5 - 0.5 * cos(time * TAU / m.secs)
		var at: Vector2 = m.a.lerp(m.b, k)
		c.vel = (at - Vector2(c.pts[0].x + m.half, c.pts[0].y)) / dt
		c.pts[0] = at - Vector2(m.half, 0)
		c.pts[1] = at + Vector2(m.half, 0)
	for b in blocks:
		b.bump = maxf(b.bump - dt * 5.0, 0.0)
	_creatures(dt)
	_shots(dt)
	for t in targets:
		if not t.alive:
			t.back -= dt
			if t.back <= 0.0:
				t.alive = true

## Best drone to home in on (creatures have to be stomped): close, and roughly where the player is heading. Empty if none.
func find_target(p: Vector2, dir: Vector2, reach: float) -> Dictionary:
	var best := {}
	var score := INF
	for t in targets:
		if not t.alive:
			continue
		var to: Vector2 = t.pos - p
		var d := to.length()
		if d > reach or d < 0.01 or to.dot(dir) / d < 0.2:
			continue
		if d < score:
			score = d
			best = t
	return best

func find_anchor(p: Vector2) -> int:
	var best := -1
	var near := INF
	for i in anchors.size():
		var d: float = p.distance_to(anchors[i].pos)
		if d < anchors[i].reach and d < near:
			near = d
			best = i
	return best

# ---------------------------------------------------------------- creatures and items

const SHELL_SPEED := 17.0

## kinds: trundler (walks), shellback (walks, hides in its shell), flutter (flies),
## core and solar (power-ups that slide out of star pods)
func spawn(kind: String, pos: Vector2, dir := -1.0, keep := true) -> Dictionary:
	var c := {kind = kind, pos = pos, vel = Vector2.ZERO, dir = dir, state = "walk", alive = true,
		home = pos if keep else Vector2.INF, dir0 = dir, back = 0.0, t = 0.0, grace = 0.0, r = 0.45, seen = keep}
	creatures.append(c)
	return c

## After losing a life everything is back in its place. Loose items are gone.
func reset() -> void:
	shots.clear()
	for i in range(creatures.size() - 1, -1, -1):
		var c := creatures[i]
		if c.home == Vector2.INF:
			creatures.remove_at(i)
			continue
		c.pos = c.home; c.vel = Vector2.ZERO; c.dir = c.dir0
		c.state = "walk"; c.alive = true; c.t = 0.0; c.grace = 0.0

func defeat(c: Dictionary) -> void:
	c.alive = false
	c.back = INF
	events.append([&"pop", c.pos])

func _sides() -> PackedInt32Array:
	var s := PackedInt32Array()
	s.resize(terrain.loops.size())
	return s

func _creatures(dt: float) -> void:
	var sides := _sides()
	for c in creatures:
		c.grace = maxf(c.grace - dt, 0.0)
		if not c.alive or c.state == "held" or absf(c.pos.x - watch) > 38.0:
			continue
		c.t += dt
		if c.kind == "flutter":
			c.pos = c.home + Vector2(sin(c.t * 1.1) * 2.2 * c.dir, sin(c.t * 2.6) * 0.7)
			continue
		if c.state == "rise":      # an item growing out of its pod
			c.pos.y += dt * 2.0
			if c.t > 0.55:
				c.state = "walk"
			continue
		var speed := 2.2
		if c.kind == "ride": speed = 11.0 if c.state == "flee" else 0.0
		elif c.kind in FRIENDLY: speed = 3.6
		elif c.state == "shell": speed = 0.0
		elif c.state == "slide": speed = SHELL_SPEED
		c.vel.x = speed * c.dir
		c.vel.y = maxf(c.vel.y - 40.0 * dt, -26.0)
		c.pos += c.vel * dt
		var floor_y := terrain.floor_below(c.pos, 0.9)
		var grounded := false
		if c.vel.y <= 0.0 and c.pos.y - c.r <= floor_y + 0.02:
			c.pos.y = floor_y + c.r
			c.vel.y = 0.0
			grounded = true
		for h in terrain.contacts(c.pos + Vector2(0, 0.05), c.r, sides):
			if absf(h.n.y) < 0.5 and h.n.x * c.dir < 0.0 and not terrain.chains[h.chain].one_way:
				if c.state == "slide" and terrain.chains[h.chain].block >= 0:
					bump(terrain.chains[h.chain].block, true)
				c.dir = -c.dir
				if c.state == "slide":
					events.append([&"clack", c.pos])
				break
		if grounded and c.state == "walk" and not c.kind in FRIENDLY:
			if terrain.floor_below(c.pos + Vector2(c.dir * 0.7, 0), 1.4) == -INF:
				c.dir = -c.dir
		if c.state == "slide":
			for o in creatures:
				if o.alive and not is_same(o, c) and o.state != "held" and not o.kind in FRIENDLY and o.pos.distance_squared_to(c.pos) < 0.9:
					defeat(o)
		if c.pos.y < kill_y:
			c.alive = false
			c.back = INF

func _shots(dt: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s := shots[i]
		s.t += dt
		s.vel.y -= 48.0 * dt
		s.pos += s.vel * dt
		var gone: bool = s.t > 2.2
		var f := terrain.floor_below(s.pos, 0.6)
		if s.vel.y < 0.0 and s.pos.y - 0.2 < f:
			s.pos.y = f + 0.2
			s.vel.y = 9.5
		for h in terrain.contacts(s.pos, 0.2, _sides()):
			if absf(h.n.y) < 0.5 and h.n.dot(s.vel) < 0.0:
				gone = true
		for c in creatures:
			if c.alive and not c.kind in FRIENDLY and c.pos.distance_squared_to(s.pos) < 0.55:
				defeat(c)
				gone = true
		if gone:
			events.append([&"spark", s.pos])
			shots.remove_at(i)

## Knock a block from below, from the side with a shell, or from above with a slam.
func bump(i: int, strong: bool) -> void:
	var b := blocks[i]
	if b.bump > 0.0 or b.kind == "gone":
		return
	b.bump = 1.0
	var top: Vector2 = b.rect.position + Vector2(b.rect.size.x * 0.5, b.rect.size.y)
	for c in creatures:      # whatever stands on it gets knocked off
		if c.alive and absf(c.pos.x - top.x) < 1.0 and absf(c.pos.y - c.r - top.y) < 0.4:
			if c.kind == "ride":
				pass
			elif c.kind in FRIENDLY:
				c.vel.y = 9.0
			else:
				defeat(c)
	if b.kind == "pod" and b.done <= 0:
		events.append([&"clack", top])
	elif b.kind == "pod":
		b.done -= 1
		if b.item == "dust":
			events.append([&"pod_dust", top])
		else:
			events.append([&"pod_item", top])
			var it := spawn("item", top + Vector2(0, -0.55), 1.0, false)
			it.state = "rise"
			it.kind = "core"       # the player's state decides which, see PlayerSim
			it.fresh = true
	elif strong:
		b.kind = "gone"
		terrain.chains[b.chain].solid = false
		events.append([&"crumble", top - Vector2(0, 0.6)])
	else:
		events.append([&"clack", top])
