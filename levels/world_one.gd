class_name WorldOne
extends RefCounted
## World 1, The Shattered Halo: five levels.

const LEVELS: Array[String] = ["First Light", "Ringway", "Hollow Moon", "Starfall Symphony", "The Magnetar"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [first_light, ringway, hollow_moon, starfall, magnetar][i].call()
	w.name = LEVELS[i]
	return w

## Two thorns rising and falling in turn: each opens as the other shuts, so a sprint meets one of them.
static func _thorns(c: Course, x: float, secs: float) -> void:
	c.hazard_move(c.at + Vector2(x, 0.5), c.at + Vector2(x, 4.6), secs)
	c.hazard_move(c.at + Vector2(x + 7.0, 4.6), c.at + Vector2(x + 7.0, 0.5), secs)

static func _finish(c: Course, back := 14.0) -> WorldSim:
	c.w.goal_x = c.at.x - back
	c.w.goal_y = c.at.y
	c.open_end()
	return c.w

## The hub: a quiet garden with a door to each level. unlocked = how many are open.
static func hub(unlocked: int, also := -1) -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-16, 0))
	c.flat(38); c.hill(12, 2); c.flat(18); c.hill(12, 2); c.flat(22); c.hill(14, -4); c.flat(38)
	var xs: Array[float] = [14.0, 42.0, 72.0, 104.0, 124.0]
	var ys: Array[float] = [0.0, 2.0, 4.0, 0.0, 0.0]
	for i in 5:
		c.w.portals.append({pos = Vector2(xs[i], ys[i] + 0.45), level = i, open = i < unlocked or i == also})
	c.anchor(Vector2(57, 9))
	c.dust_line(Vector2(50, 7), Vector2(64, 7), 6, 0.6)
	c.creature("ride", Vector2(85, 4), 1.0)
	c.row(Vector2(25, 3.0), "?5?")
	c.open_end()
	c.bend(20, 110, 40)
	c.w.kill_y = -14.0
	c.w.name = "The Shattered Halo"
	c.w.start = Vector2(2, 0.5)
	return c.w

