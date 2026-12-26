class_name Course
extends RefCounted
## Draws a level piece by piece from left to right, like a pen on paper.

const STEP := 0.4
var w := WorldSim.new()
var at := Vector2.ZERO
var _c: Terrain.Chain
var _z := 0.0
var _half := 2.2
var cliff := 0.0      # depth of the land, 0 for thin tracks

func _init() -> void:
	begin(Vector2.ZERO)

func begin(p: Vector2) -> void:
	end()
	at = p
	_c = Terrain.Chain.new()
	if cliff > 0.0:
		_push(p - Vector2(0, cliff))
		_c.base = p.y - cliff
	_push(p)

func end() -> void:
	if _c != null and _c.pts.size() > 1 and not (cliff > 0.0 and _c.base < INF and at.x - _c.pts[0].x < 0.1):
		if cliff > 0.0 and _c.base < INF:
			_push(Vector2(at.x, _c.base))
		w.terrain.add(_c)
	_c = null

## The way in: open country, a hillside that runs down to where the level starts at x.
## Nothing blocks him; the hill just gets too steep to be worth it.
func open_start(p: Vector2, depth := 16.0) -> void:
	land(p + Vector2(-66, 13.5), depth)
	if _c.base > p.y - 1.0:      # thin land: measured from the hilltop, its underside would stand up as a wall at the road's end
		_c.base = p.y - depth
		_c.pts[0].y = _c.base
	flat(44)
	hill(22, -13.5)
	w.fences.append({x = p.x + 1.0, dir = -1.0, y0 = p.y - 20.0, y1 = INF})
	if p.x < -20.0: w.start = p + Vector2(12, 0.5)      # a long way in: he starts at the beginning of it, before the sign

## The way out, the other way round.
func open_end(depth := 16.0) -> void:
	if cliff <= 0.0:
		land(at, depth)
		flat(6)
	w.fences.append({x = at.x - 1.0, dir = 1.0, y0 = at.y - 20.0, y1 = INF})
	hill(22, 13.5)
	flat(44)
	end()

## A small floating island with raised banks, for hidden places. p is the left end of its floor.
func isle(p: Vector2, width: float) -> void:
	var kept := [_c, at, _z, _half, cliff]
	_c = null
	_z = 0.0; _half = 2.2
	land(p + Vector2(-19, 8.5), 13.0)
	_c.floats = true
	flat(5); hill(14, -8.5); flat(width); hill(14, 8.5); flat(5)
	end()
	w.fences.append({x = p.x - 0.5, dir = -1.0, y0 = p.y - 8.0, y1 = p.y + 24.0})
	w.fences.append({x = p.x + width + 0.5, dir = 1.0, y0 = p.y - 8.0, y1 = p.y + 24.0})
	_c = kept[0]; at = kept[1]; _z = kept[2]; _half = kept[3]; cliff = kept[4]

func _push(p: Vector2) -> void:
	_c.pts.append(p); _c.z.append(_z); _c.half.append(_half)
	at = p

func flat(length: float) -> void:
	hill(length, 0.0)

## Smooth rise or drop.
func hill(length: float, rise: float) -> void:
	var a := at
	var n := maxi(ceili(length / STEP), 1) if rise != 0.0 else maxi(ceili(length / 2.0), 1)
	for i in range(1, n + 1):
		var k := float(i) / n
		_push(a + Vector2(length * k, rise * (0.5 - 0.5 * cos(PI * k))))

## Curve upwards (ramp lip) by an angle.
func ramp(radius: float, degrees: float) -> void:
	var o := at + Vector2(0, radius)
	var n := maxi(ceili(deg_to_rad(degrees) * radius / STEP), 2)
	for i in range(1, n + 1):
		var a := deg_to_rad(degrees) * i / n
		_push(o + Vector2(sin(a), -cos(a)) * radius)

func wall(height: float) -> void:
	_push(at + Vector2(0, height))

func gap(length: float, rise := 0.0) -> void:
	begin(at + Vector2(length, rise))

func _shift(length: float, z: float, half: float) -> void:
	var a := at
	var z0 := _z
	var h0 := _half
	var n := ceili(length / STEP)
	for i in range(1, n + 1):
		var k := smoothstep(0.0, 1.0, float(i) / n)
		_z = lerpf(z0, z, k)
		_half = lerpf(h0, half, k)
		_push(a + Vector2(length * i / n, 0))

