class_name Brink
extends RefCounted
## World 5, The Event Horizon. See docs/levels.md: every level has its own shape and its own rule.

const LEVELS: Array[String] = ["The Broken Sky", "Echo", "Lances", "The Folding Stair", "Heavy Light", "The Long Memory", "The Devourer", "The First Star"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [broken_sky, echo, lances, folding, heavy, memory, devourer, first_star][i].call()
	w.name = LEVELS[i]
	return w

static func ways(c: Course, list: Array) -> void: Grove.ways(c, list)

## 1. There is no road until he takes it. Some of it lies.
static func broken_sky() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(26)
	c.checkpoint(Vector2(4, 0))
	c.sign_at(Vector2(3, 5.6), "The road is there when you are")
	for q: Array in [[15, 0.4, 4], [23, 1.8, 3.6], [31, 4.2, 3.6], [38, 6.6, 3.6], [31, 9.4, 3.6], [39, 12.0, 3.6], [48, 12.6, 4]]: c.near(Vector2(q[0], q[1]), q[2], 7.0)
	for q: Array in [[39.4, 1.6, 3], [47, 2.4, 3], [55, 1.4, 3]]: c.near(Vector2(q[0], q[1]), q[2], 7.4)      # the easy-looking way goes nowhere
	c.hazard(Vector2(51.6, 6.4)); c.hazard(Vector2(59.6, 3.4)); c.hazard_move(Vector2(35.6, 13.6), Vector2(35.6, 8.4), 2.4)
	c.medal(Vector2(57, 5.4), Vector2(40, 6.6)); c.near(Vector2(61.6, 4.0), 3.0, 5.0); c.cap(Vector2(63.4, 5.4), 36.0, 2.0)
	c.block(Vector2(56, 11.4), Vector2(8, 1.6)); c.checkpoint(Vector2(60, 13))
	# a stair that turns back on itself in the empty air, and beams to hurry him
	for q: Array in [[68, 13.4, 3.4], [75.6, 15.4, 3.2], [83, 17.6, 3.2], [76, 20.4, 3.2], [68.4, 22.8, 3.2], [61, 25.4, 3.2], [68.8, 28.0, 3.2], [77, 29.4, 3.2]]: c.near(Vector2(q[0], q[1]), q[2], 6.4)
	c.lance(Vector2(73, 18.4), 6.6, 5.0, 1); c.hazard_move(Vector2(88.6, 24), Vector2(88.6, 17), 2.2); c.medal(Vector2(91.4, 20.4)); c.near(Vector2(89.8, 16.6), 3.2, 5.6); c.medal(Vector2(56.4, 29.8))
	c.block(Vector2(86, 29.4), Vector2(8, 1.6)); c.checkpoint(Vector2(90, 31))
	# long blind leaps, with a trail of small stars for a map; then a fork where the trail lies
	for i in 6: c.near(Vector2(98 + i * 9.0, 31.6 - absf(i - 2.0) * 1.8), 3.0, 5.8)
	for i in 5: c.hazard_move(Vector2(103.6 + i * 9.0, 39), Vector2(103.6 + i * 9.0, 32.4), 1.9 + i * 0.15)
	c.dust_line(Vector2(97, 33), Vector2(146, 29.6), 24, 1.4)
	c.medal(Vector2(127, 24.0)); c.near(Vector2(125.4, 21.6), 3.4, 6.0); c.cap(Vector2(131.6, 23.0), 34.0, 2.2); c.near(Vector2(130, 21.6), 3.4, 6.0)
	c.block(Vector2(153, 26), Vector2(8, 1.6)); c.checkpoint(Vector2(157, 27.6))
	for q: Array in [[165, 28.6, 2.8], [172, 31.0, 2.8], [165.4, 33.8, 2.8], [172.4, 36.4, 2.8], [181, 36.8, 2.8], [190, 38.0, 2.8]]: c.near(Vector2(q[0], q[1]), q[2], 5.2)
	c.hazard_move(Vector2(169, 30), Vector2(169, 38), 2.3); c.lance(Vector2(186.6, 41), 4.2, -3.6, 2); c.medal(Vector2(174.4, 40.0), Vector2(173.8, 36.4))
	c.dust_line(Vector2(16, 1.4), Vector2(38, 7.6), 8); c.dust_line(Vector2(32, 10.4), Vector2(50, 13.8), 7); c.dust_line(Vector2(69, 14.4), Vector2(84, 18.6), 6); c.dust_line(Vector2(77, 21.6), Vector2(62, 26.6), 6)
	c.land(Vector2(198, 38), 14.0); c.flat(38); c.checkpoint(Vector2(202, 38))
	c.w.kill_y = -16.0
	ways(c, [Vector2(4, 0), Vector2(40, 6.6), Vector2(60, 13), Vector2(84.6, 17.6), Vector2(62.6, 25.4), Vector2(70.4, 28), Vector2(90, 31), Vector2(157, 27.6), Vector2(173.8, 36.4), Vector2(202, 38)])
	Grove.enough(c)
	return Halo.finish(c, 12.0)

## 2. What he did a moment ago comes after him. Every dead end has to be walked out of, past himself.
static func echo() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_little(Vector2(-32.6, 0))
	c.flat(182)
	c.checkpoint(Vector2(-10, 0))
	c.sign_at(Vector2(-12, 5.6), "Your past is following. Don't let it touch you")
	c.w.echo = {delay = 1.35, x0 = 6.0, x1 = 132.0, trail = PackedVector2Array()}
	# hall one: out along the floor for the key, and back over his own head
	c.block(Vector2(8, 5.2), Vector2(1.6, 14)); c.block(Vector2(44, 0), Vector2(1.6, 19)); c.hall(Vector2(8, 0), Vector2(38, 19), "stone")
	c.ceiling(Vector2(16, 6.2), Vector2(20, 1.2)); c.key(Vector2(41, 0), "a"); c.block(Vector2(22, 0), Vector2(2.4, 1.8)); c.block(Vector2(30, 0), Vector2(2.4, 1.8)); c.hazard_move(Vector2(26.9, 5.4), Vector2(26.9, 1.0), 2.2)
	c.steps(Vector2.ZERO, [38.4, 2.8, 3.2, 37.6, 5.4, 3.0]); c.key(Vector2(18, 7.4), "a"); c.steps(Vector2.ZERO, [10.4, 8.6, 4, 16.6, 11.2, 4]); c.platform(Vector2(24, 13.2), 6.0); c.platform(Vector2(33, 15.4), 5.0); c.hazard(Vector2(30.6, 16.0)); c.span(Vector2(39.6, 17.4), 4.4, "a", 2)
	c.block(Vector2(44, 17.4), Vector2(12, 1.6)); c.checkpoint(Vector2(51, 19.0)); c.medal(Vector2(12.4, 14.0), Vector2(18, 7.4)); c.medal(Vector2(27, 17.4))
	# the well: down for three lights and up again, spiralling round where he has just been
	c.block(Vector2(54.4, 0), Vector2(1.6, 17.4)); c.block(Vector2(84, 5.0), Vector2(1.6, 24)); c.hall(Vector2(56, 0), Vector2(28, 26), "stone")
	c.steps(Vector2.ZERO, [58, 16.2, 4, 66, 13.8, 4, 75, 11.4, 4.4, 66.4, 8.8, 4, 58, 6.2, 4, 66, 3.2, 4, 75, 5.6, 4]); c.key(Vector2(60, 6.2), "b"); c.key(Vector2(77, 11.4), "b"); c.key(Vector2(70, 0), "b")
	c.hazard_move(Vector2(63.6, 18), Vector2(63.6, 9), 2.6); c.hazard_move(Vector2(72.8, 4), Vector2(72.8, 12), 2.8); c.medal(Vector2(80.6, 17.0), Vector2(51, 19.0)); c.platform(Vector2(79, 13.8), 3.0)
	c.door(Vector2(84, 0), Vector2(1.6, 5.0), "b", 3); c.checkpoint(Vector2(89, 0))
	# the ring: a lever at each end, three times across, with himself always coming the other way
	c.hall(Vector2(86, 0), Vector2(44, 17), "stone"); c.lever(Vector2(94, 0), "c", 2, 1); c.span(Vector2(100, 4.6), 3.4, "c"); c.span(Vector2(107, 7.0), 3.4, "c"); c.block(Vector2(114, 7.6), Vector2(9, 1.4)); c.key(Vector2(120, 9.0), "d")
	c.stamper(Vector2(105, 14.0), 13.8, 2.6); c.block(Vector2(100, 0), Vector2(1.8, 2.2)); c.block(Vector2(110, 0), Vector2(1.8, 2.2)); c.key(Vector2(90, 9.6), "d"); c.platform(Vector2(88, 9.6), 4.4); c.platform(Vector2(94, 7.0), 3.4); c.hazard_move(Vector2(107.8, 0.9), Vector2(107.8, 4.6), 1.9)
	c.door(Vector2(126, 0), Vector2(1.6, 17), "d", 2); c.medal(Vector2(112, 14.4), Vector2(89, 0)); c.medal(Vector2(118, 3.0), Vector2(89, 0))
	c.dust_line(Vector2(12, 0.9), Vector2(40, 0.9), 12); c.dust_line(Vector2(34, 8.4), Vector2(18, 8.4), 8); c.dust_line(Vector2(88, 0.9), Vector2(124, 0.9), 12); Halo.rings(c, [27, 14.6, 62, 20, 70, 17, 62, 10, 78, 8, 92, 12.4, 118.6, 11.4])
	c.checkpoint(Vector2(134, 0))
	c.via(Vector2(-10, 0.5)); c.via(Vector2(41, 0.6), "a", 1); c.via(Vector2(18, 8.0), "a", 2); c.via(Vector2(51, 19.5)); c.via(Vector2(77, 12.0), "b", 1); c.via(Vector2(60, 6.8), "b", 2); c.via(Vector2(70, 0.6), "b", 3); c.via(Vector2(89, 0.5)); c.via(Vector2(94, 0.6), "c", 1); c.via(Vector2(120, 9.6), "d", 1); c.via(Vector2(90, 10.2), "d", 2); c.via(Vector2(134, 0.5))
	Grove.enough(c)
	return Halo.finish(c, 12.0)

## 3. Turning blades of light over open ground, and a few stones to stand behind.
static func lances() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(100)
	c.checkpoint(Vector2(4, 0))
	c.sign_at(Vector2(3, 5.6), "Light can't pass stone")
	c.lance(Vector2(38, 14), 32.0, 9.0, 2)
	for x: float in [16.0, 27.0, 39.0, 51.0, 62.0]: c.shelter(Vector2(x, 3.0), Vector2(4.6, 1.2))
	c.hazard_move(Vector2(33.4, 0.8), Vector2(33.4, 5), 2.0); c.hazard_move(Vector2(46.8, 5), Vector2(46.8, 0.8), 2.0); c.creature("shellback", Vector2(57, 0)); c.medal(Vector2(41.2, 7.4))
	c.checkpoint(Vector2(76, 0)); c.gap(6, 2); c.flat(8)
	# the tower of light: up its shadow as the shadow goes round
	c.lance(Vector2(110, 20), 26.0, 11.0, 1); c.shelter(Vector2(106.4, 18.4), Vector2(1.4, 3.2)); c.shelter(Vector2(112.2, 18.4), Vector2(1.4, 3.2))
	c.steps(Vector2.ZERO, [97, 4.4, 3.6, 103, 7.0, 3.6, 110, 9.0, 3.6, 117, 11.4, 3.6, 122.6, 14.0, 3.6, 117.4, 16.8, 3.4, 122.6, 19.6, 3.6, 118, 22.4, 3.4, 122.6, 25.2, 3.6]); c.shelter(Vector2(101, 10.4), Vector2(1.0, 2.6)); c.shelter(Vector2(115.6, 14.8), Vector2(1.0, 2.6)); c.shelter(Vector2(116.0, 19.6), Vector2(1.0, 4.0))
	c.medal(Vector2(98.8, 13.0)); c.medal(Vector2(126.4, 17.6)); c.block(Vector2(129, 25.4), Vector2(8, 1.6)); c.checkpoint(Vector2(134, 27))
	# a corridor where they keep time together
	for i in 7: c.lance(Vector2(144 + i * 7.0, 38.4), 14.0, 0.0, 1, -PI / 2.0, 2.4, 1.2, (i % 3) * 0.8)
	for i in 7: c.crumble(Vector2(140.6 + i * 7.0, 27.4 + (i % 2) * 1.2), 3.4)
	c.medal(Vector2(181.4, 32.0), Vector2(163, 28.6)); c.block(Vector2(190, 26), Vector2(8, 1.6)); c.checkpoint(Vector2(194, 27.6))
	# three wheels of four blades, turning against each other
	for i in 3:
		c.lance(Vector2(208 + i * 15.0, 32), 7.4, 6.4 if i % 2 == 0 else -5.6, 4 if i == 1 else 3, i * 0.4)
		c.platform(Vector2(200.6 + i * 15.0, 28.0), 3.4); c.platform(Vector2(206.4 + i * 15.0, 24.2), 3.4); c.shelter(Vector2(206.6 + i * 15.0, 27.4), Vector2(3.0, 0.9))
	c.platform(Vector2(245.4, 28.0), 3.4); c.medal(Vector2(246.6, 31.8))
	c.dust_line(Vector2(14, 1), Vector2(70, 1), 20); c.dust_line(Vector2(98, 6), Vector2(120, 13), 9); c.dust_line(Vector2(141, 30), Vector2(186, 30), 18); c.dust_line(Vector2(202, 26), Vector2(246, 26), 14)
	c.land(Vector2(253, 28), 14.0); c.flat(38); c.checkpoint(Vector2(257, 28))
	c.w.kill_y = -14.0
	ways(c, [Vector2(4, 0), Vector2(76, 0), Vector2(118.8, 11.4), Vector2(134, 27), Vector2(163, 28.6), Vector2(194, 27.6), Vector2(217.3, 28), Vector2(232.3, 28), Vector2(247, 28), Vector2(257, 28)])
	Grove.enough(c)
	return Halo.finish(c, 12.0)

## 4. A room whose floor is its own ceiling, and whose left wall is its right. Five stars unfold it.
static func folding() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_steps(Vector2(-32.6, 0))
	c.flat(32)
	c.checkpoint(Vector2(-10, 0))
	c.sign_at(Vector2(-12, 5.6), "Fall long enough and you are back where you began")
	c.wormhole(Vector2(-4, 0), Vector2(28, 12.0))
	c.w.wrap = {rect = Rect2(20, 0, 44, 26), id = "fold", need = 5}
	c.hall(Vector2(14, -8), Vector2(56, 30), "void", -6.0)
	c.checkpoint(Vector2(28, 11.4)); c.block(Vector2(25, 9.8), Vector2(7, 1.6))
	c.steps(Vector2.ZERO, [36, 13.6, 4, 43, 16.2, 4, 50, 11.0, 4, 57, 14.0, 4, 36, 3.0, 4, 44, 2.6, 4, 52, 5.4, 4, 59.4, 8.2, 3.6, 38, 21.4, 4, 47, 22.6, 4])
	c.block(Vector2(33.4, 5.6), Vector2(1.4, 5.4)); c.block(Vector2(55, 17.4), Vector2(1.4, 8.6)); c.block(Vector2(41.4, 6.6), Vector2(8, 1.4))
	c.key(Vector2(45, 16.2), "fold"); c.key(Vector2(45.4, 8.0), "fold"); c.key(Vector2(59, 21.0), "fold"); c.key(Vector2(26, 4.0), "fold"); c.key(Vector2(49, 22.6), "fold")
	c.platform(Vector2(57, 21.0), 4.0); c.platform(Vector2(24, 4.0), 4.0)
	c.hazard_move(Vector2(41, 24), Vector2(41, 14.6), 2.6); c.hazard_move(Vector2(54, 1.4), Vector2(54, 9.4), 2.4); c.lance(Vector2(45.4, 12.4), 3.6, 4.4, 2); c.hazard(Vector2(30.4, 17.6)); c.hazard(Vector2(61.4, 12.0), 0.7); c.hazard_move(Vector2(22.6, 9), Vector2(22.6, 17), 2.8)
	c.medal(Vector2(62.0, 18.0)); c.medal(Vector2(22.6, 22.6)); c.medal(Vector2(40.6, 9.6)); c.medal(Vector2(53.4, 14.6)); c.medal(Vector2(30.0, 1.6)); c.platform(Vector2(28.4, -0.8 + 1.0), 3.4)
	for q: Vector2 in [Vector2(38, 17), Vector2(45, 20), Vector2(52, 14), Vector2(59, 11), Vector2(38, 8), Vector2(46, 5), Vector2(29, 21), Vector2(26, 7.4), Vector2(53, 9), Vector2(59, 4), Vector2(49, 25)]: Halo.rings(c, [q.x, q.y])
	c.dust_line(Vector2(-30, 0.9), Vector2(-8, 0.9), 10)
	c.span(Vector2(65, 14.4), 4.0, "fold", 5); c.span(Vector2(72, 15.6), 4.0, "fold", 5)
	c.land(Vector2(79, 16), 16.0); c.flat(38); c.checkpoint(Vector2(83, 16))
	c.w.kill_y = -14.0
	c.via(Vector2(28, 11.9)); c.via(Vector2(45, 16.8), "fold", 1); c.via(Vector2(45.4, 8.6), "fold", 2); c.via(Vector2(49, 23.2), "fold", 3); c.via(Vector2(59, 21.6), "fold", 4); c.via(Vector2(26, 4.6), "fold", 5); c.via(Vector2(59, 14.5)); c.via(Vector2(83, 16.5))
	Grove.enough(c)
	return Halo.finish(c, 12.0)

## 5. The dark star breathes, and everything weighs what it says. Jump on the breath in.
static func heavy() -> WorldSim:
	var c := Course.new()
	c.w.swell = {secs = 6.0, low = 0.38, high = 1.75}
	c.open_start(Vector2(-14, 0))
	c.flat(36)
	c.checkpoint(Vector2(8, 0))
	c.sign_at(Vector2(8, 5.6), "Your weight comes and goes. So must you")
	# steps no one could climb at full weight
	c.block(Vector2(24, 0), Vector2(8, 5.6)); c.block(Vector2(32, 0), Vector2(9, 11.2)); c.checkpoint(Vector2(37, 11.2)); c.hazard_move(Vector2(31, 16), Vector2(31, 8.4), 3.0)
	# leaps that are only possible when he is light; pillars that sink under him when he is heavy
	c.platform(Vector2(79.5, 14.2), 5.4)
	c.platform(Vector2(49.6, 12.0), 4.8)
	c.scales(Vector2(67, 12.6), Vector2(67, 40.0), 3.6, 5.4); c.platform(Vector2(92.4, 15.6), 8.0)
	for i in 3: c.hazard_move(Vector2(59.6 + i * 15.0, 26), Vector2(59.6 + i * 15.0, 20.6 + i), 3.7)
	c.medal(Vector2(67, 18.0), Vector2(52, 12.0)); c.dust_line(Vector2(43, 14), Vector2(100, 20), 22, 1.2)
	c.block(Vector2(110, 15.4), Vector2(9, 1.6)); c.checkpoint(Vector2(114, 17))
	# a shaft that he falls down slowly, or very fast
	c.block(Vector2(119, -30), Vector2(3, 50))
	c.steps(Vector2.ZERO, [112, 20.6, 3.0]); c.block(Vector2(142, -20), Vector2(3, 58)); c.hall(Vector2(118, -30), Vector2(28, 58), "void", -6.0)
	for i in 5: c.platform(Vector2(122 + (i % 2) * 12.0, 14.0 - i * 8.4), 8.0)
	for i in 5:
		for j in 4: c.hazard(Vector2(131.6 - (i % 2) * 8.6 + j * 2.6, 13.4 - i * 8.4), 0.6)
	c.medal(Vector2(139.6, 2.0)); c.medal(Vector2(124, -14.4)); c.checkpoint(Vector2(125, -19.6)); c.dust_line(Vector2(132, 12), Vector2(132, -26), 14)
	# out at the bottom: stampers whose weight changes too, then one long climb on borrowed breath
	c.block(Vector2(119, -31.6), Vector2(42, 1.6)); c.stamper(Vector2(146.6, -20.4), 9.4, 2.4); c.stamper(Vector2(153, -20.4), 9.4, 2.4, 1.2); c.checkpoint(Vector2(159, -30))
	for i: int in [0, 1, 3, 4]: c.crumble(Vector2(164 + (i % 2) * 8.0, -27.0 + i * 5.0), 5.0)
	c.platform(Vector2(164, -17.0), 5.0)
	for i in 3: c.hazard_move(Vector2(162, -20 + i * 9.0), Vector2(178, -20 + i * 9.0), 3.0 + i * 0.2)
	c.medal(Vector2(177.4, -9.0)); c.medal(Vector2(161.4, 2.4)); c.dust_line(Vector2(166, -24), Vector2(174, 0), 14)
	c.land(Vector2(182, 0), 16.0); c.flat(38); c.checkpoint(Vector2(186, 0))
	c.w.kill_y = -46.0
	ways(c, [Vector2(8, 0), Vector2(37, 11.2), Vector2(52, 12.0), Vector2(82, 14.2), Vector2(96.4, 15.6), Vector2(114, 17), Vector2(126, 14), Vector2(125, -19.6), Vector2(159, -30), Vector2(166.5, -17), Vector2(174.5, -12), Vector2(166.5, -7), Vector2(186, 0)])
	Grove.enough(c)
	return Halo.finish(c, 12.0)

## 6. Every world he has crossed, remembered wrong: one trial from each, with another's rule laid over it.
static func memory() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(26)
	c.checkpoint(Vector2(4, 0))
	c.sign_at(Vector2(3, 5.6), "You have been here before")
	# the Halo: rings over nothing, with the brink's own ground beneath
	c.anchor(Vector2(20, 5)); c.anchor(Vector2(37, 8)); c.anchor(Vector2(54, 6)); c.lance(Vector2(37, 8), 7.0, 5.0, 1); c.hazard_move(Vector2(45.6, 4), Vector2(45.6, 13), 2.4); c.near(Vector2(43.6, 0.6), 3.4, 6.0); c.medal(Vector2(45.4, 3.4), Vector2(4, 0))
	Halo.arc(c, Vector2(20, 5), 3.4, 0, 324, 10); Halo.arc(c, Vector2(54, 6), 3.4, 0, 324, 10)
	c.block(Vector2(63, 3.4), Vector2(9, 1.6)); c.checkpoint(Vector2(67, 5)); c.row(Vector2(68, 8.2), "bPb")
	# the Comet: ropes in a wind that blows in turns
	c.rope(Vector2(80, 15), 7.0); c.rope(Vector2(96, 17), 7.0); c.geyser(Vector2(85, 0), Vector2(6, 22), Vector2(0, 14), 3.0, 1.6); c.hazard_move(Vector2(88, 20), Vector2(88, 14), 2.0); c.medal(Vector2(88, 23.6), Vector2(67, 5))
	c.block(Vector2(105, 7.4), Vector2(9, 1.6)); c.checkpoint(Vector2(109, 9)); c.dust_line(Vector2(73, 9), Vector2(104, 11), 14, -0.6)
	# the Clock: a wheel, turned upside down half-way
	for i in 4: c.seat(Vector2(125, 13), 7.0, 9.0, i / 4.0, 3.2)
	c.lever(Vector2(135.6, 19.0), "tick"); c.platform(Vector2(134, 19.0), 4.0); c.flip_when(Vector2(133, 14), Vector2(38, 26), "tick", 1); c.ceiling(Vector2(132, 34), Vector2(16, 1.6)); c.ceiling(Vector2(152, 33), Vector2(14, 1.6))
	c.hazard(Vector2(144, 33.4)); c.hazard_move(Vector2(150, 33), Vector2(150, 26), 2.0); c.hazard(Vector2(157, 32.4)); c.lever(Vector2(163, 31.6), "tick"); c.medal(Vector2(140, 27.6), Vector2(135.6, 19.0)); c.dust_line(Vector2(134, 32), Vector2(162, 31), 12)
	c.block(Vector2(160, 14.4), Vector2(11, 1.6)); c.checkpoint(Vector2(166, 16))
	# the Grove: caps in the dark of a closing eye
	c.w.eye = {pos = Vector2(196, 40), secs = 4.8, shut = 3.2, x0 = 173.0, x1 = 216.0, r = 3.4}
	for i in 4:
		c.platform(Vector2(175 + i * 10.6, 17.4 + (i % 2) * 2.0), 4.0)
		if i % 2 == 1: c.shade(Vector2(175 + i * 10.6, 17.4 + (i % 2) * 2.0), Vector2(4.0, 3.0))
	for i in 3: c.hazard_move(Vector2(182 + i * 10.6, 27), Vector2(182 + i * 10.6, 20.4), 2.2)
	c.medal(Vector2(198.2, 24.4)); c.block(Vector2(217, 17.4), Vector2(9, 1.6)); c.checkpoint(Vector2(221, 19))
	# and the Brink: his own echo, on ground that isn't there
	c.w.echo = {delay = 1.3, x0 = 224.0, x1 = 268.0, trail = PackedVector2Array()}
	for q: Array in [[229, 20.4, 3.4], [237, 22.8, 3.4], [245, 25.2, 3.4], [237.6, 28.0, 3.4], [230, 30.6, 3.4], [238, 33.2, 3.4], [247, 34.2, 3.4], [256, 33.0, 3.4], [265, 34.0, 3.4]]: c.near(Vector2(q[0], q[1]), q[2], 6.4)
	c.medal(Vector2(228.0, 33.0), Vector2(231.6, 30.6)); c.hazard_move(Vector2(252.6, 40), Vector2(252.6, 34.4), 2.0); c.hazard_move(Vector2(241.6, 24), Vector2(241.6, 31), 2.4); c.dust_line(Vector2(230, 22), Vector2(246, 27), 7); c.dust_line(Vector2(231, 32), Vector2(266, 36), 13)
	c.land(Vector2(273, 34), 14.0); c.flat(38); c.checkpoint(Vector2(277, 34))
	c.w.kill_y = -16.0; c.w.kill_top = 60.0
	ways(c, [Vector2(4, 0), Vector2(67, 5), Vector2(109, 9)]); c.via(Vector2(135.6, 19.6), "tick", 1); ways(c, [Vector2(166, 16), Vector2(187.6, 19.4), Vector2(221, 19), Vector2(238.6, 22.8), Vector2(231.6, 30.6), Vector2(277, 34)])
	Grove.enough(c)
	return Halo.finish(c, 12.0)

## 7. It is eating the road behind him, and there is no road in front. Then he turns round.
static func devourer() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(44)
	c.checkpoint(Vector2(8, 0)); c.row(Vector2(14, 3.0), "bPb")
	c.sign_at(Vector2(8, 5.8), "Don't look back")
	var x := 32.0
	for i in 5: c.near(Vector2(x + i * 8.4, [1.0, 2.6, 4.4, 3.0, 1.4][i]), 3.8, 9.0)
	c.hazard_move(Vector2(x + 14.6, 12), Vector2(x + 14.6, 6), 1.9); c.hazard_move(Vector2(x + 31.4, 10), Vector2(x + 31.4, 4), 1.9); c.medal(Vector2(x + 19, 8.0), Vector2(8, 0))
	c.block(Vector2(76, 0), Vector2(14, 1.6)); c.checkpoint(Vector2(80, 1.6)); c.block(Vector2(86, 1.6), Vector2(2.4, 2.6))
	c.rope(Vector2(98, 11.4), 6.8)
	c.block(Vector2(106, 1.0), Vector2(8, 1.6)); c.stamper(Vector2(110, 11.4), 8.0, 1.9); c.cap(Vector2(119.6, 1.6), 31.0, 2.8); c.cap(Vector2(130, 4.6), 31.0, 2.8); c.hazard_move(Vector2(125, 6), Vector2(125, 14), 2.0); c.medal(Vector2(130, 16.4))
	c.block(Vector2(138, 8.0), Vector2(12, 1.6)); c.checkpoint(Vector2(142, 9.6))
	for i in 3: c.lance(Vector2(156 + i * 8.6, 20.6), 13.0, 0.0, 1, -PI / 2.0, 2.0, 0.9, i * 0.65)
	for i in 5: c.crumble(Vector2(152.4 + i * 8.0, 9.8 + (i % 2) * 1.6), 3.8)
	c.medal(Vector2(170.2, 13.8)); c.anchor(Vector2(200, 15)); c.near(Vector2(206, 10), 4.0, 8.0)
	c.block(Vector2(214, 8.4), Vector2(16, 1.6)); c.checkpoint(Vector2(219, 10)); c.row(Vector2(222, 13), "bPb")
	c.dust_line(Vector2(34, 3), Vector2(70, 4), 14, 0.7); c.dust_line(Vector2(90, 6), Vector2(105, 5), 7, -0.4); c.dust_line(Vector2(116, 6), Vector2(134, 13), 8, 0.6); c.dust_line(Vector2(153, 12), Vector2(188, 13), 14)
	c.w.chase = {x = -34.0, from = 18.0, speed = 8.0, to = 206.0, lead = 60.0}
	c.land(Vector2(232, 10), 18.0); c.flat(16)
	c.boss(c.at, 44.0, 4, 7, "The Devourer")
	c.medal(c.at + Vector2(8, 10.4)); c.platform(c.at + Vector2(6, 5.0), 4.4); c.platform(c.at + Vector2(33.6, 5.0), 4.4); c.medal(c.at + Vector2(35.8, 10.4))
	c.flat(44); c.flat(46)
	c.w.kill_y = -14.0
	ways(c, [Vector2(8, 0), Vector2(50.7, 4.4), Vector2(80, 1.6), Vector2(142, 9.6), Vector2(219, 10), Vector2(240, 10)])
	Grove.enough(c)
	return Halo.finish(c, 14.0)

## Secret. The first star ever lit, at the top of everything. All he has learnt, and very little to stand on.
static func first_star() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_full(Vector2(-32.6, 0))
	c.flat(56)
	c.checkpoint(Vector2(-6, 0))
	c.sign_at(Vector2(-8, 5.6), "All the way up")
	# one: caps and rings
	c.cap(Vector2(18, 1.4), 34.0, 2.4); c.cap(Vector2(30, 11), 32.0, 2.2, -4.0); c.cap(Vector2(17, 20), 32.0, 2.2, 5.0); c.anchor(Vector2(30, 33)); c.anchor(Vector2(14, 41))
	c.hazard_move(Vector2(24, 8), Vector2(24, 18), 2.2); c.lance(Vector2(30, 33), 7.0, -5.0, 1); c.medal(Vector2(8.6, 30.0))
	c.block(Vector2(24, 46), Vector2(8, 1.6)); c.checkpoint(Vector2(28, 47.6))
	# two: a wheel of broken light, over a turning blade
	for i in 3: c.seat(Vector2(42, 56), 6.4, -7.4, i / 3.0, 3.0)
	c.lance(Vector2(42, 56), 9.0, 11.0, 1); c.near(Vector2(33, 63.4), 3.4, 6.0); c.near(Vector2(25, 65.8), 3.2, 5.6); c.near(Vector2(17, 68.4), 3.2, 5.6); c.hazard_move(Vector2(22.4, 73), Vector2(22.4, 66), 2.0); c.medal(Vector2(37.6, 52.4), Vector2(28, 47.6))
	c.block(Vector2(6, 70), Vector2(8, 1.6)); c.checkpoint(Vector2(10, 71.6))
	# three: moons that pass each other
	c.wanderer(Vector2(26, 82), 2.4, 5.4, Vector2(9.0, 4.0), 9.0); c.wanderer(Vector2(26, 82), 2.4, 5.4, Vector2(9.0, 4.0), 9.0, 0.5); c.hazard(Vector2(26, 82), 1.2)
	c.medal(Vector2(26, 91.4)); c.block(Vector2(42, 88), Vector2(8, 1.6)); c.checkpoint(Vector2(46, 89.6))
	# four: the breath, the leaves and the beat of the light
	c.geyser(Vector2(52, 82), Vector2(6, 26), Vector2(0, 14.6), 3.0, 1.8); c.platform(Vector2(46, 103.0), 3.2); c.crumble(Vector2(37.6, 105.4), 3.0); c.crumble(Vector2(29, 107.6), 3.0); c.crumble(Vector2(20.6, 109.8), 3.0)
	for i in 3: c.lance(Vector2(24.6 + i * 8.6, 122), 13.0, 0.0, 1, -PI / 2.0, 2.2, 1.0, i * 0.7)
	c.medal(Vector2(56.6, 104.0)); c.block(Vector2(8, 110), Vector2(8, 1.6)); c.checkpoint(Vector2(12, 111.6))
	# five: ropes to the end of the sky
	c.rope(Vector2(24, 121.4), 7.0); c.rope(Vector2(39, 122.6), 7.0); c.hazard_move(Vector2(31.6, 121), Vector2(31.6, 114), 2.0); c.near(Vector2(47, 114.4), 3.4, 6.4); c.near(Vector2(54, 117.0), 3.0, 5.6); c.near(Vector2(47.4, 119.8), 3.0, 5.6); c.near(Vector2(54.4, 122.4), 3.0, 5.6); c.hazard_move(Vector2(51.4, 126), Vector2(51.4, 116), 2.4)
	c.medal(Vector2(43.4, 124.6))
	c.dust_line(Vector2(-30, 0.9), Vector2(10, 0.9), 12); c.dust_line(Vector2(18, 4), Vector2(28, 14), 7); c.dust_line(Vector2(28, 14), Vector2(17, 24), 7); Halo.arc(c, Vector2(30, 33), 3.4, 0, 324, 10); Halo.arc(c, Vector2(14, 41), 3.4, 0, 324, 10); Halo.arc(c, Vector2(42, 56), 6.4, 0, 340, 18); c.dust_line(Vector2(46, 105), Vector2(22, 112), 10); c.dust_line(Vector2(18, 114), Vector2(46, 116), 12, -0.6)
	c.land(Vector2(62, 124), 16.0); c.flat(38); c.checkpoint(Vector2(66, 124))
	c.w.kill_y = -16.0
	ways(c, [Vector2(-6, 0), Vector2(28, 47.6), Vector2(34.7, 63.4), Vector2(26.6, 65.8), Vector2(10, 71.6), Vector2(46, 89.6), Vector2(47.6, 103.0), Vector2(30.4, 107.6), Vector2(12, 111.6), Vector2(48.6, 114.4), Vector2(66, 124)])
	Grove.enough(c)
	return Halo.finish(c, 12.0)
