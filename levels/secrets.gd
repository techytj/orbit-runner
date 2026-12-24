class_name Secrets
extends RefCounted
## One hidden level in each world, opened by catching all twenty-five of its stars.

const LEVELS: Array[String] = ["The Far Side", "The Comet's Tail", "Eclipse"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [far_side, tail, eclipse][i].call()
	w.name = LEVELS[i]
	return w

## World 1: a string of tiny worlds in open space, with hardly any ground at all.
static func far_side() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(26)
	c.row(Vector2(9, 3.0), "?P?")
	c.checkpoint(c.at + Vector2(-6, 0))
	var x := c.at.x
	for i in 3:
		c.planet(Vector2(x + 11 + i * 18.0, [0.0, 4.0, 0.0][i]), 5.0, 5.0)
		for k in 7: c.w.dust.append({pos = c.w.planets[-1].pos + Vector2.from_angle(PI - PI * k / 6.0) * 5.7, taken = false})
	c.medal(Vector2(x + 29, -2.2))
	c.gap(58)
	c.flat(14)
	c.checkpoint(c.at + Vector2(-10, 0))
	x = c.at.x
	for i in 3: c.anchor(Vector2(x + 8 + i * 18.0, 4.0 + (i % 2) * 2.0))
	c.medal(Vector2(x + 26, 11.4))
	c.gap(60)
	c.moonlock(2)
	c.flat(12)
	c.checkpoint(c.at + Vector2(-9, 0))
	x = c.at.x
	for i in 6: c.crumble(Vector2(x + 1.6 + i * 5.4, 0.6 + (i % 3) * 0.9), 2.8)
	c.medal(Vector2(x + 16.0, 6.0))
	c.gap(35, 1)
	c.flat(14)
	c.checkpoint(c.at + Vector2(-10, 0))
	x = c.at.x
	c.planet(Vector2(x + 12, 1), 6.0, 5.0)
	for i in 4: c.target(Vector2(x + 26 + i * 7.5, 6.0 + (i % 2)))
	c.planet(Vector2(x + 60, 2), 6.0, 5.0)
	c.medal(Vector2(x + 60, -5.4))
	c.gap(72)
	c.moonlock(1)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	var e := c.at
	c.rail([e + Vector2(0.5, 0.8), e + Vector2(16, 5), e + Vector2(32, 0), e + Vector2(48, 6), e + Vector2(62, 1.0)])
	c.medal(e + Vector2(32, 4.8))
	c.gap(64)
	c.flat(44)
	WorldOne._thorns(c, -30.0, 2.4)
	c.w.kill_y = -18.0
	c.bend(60, 130, 30); c.bend(230, 320, -40)
	c.w.theme = "farside"
	return WorldOne._finish(c)

## World 2: ropes, wind and water in the ice that streams behind the comet.
static func tail() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(30)
	c.row(Vector2(10, 3.0), "?P?")
	c.checkpoint(c.at + Vector2(-6, 0))
	var x := c.at.x
	for i in 4: c.rope(Vector2(x + 7.5 + i * 15.5, 9.8 + (i % 2) * 1.2), 6.6)
	for i in 3: c.platform(Vector2(x + 13.6 + i * 15.5, -0.4), 3.4)      # small places to land between them
	c.medal(Vector2(x + 30.8, 5.2))
	c.gap(65)
	c.flat(14)
	c.checkpoint(c.at + Vector2(-10, 0))
	x = c.at.x
	for i in 3: c.wind(Vector2(x + 1 + i * 16.0, -10), Vector2(7, 22 + i * 4.0), Vector2(0, 13))
	c.medal(Vector2(x + 20.5, 17.0))
	c.gap(42, 10)
	c.moonlock(4)
	c.flat(16)
	c.checkpoint(c.at + Vector2(-12, 0))
	var y := c.at.y
	x = c.at.x      # water hanging in the air, one drop after another
	for i in 4:
		c.water(Vector2(x + 3 + i * 14.0, y - 4), Vector2(9, 10.0))
		if i % 2: c.hazard_move(Vector2(x + 7.5 + i * 14.0, y - 2.5), Vector2(x + 7.5 + i * 14.0, y + 4.5), 3.0)
	c.medal(Vector2(x + 35.5, y - 2.0))
	c.gap(58)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.row(c.at + Vector2(-12, 3.0), "?M?")
	x = c.at.x
	c.iron(Vector2(x - 5, y + 6.6), Vector2(18, 1.6)); c.iron(Vector2(x + 15.5, y + 6.6), Vector2(18, 1.6)); c.iron(Vector2(x + 36, y + 6.6), Vector2(18, 1.6))
	c.hazard(Vector2(x + 24.5, y + 5.9))
	c.medal(Vector2(x + 14.2, y + 4.4))
	c.gap(48)
	c.moonlock(3)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.medal(c.at + Vector2(-8, 4.6))
	c.flat(44)
	WorldOne._thorns(c, -30.0, 2.4)
	c.w.kill_y = -18.0
	c.bend(50, 130, -34); c.bend(230, 300, 36)
	c.w.theme = "tail"
	return WorldOne._finish(c)

## World 3: everything at once, in the dark behind the sun.
static func eclipse() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(30)
	c.row(Vector2(10, 3.0), "?P?")
	c.checkpoint(c.at + Vector2(-6, 0))
	var x := c.at.x
	for i in 3: c.gear(Vector2(x + 7 + i * 11.5, -3.2 + (i % 2) * 1.2), 4.2, 6.0 if i % 2 else -5.0)
	c.medal(Vector2(x + 18.5, 7.2))
	c.gap(38)
	c.flat(16)
	c.checkpoint(c.at + Vector2(-12, 0))
	x = c.at.x
	c.ceiling(Vector2(x - 2, 9), Vector2(60, 2.5))
	for i in 3: c.flip(Vector2(x + 3 + i * 18.0, -7), Vector2(10, 16.4))
	c.flat(5)
	for i in 3:
		c.gap(8.5)
		c.flat(9.5 if i < 2 else 12.0)
	c.medal(Vector2(x + 26, 4.6))
	c.checkpoint(c.at + Vector2(-5, 0))
	c.moonlock(1)
	c.flat(16)
	c.checkpoint(c.at + Vector2(-12, 0))
	x = c.at.x
	c.wind(Vector2(x + 1, -8), Vector2(7, 24), Vector2(0, 13))
	c.wind(Vector2(x + 8, 9), Vector2(26, 7), Vector2(18, 0))
	c.hazard_move(Vector2(x + 22, 9.5), Vector2(x + 22, 15.5), 2.4)
	c.medal(Vector2(x + 4.5, 17.0))
	c.gap(44, 6)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	var y := c.at.y
	x = c.at.x
	for i in 2: c.rope(Vector2(x + 7.5 + i * 15.5, y + 9.8), 6.6)
	c.anchor(Vector2(x + 40, y + 7))
	c.medal(Vector2(x + 15.0, y + 8.0))
	c.gap(54)
	c.moonlock(3)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.medal(c.at + Vector2(-8, 4.6))
	c.flat(46)
	WorldOne._thorns(c, -32.0, 2.2)
	c.w.kill_y = -18.0
	c.w.kill_top = 40.0
	c.bend(130, 180, 30); c.bend(250, 320, -34)
	c.w.theme = "eclipse"
	return WorldOne._finish(c)
