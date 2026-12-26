class_name Clock
extends RefCounted
## World 3, The Clockwork Sun. See docs/levels.md: every level has its own shape and its own rule.

const LEVELS: Array[String] = ["Brass Dawn", "Solar Wind", "The Gravity Loom", "Midnight Engine", "The Balance", "The Orrery", "The Regulator", "Eclipse"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [brass_dawn, solar_wind, loom, engine, balance, orrery, regulator, eclipse][i].call()
	w.name = LEVELS[i]
	return w

## 1. One enormous clock. Its rings carry him round; three hours to visit, in any order.
static func brass_dawn() -> WorldSim:
	var c := Course.new()
	var o := Vector2(40, 30)
	c.open_start(Vector2(-18, 13))
	c.w.start = Vector2(-6, 13.5)
	c.flat(38)
	c.checkpoint(Vector2(6, 13))
	c.sign_at(Vector2(4, 18.6), "Ride the clock. Visit twelve, six, and its heart")
	c.row(Vector2(10, 16.0), "bPb")
	for i in 8: c.seat(o, 19.0, 26.0, i / 8.0, 3.4)
	for i in 5: c.seat(o, 10.6, 19.0, i / 5.0, 3.4)
	c.block(o + Vector2(-4.2, -1.4), Vector2(8.4, 1.6)); c.key(o + Vector2(0, 0.2), "hour"); c.checkpoint(o + Vector2(-2, 0.2))
	c.platform(Vector2(36, 51.4), 8.0); c.key(Vector2(42, 51.4), "hour"); c.checkpoint(Vector2(38, 51.4))
	c.platform(Vector2(36, 8.4), 8.0); c.key(Vector2(38, 8.4), "hour"); c.checkpoint(Vector2(42, 8.4))
	c.platform(o + Vector2(-16.6, 0), 3.4); c.platform(o + Vector2(13.2, 0), 3.4)      # nine and three
	c.platform(o + Vector2(-1.7, 13.4), 3.4); c.platform(o + Vector2(-1.7, 16.4), 3.4)
	c.lance(o, 15.4, 23.0, 1, PI * 0.5)                         # the minute hand
	c.hazard_move(Vector2(24.6, 44), Vector2(28.4, 40.2), 3.0); c.hazard_move(Vector2(55.4, 44), Vector2(51.6, 40.2), 3.4); c.hazard_move(Vector2(52, 18), Vector2(56, 14), 3.2)
	c.block(Vector2(11.4, 28.6), Vector2(6, 1.6)); c.medal(Vector2(21.8, 33.0), o + Vector2(-15, 0))
	c.medal(Vector2(40, 55.8)); c.medal(Vector2(47.4, 10.4)); c.medal(Vector2(48.6, 38.6), o + Vector2(15, 0)); c.medal(Vector2(66, 36.0))
	Halo.arc(c, o, 21.4, 0, 351, 40); Halo.arc(c, o, 11.4, 0, 345, 24)
	Halo.rings(c, [-8, 16.4, 13.4, 31.8, 40, 34, 74, 34]); c.dust_line(Vector2(-14, 13.9), Vector2(16, 13.9), 10)
	c.land(Vector2(63, 30), 20.0); c.flat(44); c.checkpoint(Vector2(67, 30))
	c.door(Vector2(80, 30), Vector2(1.6, 18), "hour", 3)
	c.w.kill_y = -12.0
	c.via(Vector2(6, 13.5)); c.via(Vector2(38, 9.0), "hour", 1); c.via(Vector2(58, 21.5)); c.via(o + Vector2(15, 0.5)); c.via(o + Vector2(0, 0.8), "hour", 2); c.via(o + Vector2(0, 16.9)); c.via(Vector2(42, 52.0), "hour", 3); c.via(Vector2(67, 30.5))
	return Halo.finish(c, 14.0)

## 2. A sky of crossing winds, with hardly anywhere to land. Four seeds of light drift in it.
static func solar_wind() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-16, 0))
	c.flat(28)
	c.checkpoint(Vector2(4, 0))
	c.sign_at(Vector2(2, 5.6), "Hold jump to glide. Let the winds do the rest")
	var up := func(x: float, y: float, tall: float, push := 13.0) -> void: c.wind(Vector2(x, y), Vector2(7, tall), Vector2(0, push))
	up.call(16, -10, 32); c.wind(Vector2(23, 14), Vector2(26, 7), Vector2(16, 5))
	c.block(Vector2(52, 10), Vector2(8, 1.6)); c.checkpoint(Vector2(55, 11.6)); c.hazard(Vector2(37, 20.6)); c.hazard(Vector2(43, 14.2))
	# straight down against the wind, for the first seed
	c.wind(Vector2(62, -16), Vector2(6, 26), Vector2(0, -9)); c.key(Vector2(65, -15), "seed"); c.block(Vector2(61, -18.4), Vector2(8, 1.6)); up.call(70, -20, 60)
	c.hazard(Vector2(63.4, -4)); c.hazard(Vector2(67, -9)); c.hazard_move(Vector2(70.4, 6), Vector2(76.6, 6), 2.8); c.hazard_move(Vector2(76.6, 20), Vector2(70.4, 20), 2.6)
	c.block(Vector2(79, 34), Vector2(8, 1.6)); c.checkpoint(Vector2(83, 35.6))
	# a jet back over his own road, to the second
	c.wind(Vector2(25, 38), Vector2(47, 8), Vector2(-17, 5)); c.crumble(Vector2(49, 38.2), 3.6); c.block(Vector2(18, 38), Vector2(8, 1.6)); c.key(Vector2(21, 39.6), "seed"); c.checkpoint(Vector2(24, 39.6))
	c.hazard_move(Vector2(58, 46), Vector2(58, 39), 2.4); c.hazard_move(Vector2(42, 39), Vector2(42, 46), 2.4)
	up.call(9, 34, 26); c.wind(Vector2(16, 56), Vector2(60, 7), Vector2(18, 5))
	for i in 4: c.hazard(Vector2(28 + i * 11.0, 57.0 + (i % 2) * 4.6))
	c.block(Vector2(80, 52), Vector2(8, 1.6)); c.checkpoint(Vector2(84, 53.6))
	# a tall staircase of gusts that blow in turn
	for i in 5: c.geyser(Vector2(91 + i * 8.0, 44 - i * 7.0), Vector2(6, 24), Vector2(0, 14), 3.0, 1.9, i * 1.1)
	for i in 4: c.hazard_move(Vector2(98 + i * 8.0, 62 - i * 7.0), Vector2(98 + i * 8.0, 54 - i * 7.0), 2.3)
	c.key(Vector2(110, 26), "seed"); c.crumble(Vector2(108.4, 24.6), 3.4)
	c.block(Vector2(133, 22), Vector2(8, 1.6)); c.checkpoint(Vector2(137, 23.6))
	# the wheel of winds: four that chase each other round
	c.wind(Vector2(146, 6), Vector2(7, 26), Vector2(0, 14)); c.wind(Vector2(146, 32), Vector2(24, 7), Vector2(15, 5)); c.wind(Vector2(170, 12), Vector2(7, 27), Vector2(0, -7)); c.wind(Vector2(153, 5), Vector2(24, 7), Vector2(-15, 6))
	c.key(Vector2(161, 20.6), "seed"); c.block(Vector2(158, 18.4), Vector2(6, 1.6)); c.checkpoint(Vector2(159.4, 20.0)); c.lance(Vector2(161.4, 25.4), 4.4, 4.0, 2)
	c.medal(Vector2(19.4, 24.4), Vector2(4, 0)); c.medal(Vector2(73.4, 42.6)); c.medal(Vector2(12.4, 63.0), Vector2(24, 39.6)); c.medal(Vector2(126, 12.6), Vector2(137, 23.6)); c.medal(Vector2(152, 36.6), Vector2(137, 23.6))
	c.block(Vector2(122, 8.4), Vector2(7, 1.6)); c.cap(Vector2(127.6, 11.4), 40.0, 2.0)
	c.dust_line(Vector2(19, 2), Vector2(19, 20), 9); c.dust_line(Vector2(25, 18), Vector2(48, 17), 11); c.dust_line(Vector2(73.5, -12), Vector2(73.5, 34), 18); c.dust_line(Vector2(70, 42.6), Vector2(30, 42.6), 16); c.dust_line(Vector2(12.4, 40), Vector2(12.4, 56), 7); c.dust_line(Vector2(20, 60), Vector2(74, 59.6), 18)
	Halo.rings(c, [94, 60, 118, 40, 149.4, 22, 161, 35])
	c.land(Vector2(184, 20), 14.0); c.flat(42); c.checkpoint(Vector2(188, 20)); c.door(Vector2(199, 20), Vector2(1.6, 18), "seed", 4)
	c.w.kill_y = -34.0
	c.via(Vector2(55, 12.1)); c.via(Vector2(65, -14.4), "seed", 1); c.via(Vector2(83, 36.1)); c.via(Vector2(50.8, 38.7)); c.via(Vector2(21, 40.2), "seed", 2); c.via(Vector2(84, 54.1)); c.via(Vector2(110, 26.6), "seed", 3); c.via(Vector2(137, 24.1)); c.via(Vector2(161, 21.2), "seed", 4); c.via(Vector2(188, 20.5))
	return Halo.finish(c, 12.0)

