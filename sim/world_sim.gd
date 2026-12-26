class_name WorldSim
extends RefCounted
## Everything the game logic knows about a level. No graphics here.

const FRIENDLY: Array[String] = ["core", "solar", "magnet", "chrono", "ride"]   # never a target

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
var crumbles: Array[Dictionary] = []  # {chain, t}: falls soon after you step on it, comes back later
var pulses: Array[Dictionary] = []    # {chain, beats, on, len}: solid only on some beats
var hazards: Array[Dictionary] = []   # {pos, r, a, b, secs, turn}: hurts to touch
var waves: Array[Dictionary] = []     # {pos, dir, t}: shock waves along the floor
var locks: Array[Dictionary] = []     # {x, x0, y, chain, stones, open}: a veil that parts once its three moonstones are lit
var zones: Array[Dictionary] = []     # {rect, kind, push}: water, wind, flip (gravity upside down), magnet (the same, but only with the Magnet power)
var ropes: Array[Dictionary] = []     # {pos, len, ang, spin, held, hold, off}: ropes to swing on; hold is how far down he has it
var bolts: Array[Dictionary] = []     # {pos, vel, wait, t}: things a boss drops or throws
# the rest is worked by Devices
var dials := {}                       # name -> number: what switches set and doors read
var switches: Array[Dictionary] = []  # {pos, id, kind: key, timer, lever or bell}
var gates: Array[Dictionary] = []     # {chain, id, need, span}: a door that opens, or a span that appears
var lances: Array[Dictionary] = []    # {pos, len, r0, spin, ang, arms, secs, on, lag}: turning beams
var covers: Array[Rect2] = []         # what stops a lance
var presses: Array[Dictionary] = []   # {pos, w, h, drop, secs, lag}: stampers
var caps: Array[Dictionary] = []      # {pos, w, power, lean, t}: they throw him upwards
var air := 0.0                        # seconds of breath, or 0 where it doesn't matter
var vents: Array[Dictionary] = []     # {pos, r}: air under water
var flood := {}                       # {y, y0, speed, to, on, wake, behind, x0, x1, kind}: rises under him
var vista := INF                      # a stage: where he stands, with the sky behind him kept clear
var dark := false                     # out of the light he can't stay long
var nerve := 2.6                      # how many seconds he can bear it
var lamps: Array[Dictionary] = []     # {pos, r} and, for one that travels, {pts, s, speed, len}
var eye := {}                         # {pos, secs, shut, x0, x1}: don't be seen moving
var echo := {}                        # {delay, x0, x1, trail}
var wrap := {}                        # {rect, id, need}: a room whose sides are joined
var swell := {}                       # {secs, low, high}: gravity comes and goes
var roots: Array[Dictionary] = []     # {x, y, t}: thorns the Rootmother sends up through the floor; t < 0 is a warning
var nears: Array[Dictionary] = []     # {chain, mid, r, on}: ground that is only there when he is close
var orbiters: Array[Dictionary] = []  # {planet, a, r, secs, lag, base}: planets that travel
var frames: Array[Dictionary] = []    # {rect, dist}: rooms the camera shows whole
var halls: Array[Dictionary] = []     # {rect, style, z}: a wall behind a room
var way: Array[Dictionary] = []       # {pos, id, need}: one way through, in order, for the proof
var trail: Trail = null               # the way through as a line, for the guide and the checkpoint bar
var steps: Array[int] = []            # thin platforms so low over the ground that he steps up on them
var watch_at := Vector2.ZERO
var back_at := Vector2.ZERO           # where he starts again
var seen := 0                         # stars of this level caught on an earlier visit, one bit each; they show dim
var pull := 1.0                       # how strong gravity is here
var swaps := false                    # this level has platforms that change places at every jump
var phase := 0                        # which set of them is solid
var kill_top := INF                   # falling upwards for ever counts too
var portals: Array[Dictionary] = []   # {pos, level, open}: doors in the hub
var bare := false                    # nobody will see its land, so none is drawn
var chase := {}                       # {x, from, speed, to}: a wall of light that hunts you
var boss := {}                        # see _boss
const FENCE_DEEP := 9.0
var fences: Array[Dictionary] = []    # {x, dir, y0, y1}: where a level gently ends, see PlayerSim._edges
var bars: Array[Dictionary] = []      # {chain, of}: the unseen part of a door or wall, over the top of it
var sky := PackedFloat32Array()       # the height he can reach over each stretch, see Bounds
var sky_from := 0
var bpm := 120.0
var name := ""
var theme := "dawn"
var events: Array = []                # [name, position] for effects and sound
var watch := 0.0                      # creatures only wake up near this x
var goal_x := INF
var goal_y := 0.0
## How far the course runs: to the goal, or to the end of the land where there is none (the hub).
func reach() -> float:
	if goal_x < INF:
		return goal_x
	var far := 0.0
	for c in terrain.chains:
		for p in c.pts: far = maxf(far, p.x)
	return far