## Level 1: gentle hills, the first creatures, the first planets and orbits.
static func first_light() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(40)
	c.dust_line(Vector2(8, 0.9), Vector2(18, 0.9), 6)
	c.row(Vector2(20, 3.0), "?b?")
	c.creature("trundler", Vector2(26, 0))
	c.hill(16, 3); c.flat(10); c.hill(14, -3); c.flat(14)
	c.row(Vector2(42, 6.2), "bPb")
	c.creature("trundler", Vector2(44, 3))
	c.creature("trundler", Vector2(66, 0))
	c.block(Vector2(48.6, 3), Vector2(1.6, 1.4))      # a step up to the row
	c.medal(Vector2(43.8, 10.2))
	c.checkpoint(Vector2(74, 0))
	c.gap(6)
	c.dust_line(c.at + Vector2(-6, 1.6), c.at + Vector2(0, 1.6), 5, 0.6)
	c.flat(20)
	var x := c.at.x
	c.creature("shellback", Vector2(x - 8, 0))
	c.creature("trundler", Vector2(x - 3, 0))
	c.gap(7)
	c.crumble(Vector2(x + 2.0, 0.8), 3.0)
	c.flat(36)
	x = c.at.x
	c.checkpoint(Vector2(x - 33, 0))
	c.creature("ride", Vector2(x - 27, 0), 1.0)
	for i in 3:
		c.row(Vector2(x - 18, i * 1.2), "b") if i < 2 else c.row(Vector2(x - 22, 3.0), "?")
	c.gap(10)
	c.moonlock(0)
	c.flat(34)
	x = c.at.x
	for i in 4:
		c.creature("trundler", Vector2(x - 26 + i * 3.4, 0))
	c.creature("flutter", Vector2(x - 6, 3.6))
	c.medal(Vector2(x - 6, 6.8))
	c.checkpoint(Vector2(x - 4, 0))
	# over the edge: orbit rings, then two tiny planets
	c.anchor(Vector2(x + 8, 4))
	c.anchor(Vector2(x + 27, 6))
	c.dust_line(Vector2(x + 13, 8), Vector2(x + 22, 8), 5, 0.4)
	c.gap(42)
	c.flat(18)
	x = c.at.x
	c.checkpoint(Vector2(x - 14, 0))
	c.planet(Vector2(x + 12, 0), 5, 5.0)
	c.planet(Vector2(x + 30, 3), 6, 5.0)
	for k in 2:
		var pl: Dictionary = c.w.planets[k]
		for i in 7:
			c.w.dust.append({pos = pl.pos + Vector2.from_angle(PI - PI * i / 6.0) * (pl.r + 0.7), taken = false})
	c.medal(Vector2(x + 30, -4.4))
	c.gap(42, -2)
	c.flat(20)
	x = c.at.x
	c.checkpoint(Vector2(x - 16, -2))
	for i in 5:
		c.block(Vector2(x - 8 + i * 1.6, -2), Vector2(1.6, 1.2 * (i + 1)))
	c.medal(Vector2(x - 0.8, 8.0))
	c.flat(14)
	c.creature("trundler", Vector2(x + 8, -2))
	c.gap(7, 2)
	c.moonlock(1)
	c.flat(16)
	x = c.at.x
	c.creature("shellback", Vector2(x - 6, 0))
	c.row(Vector2(x - 11, 3.0), "b?b")
	c.gap(20)
	for i in 3:
		c.crumble(Vector2(x + 1.8 + i * 6.0, 0.6 + i * 0.5), 3.8)
	c.flat(20)
	x = c.at.x
	c.checkpoint(Vector2(x - 17, 0))
	c.hazard_move(Vector2(x - 9, 0.5), Vector2(x - 9, 4.4), 2.2)
	c.hill(14, 4); c.flat(8); c.hill(12, 3); c.flat(10); c.hill(20, -7)
	c.creature("trundler", Vector2(x + 19, 4)); c.creature("trundler", Vector2(x + 38, 7))
	c.dust_line(Vector2(x + 45, 7.6), Vector2(x + 60, 1.6), 7)
	c.flat(6)
	x = c.at.x
	c.mover(Vector2(x + 4, 0.2), Vector2(x + 13, 0.2), 4.6, 4.0)
	c.gap(17)
	c.flat(18)
	x = c.at.x
	c.checkpoint(Vector2(x - 15, 0))
	c.wormhole(Vector2(x - 4, 0), Vector2(x - 14, 41))
	var r := Vector2(x - 18, 40)
	c.isle(r, 22)
	for j in 3:
		c.dust_line(r + Vector2(7, 0.9 + j * 1.3), r + Vector2(15, 0.9 + j * 1.3), 7)
	c.wormhole(r + Vector2(19, 0), Vector2(x + 5, 1.6))
	c.flat(44)
	for i in 4:
		c.creature("flutter", Vector2(x + 14 + i * 3.4, 2.6 + i * 1.5))
	c.medal(Vector2(x + 27.5, 11.0))
	c.w.kill_y = -14.0
	c.bend(60, 130, 24); c.bend(218, 298, -34)
	c.w.theme = "dawn"
	return _finish(c)