## 3. Three halls, one above the other. In each a lever turns up into down, and every floor is somebody's ceiling.
static func loom() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_steps(Vector2(-32.6, 0))
	c.flat(33)
	c.checkpoint(Vector2(-10, 0))
	c.row(Vector2(-6, 3.0), "?T?")
	c.sign_at(Vector2(-12, 8.4), "The levers turn gravity over")
	const W := 66.0
	c.block(Vector2(-1.4, 5.0), Vector2(1.4, 44.6)); c.block(Vector2(W, 0), Vector2(1.4, 31.4)); c.block(Vector2(W, 38.0), Vector2(1.4, 11.6))
	c.block(Vector2(-1.0, -7), Vector2(W + 2.4, 7)); c.ceiling(Vector2(0, 48.2), Vector2(W, 1.4))
	c.ceiling(Vector2(0, 14.6), Vector2(W - 7, 1.4)); c.ceiling(Vector2(7, 31.0), Vector2(W - 7, 1.4))      # ways up at opposite ends
	for f in 3:
		c.hall(Vector2(-1.4, f * 16.4), Vector2(W + 2.8, 16.4), "metal")
		c.flip_when(Vector2(0, f * 16.4), Vector2(W, 14.6 if f < 2 else 15.4), "g%d" % f, 1)
	c.flip_when(Vector2(W - 7, 14.6), Vector2(7, 1.8), "g0", 1); c.flip_when(Vector2(0, 31.0), Vector2(7, 1.8), "g1", 1)
	# hall one: over, under, over
	c.lever(Vector2(8, 0), "g0"); c.block(Vector2(14, 0), Vector2(3, 9.6)); c.lever(Vector2(24, 13.4), "g0"); c.block(Vector2(29, 5.0), Vector2(3, 9.6))
	c.lever(Vector2(37, 0), "g0"); c.block(Vector2(42, 0), Vector2(3, 9.6))
	for x: float in [18.4, 20.6]: c.hazard(Vector2(x, 0.4), 0.6)
	for x: float in [34.0, 47.6, 53.0]: c.hazard(Vector2(x, 14.0), 0.6)
	c.hazard_move(Vector2(27, 1), Vector2(27, 8), 2.4); c.hazard_move(Vector2(50.4, 13.6), Vector2(50.4, 8), 2.2)
	# hall two: back the other way, upside down as often as not, between turning beams
	c.checkpoint(Vector2(60, 32.4 - 16.4)); c.lever(Vector2(56, 16.0), "g1"); c.lance(Vector2(48, 23.4), 5.4, 5.6, 2); c.lever(Vector2(40, 29.8), "g1"); c.lever(Vector2(36, 16.0), "g1")
	c.block(Vector2(41, 16.0), Vector2(1.6, 10.4)); c.block(Vector2(31, 20.6), Vector2(1.6, 10.4)); c.lance(Vector2(22, 23.4), 5.4, -5.0, 2); c.lever(Vector2(13, 16.0), "g1")
	c.checkpoint(Vector2(38.6, 16.0)); for_thorns(c, 25.4, 28.6, 16.4); for_thorns(c, 15.0, 19.0, 30.6)
	# hall three: stampers from both sides, and the way out is in the ceiling's favour
	c.checkpoint(Vector2(10, 32.4)); c.lever(Vector2(14, 32.4), "g2"); c.stamper(Vector2(21, 44.6), 9.4, 2.6, 0.0); c.lever(Vector2(28, 46.6), "g2"); c.stamper(Vector2(35, 44.6), 9.4, 2.6, 0.9); c.lever(Vector2(42, 32.4), "g2")
	c.block(Vector2(46, 32.4), Vector2(2, 10.6)); c.lever(Vector2(52, 46.6), "g2"); c.hazard_move(Vector2(56, 33.4), Vector2(56, 40), 2.0); for_thorns(c, 48.8, 51.4, 32.8)
	c.checkpoint(Vector2(44, 32.4))
	c.medal(Vector2(15.4, 12.6), Vector2(2, 0)); c.medal(Vector2(30.4, 2.2), Vector2(35.6, 0)); c.medal(Vector2(62.4, 22.8)); c.medal(Vector2(34, 27.8), Vector2(38.6, 16.0)); c.medal(Vector2(62.4, 45.6))
	c.dust_line(Vector2(-30, 0.9), Vector2(-4, 0.9), 10); c.dust_line(Vector2(18, 13.6), Vector2(27, 13.6), 6); c.dust_line(Vector2(33, 0.9), Vector2(41, 0.9), 5); c.dust_line(Vector2(62.6, 3), Vector2(62.6, 18), 8); c.dust_line(Vector2(3.4, 18), Vector2(3.4, 34), 8)
	Halo.rings(c, [5, 7, 22, 6, 36, 7, 55, 5, 58, 27, 44, 20.4, 28, 23.4, 9, 26, 18, 38, 31, 38, 57.6, 43])
	c.land(Vector2(W + 1.4, 31.4), 20.0); c.flat(38)
	c.via(Vector2(8, 0.6), "g0", 1); c.via(Vector2(37, 0.6)); c.via(Vector2(60, 16.5)); c.via(Vector2(38.6, 16.5)); c.via(Vector2(10, 32.9)); c.via(Vector2(44, 32.9)); c.via(Vector2(70, 31.9))
	return Halo.finish(c, 12.0)