func loop(radius: float) -> void:
	_shift(9.0, -1.7, 1.5)
	var o := at + Vector2(0, radius)
	var i0 := _c.pts.size() - 1
	var n := 72
	for i in range(1, n + 1):
		var a := TAU * i / n
		_z = lerpf(-1.7, 1.7, smoothstep(0.0, 1.0, float(i) / n))
		_push(o + Vector2(sin(a), -cos(a)) * radius)
	var u0 := 0.0
	for i in range(1, i0 + 1):
		u0 += _c.pts[i].distance_to(_c.pts[i - 1])
	var arc := 2.0 * radius * sin(PI / n) * n
	_c.loops.append({u0 = u0, um = u0 + arc * 0.5, u1 = u0 + arc, x = o.x, y = o.y, r = radius, id = -1})
	_shift(9.0, 0.0, 2.2)

func platform(p: Vector2, width: float) -> void:
	var c := Terrain.Chain.new()
	c.one_way = true
	c.kind = "platform"
	for i in 2:
		c.pts.append(p + Vector2(width * i, 0)); c.z.append(0.0); c.half.append(1.6)
	w.terrain.add(c)

## Start a piece of solid land (or, with depth 0, a thin stone track).
func land(p: Vector2, depth := 16.0) -> void:
	end()
	cliff = depth
	begin(p)

## A platform that drops away just after you land on it.
func crumble(p: Vector2, width := 3.0) -> void:
	platform(p, width)
	w.terrain.chains[-1].kind = "crumble"
	w.crumbles.append({chain = w.terrain.chains.size() - 1, t = 0.0})

## A platform that is only there on some beats of the music.
func pulse(p: Vector2, width: float, on: float, length := 2.0, beats := 4.0) -> void:
	platform(p, width)
	w.terrain.chains[-1].kind = "pulse"
	w.pulses.append({chain = w.terrain.chains.size() - 1, on = on, len = length, beats = beats})

## A platform of the light set (side 0) or the dark one (side 1); each jump swaps which is there.
func swap(p: Vector2, width: float, side: int) -> void:
	platform(p, width)
	w.terrain.chains[-1].kind = "pulse"
	w.swaps = true
	w.pulses.append({chain = w.terrain.chains.size() - 1, side = side, on = 0.0, len = 1.0, beats = 1.0})

## A burning stone that lands at p every so often.
func meteor(p: Vector2, secs: float, lag := 0.0, slant := 9.0) -> void:
	w.hazards.append({pos = p + Vector2(0, 300), r = 1.0, a = p + Vector2(-slant, 30), b = p + Vector2(0, 0.4), secs = secs, lag = lag, drop = 1.15})

## Water whose surface climbs from `low` to the top of the box and back.
func tide(p: Vector2, size: Vector2, low: float, secs: float, lag := 0.0) -> void:
	water(p, size)
	w.zones[-1].merge({tide = [low, size.y], secs = secs, lag = lag})

## A jet that blows for `length` seconds out of every `secs`.
func geyser(p: Vector2, size: Vector2, push: Vector2, secs: float, length: float, lag := 0.0) -> void:
	wind(p, size, push)
	w.zones[-1].merge({full = push, secs = secs, len = length, lag = lag})

## A grind rail through some points.
func rail(points: Array[Vector2]) -> void:
	var c := Terrain.Chain.new()
	c.one_way = true
	c.kind = "rail"
	var n := points.size()
	for i in n - 1:
		var a := points[maxi(i - 1, 0)]
		var b := points[i]
		var d := points[i + 1]
		var e := points[mini(i + 2, n - 1)]
		var steps := maxi(ceili(b.distance_to(d) / STEP), 2)
		for k in steps:
			c.pts.append(b.cubic_interpolate(d, a, e, float(k) / steps))
	c.pts.append(points[n - 1])
	for i in c.pts.size():
		c.z.append(0.0); c.half.append(0.12)
	w.terrain.add(c)

func hazard(p: Vector2, r := 0.55) -> void:
	w.hazards.append({pos = p, r = r, a = p, b = p, secs = 0.0})

func hazard_move(a: Vector2, b: Vector2, secs: float, r := 0.6) -> void:
	w.hazards.append({pos = a, r = r, a = a, b = b, secs = secs})