## Level 2: speed. Loops, rails, boosters, a high road and a low road.
static func ringway() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(12)
	c.land(Vector2(-2, 0), 0.0)      # the old road begins where the hill ends
	c.flat(26)
	c.dust_line(Vector2(8, 0.7), Vector2(22, 0.7), 8)
	c.hill(40, -14)
	c.flat(6); c.booster(c.at, 28); c.flat(4)
	c.loop(6)
	c.flat(16)
	var e := c.at
	c.platform(e + Vector2(-10, 3.4), 6)
	c.medal(e + Vector2(-7, 7.4))
	c.checkpoint(e + Vector2(-3, 0))
	# a rail across the first gulf, a lower one beneath it
	c.rail([e + Vector2(1, 1.4), e + Vector2(12, 3.2), e + Vector2(26, -1.5), e + Vector2(40, 2.8), e + Vector2(50, 1.0)])
	c.rail([e + Vector2(4, -5.0), e + Vector2(20, -7.5), e + Vector2(38, -6.0), e + Vector2(50, -2.2)])
	c.dust_line(e + Vector2(8, 4.2), e + Vector2(17, 3.6), 6)
	c.medal(e + Vector2(38, -4.6))
	c.gap(52)
	c.moonlock(0)
	c.flat(18)
	c.creature("trundler", c.at + Vector2(-6, 0))
	c.hill(30, -8); c.booster(c.at + Vector2(2, 0), 32); c.flat(8)
	c.loop(8)
	c.flat(8)
	c.checkpoint(c.at)
	c.flat(8)
	c.ramp(14, 28)
	e = c.at
	for i in 4:
		c.target(e + Vector2(9 + i * 8.0, 3.0 + (i % 2)))
	c.medal(e + Vector2(21, 6.3))
	c.gap(42, -3)
	c.flat(22)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.creature("ride", c.at + Vector2(-10, 0), 1.0)
	for i in 3:
		c.creature("shellback", c.at + Vector2(2 + i * 5.0, 0))
	c.flat(26)
	_thorns(c, -11.0, 2.4)
	c.hill(24, 6); c.flat(10); c.hill(30, -14)
	c.booster(c.at + Vector2(1, 0), 34); c.flat(6)
	c.loop(9)
	c.flat(6)
	c.checkpoint(c.at)
	c.spring(c.at + Vector2(6, 0), Vector2(9, 29))
	c.flat(8)
	c.wall(9)
	c.w.crags.append({pos = c.at + Vector2(11.5, -0.9), z = -9.0, r = 10.0, tall = 17.0})      # the cliff the road climbs
	c.flat(20)
	e = c.at
	c.medal(e + Vector2(-12, 4.6))
	c.rail([e + Vector2(1, 1.0), e + Vector2(14, -3), e + Vector2(28, 1.5), e + Vector2(42, -4)])
	c.gap(44, -5)
	c.moonlock(2)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	c.hill(50, -18); c.booster(c.at + Vector2(1, 0), 36); c.flat(6)
	c.loop(7)
	c.flat(2); c.booster(c.at, 34); c.flat(2)
	c.loop(10)
	c.flat(12)
	c.checkpoint(c.at + Vector2(-4, 0))
	e = c.at
	c.platform(e + Vector2(-9, 3.6), 7)
	c.rail([e + Vector2(-1, 3.8), e + Vector2(14, 6.5), e + Vector2(30, 3.0), e + Vector2(48, 7.0), e + Vector2(64, 2.0)])
	c.rail([e + Vector2(1.0, 0.6), e + Vector2(16, -3), e + Vector2(34, 0.0), e + Vector2(50, -4), e + Vector2(64, 0.4)])
	c.dust_line(e + Vector2(8, 6.6), e + Vector2(20, 6.4), 8)
	c.dust_line(e + Vector2(26, 0.6), e + Vector2(40, 0.2), 8)
	c.medal(e + Vector2(48, 9.4))
	c.gap(66)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.hill(40, 10); c.flat(6); c.hill(46, -18); c.booster(c.at + Vector2(1, 0), 38); c.flat(5)
	c.ramp(16, 32)
	e = c.at
	c.anchor(e + Vector2(20, 8))
	for i in 3:
		c.target(e + Vector2(36 + i * 7.0, 5.0))
	c.gap(62, -2)
	c.moonlock(1)
	c.flat(60)
	_thorns(c, -40.0, 2.8)
	c.w.kill_y = c.at.y - 24.0
	c.bend(30, 90, -30); c.bend(198, 278, 60); c.bend(358, 448, -45)
	c.w.theme = "gold"
	return _finish(c)