static func for_thorns(c: Course, a: float, b: float, y: float) -> void:
	var x := a
	while x <= b:
		c.hazard(Vector2(x, y), 0.55)
		x += 1.2

## 4. A factory wound into a spiral: right, down, left, up, and into its middle, against belts that run the other way.
static func engine() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 40))
	c.nook_little(Vector2(-32.6, 40))
	c.w.start = Vector2(-20, 40.5)
	c.flat(34)
	c.checkpoint(Vector2(-10, 40))
	c.row(Vector2(-6, 43.0), "?T?")
	c.sign_at(Vector2(-12, 48.4), "Belts carry you. Stampers keep time. Work inwards")
	c.hall(Vector2(0, -1.4), Vector2(86, 26), "metal"); c.hall(Vector2(0, 24.6), Vector2(86, 26.4), "metal")
	# the outer turn: along the top
	c.block(Vector2(0, 33), Vector2(10, 7)); c.block(Vector2(0, 49.6), Vector2(86, 1.4)); c.block(Vector2(84.6, 0), Vector2(1.4, 49.6)); c.block(Vector2(0, -1.4), Vector2(86, 1.4)); c.block(Vector2(-1.4, 0), Vector2(1.4, 33))
	c.ceiling(Vector2(10, 37.0), Vector2(64, 1.4))
	for i in 5: c.belt(Vector2(12 + i * 12.0, 39.4), 10.0, -5.0 if i % 2 == 0 else 6.0); c.block(Vector2(12.2 + i * 12.0, 38.4), Vector2(9.6, 0.8))
	for i in 5: c.hazard(Vector2(11.0 + i * 12.0, 38.9), 0.45)
	for i in 5: c.stamper(Vector2(17 + i * 12.0, 46.4), 6.4, 2.4, (i % 2) * 1.2)
	c.checkpoint(Vector2(72.6, 38.4))
	# down the right-hand shaft, from bracket to bracket
	c.block(Vector2(72.6, 13.0), Vector2(1.4, 24.0))
	c.steps(Vector2.ZERO, [80.6, 32.4, 4.0, 74.0, 26.8, 4.0, 80.6, 21.2, 4.0, 74.0, 15.6, 4.0])
	for i in 4: c.hazard_move(Vector2(74.8, 34.6 - i * 5.7), Vector2(83.8, 34.6 - i * 5.7), 2.6 + i * 0.2)
	c.checkpoint(Vector2(80, 0))
	# back along the bottom, against the belts
	c.ceiling(Vector2(12, 11.6), Vector2(60.6, 1.4))
	for i in 4: c.belt(Vector2(62 - i * 14.0, 0.5), 10.0, 5.5)
	for i in 4: c.stamper(Vector2(66 - i * 14.0, 8.4), 7.0, 2.0, i * 0.5)
	for i in 3: c.hazard_move(Vector2(60.4 - i * 14.0, 0.9), Vector2(60.4 - i * 14.0, 6), 1.8)
	c.checkpoint(Vector2(10, 0))
	# up the left-hand side, on lifts that a lever wakes
	c.lever(Vector2(4, 0), "lift"); c.lift(Vector2(3, 0.6), Vector2(3, 13.0), "lift", 1, 3.2, 4.4); c.lift(Vector2(9.2, 25.4), Vector2(9.2, 13.0), "lift", 1, 3.2, 3.6)
	c.block(Vector2(12, 13), Vector2(1.4, 9.6)); c.hazard_move(Vector2(6.2, 11), Vector2(6.2, 19), 2.2); c.lever(Vector2(2.2, 15.8), "lift"); c.platform(Vector2(0.2, 15.8), 3.6)
	# the inner turn, and the heart of the machine
	c.block(Vector2(12, 22.6), Vector2(8, 1.4)); c.checkpoint(Vector2(16, 24)); c.block(Vector2(60, 13), Vector2(1.4, 24.0))
	for i in 3: c.gear(Vector2(26 + i * 11.0, 19.0), 4.2, 5.0 if i % 2 == 0 else -5.0)
	for i in 2: c.stamper(Vector2(31.5 + i * 11.0, 33.4), 8.6, 2.4, i * 1.2)
	for_thorns(c, 21, 59, 13.5)
	c.block(Vector2(53.4, 22.6), Vector2(6.6, 1.4)); c.checkpoint(Vector2(55, 24)); c.wormhole(Vector2(58, 24), Vector2(98, 26.4))
	c.medal(Vector2(41, 44.4), Vector2(72.6, 38.4)); c.medal(Vector2(83, 28.6)); c.medal(Vector2(24, 5.8)); c.medal(Vector2(2.4, 30.4)); c.platform(Vector2(0.6, 26.4), 3.4); c.medal(Vector2(48, 30.4))
	for i in 5: c.dust_line(Vector2(13 + i * 12.0, 41.4), Vector2(20 + i * 12.0, 41.4), 5)
	for i in 4: c.dust_line(Vector2(71 - i * 14.0, 2.4), Vector2(63 - i * 14.0, 2.4), 5)
	c.dust_line(Vector2(77.4, 36), Vector2(77.4, 4), 12); c.dust_line(Vector2(3, 3), Vector2(3, 14), 6); Halo.rings(c, [16, 28, 26, 27, 37, 27, 48, 27, -20, 43.4])
	c.land(Vector2(94, 25), 14.0); c.flat(38); c.checkpoint(Vector2(98, 25))
	ways(c, [Vector2(72.6, 38.4), Vector2(80, 0), Vector2(10, 0)]); c.via(Vector2(4, 0.6), "lift", 1); ways(c, [Vector2(3, 13.0), Vector2(2.2, 15.8), Vector2(16, 24), Vector2(55, 24), Vector2(98, 25)])
	return Halo.finish(c, 12.0)