## Twenty-eight metres that can't be rushed: a veil of light across the way, and three moonstones
## to light before it parts. One is always high and one behind you, so you have to stop and climb.
const LOCK := 28.0
func moonlock(style: int) -> void:
	var o := at
	flat(LOCK)
	checkpoint(o + Vector2(3, 0))
	var stones: Array
	match style:
		0:      # two steps up and back over your own head
			platform(o + Vector2(9, 2.8), 5.0)
			platform(o + Vector2(15.5, 5.4), 4.5)
			platform(o + Vector2(7.5, 7.8), 5.5)
			stones = [Vector2(21, 1.2), Vector2(18, 7.6), Vector2(9.0, 9.8)]
		1:      # thorns rise and fall between the steps
			platform(o + Vector2(5, 2.8), 4.0)
			platform(o + Vector2(16.5, 2.8), 4.5)
			platform(o + Vector2(10.5, 5.6), 4.5)
			hazard_move(o + Vector2(12.8, 0.5), o + Vector2(12.8, 2.6), 2.6)
			stones = [Vector2(19.5, 5.0), Vector2(12.8, 7.8), Vector2(6.0, 5.0)]
		3:      # a rope between two ledges
			rope(o + Vector2(13.5, 11.0), 6.0)
			platform(o + Vector2(3.5, 2.8), 4.0)
			platform(o + Vector2(19.5, 6.2), 4.0)
			platform(o + Vector2(4.0, 6.2), 4.0)
			stones = [Vector2(13.5, 1.2), Vector2(6.0, 8.2), Vector2(21.5, 8.2)]
		4:      # a rising wind with a ledge on each side
			wind(o + Vector2(11.0, 0), Vector2(4.5, 12.5), Vector2(0, 12.0))
			platform(o + Vector2(4.5, 7.0), 4.5)
			platform(o + Vector2(17.5, 7.0), 4.5)
			stones = [Vector2(13.2, 12.0), Vector2(19.5, 9.0), Vector2(6.5, 9.0)]
		_:      # a lift to the top, a leap to each side
			mover(o + Vector2(13.5, 0.3), o + Vector2(13.5, 6.0), 4.4, 3.6)
			platform(o + Vector2(5, 6.0), 4.5)
			platform(o + Vector2(18, 6.0), 4.5)
			stones = [Vector2(13.5, 9.4), Vector2(20.5, 8.0), Vector2(6.5, 8.0)]
	block(o + Vector2(LOCK - 3.0, 0), Vector2(0.8, 34))
	w.terrain.chains[-1].kind = "veil"
	w.locks.append({x = o.x + LOCK - 2.6, x0 = o.x, y = o.y, chain = w.terrain.chains.size() - 1, open = false,
		stones = stones.map(func(s: Vector2) -> Dictionary: return {pos = o + s, lit = false})})

## An arena between two gates: the first shuts behind you, the second opens when the boss falls.
func boss(p: Vector2, width: float, kind := 0, hits := 3, called := "The Magnetar") -> void:
	block(p + Vector2(-1.5, 0), Vector2(1.5, 14))
	var gate := w.terrain.chains.size() - 1
	block(p + Vector2(width, 0), Vector2(1.5, 14))
	w.terrain.chains[gate].kind = "gate"
	w.terrain.chains[gate + 1].kind = "gate"
	w.terrain.chains[gate].solid = false
	var home := p + Vector2(width * 0.62, 9.0)
	w.boss = {pos = home, home = home, r = 1.9, floor = p.y, x0 = p.x, x1 = p.x + width, hp = hits, most = hits, kind = kind, name = called, state = "sleep", t = 0.0, vy = 0.0, gate = gate, exit = gate + 1}
	Duel.sleep(w.boss)

func block(p: Vector2, size: Vector2) -> void:
	var c := Terrain.Chain.new()
	c.closed = true
	c.kind = "block"
	for q: Vector2 in [Vector2(0, size.y), size, Vector2(size.x, 0), Vector2.ZERO]:
		c.pts.append(p + q); c.z.append(0.0); c.half.append(1.6)
	w.terrain.add(c)

## A flower at the foot of a climb: once a checkpoint above is lit, it carries him back to the last one.
func way_back(p: Vector2, above := 12.0) -> void:
	wormhole(p, p)
	w.warps[-1].home = above
	w.warps[-1].shut = true