## Level 3: slow down and explore. Lifts, wormholes, small worlds and hidden rooms.
static func hollow_moon() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0), 20.0)
	c.flat(38)
	c.creature("trundler", Vector2(12, 0))
	c.row(Vector2(9, 3.0), "b5b")
	c.row(Vector2(16, 3.0), "bPb")
	c.block(Vector2(22, 0), Vector2(4, 2.4))
	var x := c.at.x
	c.mover(Vector2(x + 3.6, 0.2), Vector2(x + 3.6, 6.8), 5.0, 3.6)
	c.gap(7, 6)
	c.flat(24)
	x = c.at.x
	c.checkpoint(Vector2(x - 21, 6))
	c.hazard(Vector2(x - 14, 6.4)); c.hazard(Vector2(x - 4.8, 6.4))
	c.dust_line(Vector2(x - 16, 8.6), Vector2(x - 12, 8.6), 4, 0.4)
	# hidden room one
	c.wormhole(Vector2(x - 2.5, 6), Vector2(x - 20, 47))
	var r := Vector2(x - 24, 46)
	c.isle(r, 24)
	for j in 3:
		c.dust_line(r + Vector2(8, 0.9 + j * 1.3), r + Vector2(16, 0.9 + j * 1.3), 7)
	c.medal(r + Vector2(12, 4.5))
	c.wormhole(r + Vector2(21, 0), Vector2(x + 4, 9.4))
	c.gap(20)
	for i in 4:
		c.crumble(Vector2(x + 1.6 + i * 4.6, 6.4 + (i % 2) * 0.9), 2.8)
	c.moonlock(2)
	c.flat(30)
	x = c.at.x
	c.checkpoint(Vector2(x - 27, 6))
	c.creature("shellback", Vector2(x - 16, 6))
	for i in 3:
		c.creature("trundler", Vector2(x - 11 + i * 2.0, 6))
	c.row(Vector2(x - 20, 9.0), "b?b")
	c.block(Vector2(x - 24.4, 6), Vector2(1.6, 1.4))
	c.medal(Vector2(x - 18.2, 14.2))
	# small worlds, each with its own pull
	c.planet(Vector2(x + 10, 6), 4.5, 5.0)
	c.planet(Vector2(x + 26, 10), 5.5, 5.0)
	c.planet(Vector2(x + 44, 7), 5.0, 5.0)
	for k in 3:
		var pl: Dictionary = c.w.planets[k]
		for i in 6:
			c.w.dust.append({pos = pl.pos + Vector2.from_angle(PI + PI * i / 5.0) * (pl.r + 0.7), taken = false})
	c.medal(Vector2(x + 26, 3.4))
	c.gap(56, -2)
	c.flat(26)
	x = c.at.x
	c.checkpoint(Vector2(x - 22, 4))
	c.hazard_move(Vector2(x - 12, 4.6), Vector2(x - 12, 9.0), 2.6)
	c.hazard_move(Vector2(x - 5, 9.0), Vector2(x - 5, 4.6), 2.6)
	c.medal(Vector2(x - 8.5, 9.4))
	c.gap(14)
	c.mover(Vector2(x + 3.5, 4.2), Vector2(x + 10.5, 4.2), 4.5, 3.4)
	c.moonlock(1)
	c.flat(20)
	x = c.at.x
	c.checkpoint(Vector2(x - 17, 4))
	c.anchor(Vector2(x + 8, 9)); c.anchor(Vector2(x + 27, 11))
	c.medal(Vector2(x + 27, 15.4))
	c.gap(42)
	c.flat(16)
	c.creature("flutter", c.at + Vector2(-6, 3.4))
	c.flat(14)
	x = c.at.x
	c.checkpoint(Vector2(x - 12, 4))
	c.mover(Vector2(x + 3.2, 4.2), Vector2(x + 3.2, 11.0), 5.0, 3.6)
	c.platform(Vector2(x + 1.0, 6.8), 2.6)
	c.platform(Vector2(x + 3.4, 9.2), 3.1)      # right up to the cliff, so there is nothing to slip through
	c.gap(6.5, 7)
	c.flat(16)
	x = c.at.x
	c.row(Vector2(x - 12, 14.0), "?P?")
	c.creature("shellback", Vector2(x - 5, 11))
	c.mover(Vector2(x + 4, 11.2), Vector2(x + 13, 11.2), 5.0, 3.8)
	c.hazard_move(Vector2(x + 8.5, 14.6), Vector2(x + 8.5, 19.0), 3.1)
	c.crumble(Vector2(x + 12.0, 11.4), 4.4)
	# the hidden exit: a ledge under the cliff edge, and a star door in the room beyond it
	c.block(Vector2(x + 0.6, 0.4), Vector2(4.6, 1.2))
	c.dust_line(Vector2(x + 2.6, 9.0), Vector2(x + 2.6, 4.0), 4)
	c.wormhole(Vector2(x + 3.0, 1.6), Vector2(x - 6, 47))
	r = Vector2(x - 10, 46)
	c.isle(r, 26)
	c.dust_line(r + Vector2(9, 1.0), r + Vector2(13, 1.0), 4)
	c.w.portals.append({pos = r + Vector2(18, 0.45), level = 4, open = true, secret = true})
	c.wormhole(r + Vector2(1.6, 0), Vector2(x - 3, 11.5))
	c.gap(17)
	c.flat(18)
	x = c.at.x
	c.checkpoint(Vector2(x - 15, 11))
	c.planet(Vector2(x + 11, 9), 5.5, 5.0)
	c.planet(Vector2(x + 27.5, 7), 6.5, 4.0)
	c.gap(41, -9)
	c.moonlock(0)
	c.flat(24)
	x = c.at.x
	c.checkpoint(Vector2(x - 20, 2))
	c.creature("trundler", Vector2(x - 10, 2)); c.creature("trundler", Vector2(x - 6, 2))
	c.flat(34)
	_thorns(c, -30.0, 2.6)
	c.w.kill_y = -14.0
	c.bend(40, 110, -26); c.bend(168, 228, 30); c.bend(276, 346, -20)
	c.w.theme = "hollow"
	return _finish(c)