static func ways(c: Course, list: Array) -> void:
	for v: Vector2 in list: c.via(v + Vector2(0, 0.5))

## 5. A great pair of scales. What he does to one side happens to the other.
static func balance() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_full(Vector2(-32.6, 0))
	c.flat(100)
	c.checkpoint(Vector2(-8, 0))
	c.row(Vector2(-5, 3.0), "?T?")
	c.sign_at(Vector2(-10, 8.4), "One pan sinks, the other climbs. Bring back both weights")
	c.dust_line(Vector2(-28, 0.9), Vector2(0, 0.9), 10)
	# up the middle: from the sinking pan to the climbing one, and off it before it drops
	c.scales(Vector2(26, 2.8), Vector2(34, 2.8), 2.4, 4.0); c.block(Vector2(13, 5.0), Vector2(7, 1.4)); c.block(Vector2(40, 5.0), Vector2(7, 1.4))
	c.checkpoint(Vector2(15, 6.4)); c.checkpoint(Vector2(45, 6.4))
	c.scales(Vector2(26, 9.0), Vector2(34, 9.0), 3.0, 3.8); c.block(Vector2(13, 11.5), Vector2(6.4, 1.4)); c.block(Vector2(40.6, 11.5), Vector2(6.4, 1.4)); c.checkpoint(Vector2(16, 12.9)); c.checkpoint(Vector2(44, 12.9))
	# the left arm: pans hung over nothing
	c.scales(Vector2(8, 14.1), Vector2(1.6, 14.1), 4.0, 3.0); c.scales(Vector2(-5, 16.1), Vector2(-11.6, 16.1), 4.0, 3.0)
	c.hazard_move(Vector2(-1.6, 20.5), Vector2(-1.6, 15.1), 2.4); c.block(Vector2(-22, 16.9), Vector2(6.4, 1.4)); c.key(Vector2(-20, 18.3), "weight"); c.checkpoint(Vector2(-17, 18.3)); c.lance(Vector2(-8.4, 23.1), 4.4, 5.0, 2)
	# the right arm: the same thing in a mirror, except that it isn't
	c.scales(Vector2(52, 14.1), Vector2(58.4, 14.1), 4.0, 2.6); c.crumble(Vector2(62.4, 14.9), 2.6); c.scales(Vector2(69.6, 16.1), Vector2(76, 16.1), 4.0, 2.6)
	c.hazard_move(Vector2(66.6, 14.5), Vector2(66.6, 20.5), 2.0); c.hazard_move(Vector2(72.8, 20.9), Vector2(72.8, 15.1), 2.0); c.block(Vector2(80, 16.9), Vector2(6.4, 1.4)); c.key(Vector2(84, 18.3), "weight"); c.checkpoint(Vector2(81.4, 18.3))
	# the top beam
	c.scales(Vector2(26, 15.6), Vector2(34, 15.6), 3.0, 3.4); c.platform(Vector2(15.4, 19.2), 4.6); c.platform(Vector2(40, 19.2), 4.6); c.platform(Vector2(20.4, 22.0), 3.2); c.platform(Vector2(36.4, 22.0), 3.2)
	c.scales(Vector2(26.6, 25.0), Vector2(33.4, 25.0), 3.0, 3.0); c.platform(Vector2(17.8, 25.0), 4.2); c.platform(Vector2(22.6, 28.0), 3.0); c.platform(Vector2(38, 27.4), 4.2); c.platform(Vector2(18.6, 31.0), 3.6); c.block(Vector2(27, 32.4), Vector2(6, 1.4))
	c.checkpoint(Vector2(30, 33.8)); c.hazard_move(Vector2(30, 42), Vector2(30, 36.2), 2.8)
	c.span(Vector2(36, 34.8), 5.0, "weight", 1); c.span(Vector2(44.6, 36.2), 5.0, "weight", 2); c.span(Vector2(53, 37.6), 5.0, "weight", 2)
	c.medal(Vector2(30, 39.0)); c.medal(Vector2(-14.4, 23.1), Vector2(-17, 18.3)); c.medal(Vector2(74, 21.9), Vector2(81.4, 18.3)); c.medal(Vector2(16.4, 9.6)); c.medal(Vector2(43.0, 22.8), Vector2(42, 19.2))
	c.dust_line(Vector2(22, 1), Vector2(38, 1), 7); c.dust_line(Vector2(36, 37), Vector2(57, 40), 10)
	Halo.rings(c, [26, 6.4, 34, 6.4, 26, 13, 34, 13, 5, 18.5, -8, 18.1, 55, 18.5, 72, 23.9, 18, 23, 30, 28.6, -20, 21.9])
	for x: float in [2, 10, 50, 58]: c.creature("trundler", Vector2(x, 0))
	c.land(Vector2(62, 36.8), 14.0); c.flat(40); c.checkpoint(Vector2(66, 36.8)); c.door(Vector2(76, 36.8), Vector2(1.6, 18), "weight", 2)
	ways(c, [Vector2(15, 6.4), Vector2(16, 12.9)]); c.via(Vector2(-20, 18.9), "weight", 1); ways(c, [Vector2(16, 12.9), Vector2(44, 12.9), Vector2(69.6, 16.1)]); c.via(Vector2(84, 18.9), "weight", 2); ways(c, [Vector2(44, 12.9), Vector2(17.6, 19.2), Vector2(19.8, 25.0), Vector2(30, 33.8), Vector2(66, 36.8)])
	return Halo.finish(c, 12.0)