## Three small treasures, each for one of his gifts. p is the left end, on level ground.
func nook_little(p: Vector2, width := 7.0) -> void:      # crawl through
	burrow(p, width)
	dust_line(p + Vector2(1.4, 0.55), p + Vector2(width - 1.4, 0.55), 6)
	dust_line(p + Vector2(1.6, 3.6), p + Vector2(width - 1.6, 3.6), 3)
	sign_at(p + Vector2(width * 0.5, 5.0), "Hold Orbit to become the Little Moon")

func nook_full(p: Vector2) -> void:      # a jar with a lid
	for x: float in [0.0, 4.4]: block(p + Vector2(x, 0), Vector2(1.2, 2.9))
	crack(p + Vector2(1.2, 2.0), 3.2)
	dust_line(p + Vector2(2.0, 0.6), p + Vector2(3.6, 0.6), 4)
	dust_line(p + Vector2(2.0, 1.35), p + Vector2(3.6, 1.35), 4)
	sign_at(p + Vector2(2.8, 5.2), "Hold Orbit and slam. The Full Moon breaks through")

func nook_steps(p: Vector2, tall := 11.0) -> void:      # up, and round the top
	starry(p + Vector2(0, -0.8), Vector2(3.0, tall + 0.8))
	dust_line(p + Vector2(-1.0, 3.0), p + Vector2(-1.0, tall - 1.0), 5)
	dust_line(p + Vector2(0.4, tall + 1.0), p + Vector2(2.6, tall + 1.0), 3)

## Stone with a constellation in it: he can run up it, round it and along its underside.
func starry(p: Vector2, size: Vector2, r := 0.9) -> void:
	var c := Terrain.Chain.new()
	c.closed = true
	c.kind = "starry"
	for q: Array in [[Vector2(r, size.y - r), PI], [size - Vector2(r, r), PI * 0.5], [Vector2(size.x - r, r), 0.0], [Vector2(r, r), -PI * 0.5]]:
		for k in 9:
			c.pts.append(p + q[0] + Vector2.from_angle(q[1] - PI * 0.5 * k / 8.0) * r); c.z.append(0.0); c.half.append(1.6)
	w.terrain.add(c)

const LOW := 1.05
## A bank of rock with a way through at its foot that only the Little Moon fits.
func burrow(p: Vector2, width: float, tall := 2.6) -> void:
	block(p + Vector2(0, LOW), Vector2(width, tall - LOW))
	for x: float in [0.0, width - 0.8]:
		block(p + Vector2(x, 0), Vector2(0.8, LOW))
		w.terrain.chains[-1].kind = "burrow"

## A cracked slab. Only the Full Moon goes through it.
func crack(p: Vector2, width: float) -> void:
	block(p, Vector2(width, 0.7))
	w.terrain.chains[-1].kind = "crack"

func planet(p: Vector2, r: float, reach := 7.0) -> void:
	var c := Terrain.Chain.new()
	c.closed = true
	c.kind = "planet"
	var n := maxi(int(TAU * r / STEP), 32)
	for i in n:
		c.pts.append(p + Vector2.from_angle(PI / 2.0 - TAU * i / n) * r)
		c.z.append(0.0); c.half.append(1.6)
	w.planets.append({pos = p, r = r, reach = reach, chain = w.terrain.add(c)})

func _zone(kind: String, p: Vector2, size: Vector2, push := Vector2.ZERO) -> void:
	w.zones.append({rect = Rect2(p, size), kind = kind, push = push})

## Water with its surface at the top of the box; push is a current.
func water(p: Vector2, size: Vector2, push := Vector2.ZERO) -> void:
	_zone("water", p, size, push)

func wind(p: Vector2, size: Vector2, push: Vector2) -> void:
	_zone("wind", p, size, push)

## Down is up in here, so it needs a ceiling.
func flip(p: Vector2, size: Vector2) -> void:
	_zone("flip", p, size)

## A slab overhead, solid on every side. p is its bottom left corner.
func ceiling(p: Vector2, size: Vector2) -> void:
	block(p, size)
	w.terrain.chains[-1].kind = "slab"

## The same in magnetic iron: with the Magnet he walks along the underside.
func iron(p: Vector2, size: Vector2, reach := 4.6) -> void:
	block(p, size)
	w.terrain.chains[-1].kind = "iron"
	_zone("magnet", p - Vector2(0, reach), Vector2(size.x, reach))