## Level 4: everything moves on the beat (120 a minute, so a bar is two seconds).
static func starfall() -> WorldSim:
	var c := Course.new()
	c.w.bpm = 120.0
	c.open_start(Vector2(-12, 0))
	c.flat(34)
	c.dust_line(Vector2(6, 0.9), Vector2(20, 0.9), 8)
	var x := c.at.x
	# stepping stones that swap on the half bar
	for i in 4:
		c.pulse(Vector2(x + 1.5 + i * 5.0, 0.6), 4.0, 0.0 if i % 2 == 0 else 1.0, 3.0)
		c.w.dust.append({pos = Vector2(x + 3.5 + i * 5.0, 2.2), taken = false})
	c.gap(21)
	c.flat(20)
	x = c.at.x
	c.checkpoint(Vector2(x - 17, 0))
	c.creature("trundler", Vector2(x - 8, 0)); c.creature("trundler", Vector2(x - 5, 0))
	c.row(Vector2(x - 13, 3.0), "?P?")
	c.block(Vector2(x - 15.6, 0), Vector2(1.4, 1.4))
	c.medal(Vector2(x - 11.2, 8.0))
	for i in 3:
		c.hazard_move(Vector2(x + 5 + i * 7.0, 0.4), Vector2(x + 5 + i * 7.0, 5.0), 4.0, 0.55)
		c.platform(Vector2(x + 6.5 + i * 7.0, 0.6), 4.0)
	c.platform(Vector2(x + 0.8, 0.3), 3.0)
	c.gap(28)
	c.moonlock(0)
	c.flat(16)
	c.checkpoint(c.at + Vector2(-13, 0))
	# a rail with a melody of dust on it
	var e := c.at
	c.rail([e + Vector2(0.5, 0.8), e + Vector2(14, 4), e + Vector2(28, 0), e + Vector2(42, 5), e + Vector2(56, 1), e + Vector2(68, 1.6)])
	c.dust_line(e + Vector2(8, 4.0), e + Vector2(20, 4.0), 7)
	c.dust_line(e + Vector2(36, 5.2), e + Vector2(48, 5.4), 7)
	c.medal(e + Vector2(28, 5.0))
	c.gap(70)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	e = c.at
	for i in 5:
		c.target(e + Vector2(7 + i * 7.5, 3.4 + (i % 2) * 1.4))
	c.medal(e + Vector2(18.4, 7.4))
	c.gap(46)
	c.flat(18)
	x = c.at.x
	c.checkpoint(Vector2(x - 14, 0))
	for i in 5:      # a rising stair of light
		c.pulse(Vector2(x + 1.0 + i * 4.6, 0.8 + i * 1.3), 4.0, 0.5 * i, 3.0)
	c.medal(Vector2(x + 21.4, 9.8))
	c.gap(25, 5)
	c.flat(20)
	c.creature("shellback", c.at + Vector2(-8, 0))
	c.checkpoint(c.at + Vector2(-15, 0))
	c.spring(c.at + Vector2(-1, 0), Vector2(15, 24))
	c.medal(c.at + Vector2(8, 8.2))
	c.gap(26)
	c.flat(18)
	x = c.at.x
	c.checkpoint(Vector2(x - 14, c.at.y))
	var y := c.at.y
	for i in 6:      # call and answer: two beats on, two off
		c.pulse(Vector2(x + 1.2 + i * 5.2, y + 0.4 + (i % 2) * 1.0), 4.4, float(i % 2) * 2.0, 3.2)
	c.gap(33)
	c.moonlock(2)
	c.flat(20)
	x = c.at.x
	c.creature("ride", Vector2(x - 12, y), 1.0)
	c.checkpoint(Vector2(x - 16, y))
	c.gap(11)
	c.flat(30)
	for i in 5:
		c.creature("trundler" if i % 2 else "shellback", Vector2(x + 20 + i * 4.0, y))
	c.gap(12)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-8, 0))
	e = c.at
	c.rail([e + Vector2(0.5, 0.8), e + Vector2(16, 5), e + Vector2(32, 0), e + Vector2(48, 6), e + Vector2(64, 0.8)])
	c.dust_line(e + Vector2(10, 5.0), e + Vector2(22, 5.0), 8)
	c.dust_line(e + Vector2(42, 6.6), e + Vector2(54, 6.4), 8)
	c.gap(66)
	c.flat(44)
	_thorns(c, -31.0, 2.0)      # a bar long, so they keep the beat
	c.w.kill_y = -14.0
	c.bend(40, 120, 30); c.bend(198, 288, -50); c.bend(308, 378, 28)
	c.w.theme = "aurora"
	return _finish(c)