var goal_bar := 0.0                   # height of the sliding star at the goal
var kill_y := -30.0
var start := Vector2(2, 0.5)
var bends: Array[Dictionary] = []     # {x0, x1, turn}: where the course curves through 3D
var crags: Array[Dictionary] = []     # {pos, z, r, tall}: a mass of rock placed behind something
var signs: Array[Dictionary] = []     # {pos, text}
var time := 0.0
const SLOW := 0.38                    # how fast the world goes while the Time Core holds it back
const SLOW_FOR := 3.0
const SLOW_REST := 6.5
var slow := 0.0                       # seconds of that left
var slow_wait := 0.0                  # and until it can be done again
var captive := {}                     # {pos, free, t}: the Moonling shut in a crystal somewhere in this level
var guests := 0                       # Moonlings set free so far, who live on this square

func zone(p: Vector2, kind: String) -> Dictionary:
	for z in zones:
		if z.kind == kind and not z.get("off", false) and (z.rect as Rect2).has_point(p): return z
	return {}

func flipped(p: Vector2, magnet: bool) -> bool:
	for z in zones:
		if not z.get("off", false) and (z.kind == "flip" or magnet and z.kind == "magnet") and (z.rect as Rect2).has_point(p): return true
	return false

## Gravity direction at a point (unit length).
func down_at(p: Vector2, magnet := false) -> Vector2:
	if flipped(p, magnet):
		return Vector2(0, 1)
	var best := Vector2.DOWN * -1.0   # y is up here, so down is (0, -1)
	best = Vector2(0, -1)
	var near := INF
	for pl in planets:
		var d: float = p.distance_to(pl.pos) - pl.r
		if d < pl.reach and d < near:
			near = d
			best = (pl.pos - p).normalized()
	return best

## True if time gave way.
func hold_back() -> bool:
	if slow_wait > 0.0: return false
	slow = SLOW_FOR
	slow_wait = SLOW_REST
	return true

## A blow landed here. True if it broke the Moonling's crystal.
func set_free(at: Vector2, near: float) -> bool:
	if captive.is_empty() or captive.free or at.distance_to(captive.pos) > near + 0.6: return false
	captive.free = true
	captive.t = 0.0
	events.append([&"shatter", captive.pos])
	return true

func step(real: float) -> void:
	slow = maxf(slow - real, 0.0)
	slow_wait = maxf(slow_wait - real, 0.0)
	var rate := SLOW if slow > 0.0 else 1.0
	var dt := real * rate
	if not captive.is_empty(): captive.t += real
	time += dt
	goal_bar = goal_y + 3.4 - 2.6 * cos(time * 1.9)
	Devices.step(self, dt)
	if rate < 1.0: Devices.ease(self, rate)
	for b in bars: terrain.chains[b.chain].solid = terrain.chains[b.of].solid
	for b in blocks:
		b.bump = maxf(b.bump - dt * 5.0, 0.0)
	_timed(dt)
	_boss(dt)
	_creatures(dt)
	_shots(dt)
	_ropes(dt)
	_bolts(dt)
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