func rope(p: Vector2, length: float) -> void:
	w.ropes.append({pos = p, len = length, ang = 0.03, spin = 0.0, held = false, hold = length, off = Vector2.ZERO})

## A great wheel that turns under his feet; spin is the speed of its rim, positive to the right along the top.
func gear(p: Vector2, r: float, spin: float) -> void:
	var c := Terrain.Chain.new()
	c.closed = true
	c.kind = "gear"
	c.drift = spin
	var n := maxi(int(TAU * r / STEP), 32)
	for i in n:
		c.pts.append(p + Vector2.from_angle(PI / 2.0 - TAU * i / n) * r)
		c.z.append(0.0); c.half.append(1.6)
	w.terrain.add(c)

func belt(p: Vector2, width: float, speed: float) -> void:
	platform(p, width)
	w.terrain.chains[-1].kind = "belt"
	w.terrain.chains[-1].drift = speed

const TILE := 1.2

## A row of blocks: ? dust pod, 5 pod with five dust, P power-up pod, M Magnet pod, b brick, # solid, space for a hole.
## p is the bottom left corner.
func row(p: Vector2, tiles: String) -> void:
	for i in tiles.length():
		var k := tiles[i]
		if k == " ":
			continue
		var at_p := p + Vector2(i * TILE, 0)
		var c := Terrain.Chain.new()
		c.closed = true
		c.kind = "block"
		for q: Vector2 in [Vector2(0, TILE), Vector2(TILE, TILE), Vector2(TILE, 0), Vector2.ZERO]:
			c.pts.append(at_p + q); c.z.append(0.0); c.half.append(0.6)
		c.block = w.blocks.size()
		w.blocks.append({rect = Rect2(at_p, Vector2(TILE, TILE)), kind = {"b": "brick", "#": "pod"}.get(k, "pod"),
			item = {"P": "power", "M": "magnet", "T": "chrono"}.get(k, "dust"), done = {"5": 5, "#": 0, "b": 0}.get(k, 1), bump = 0.0, chain = w.terrain.add(c)})

func mover(a: Vector2, b: Vector2, secs: float, width := 4.0, lag := 0.0) -> void:
	var c := Terrain.Chain.new()
	c.one_way = true
	c.kind = "mover"
	for x in [-0.5, 0.5]:
		c.pts.append(a + Vector2(x * width, 0)); c.z.append(0.0); c.half.append(1.4)
	w.movers.append({chain = w.terrain.add(c, true), a = a, b = b, secs = secs, half = width * 0.5, lag = lag, ridden = false})

func creature(kind: String, p: Vector2, dir := -1.0) -> void:
	w.spawn(kind, p + Vector2(0, 0.45), dir)

func wormhole(p: Vector2, to: Vector2) -> void:
	w.warps.append({pos = p + Vector2(0, 0.45), to = to})

## from: the checkpoint it is meant to be reached from, if that is not the nearest one.
func medal(p: Vector2, from := Vector2.INF) -> void:
	w.medals.append({pos = p, taken = false})
	if from != Vector2.INF: w.medals[-1].from = from

func anchor(p: Vector2, reach := 8.0) -> void:
	w.anchors.append({pos = p, reach = reach})

func target(p: Vector2) -> void:
	w.targets.append({pos = p, alive = true, back = 0.0})

func spring(p: Vector2, vel: Vector2) -> void:
	w.springs.append({pos = p + Vector2(0, 0.4), vel = vel})

func booster(p: Vector2, speed: float) -> void:
	w.boosters.append({pos = p + Vector2(0, 0.45), speed = speed})

func dust_line(a: Vector2, b: Vector2, n: int, lift := 0.0) -> void:
	for i in n:
		var k := float(i) / maxi(n - 1, 1)
		w.dust.append({pos = a.lerp(b, k) + Vector2(0, lift * 4.0 * k * (1.0 - k)), taken = false})

func checkpoint(p: Vector2) -> void:
	w.checkpoints.append({pos = p, lit = false})

func sign_at(p: Vector2, text: String) -> void:
	w.signs.append({pos = p, text = text})

func bend(x0: float, x1: float, degrees: float) -> void:
	w.bends.append({x0 = x0, x1 = x1, turn = deg_to_rad(degrees)})