## 6. A model of the heavens, running. Step from planet to planet as they pass, and don't touch the sun.
static func orrery() -> WorldSim:
	var c := Course.new()
	var o := Vector2(44, 0)
	c.open_start(Vector2(-22, 0))
	c.flat(28)
	c.checkpoint(Vector2(0, 0))
	c.row(Vector2(3, 3.0), "?T?")
	c.sign_at(Vector2(-2, 8.4), "The planets come to you. Three moons to gather")
	for i in 2: c.wanderer(o, 3.0, 5.4, Vector2(32, 32), 44.0, 0.5 + i * 0.5)
	c.wanderer(o, 2.6, 5.0, Vector2(32, 32), 44.0, 0.25); c.wanderer(o, 2.6, 5.0, Vector2(32, 32), 44.0, 0.75)
	for i in 3: c.wanderer(o, 2.3, 4.8, Vector2(21, 21), -30.0, i / 3.0)
	for i in 2: c.wanderer(o, 1.9, 4.4, Vector2(11.5, 11.5), 18.0, i / 2.0)
	for i in 6: c.hazard(o + Vector2.from_angle(i * TAU / 6.0) * 2.0, 2.0)
	c.hazard(o, 3.0)
	c.block(o + Vector2(-3.5, 38), Vector2(7, 1.6)); c.key(o + Vector2(0, 39.6), "moon"); c.checkpoint(o + Vector2(-2, 39.6))
	c.block(o + Vector2(-3.5, -40), Vector2(7, 1.6)); c.key(o + Vector2(1.4, -38.4), "moon"); c.checkpoint(o + Vector2(-2, -38.4))
	c.block(o + Vector2(-2.5, 15.0), Vector2(5, 1.4)); c.key(o + Vector2(0, 16.4), "moon"); c.checkpoint(o + Vector2(-1.6, 16.4))
	for i in 4: c.hazard_move(o + Vector2.from_angle(i * TAU / 4.0 + 0.8) * 24.5, o + Vector2.from_angle(i * TAU / 4.0 + 0.8) * 28.5, 3.0 + i * 0.3)
	c.medal(o + Vector2(0, 44.4)); c.medal(o + Vector2(-26, 26)); c.medal(o + Vector2(26, 26), Vector2(82, 0)); c.medal(o + Vector2(-4.4, -35.0)); c.medal(o + Vector2(0, 21.6))
	Halo.arc(c, o, 36.6, 5, 355, 44); Halo.arc(c, o, 26.4, 0, 350, 34); Halo.arc(c, o, 16.0, 100, 440, 22); c.dust_line(Vector2(-18, 0.9), Vector2(2, 0.9), 6)
	c.land(Vector2(80.6, 0), 14.0); c.flat(40); c.checkpoint(Vector2(84, 0)); c.door(Vector2(94, 0), Vector2(1.6, 18), "moon", 3)
	c.w.kill_y = -60.0
	c.via(Vector2(0, 0.5)); c.via(o + Vector2(0, 40.2), "moon", 1); c.via(o + Vector2(0, 17.0), "moon", 2); c.via(o + Vector2(1.4, -37.8), "moon", 3); c.via(Vector2(84, 0.5))
	return Halo.finish(c, 12.0)