## Light any moonstone within reach. True if one was. What is lit stays lit, even after a lost life.
func light_stone(p: Vector2) -> bool:
	for l in locks:
		if l.open or p.x < l.x0 - 4.0 or p.x > l.x + 1.0:
			continue
		for s in l.stones:
			if not s.lit and p.distance_squared_to(s.pos) < 1.7:
				s.lit = true
				if l.stones.all(func(o: Dictionary) -> bool: return o.lit):
					l.open = true
					terrain.chains[l.chain].solid = false
					events.append([&"veil", Vector2(l.x, l.y + 2.5)])
				return true
	return false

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
	slow = 0.0; slow_wait = 0.0
	Devices.reset(self)
	shots.clear()
	waves.clear()
	bolts.clear()
	roots.clear()
	for r in ropes:
		r.ang = 0.03; r.spin = 0.0; r.held = false; r.hold = r.len; r.off = Vector2.ZERO
	for b in blocks:      # a level that needs the Magnet always gives you another
		if b.item == "magnet" and b.kind == "pod": b.done = 1
	for k in crumbles:
		k.t = 0.0
		terrain.chains[k.chain].solid = true
	if not boss.is_empty() and boss.state != "dead":
		boss.tries = int(boss.get("tries", 0)) + int(boss.state != "sleep")
		boss.state = "sleep"; boss.hp = boss.most; boss.t = 0.0; boss.pos = boss.home
		Duel.sleep(boss)
		terrain.chains[boss.gate].solid = false
	for i in range(creatures.size() - 1, -1, -1):
		var c := creatures[i]
		if c.home == Vector2.INF:
			creatures.remove_at(i)
			continue
		c.pos = c.home; c.vel = Vector2.ZERO; c.dir = c.dir0
		c.state = "walk"; c.alive = true; c.t = 0.0; c.grace = 0.0

## A rope let go swings on, loses its swing little by little, and ends up stirring in the breeze.
func _ropes(dt: float) -> void:
	for r in ropes:
		if r.held: continue
		r.hold = r.len
		r.spin += (-34.0 * pull * sin(r.ang) + 0.5 * sin(time * 0.9 + r.pos.x)) / r.len * dt
		r.spin -= r.spin * 0.45 * dt
		r.ang += r.spin * dt

func _bolts(dt: float) -> void:
	for i in range(bolts.size() - 1, -1, -1):
		var b := bolts[i]
		b.t += dt
		if b.t < b.wait: continue
		b.vel.y -= 34.0 * dt
		b.pos += b.vel * dt
		if b.vel.y < 0.0 and terrain.floor_below(b.pos, 0.4, 0.5) > -INF or b.pos.y < kill_y:
			events.append([&"shatter", b.pos])
			if b.pos.y > kill_y: Duel.stick(self, b.pos.x)
			bolts.remove_at(i)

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
		if not boss.is_empty(): Duel.blow(self, s.pos, 0.7, signf(s.vel.x))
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
			if b.item in ["magnet", "chrono"]:
				it.kind = b.item
			else:
				it.kind = "core"       # the player's state decides which, see PlayerSim
				it.fresh = true
	elif strong:
		b.kind = "gone"
		terrain.chains[b.chain].solid = false
		events.append([&"crumble", top - Vector2(0, 0.6)])
	else:
		events.append([&"clack", top])

# ---------------------------------------------------------------- timed things and the boss

func beat() -> float:
	return time * bpm / 60.0

## The player is standing on this chain.
func step_on(chain: int) -> void:
	if terrain.chains[chain].kind == "mover":
		for m in movers:
			if m.chain == chain: m.ridden = true
	for k in crumbles:
		if k.chain == chain and k.t == 0.0:
			k.t = 0.001
			events.append([&"crack", (terrain.chains[chain].pts[0] + terrain.chains[chain].pts[1]) * 0.5])

## Tides and geysers follow the clock.
func breathe() -> void:
	for z in zones:
		if z.has("tide"):
			var r: Rect2 = z.rect
			r.size.y = lerpf(z.tide[0], z.tide[1], smoothstep(0.18, 0.82, 0.5 - 0.5 * cos((time - z.lag) * TAU / z.secs)))
			z.rect = r
		elif z.has("full"):
			z.push = z.full if fposmod(time - z.lag, z.secs) < z.len else Vector2.ZERO

