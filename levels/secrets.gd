class_name Secrets
extends RefCounted
## One hidden level in each world, opened by catching all twenty-five of its stars.

const LEVELS: Array[String] = ["The Far Side", "The Comet's Tail", "Eclipse"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [far_side, tail, eclipse][i].call()
	w.name = LEVELS[i]
	return w

## World 1: the airless side of the moon. He weighs less than half of what he should, and it is raining fire.
static func far_side() -> WorldSim:
	var c := Course.new()
	c.w.pull = 0.42
	c.open_start(Vector2(-12, 0))
	c.flat(30)
	c.sign_at(Vector2(6, 4.4), "You weigh next to nothing here")
	c.row(Vector2(12, 4.0), "?P?")
	c.checkpoint(c.at + Vector2(-6, 0))
	for i in 2:      # giant steps
		c.gap(15, 6)
		c.flat(9)
	c.medal(c.at + Vector2(-4.5, 11.0))
	c.gap(19, -8)
	c.flat(14)
	c.checkpoint(c.at + Vector2(-10, 0))
	var x := c.at.x      # the first shower: run from ring to ring, or wait under a roof
	var y := c.at.y
	c.flat(70)
	for i in 8:
		if not i in [2, 5]: c.meteor(Vector2(x + 6 + i * 8.0, y), 2.8, fmod(i * 0.95, 2.8))
	for i: int in [2, 5]: c.ceiling(Vector2(x + 3.4 + i * 8.0, y + 4.6), Vector2(5.2, 1.0))
	c.dust_line(Vector2(x + 4, y + 1), Vector2(x + 64, y + 1), 16)
	c.medal(Vector2(x + 46, y + 13.0))
	c.checkpoint(c.at + Vector2(-3, 0))
	c.moonlock(2)
	c.flat(12)
	c.checkpoint(c.at + Vector2(-9, 0))
	x = c.at.x; y = c.at.y      # needles of rock a long way apart
	for i in 4: c.platform(Vector2(x + 14 + i * 16.5, y + [1.0, 5.0, 2.0, 6.0][i]), 3.2)
	c.medal(Vector2(x + 39, y - 4.0))
	c.gap(80, 3)
	c.flat(14)
	c.checkpoint(c.at + Vector2(-10, 0))
	x = c.at.x; y = c.at.y      # up a crater wall in three bounds
	c.platform(Vector2(x + 7, y + 6.5), 4.0)
	c.platform(Vector2(x + 1.5, y + 13.0), 4.0)
	c.medal(Vector2(x - 6.0, y + 17.0))
	c.gap(14, 18)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.moonlock(1)
	c.flat(10)
	c.checkpoint(c.at + Vector2(-7, 0))
	x = c.at.x; y = c.at.y      # the second shower, over ground that gives way
	for i in 6: c.crumble(Vector2(x + 7 + i * 10.0, y + (i % 2) * 1.6), 4.4)
	for i in 5: c.meteor(Vector2(x + 12 + i * 10.0, y + 0.4), 2.6, fmod(i * 1.1, 2.6))
	c.medal(Vector2(x + 32, y + 12.0))
	c.gap(66)
	c.flat(44)
	WorldOne._thorns(c, -30.0, 2.4)
	c.w.kill_y = -20.0
	c.bend(60, 130, 30); c.bend(230, 320, -40)
	c.w.theme = "farside"
	return WorldOne._finish(c)

## World 2: geysers breaking through the ice behind the comet. They blow by the clock; ride them.
static func tail() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(30)
	c.sign_at(Vector2(16, 4.4), "Stand on a geyser and wait")
	c.row(Vector2(8, 3.0), "?P?")
	c.checkpoint(c.at + Vector2(-6, 0))
	var x := c.at.x
	var y := c.at.y
	for i in 3:      # three ledges, each too high to jump to
		c.platform(Vector2(x + 3 + i * 9.5, y + i * 8.0), 5.4)
		c.geyser(Vector2(x + 3.2 + i * 9.5, y + i * 8.0 + 0.1), Vector2(5.0, 12.0), Vector2(0, 15), 3.2, 1.5, i * 0.9)
	c.checkpoint(Vector2(x + 15.2, y + 8.0))
	c.medal(Vector2(x + 5.7, y + 16.5))
	c.gap(32, 22)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.moonlock(4)
	c.flat(10)
	c.checkpoint(c.at + Vector2(-7, 0))
	for i in 3:      # jets out of the cliff: jump as they blow and they carry you over
		x = c.at.x; y = c.at.y
		c.geyser(Vector2(x - 1, y - 0.5), Vector2(18, 7.0), Vector2(24, 0), 3.2, 2.0, i * 0.7)
		if i == 1: c.medal(Vector2(x + 9.5, y + 5.0))
		c.gap(19)
		c.flat(9)
		if i == 0: c.checkpoint(c.at + Vector2(-6, 0))
	c.checkpoint(c.at + Vector2(-5, 0))
	x = c.at.x; y = c.at.y      # floes sliding over vents
	for i in 2: c.mover(Vector2(x + 5 + i * 22.0, y), Vector2(x + 17 + i * 22.0, y), 5.0, 4.4)
	c.geyser(Vector2(x + 9, y - 6), Vector2(4, 17), Vector2(0, 15), 3.6, 1.3, 0.4)
	c.geyser(Vector2(x + 31, y - 6), Vector2(4, 17), Vector2(0, 15), 3.6, 1.3, 2.0)
	c.medal(Vector2(x + 33, y + 12.0))
	c.gap(46)
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	c.moonlock(3)
	c.flat(12)
	c.checkpoint(c.at + Vector2(-9, 0))
	c.medal(c.at + Vector2(-5, 5.0))
	x = c.at.x; y = c.at.y      # a wave of them, running ahead of you under thin ice
	for i in 6:
		c.crumble(Vector2(x + 1.8 + i * 7.6, y + i * 1.6), 4.0)
		c.geyser(Vector2(x + 2.2 + i * 7.6, y + i * 1.6 - 5.0), Vector2(3.2, 13.0), Vector2(0, 14), 3.6, 1.1, i * 0.6)
	c.medal(Vector2(x + 26.5, y + 15.5))
	c.gap(48, 9)
	c.flat(46)
	WorldOne._thorns(c, -30.0, 2.4)
	c.w.kill_y = -20.0
	c.bend(50, 130, -34); c.bend(230, 300, 36)
	c.w.theme = "tail"
	return WorldOne._finish(c)

## World 3: gold ground and violet ground. Only one is ever there, and every jump swaps them.
static func eclipse() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(30)
	c.sign_at(Vector2(17, 4.4), "Every jump swaps gold and violet")
	c.row(Vector2(8, 3.0), "?P?")
	c.checkpoint(c.at + Vector2(-6, 0))
	var x := c.at.x
	var y := c.at.y
	for i in 6: c.swap(Vector2(x + 2.0 + i * 7.0, y + [0.0, 0.8, 1.6, 0.8, 0.0, 0.8][i]), 4.6, (i + 1) % 2)
	c.medal(Vector2(x + 18.4, y + 7.2))
	c.gap(45)
	c.flat(16)
	c.checkpoint(c.at + Vector2(-12, 0))
	x = c.at.x; y = c.at.y      # a ladder that is half missing
	for i in 7: c.swap(Vector2(x + (1.0 if i % 2 else 6.4), y + 1.6 + i * 2.6), 4.6, (i + 1) % 2)
	c.medal(Vector2(x - 4.0, y + 16.0))
	c.gap(13, 19)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.moonlock(1)
	c.flat(12)
	c.checkpoint(c.at + Vector2(-9, 0))
	x = c.at.x; y = c.at.y      # two floors, one over the other: thorns make you jump, jumping changes floors
	for i in 2: c.swap(Vector2(x + 0.5, y - i * 2.3), 47.0, 1 - i)
	for i in 4:
		c.hazard(Vector2(x + 9 + i * 10.0, y + 0.5))
		c.hazard(Vector2(x + 14 + i * 10.0, y - 1.8))
	c.medal(Vector2(x + 24.0, y + 5.6))
	c.gap(48)
	c.flat(16)
	c.checkpoint(c.at + Vector2(-12, 0))
	x = c.at.x; y = c.at.y      # further apart, with something moving in between
	for i in 5: c.swap(Vector2(x + 3.0 + i * 9.6, y + (i % 2) * 1.2), 5.4, (i + 1) % 2)
	for i in 4: c.hazard_move(Vector2(x + 10.4 + i * 9.6, y - 2.0), Vector2(x + 10.4 + i * 9.6, y + 5.0), 2.6 + (i % 2) * 0.5)
	c.medal(Vector2(x + 25.0, y + 7.0))
	c.gap(52)
	c.moonlock(3)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.medal(c.at + Vector2(-8, 4.6))
	c.flat(46)
	WorldOne._thorns(c, -30.0, 2.4)
	c.w.kill_y = -18.0
	c.bend(50, 130, 34); c.bend(230, 300, -36)
	c.w.theme = "eclipse"
	return WorldOne._finish(c)