## 7. Four gates on a single clock. Miss one and it all begins again; then the one who keeps the time.
static func regulator() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_steps(Vector2(-32.6, 0))
	c.flat(60)
	c.checkpoint(Vector2(-6, 0)); c.row(Vector2(2, 3.0), "bPb")
	c.sign_at(Vector2(4, 5.8), "Touch the glass, then run: it only lasts so long")
	for leg in 3:
		var x: float = [16.0, 84.0, 150.0][leg]
		var y: float = [0.0, 6.0, 0.0][leg]
		var id := "t%d" % leg
		c.timer(Vector2(x, y), id, [14.0, 15.0, 14.0][leg])
		match leg:
			0:      # pendulums over a pit
				for i in 4: c.mover(Vector2(30 + i * 8.6, 1.0 + i), Vector2(33.4 + i * 8.6, 1.0 + i), 2.0 + i * 0.3, 3.2)
				for i in 3: c.hazard_move(Vector2(36.0 + i * 8.6, 9.0), Vector2(36.0 + i * 8.6, 3.0 + i), 1.8)
				c.block(Vector2(65, 4.4), Vector2(28, 1.6)); c.door(Vector2(70, 6), Vector2(1.4, 14), id); c.checkpoint(Vector2(76, 6)); c.medal(Vector2(40.2, 5.8), Vector2(20, 0)); c.dust_line(Vector2(28, 3), Vector2(64, 8), 14)
			1:      # up one side of a wheel and down the other
				for i in 4: c.seat(Vector2(103, 9), 6.4, -7.0, i / 4.0)
				c.block(Vector2(113, 11.6), Vector2(5, 1.6)); c.hazard_move(Vector2(115.4, 18), Vector2(115.4, 14), 1.8); c.crumble(Vector2(121.4, 10.4), 3.0); c.crumble(Vector2(127.4, 7.2), 3.0); c.crumble(Vector2(133, 4.0), 3.0)
				c.block(Vector2(139, -1.6), Vector2(22, 1.6)); c.door(Vector2(142, 0), Vector2(1.4, 16), id); c.checkpoint(Vector2(147, 0)); c.medal(Vector2(103, 9.4)); c.medal(Vector2(130, 12.4), Vector2(115.4, 13.2)); c.dust_line(Vector2(94, 9), Vector2(137, 7), 16, 1.4)
			2:      # through the escapement
				for i in 3: c.gear(Vector2(169 + i * 11.0, -3.6 + i * 0.6), 4.4, -4.0 if i % 2 == 0 else 5.0)
				for i in 2: c.stamper(Vector2(174.5 + i * 11.0, 9.4), 11.6, 1.8, i * 0.9, 2.0)
				c.block(Vector2(199, -1.6), Vector2(16, 1.6)); c.door(Vector2(202, 0), Vector2(1.4, 16), id); c.medal(Vector2(180, 6.6), Vector2(154, 0)); c.dust_line(Vector2(164, 3), Vector2(198, 4), 14)
	c.checkpoint(Vector2(209, 0)); Halo.rings(c, [-20, 3.4, 10, 5, 80, 10.4, 90, 10.4, 154, 4, 210, 5, 240, 7])
	c.land(Vector2(215, 0), 16.0); c.flat(24); c.row(Vector2(224, 3.0), "bPb")
	c.boss(c.at, 40.0, 2, 6, "The Regulator")
	c.medal(c.at + Vector2(8, 9.4)); c.platform(c.at + Vector2(6, 4.6), 4.4); c.platform(c.at + Vector2(30, 4.6), 4.4)
	c.flat(40); c.flat(40)
	c.w.kill_y = -20.0
	c.via(Vector2(16, 0.6), "t0", 1); ways(c, [Vector2(57.5, 4), Vector2(76, 6)]); c.via(Vector2(84, 6.6), "t1", 1); ways(c, [Vector2(115.4, 13.2), Vector2(147, 0)]); c.via(Vector2(150, 0.6), "t2", 1); ways(c, [Vector2(209, 0), Vector2(228, 0)])
	return Halo.finish(c, 14.0)

