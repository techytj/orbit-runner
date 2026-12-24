class_name WorldThree
extends RefCounted
## World 3, The Clockwork Sun: a dying star, and the vast machine that keeps it turning.

const LEVELS: Array[String] = ["Brass Dawn", "Solar Wind", "The Gravity Loom", "Midnight Engine", "The Regulator"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [brass_dawn, solar_wind, gravity_loom, midnight_engine, regulator][i].call()
	w.name = LEVELS[i]
	return w

## Level 1: great wheels and moving belts.
static func brass_dawn() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(38)
	c.row(Vector2(12, 3.0), "?P?")
	c.creature("trundler", Vector2(20, 0))
	var x := c.at.x
	c.gear(Vector2(x + 7.5, -3.4), 4.4, 4.0)      # the first wheel turns your way
	c.dust_line(Vector2(x + 5, 2.4), Vector2(x + 10, 2.4), 4, 0.5)
	c.gap(15)
	c.flat(22)
	c.checkpoint(c.at + Vector2(-18, 0))
	c.belt(c.at + Vector2(-13, 2.8), 9.0, -5.0)
	c.medal(c.at + Vector2(-11.5, 7.2))
	x = c.at.x
	c.gear(Vector2(x + 6.5, -3.0), 4.0, -4.0)      # and these turn against each other
	c.gear(Vector2(x + 17.0, -1.8), 4.6, 5.0)
	c.gear(Vector2(x + 28.0, -3.0), 4.0, -4.0)
	c.medal(Vector2(x + 17.0, 7.2))
	c.gap(35)
	c.moonlock(2)
	c.flat(26)
	c.creature("shellback", c.at + Vector2(-10, 0))
	c.creature("trundler", c.at + Vector2(-6, 0))
	x = c.at.x
	for i in 4: c.belt(Vector2(x + 2.0 + i * 8.0, 0.6 + i * 1.4), 5.5, -4.0 if i % 2 else 4.0)
	c.hazard_move(Vector2(x + 8.6, 1.0), Vector2(x + 8.6, 6.0), 2.6)
	c.hazard_move(Vector2(x + 24.6, 9.0), Vector2(x + 24.6, 4.0), 2.6)
	c.medal(Vector2(x + 28.6, 9.6))
	c.gap(35, 6)
	c.flat(22)
	c.checkpoint(c.at + Vector2(-18, 0))
	c.hill(34, -14); c.booster(c.at + Vector2(1, 0), 29); c.flat(5)
	c.loop(7)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-6, 0))
	x = c.at.x
	var y := c.at.y
	c.gear(Vector2(x + 9.0, y - 4.0), 5.5, 6.0)
	c.gear(Vector2(x + 23.0, y - 1.0), 5.5, 6.0)
	c.anchor(Vector2(x + 38.0, y + 10.0))
	c.medal(Vector2(x + 23.0, y - 7.4))      # under the wheel: ride it round
	c.platform(Vector2(x + 20.5, y - 9.6), 5.0)
	c.wind(Vector2(x + 26.5, y - 12.0), Vector2(4.5, 14.0), Vector2(0, 13))
	c.gap(50)
	c.moonlock(1)
	c.flat(28)
	c.checkpoint(c.at + Vector2(-24, 0))
	c.row(c.at + Vector2(-16, 3.0), "b?b")
	c.block(c.at + Vector2(-19.6, 0), Vector2(1.6, 1.4))
	c.medal(c.at + Vector2(-14.2, 7.8))
	x = c.at.x
	for i in 3: c.crumble(Vector2(x + 1.8 + i * 5.6, c.at.y + 0.7), 3.4)
	c.gap(18)
	c.flat(46)
	WorldOne._thorns(c, -32.0, 2.6)
	c.w.kill_y = -30.0
	c.bend(50, 120, 30); c.bend(240, 310, -36)
	c.w.theme = "brass"
	return WorldOne._finish(c)