# ---------------------------------------------------------------- see sim/devices.gd

## A platform going round in a circle, like a seat on a wheel. lag is a part of a turn.
func seat(o: Vector2, r: float, secs: float, lag: float, width := 3.0) -> void:
	mover(o, o, secs, width)
	w.movers[-1].merge({kind = "round", r = r, lag = lag}, true)

## A platform that sets off along a path once he is on it.
func raft(pts: Array[Vector2], speed: float, width := 5.0, skin := "") -> void:
	mover(pts[0], pts[0], 1.0, width)
	w.movers[-1].merge({kind = "track", pts = pts, len = Devices.length(pts), speed = speed, s = 0.0, on = false}, true)
	if skin != "": w.movers[-1].skin = skin

## Two pans of a scale: stand on one and it sinks while the other climbs.
func scales(a: Vector2, b: Vector2, most: float, width := 3.4) -> void:
	for q: Vector2 in [a, b]:
		mover(q, q, 1.0, width)
	var n := w.movers.size()
	for k in 2: w.movers[n - 2 + k].merge({kind = "scale", other = n - 1 - k, most = most, off = 0.0}, true)

## A lift that a dial sends from a to b, and back.
func lift(a: Vector2, b: Vector2, id: String, need := 1, secs := 2.0, width := 4.0) -> void:
	mover(a, b, secs, width)
	w.movers[-1].merge({kind = "dial", id = id, need = need, k = 0.0}, true)

func _switch(p: Vector2, id: String, more: Dictionary) -> void:
	var s := {pos = p + Vector2(0, 0.6), id = id, on = false, near = false, left = 0.0}
	s.merge(more, true)
	w.switches.append(s)
	if not w.dials.has(id): w.dials[id] = 0

## Something to find; each adds one to the dial, for good.
func key(p: Vector2, id: String) -> void:
	_switch(p, id, {kind = "key"})

## Sets the dial for a few seconds only.
func timer(p: Vector2, id: String, hold: float) -> void:
	_switch(p, id, {kind = "timer", hold = hold})

## Turns the dial to `to`, or on by one through `of` places.
func lever(p: Vector2, id: String, of := 2, to := -1) -> void:
	_switch(p, id, {kind = "lever", of = of, to = to})

## The n-th note of a tune of `of` notes.
func bell(p: Vector2, id: String, n: int, of: int) -> void:
	_switch(p, id, {kind = "bell", n = n, of = of, rung = -9.0})

## Solid until the dial reaches `need`. p is the bottom left corner.
func door(p: Vector2, size: Vector2, id: String, need := 1) -> void:
	block(p, size)
	w.terrain.chains[-1].kind = "door"
	w.gates.append({chain = w.terrain.chains.size() - 1, id = id, need = need, span = false, on = false, pos = p + size * 0.5})

## A platform of light that is only there once the dial reaches `need`.
func span(p: Vector2, width: float, id: String, need := 1) -> void:
	platform(p, width)
	w.terrain.chains[-1].kind = "span"
	w.terrain.chains[-1].solid = false
	w.gates.append({chain = w.terrain.chains.size() - 1, id = id, need = need, span = true, on = false, pos = p + Vector2(width * 0.5, 0)})

## A stamper hanging at p (the middle of its lower face).
func stamper(p: Vector2, drop: float, secs: float, lag := 0.0, width := 2.6, tall := 3.0) -> void:
	w.presses.append({pos = p, w = width, h = tall, drop = drop, secs = secs, lag = lag})

func lance(p: Vector2, length: float, turn: float, arms := 1, ang := 0.0, secs := 0.0, on := 0.0, lag := 0.0) -> void:
	w.lances.append({pos = p, len = length, r0 = 0.7, spin = TAU / turn if turn != 0.0 else 0.0, ang = ang, arms = arms, secs = secs, on = on, lag = lag})

## A solid block that lances can't pass.
func shelter(p: Vector2, size: Vector2) -> void:
	block(p, size)
	w.covers.append(Rect2(p, size))

func cap(p: Vector2, power := 24.0, width := 2.4, lean := 0.0) -> void:
	w.caps.append({pos = p, w = width, power = power, lean = lean, t = 0.0})

func vent(p: Vector2, r := 1.8) -> void:
	w.vents.append({pos = p + Vector2(0, r * 0.7), r = r})