## Secret. The world has two halves, light and dark, and every jump swaps them: up one, over, and down the other.
static func eclipse() -> WorldSim:
	var c := Course.new()
	c.w.swaps = true
	c.open_start(Vector2(-14, 0))
	c.flat(26)
	c.checkpoint(Vector2(2, 0))
	c.sign_at(Vector2(2, 5.6), "Each jump swaps the light and the dark")
	# up the left side
	for i in 10: c.swap(Vector2([16.0, 22.4, 16.6, 23.0, 29.0, 22.6, 16.4, 22.6, 28.6, 22.0][i], 1.4 + i * 2.7), 4.4, (i + 1) % 2)
	for i in 3: c.hazard_move(Vector2(14.4, 7 + i * 8.0), Vector2(32, 7 + i * 8.0), 3.4 + i * 0.4)
	c.block(Vector2(34, 26.6), Vector2(8, 1.6)); c.checkpoint(Vector2(38, 28.2))
	# over the top: two stones at each step, and only one of them will be there
	for i in 7:
		c.swap(Vector2(46 + i * 7.0, 28.6 + (i % 3) * 1.6), 3.8, (i + 1) % 2); c.swap(Vector2(46 + i * 7.0, 34.6 - (i % 3) * 1.2), 3.8, i % 2)
	for i in 3: c.hazard(Vector2(51.4 + i * 14.0, 32.0))
	c.block(Vector2(96, 28.6), Vector2(8, 1.6)); c.checkpoint(Vector2(100, 30.2))
	# down the far side, where a jump too many takes the floor away
	for i in 7: c.swap(Vector2([107.0, 114.0, 107.6, 101.0, 107.6, 114.4, 108.0][i], 26.4 - i * 4.0), 4.4, i % 2)
	for i in 3: c.hazard_move(Vector2(100, 20.6 - i * 8.0), Vector2(120, 20.6 - i * 8.0), 3.2)
	c.block(Vector2(118, -2.6), Vector2(8, 1.6)); c.checkpoint(Vector2(122, -1.0))
	# and out, with the walls of light swapping too
	for i in 6: c.swap(Vector2(130 + i * 7.4, -0.6 + (i % 2) * 2.0), 4.0, (i + 1) % 2)
	for i in 2: c.hazard_move(Vector2(142 + i * 15.0, 8), Vector2(142 + i * 15.0, 1.6), 2.4)
	c.medal(Vector2(29.0, 17.6), Vector2(24.6, 14.9)); c.medal(Vector2(24, 32.4), Vector2(38, 28.2)); c.medal(Vector2(68.6, 37.2), Vector2(62, 32.2)); c.medal(Vector2(116.6, 13.4), Vector2(100, 30.2)); c.medal(Vector2(152, 5.0), Vector2(139.4, 1.4))
	c.dust_line(Vector2(-10, 0.9), Vector2(10, 0.9), 8)
	for i in 5: c.dust_line(Vector2(17, 4 + i * 5.4), Vector2(26, 5 + i * 5.4), 4)
	Halo.rings(c, [38, 32, 50, 38, 64, 27, 78, 38, 92, 34, 110, 25, 104, 11, 111, 3, 122, 3, 146, 6])
	c.land(Vector2(176, 0), 14.0); c.flat(38); c.checkpoint(Vector2(180, 0))
	c.w.kill_y = -20.0
	ways(c, [Vector2(2, 0), Vector2(31.2, 12.2), Vector2(30.8, 23.0), Vector2(38, 28.2), Vector2(68.9, 28.6), Vector2(100, 30.2), Vector2(122, -1), Vector2(180, 0)])
	return Halo.finish(c, 12.0)