## Level 2: the star breathes out, and you ride it.
static func solar_wind() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(40)
	c.dust_line(Vector2(8, 0.7), Vector2(22, 0.7), 8)
	var x := c.at.x
	c.wind(Vector2(x - 2, -3), Vector2(30, 9), Vector2(20, 0))      # a gust that carries you over
	c.dust_line(Vector2(x + 4, 3.0), Vector2(x + 22, 3.0), 8)
	c.gap(30)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-15, 0))
	c.creature("trundler", c.at + Vector2(-7, 0))
	c.hill(36, -12); c.booster(c.at + Vector2(1, 0), 30); c.flat(5)
	c.loop(7)
	c.flat(14)
	c.checkpoint(c.at + Vector2(-6, 0))
	var e := c.at
	c.wind(e + Vector2(0.5, -8), Vector2(9, 22), Vector2(0, 13))
	c.wind(e + Vector2(20, -8), Vector2(9, 26), Vector2(0, 13))
	c.dust_line(e + Vector2(10, 12), e + Vector2(19, 9), 6)
	c.medal(e + Vector2(24.5, 18.6))
	c.gap(32, 10)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	c.moonlock(4)
	e = c.at
	c.rail([e + Vector2(0.5, 0.8), e + Vector2(16, 4), e + Vector2(32, -1), e + Vector2(48, 5), e + Vector2(62, 1.2)])
	c.wind(e + Vector2(26, -12), Vector2(12, 10), Vector2(0, 14))
	c.dust_line(e + Vector2(10, 4.6), e + Vector2(22, 4.6), 7)
	c.medal(e + Vector2(32, 4.0))
	c.gap(64)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-15, 0))
	c.creature("ride", c.at + Vector2(-9, 0), 1.0)
	c.flat(20)
	for i in 3: c.creature("shellback", c.at + Vector2(-14 + i * 5.0, 0))
	c.flat(8)
	c.checkpoint(c.at + Vector2(-3, 0))
	c.hill(40, -16); c.booster(c.at + Vector2(1, 0), 34); c.flat(6)
	c.loop(9)
	c.flat(8)
	c.checkpoint(c.at)
	c.flat(10)
	c.ramp(14, 28)
	e = c.at
	for i in 4: c.target(e + Vector2(9 + i * 8.0, 3.0 + (i % 2)))
	c.medal(e + Vector2(21, 6.3))
	c.gap(42, -3)
	c.moonlock(0)
	c.flat(20)
	x = c.at.x
	var y := c.at.y
	c.wind(Vector2(x - 1, y - 2), Vector2(14, 8), Vector2(-13, 0))      # head wind: find the way over or under
	c.platform(Vector2(x + 1, y + 6.6), 4.0)
	c.wind(Vector2(x + 14, y - 8), Vector2(7, 24), Vector2(0, 13))
	c.wind(Vector2(x + 21, y + 7), Vector2(18, 8), Vector2(18, 0))
	c.medal(Vector2(x + 17.5, y + 16.8))
	for i in 3: c.crumble(Vector2(x + 2.0 + i * 5.2, y + 0.4), 3.6)
	c.gap(42)
	c.flat(22)
	c.checkpoint(c.at + Vector2(-18, 0))
	c.medal(c.at + Vector2(-9, 4.6))
	c.flat(46)
	WorldOne._thorns(c, -32.0, 2.6)
	c.w.kill_y = -46.0
	c.bend(40, 100, -26); c.bend(330, 420, 50)
	c.w.theme = "wind"
	return WorldOne._finish(c)

## Down is up from x to x + width: a floor below, a roof above. Returns the height of the roof.
static func _loom(c: Course, width: float, tall := 9.0, before := 3.0) -> float:
	c.flip(c.at + Vector2(before, -6), Vector2(width - before * 2.0, tall + 6.4))
	return c.at.y + tall