func rising(y: float, speed: float, to: float, wake: float, x0: float, x1: float, kind := "melt", behind := 13.0) -> void:
	w.flood = {y = y, y0 = y, speed = speed, to = to, on = false, wake = wake, behind = behind, x0 = x0, x1 = x1, kind = kind}

func lamp(p: Vector2, r := 5.0) -> void:
	w.lamps.append({pos = p, r = r})

func moth(pts: Array[Vector2], speed: float, r := 5.0) -> void:
	w.lamps.append({pos = pts[0], r = r, pts = pts, s = 0.0, speed = speed, len = Devices.length(pts)})

## Ground the sleeper can't see.
func shade(p: Vector2, size: Vector2) -> void:
	_zone("shade", p, size)

## Reversed gravity that a dial turns on.
func flip_when(p: Vector2, size: Vector2, id: String, at: int) -> void:
	flip(p, size)
	w.zones[-1].merge({when = [id, at], off = true})

## A pool whose surface goes to the height the dial says.
func tank(p: Vector2, width: float, id: String, levels: Array[float], rate := 3.0) -> void:
	water(p, Vector2(width, levels[0]))
	w.zones[-1].tank = {id = id, levels = levels, rate = rate}

## A planet that goes round the point o.
func wanderer(o: Vector2, r: float, reach: float, orbit: Vector2, secs: float, lag := 0.0) -> void:
	var c := Terrain.Chain.new()
	c.closed = true
	c.kind = "planet"
	var n := maxi(int(TAU * r / STEP), 32)
	var base := PackedVector2Array()
	for i in n:
		c.pts.append(Vector2.from_angle(PI / 2.0 - TAU * i / n) * r)
		c.z.append(0.0); c.half.append(1.6)
	var id := w.terrain.add(c, true)
	base = c.pts.duplicate()
	w.planets.append({pos = Vector2.ZERO, r = r, reach = reach, chain = id})
	w.orbiters.append({planet = w.planets.size() - 1, a = o, r = orbit, secs = secs, lag = lag, base = base})
	Devices.place(w, 1.0 / 120.0)      # in its place from the very first moment
	w.terrain.chains[id].vel = Vector2.ZERO

## The camera shows this whole room while he is in it.
func room(p: Vector2, size: Vector2) -> void:
	w.frames.append({rect = Rect2(p, size)})

## The next place on one way through the level; with an id, the dial it should have changed.
func via(p: Vector2, id := "", need := 1) -> void:
	w.way.append({pos = p, id = id, need = need})

## A wall behind the play, so a room or a shaft has an inside. Styles: cave, stone, metal, bark, void.
func hall(p: Vector2, size: Vector2, style := "cave", z := -5.5) -> void:
	w.halls.append({rect = Rect2(p, size), style = style, z = z})

## A shaft or tower: rock on both sides from y0 up to y1, with its inside x0 to x1.
func shaft(x0: float, x1: float, y0: float, y1: float, thick := 9.0, style := "cave") -> void:
	var y := y0
	var k := 0
	while y < y1:
		var tall := minf(11.0 + (k * 7) % 5, y1 - y)
		block(Vector2(x0 - thick, y), Vector2(thick, tall))
		block(Vector2(x1, y), Vector2(thick, tall))
		y += tall
		k += 1
	hall(Vector2(x0 - 4, y0 - 4), Vector2(x1 - x0 + 8, y1 - y0 + 4), style)

## A run of stamps, seats and the like is easier to write as a line of platforms: [x, y, width, ...]
func steps(o: Vector2, list: Array) -> void:
	for i in range(0, list.size(), 3): platform(o + Vector2(list[i], list[i + 1]), list[i + 2])

## A mass of rock behind the play. Its top is at p.
func crag_at(p: Vector2, z: float, r: float, tall: float) -> void:
	w.crags.append({pos = p + Vector2(0, tall), z = z, r = r, tall = tall})

## Ground that gathers itself out of the dark when he is within r, and falls apart when he leaves.
func near(p: Vector2, width: float, r := 8.0) -> void:
	platform(p, width)
	w.terrain.chains[-1].kind = "near"
	w.terrain.chains[-1].solid = false
	w.nears.append({chain = w.terrain.chains.size() - 1, mid = p + Vector2(width * 0.5, 0), r = r, on = false})