func _timed(dt: float) -> void:
	breathe()
	for z in zones:
		if z.has("full") and fposmod(time - z.lag, z.secs) < dt: events.append([&"geyser", (z.rect as Rect2).get_center()])
	for k in crumbles:
		if k.t > 0.0:
			var was: float = k.t
			k.t += dt
			if was < 0.7 and k.t >= 0.7:
				terrain.chains[k.chain].solid = false
				events.append([&"crumble", (terrain.chains[k.chain].pts[0] + terrain.chains[k.chain].pts[1]) * 0.5])
			elif k.t > 3.4:
				k.t = 0.0
				terrain.chains[k.chain].solid = true
	for k in pulses:
		terrain.chains[k.chain].solid = phase == k.side if k.has("side") else fposmod(beat() - k.on, k.beats) < k.len
	for h in hazards:
		if h.has("drop"):      # a meteor: a second in the air, then gone until the next
			var at := fposmod(time - h.lag, h.secs)
			h.pos = h.a.lerp(h.b, at / h.drop) if at < h.drop else h.a + Vector2(0, 300)
			if at >= h.drop and at - dt < h.drop: events.append([&"meteor", h.b])
		elif h.secs > 0.0:
			h.pos = h.a.lerp(h.b, 0.5 - 0.5 * cos(time * TAU / h.secs))
	for i in range(waves.size() - 1, -1, -1):
		var v := waves[i]
		v.t += dt
		v.pos.x += v.dir * 10.0 * dt
		if v.t > 2.4:
			waves.remove_at(i)
	if not chase.is_empty() and watch > chase.from:
		# keeps up the pressure, but never lets a good run feel hopeless
		chase.x = maxf(chase.x + chase.speed * dt, minf(watch - 34.0, chase.to))
		chase.x = minf(chase.x, chase.to)