## Level 5: outrun the wave, then face the Magnetar.
static func magnetar() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-30, 0))
	c.flat(54)
	c.row(Vector2(12, 3.0), "?P?")
	c.creature("trundler", Vector2(18, 0))
	c.gap(6)
	c.flat(30)
	var x := c.at.x
	c.creature("shellback", Vector2(x - 20, 0))
	c.creature("trundler", Vector2(x - 12, 0))
	c.block(Vector2(x - 7, 0), Vector2(3, 1.8))
	c.medal(Vector2(x - 20, 4.5))
	c.gap(8)
	c.crumble(Vector2(x + 2.4, 0.6), 3.2)
	c.dust_line(Vector2(x - 28, 0.9), Vector2(x - 14, 0.9), 8)
	c.land(c.at, 0.0)
	c.hill(40, -10); c.booster(c.at + Vector2(1, 0), 26); c.flat(5)
	c.loop(6)
	c.flat(14)
	c.checkpoint(c.at + Vector2(-4, 0))
	var e := c.at
	c.rail([e + Vector2(0.5, 0.8), e + Vector2(14, 3), e + Vector2(30, -2), e + Vector2(44, 1.4)])
	c.medal(e + Vector2(30, 2.4))
	c.gap(46)
	c.land(c.at, 16.0)
	c.flat(24)
	x = c.at.x
	for i in 2:
		c.row(Vector2(x - 12, c.at.y + i * 1.2), "b")
	c.creature("trundler", Vector2(x - 6, c.at.y))
	c.anchor(Vector2(x + 8, c.at.y + 4)); c.anchor(Vector2(x + 27, c.at.y + 6))
	c.medal(Vector2(x + 27, c.at.y + 11.4))
	c.gap(42)
	var safe := c.at.x - 8.0      # the wave stops short of the last veil
	c.moonlock(1)
	c.flat(26)
	c.checkpoint(c.at + Vector2(-20, 0))
	c.row(c.at + Vector2(-14, 3.0), "PP")
	c.block(c.at + Vector2(-17.6, 0), Vector2(1.6, 1.4))
	c.medal(c.at + Vector2(-12.8, 8.0))
	c.medal(Vector2(46, 4.5))
	c.w.chase = {x = -26.0, from = 8.0, speed = 8.6, to = safe}
	c.boss(c.at, 36.0)
	c.flat(36)
	c.flat(44)
	c.w.kill_y = c.at.y - 16.0
	c.bend(40, 110, 30); c.bend(170, 250, -42)
	c.w.theme = "storm"
	return _finish(c)