## Level 3: threads of gravity run both ways. Walk on the ceiling, fall upwards, mind the gaps in both.
static func gravity_loom() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(32)
	c.dust_line(Vector2(6, 0.9), Vector2(14, 0.9), 5)
	c.row(Vector2(12, 3.0), "?P?")
	c.checkpoint(c.at + Vector2(-8, 0))
	var x := c.at.x
	c.sign_at(Vector2(x - 11, 5.4), "In violet light, down is up")
	var r := _loom(c, 34)      # first: over a pit
	c.ceiling(Vector2(x - 1, r), Vector2(36, 2.5))
	c.dust_line(Vector2(x + 6, r - 0.9), Vector2(x + 26, r - 0.9), 9)
	c.flat(7); c.gap(20); c.flat(7)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	c.creature("trundler", c.at + Vector2(-6, 0))
	x = c.at.x
	r = _loom(c, 46)      # the roof has gaps too, and thorns
	c.ceiling(Vector2(x - 1, r), Vector2(17, 2.5))
	c.ceiling(Vector2(x + 20, r), Vector2(27, 2.5))
	c.hazard(Vector2(x + 28, r - 0.5))
	c.medal(Vector2(x + 34, r - 4.6))
	c.dust_line(Vector2(x + 14, r - 2.0), Vector2(x + 22, r - 2.0), 5, -1.4)
	c.flat(7); c.gap(32); c.flat(7)
	c.moonlock(1)
	c.flat(20)
	c.creature("shellback", c.at + Vector2(-8, 0))
	c.medal(c.at + Vector2(-8, 4.6))
	x = c.at.x      # threads: up, down, up, down
	c.ceiling(Vector2(x - 2, 9), Vector2(56, 2.5))
	for i in 3: c.flip(Vector2(x + 3 + i * 18.0, -7), Vector2(9, 16.4))
	c.flat(6)
	for i in 3:
		c.gap(7.0)
		c.flat(11.0 if i < 2 else 12.0)
	c.hazard_move(Vector2(x + 17, 0.6), Vector2(x + 17, 5.5), 2.6)
	c.hazard_move(Vector2(x + 35, 5.5), Vector2(x + 35, 0.6), 2.6)
	c.medal(Vector2(x + 25.5, 7.8))
	c.checkpoint(c.at + Vector2(-6, 0))
	c.flat(16)
	x = c.at.x
	c.planet(Vector2(x + 11, 0), 5.0, 5.0)
	c.planet(Vector2(x + 28, 3), 5.5, 5.0)
	c.medal(Vector2(x + 28, -3.8))
	c.gap(40)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	c.moonlock(2)
	x = c.at.x
	r = _loom(c, 60, 10.0)      # the long way over, with wheels set in the roof
	c.ceiling(Vector2(x - 1, r), Vector2(20, 2.5))
	c.ceiling(Vector2(x + 23, r - 1.5), Vector2(12, 4.0))
	c.ceiling(Vector2(x + 38, r), Vector2(23, 2.5))
	c.hazard_move(Vector2(x + 29, r - 2.1), Vector2(x + 29, r - 6.5), 2.8)
	c.hazard_move(Vector2(x + 45, r - 5.0), Vector2(x + 45, r - 0.6), 2.8)
	c.medal(Vector2(x + 36.5, r - 3.4))
	c.flat(7); c.gap(46); c.flat(7)
	c.flat(46)
	c.checkpoint(c.at + Vector2(-42, 0))
	WorldOne._thorns(c, -30.0, 2.6)
	c.w.kill_y = -16.0
	c.w.kill_top = 26.0
	c.bend(130, 170, 24); c.bend(240, 290, -30)
	c.w.theme = "loom"
	return WorldOne._finish(c)