## The Magnetar hovers over you, drops, sends out shock waves, then lies open for a moment.
func _boss(dt: float) -> void:
	if boss.is_empty() or boss.state == "dead":
		return
	var b := boss
	b.t += dt
	for i in range(roots.size() - 1, -1, -1):
		var was: float = roots[i].t
		roots[i].t += dt
		if was < 0.0 and roots[i].t >= 0.0: events.append([&"root", Vector2(roots[i].x, roots[i].y)])
		if roots[i].t > 1.0: roots.remove_at(i)
	var rage: float = (b.most - b.hp) * 2.0 / (b.most - 1.0)      # 0 at first, 2 at the last
	if b.state != "sleep": Duel.step(self, rage, dt)
	if b.state == "dead": return
	match b.state:
		"sleep":
			if watch > b.x0 + 5.0:
				terrain.chains[b.gate].solid = true
				b.state = "hover"; b.t = 0.0
				Duel.wake(self)
				events.append([&"boss_wake", b.pos])
		"hover":
			var calm: bool = b.t > Duel.hover_time(b, rage) - 0.85      # nothing new underfoot just before it drops
			if b.kind == 1 and not calm and floori(b.t / 0.7) > floori((b.t - dt) / 0.7):      # ice shaken from the roof, one each side of you
				for d: float in [-1.0, 1.0]:
					bolts.append({pos = Vector2(clampf(watch + d * (2.2 + 1.3 * floorf(b.t / 0.7)), b.x0 + 1.0, b.x1 - 1.0), b.floor + 13.0), vel = Vector2.ZERO, wait = 0.75, t = 0.0})
			if b.kind == 3 and not calm and floori((b.t + 0.5) / 1.1) > floori((b.t + 0.5 - dt) / 1.1):      # up through the floor, where he stands
				for k in 1 + int(rage): _root(watch + [0.0, 5.0, -5.0][k], 1.0)
			var want := Vector2(clampf(watch, b.x0 + 3.0, b.x1 - 3.0), b.floor + 8.0 + sin(b.t * 3.0) * 0.4)
			b.pos = b.pos.lerp(want, 1.0 - exp(-(2.4 + rage * 0.7) * dt))
			if b.t > Duel.hover_time(b, rage):
				b.turn = int(b.get("turn", 0)) + 1
				b.state = "inhale" if b.kind == 4 and b.turn % 2 == 0 else "warn"; b.t = 0.0
				b.ripe = false
				events.append([&"boss_inhale" if b.state == "inhale" else &"boss_warn", b.pos])
		"inhale":      # everything not holding on goes in; then it all comes out again
			b.pos = b.pos.lerp(Vector2((b.x0 + b.x1) * 0.5, b.floor + 5.2), 1.0 - exp(-3.0 * dt))
			if b.t > 2.5:
				var n := 6 + int(rage) * 2
				for k in n:
					bolts.append({pos = b.pos, vel = Vector2.from_angle(lerpf(0.12, PI - 0.12, k / (n - 1.0))) * (15.0 + 3.0 * (k % 2)), wait = 0.0, t = 0.0})
				events.append([&"boss_spit", b.pos])
				b.state = "hover"; b.t = 0.0
				Duel.hover(self)
		"warn":
			b.pos.y += dt * 1.5
			if b.t > 0.65 - rage * 0.08:
				b.state = "slam"; b.t = 0.0; b.vy = 0.0
		"slam":
			b.vy -= 130.0 * dt
			b.pos.y += b.vy * dt
			if b.pos.y <= b.floor + b.r:
				b.pos.y = b.floor + b.r
				b.state = "open" if b.kind == 0 else "rest"; b.t = 0.0
				b.ripe = true
				events.append([&"boss_slam", b.pos - Vector2(0, b.r)])
				var jam := Duel.jammed(b)
				if jam: hit_boss()
				if b.state == "dead": return
				if b.kind == 2:      # red-hot rivets thrown up and out
					for k in 5 + int(rage):
						bolts.append({pos = b.pos + Vector2(0, 1.5), vel = Vector2(lerpf(-9.0, 9.0, k / (4.0 + int(rage))), 19.0), wait = 0.0, t = 0.0})
				if jam: return
				if b.kind == 3:      # they march away from where she fell
					for k in 4:
						for d: float in [-1.0, 1.0]: _root(b.pos.x + d * (4.8 + k * 4.4), 1.15 + k * 0.38)
				else: for d: float in [-1.0, 1.0]:
					waves.append({pos = Vector2(b.pos.x + d * 1.6, b.floor + 0.35), dir = d, t = 0.0})
		"open":
			if b.t > 3.5 - rage * 0.35:
				b.state = "hover"; b.t = 0.0
		"rest":      # shut tight, and spiked: no use jumping on it
			if b.t > Duel.rest_time(b):
				b.state = "hover"; b.t = 0.0
				Duel.hover(self)
		"hit":
			b.pos.y += dt * 5.0
			if b.kind == 4 and b.t > 0.45 and b.t - dt <= 0.45:      # gone, and back at the other end
				b.pos = Vector2(b.x0 + 5.0 if b.pos.x > (b.x0 + b.x1) * 0.5 else b.x1 - 5.0, b.floor + 9.0)
				events.append([&"boss_blink", b.pos])
			if b.t > 0.9:
				b.state = "hover"; b.t = 0.0
				Duel.hover(self)

func _root(x: float, wait: float) -> void:
	if x > boss.x0 + 0.6 and x < boss.x1 - 0.6: roots.append({x = x, y = boss.floor, t = -wait})

func hit_boss() -> void:
	boss.hp -= 1
	boss.t = 0.0
	waves.clear()
	bolts.clear()
	roots.clear()
	if boss.hp <= 0:
		boss.state = "dead"
		terrain.chains[boss.gate].solid = false
		terrain.chains[boss.exit].solid = false
		events.append([&"boss_dead", boss.pos])
	else:
		boss.state = "hit"
		boss.ripe = false
		events.append([&"boss_hit", boss.pos])