## Level 4: the engine room, and everything in it keeps time (120 a minute).
static func midnight_engine() -> WorldSim:
	var c := Course.new()
	c.w.bpm = 120.0
	c.open_start(Vector2(-12, 0))
	c.flat(36)
	c.dust_line(Vector2(6, 0.9), Vector2(20, 0.9), 8)
	var x := c.at.x
	for i in 4: c.pulse(Vector2(x + 1.5 + i * 5.0, 0.6), 4.0, 0.0 if i % 2 == 0 else 1.0, 3.0)
	c.gap(21)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.row(c.at + Vector2(-13, 3.0), "?P?")
	c.block(c.at + Vector2(-15.4, 0), Vector2(1.4, 1.4))
	c.medal(c.at + Vector2(-11.2, 8.0))
	x = c.at.x
	c.gear(Vector2(x + 7.0, -3.2), 4.2, 5.0)
	c.gear(Vector2(x + 18.5, -2.2), 4.2, 5.0)
	c.hazard_move(Vector2(x + 12.8, 1.0), Vector2(x + 12.8, 6.0), 2.0)
	c.gap(26)
	c.moonlock(0)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	x = c.at.x
	for i in 5:      # belts under hammers that fall on the bar
		c.belt(Vector2(x + 1.0 + i * 7.0, 0.5), 5.8, 4.0)
		c.hazard_move(Vector2(x + 3.9 + i * 7.0, 1.0), Vector2(x + 3.9 + i * 7.0, 6.4), 4.0, 0.7)
	c.medal(Vector2(x + 21.4, 4.0))
	c.gap(36)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.creature("trundler", c.at + Vector2(-8, 0)); c.creature("trundler", c.at + Vector2(-5, 0))
	var e := c.at
	c.rail([e + Vector2(0.5, 0.8), e + Vector2(14, 4), e + Vector2(28, 0), e + Vector2(42, 5), e + Vector2(56, 1), e + Vector2(66, 1.4)])
	c.dust_line(e + Vector2(8, 4.0), e + Vector2(20, 4.0), 7)
	c.medal(e + Vector2(28, 4.9))
	c.gap(68)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	x = c.at.x
	for i in 5: c.pulse(Vector2(x + 1.0 + i * 4.6, 0.8 + i * 1.3), 4.0, 0.5 * i, 3.0)
	c.medal(Vector2(x + 21.4, 9.8))
	c.gap(25, 5)
	c.flat(18)
	c.moonlock(2)
	x = c.at.x
	var y := c.at.y
	for i in 6: c.pulse(Vector2(x + 1.2 + i * 5.2, y + 0.4 + (i % 2) * 1.0), 4.4, float(i % 2) * 2.0, 3.2)
	c.gap(33)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.creature("shellback", c.at + Vector2(-7, 0))
	x = c.at.x
	for i in 3: c.rope(Vector2(x + 7.5 + i * 15.0, y + 9.8), 6.6)
	c.medal(Vector2(x + 30.0, y + 8.0))
	c.gap(48)
	c.flat(46)
	WorldOne._thorns(c, -32.0, 2.0)
	c.w.kill_y = -16.0
	c.bend(40, 110, -30); c.bend(290, 370, 40)
	c.w.theme = "engine"
	return WorldOne._finish(c)

## Level 5: through the flare, to the thing that winds the sun.
static func regulator() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-30, 0))
	c.flat(56)
	c.row(Vector2(12, 3.0), "?P?")
	c.creature("trundler", Vector2(19, 0))
	c.medal(Vector2(21, 4.6))
	var x := c.at.x
	c.gear(Vector2(x + 7.5, -3.4), 4.4, 6.0)
	c.gap(15)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	x = c.at.x
	for i in 3: c.belt(Vector2(x + 1.5 + i * 7.5, 0.4), 6.0, 5.0)
	c.gap(24)
	c.land(c.at, 0.0)
	c.flat(6)
	c.checkpoint(c.at + Vector2(-3, 0))
	c.hill(38, -12); c.booster(c.at + Vector2(1, 0), 28); c.flat(5)
	c.loop(6.5)
	c.flat(14)
	c.checkpoint(c.at + Vector2(-4, 0))
	var e := c.at
	c.rail([e + Vector2(0.5, 0.8), e + Vector2(14, 3.4), e + Vector2(30, -2), e + Vector2(46, 2.4), e + Vector2(58, 0.8)])
	c.medal(e + Vector2(30, 2.4))
	c.gap(60)
	c.land(c.at, 16.0)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	x = c.at.x
	var y := c.at.y
	c.flip(Vector2(x + 3, y - 6), Vector2(28, 15.4))
	c.ceiling(Vector2(x - 1, y + 9), Vector2(36, 2.5))
	c.medal(Vector2(x + 17, y + 4.6))
	c.flat(6); c.gap(22); c.flat(6)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	x = c.at.x
	c.anchor(Vector2(x + 8, y + 4)); c.anchor(Vector2(x + 27, y + 6))
	c.medal(Vector2(x + 27, y + 11.4))
	c.gap(42)
	var safe := c.at.x - 8.0
	c.moonlock(2)
	c.flat(26)
	c.checkpoint(c.at + Vector2(-20, 0))
	c.row(c.at + Vector2(-14, 3.0), "PP")
	c.block(c.at + Vector2(-17.6, 0), Vector2(1.6, 1.4))
	c.medal(c.at + Vector2(-12.8, 8.0))
	c.w.chase = {x = -26.0, from = 8.0, speed = 8.6, to = safe}
	c.boss(c.at, 40.0, 2, 5, "The Regulator")
	c.flat(40)
	c.flat(44)
	c.w.kill_y = -34.0
	c.bend(50, 120, 30); c.bend(180, 220, -30)
	c.w.theme = "corona"
	return WorldOne._finish(c)
