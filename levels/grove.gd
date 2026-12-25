class_name Grove
extends RefCounted
## World 4, The Dreaming Grove. See docs/levels.md: every level has its own shape and its own rule.

const LEVELS: Array[String] = ["Sporelight", "The Long Vine", "Lanternless", "The Sleeping Giant", "Thornmaze", "Stampede", "The Rootmother", "The Upside Garden"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [sporelight, long_vine, lanternless, giant, thornmaze, stampede, rootmother, upside][i].call()
	w.name = LEVELS[i]
	return w

static func ways(c: Course, list: Array) -> void:
	for v: Vector2 in list: c.via(v + Vector2(0, 0.5))

## Small stars over the resting places, until there are enough for a life.
static func enough(c: Course) -> void:
	var k := 0
	while c.w.dust.size() < 104 and k < 60:
		var q: Vector2 = c.w.checkpoints[k % c.w.checkpoints.size()].pos
		Halo.rings(c, [q.x + [0.0, 3.4, -3.4][(k / c.w.checkpoints.size()) % 3], q.y + 3.0 + (k / c.w.checkpoints.size()) * 0.4])
		k += 1

## 1. A bog of thorns, crossed on the heads of mushrooms. Hold jump to go higher.
static func sporelight() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(26)
	c.checkpoint(Vector2(4, 0))
	c.sign_at(Vector2(3, 5.6), "Bounce. Hold jump to fly higher")
	for i in 5: c.cap(Vector2(20 + i * 11.0, -1.0), 28.0, 3.0)
	for i in 4: c.hazard_move(Vector2(25.5 + i * 11.0, 2.0), Vector2(25.5 + i * 11.0, 10.0), 2.2 + i * 0.2)
	c.dust_line(Vector2(20, 5), Vector2(64, 5), 16)
	c.medal(Vector2(47.4, 14.6), Vector2(4, 0))
	c.block(Vector2(74, 0), Vector2(8, 1.6)); c.checkpoint(Vector2(78, 1.6))
	# a stair of caps, each one flinging him back towards the last
	c.cap(Vector2(88, 2), 32.0, 2.6, 3.0); c.cap(Vector2(97, 10), 32.0, 2.6, -9.0); c.cap(Vector2(88, 18), 32.0, 2.6, 9.0); c.cap(Vector2(98, 26), 33.0, 2.6, -6.0)
	c.hazard_move(Vector2(92.6, 14), Vector2(92.6, 8), 2.0); c.hazard_move(Vector2(92.6, 30), Vector2(92.6, 24), 2.2); c.hazard(Vector2(103, 18))
	c.dust_line(Vector2(88, 5), Vector2(88, 14), 5); c.dust_line(Vector2(97, 13), Vector2(97, 22), 5); c.dust_line(Vector2(88, 21), Vector2(88, 30), 5)
	c.block(Vector2(78, 34), Vector2(7, 1.6)); c.checkpoint(Vector2(81, 35.6)); c.medal(Vector2(103.6, 36.0))
	# under a roof of thorns: now the small bounces matter
	c.block(Vector2(108, 32), Vector2(5, 1.6)); c.checkpoint(Vector2(110.4, 33.6)); c.cap(Vector2(91, 33), 27.0, 2.6); c.cap(Vector2(100, 31), 27.0, 2.6)
	c.block(Vector2(117, 40.6), Vector2(40, 1.6))
	for i in 13: c.hazard(Vector2(118.6 + i * 3.0, 40.0), 0.6)
	for i in 4: c.cap(Vector2(119 + i * 10.0, 31.0 - (i % 2)), 19.0, 3.0)
	for i in 3: c.hazard(Vector2(124 + i * 10.0, 31.4), 0.7)
	c.dust_line(Vector2(118, 35), Vector2(152, 35), 14); c.medal(Vector2(144, 28.0)); c.block(Vector2(139.4, 24.6), Vector2(9, 1.6)); c.cap(Vector2(142.6, 27.6), 30.0, 2.0)
	c.block(Vector2(160, 30), Vector2(8, 1.6)); c.checkpoint(Vector2(164, 31.6)); c.creature("shellback", Vector2(166, 31.6))
	# caps that sink back into the bog: seats on a wheel of roots, and the long leap out
	for i in 3: c.crumble(Vector2(172 + i * 9.0, 32 + i * 2.4), 3.0)
	for i in 3: c.cap(Vector2(178 + i * 9.0, 28 + i * 2.4), 30.0, 2.2)
	c.hazard_move(Vector2(188, 42), Vector2(188, 36), 2.0); c.hazard_move(Vector2(197, 45), Vector2(197, 38), 2.2)
	c.medal(Vector2(183, 45.4)); c.medal(Vector2(205, 32)); c.crumble(Vector2(203, 29.0), 4.0); c.cap(Vector2(209.6, 29.6), 38.0, 2.2)
	c.land(Vector2(208, 40), 14.0); c.flat(38); c.checkpoint(Vector2(212, 40))
	c.w.kill_y = -14.0
	ways(c, [Vector2(4, 0), Vector2(78, 1.6), Vector2(81, 35.6), Vector2(110.4, 33.6), Vector2(164, 31.6), Vector2(212, 40)])
	enough(c)
	return Halo.finish(c, 12.0)

## 2. Two vines grow round one great trunk. Each goes where he can't follow, so he must keep changing over.
static func long_vine() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_little(Vector2(-32.6, 0))
	c.flat(80)
	c.checkpoint(Vector2(-6, 0))
	c.sign_at(Vector2(-8, 5.6), "Step on a leaf and it climbs. Change vines before the thorns")
	c.hall(Vector2(6, -2), Vector2(30, 112), "bark", -7.0)
	var a: Array[Vector2] = [Vector2(12, 0.6), Vector2(12, 12), Vector2(20, 18), Vector2(12, 26), Vector2(4, 34)]
	c.raft(a, 3.6, 3.6, "leaf")
	c.hazard_move(Vector2(8, 8), Vector2(16, 8), 2.8); c.hazard_move(Vector2(22, 14), Vector2(14, 14), 2.4); c.hazard(Vector2(17.6, 22.6)); c.creature("flutter", Vector2(10, 24)); c.hazard(Vector2(4, 36.4)); c.hazard(Vector2(2.4, 35.4))
	c.raft([Vector2(25, 31), Vector2(29, 37), Vector2(34, 42), Vector2(26, 50), Vector2(34, 56)] as Array[Vector2], 4.0, 3.6, "leaf")
	c.checkpoint(Vector2(18, 30.2)); c.block(Vector2(15, 28.6), Vector2(7, 1.6)); c.medal(Vector2(12.2, 32.8))
	c.hazard_move(Vector2(28, 45), Vector2(35, 45), 2.0); c.hazard(Vector2(30.6, 41.0)); c.hazard_move(Vector2(24, 54), Vector2(33, 50), 2.3); c.hazard(Vector2(35.6, 58.4)); c.hazard(Vector2(33.6, 58.8))
	c.raft([Vector2(21.4, 54.2), Vector2(12, 58), Vector2(6, 66), Vector2(16, 72), Vector2(8, 80), Vector2(20, 84)] as Array[Vector2], 4.4, 3.4, "leaf")
	c.block(Vector2(12, 47.4), Vector2(7, 1.6)); c.checkpoint(Vector2(15, 49)); c.platform(Vector2(17.4, 51.6), 3.0); c.medal(Vector2(8.4, 52.0))
	c.hazard_move(Vector2(4, 62), Vector2(12, 62), 2.0); c.hazard(Vector2(11, 70.6)); c.hazard_move(Vector2(16, 76.4), Vector2(7, 76.4), 2.2); c.hazard(Vector2(14, 84.2)); c.creature("flutter", Vector2(18, 78))
	c.medal(Vector2(20.6, 75.4)); c.crumble(Vector2(19, 72.8), 3.2)
	c.block(Vector2(25, 82.4), Vector2(8, 1.6)); c.checkpoint(Vector2(29, 84))
	c.raft([Vector2(30, 87), Vector2(22, 92), Vector2(30, 97), Vector2(18, 100), Vector2(30, 106)] as Array[Vector2], 5.4, 3.2, "leaf")
	for i in 4: c.hazard_move(Vector2(18 + (i % 2) * 14.0, 90.6 + i * 4.0), Vector2(30 - (i % 2) * 10.0, 90.6 + i * 4.0), 2.0 + i * 0.2)
	c.medal(Vector2(18.6, 102.8)); c.medal(Vector2(22.4, 6.0)); c.platform(Vector2(20.8, 2.8), 3.0)
	c.dust_line(Vector2(12, 3), Vector2(12, 12), 6); c.dust_line(Vector2(20, 20), Vector2(6, 34), 9); c.dust_line(Vector2(20, 34), Vector2(34, 44), 8); c.dust_line(Vector2(27, 52), Vector2(33, 57), 5); c.dust_line(Vector2(19, 58), Vector2(7, 67), 8); c.dust_line(Vector2(9, 82), Vector2(20, 87), 6); c.dust_line(Vector2(24, 94), Vector2(29, 99), 5); c.dust_line(Vector2(20, 102), Vector2(29, 108), 6)
	c.land(Vector2(36, 105), 20.0); c.flat(36); c.checkpoint(Vector2(40, 105))
	c.way_back(Vector2(-1.6, 0))
	c.w.kill_y = -20.0
	ways(c, [Vector2(-6, 0), Vector2(20, 18), Vector2(18, 30.2), Vector2(26, 50), Vector2(15, 49), Vector2(12, 58), Vector2(6, 66), Vector2(16, 72), Vector2(20, 84), Vector2(29, 84), Vector2(40, 105)])
	enough(c)
	return Halo.finish(c, 12.0)

## 3. No light but what flies. One road, always onwards: a moth lights each stretch and waits for him; lamps mark the rests.
## Everything he can stand on has a thread of glowing moss along its edge, so a way is never lost, only dangerous.
static func lanternless() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(32)
	c.checkpoint(Vector2(4, 0)); c.lamp(Vector2(4, 3.4), 8.0); c.lamp(Vector2(-8, 3.4), 9.0)
	c.sign_at(Vector2(3, 6.0), "Follow the moth. Stay in its light")
	c.w.dark = true
	c.hall(Vector2(-14, -26), Vector2(262, 60), "bark", -7.0)
	# the first moth: level going, small gaps, nothing to hurt him but the dark
	c.moth([Vector2(14, 2.8), Vector2(30, 3.0), Vector2(47, 4.6), Vector2(62, 6.0)] as Array[Vector2], 6.4, 6.4)
	c.gap(4, 0); c.flat(14); c.gap(4, 1.6); c.flat(13); c.gap(4.4, 1.4); c.flat(22)      # 22..36, 40..53, 57.4..79.4
	c.creature("trundler", Vector2(48, 1.6))
	c.checkpoint(Vector2(64, 3)); c.lamp(Vector2(64, 6.4), 7.0)
	c.dust_line(Vector2(12, 1.0), Vector2(35, 1.0), 10); c.dust_line(Vector2(41, 2.6), Vector2(52, 2.6), 5); c.dust_line(Vector2(58.4, 4.0), Vector2(72, 4.0), 6)
	c.medal(Vector2(38, 5.6), Vector2(4, 0))
	# a low way through the roots: the Little Moon's, or up over the back of them in the dark
	c.burrow(Vector2(70.4, 3), 7.0, 5.4); c.lamp(Vector2(73.9, 3.6), 5.4); c.sign_at(Vector2(67.4, 8.6), "Hold Orbit to become the Little Moon")
	# the second moth goes down by terraces, with thorns between
	c.moth([Vector2(80, 5.4), Vector2(94, 2.0), Vector2(109, -1.6), Vector2(125, -4.8)] as Array[Vector2], 6.6, 6.0)
	c.gap(4.6, -3.6); c.flat(12); c.gap(4.6, -3.4); c.flat(12); c.gap(4.6, -3.4); c.flat(26)      # 84..96 at -0.6, 100.6..112.6 at -4, 117.2..143.2 at -7.4
	c.hazard_move(Vector2(90.4, 4.8), Vector2(90.4, 0.2), 2.6); c.hazard_move(Vector2(106.6, 1.6), Vector2(106.6, -3.2), 2.4)
	c.creature("shellback", Vector2(122, -7.4))
	c.dust_line(Vector2(85, 0.4), Vector2(95, 0.4), 5); c.dust_line(Vector2(101.6, -3.0), Vector2(111.6, -3.0), 5); c.dust_line(Vector2(118, -6.4), Vector2(127, -6.4), 4)
	c.checkpoint(Vector2(129, -7.4)); c.lamp(Vector2(129, -4.0), 7.0)
	c.medal(Vector2(114.9, -9.6), Vector2(129, -7.4)); c.platform(Vector2(113.6, -11.4), 2.8); c.lamp(Vector2(115, -8.4), 4.6)
	# no moth here: a wall of starlight to climb, and lamps a breath apart
	c.starry(Vector2(140, -8.4), Vector2(5, 13.4)); c.lamp(Vector2(138.4, -1.6), 6.2); c.lamp(Vector2(142.6, 8.0), 6.0); c.sign_at(Vector2(134.6, -1.0), "These stars hold him. Run up them")
	c.dust_line(Vector2(139.0, -5.0), Vector2(139.0, 4.0), 7)
	c.medal(Vector2(142.6, 9.4), Vector2(129, -7.4))
	c.steps(Vector2.ZERO, [149, 4.0, 4.4, 157, 5.0, 4.4, 165, 4.0, 4.4]); c.lamp(Vector2(151, 7.0), 5.2); c.lamp(Vector2(163.4, 7.4), 5.2)
	c.hazard_move(Vector2(155.2, 9.0), Vector2(155.2, 4.4), 2.4)
	c.dust_line(Vector2(147, 7.0), Vector2(168, 6.4), 9)
	# the spark that opens the last door is on the way to it
	c.land(Vector2(172, 4), 14.0); c.flat(24); c.checkpoint(Vector2(176, 4)); c.lamp(Vector2(177, 7.4), 8.0); c.lamp(Vector2(189, 7.4), 6.0)
	c.key(Vector2(184, 4), "spark"); c.door(Vector2(192, 4), Vector2(1.2, 9), "spark")
	c.medal(Vector2(174.0, 10.4), Vector2(176, 4)); c.row(Vector2(178.4, 7.2), "?P?")
	# the last moth flies faster than is comfortable
	c.moth([Vector2(196, 6.8), Vector2(208, 8.4), Vector2(220, 6.4), Vector2(232, 10.0), Vector2(244, 13.4)] as Array[Vector2], 8.0, 6.0)
	for i in 6: c.crumble(Vector2(198.4 + i * 7.6, [4.4, 5.6, 4.4, 5.2, 7.2, 9.0][i]), 4.0)
	for i in 3: c.hazard_move(Vector2(211.8 + i * 15.2, [10.6, 10.2, 14.4][i]), Vector2(211.8 + i * 15.2, [5.4, 5.8, 9.4][i]), 2.4)
	c.dust_line(Vector2(199, 6.0), Vector2(243, 11.4), 16)
	c.medal(Vector2(224.4, 10.6))
	c.land(Vector2(245, 10), 14.0); c.flat(42); c.checkpoint(Vector2(250, 10)); c.lamp(Vector2(250, 13.4), 9.0); c.lamp(Vector2(264, 13.4), 11.0); c.lamp(Vector2(282, 13.4), 14.0)
	c.w.kill_y = -26.0
	ways(c, [Vector2(4, 0), Vector2(30, 0), Vector2(47, 1.6), Vector2(64, 3), Vector2(90, -0.6), Vector2(108, -4.0), Vector2(129, -7.4), Vector2(142.6, 5.0), Vector2(159, 5.0), Vector2(176, 4)]); c.via(Vector2(184, 4.6), "spark", 1); ways(c, [Vector2(250, 10)])
	enough(c)
	return Halo.finish(c, 14.0)

## 4. He crosses the body of something enormous. Move while it sleeps; when the eye opens, be still, or be hidden.
static func giant() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(34)
	c.checkpoint(Vector2(6, 0))
	c.sign_at(Vector2(6, 5.6), "When the eye opens, don't move")
	c.w.eye = {pos = Vector2(92, 34), secs = 5.2, shut = 3.2, x0 = 22.0, x1 = 166.0, r = 4.2}
	# up its arm
	c.block(Vector2(24, 0), Vector2(5, 2.6)); c.hill(24, 8); c.flat(8); c.checkpoint(Vector2(46, 8)); c.shade(Vector2(43, 8), Vector2(6, 4))
	c.creature("trundler", Vector2(38, 7.0))
	# the ribs: thorns between, and nowhere to hide on them
	c.gap(38, 3)
	for i in 5: c.block(Vector2(55 + i * 7.4, 6 + i * 1.0), Vector2(3.4, 1.8))
	for i in 4: c.hazard_move(Vector2(60.2 + i * 7.4, 15 + i), Vector2(60.2 + i * 7.4, 8.6 + i), 2.6)
	c.flat(16); c.checkpoint(Vector2(95, 11)); c.shade(Vector2(92, 11), Vector2(6, 4)); c.creature("shellback", Vector2(101, 11))
	# its beard: ropes, that never hang still enough
	c.rope(Vector2(112.4, 21), 7.0); c.shade(Vector2(110, 9), Vector2(5, 9))
	c.gap(16, 1); c.flat(10); c.checkpoint(Vector2(125, 12))
	c.steps(Vector2.ZERO, [133, 13.6, 3.4, 139.4, 16.4, 3.4, 133, 19.2, 3.4, 139.4, 22.0, 3.4]); c.shade(Vector2(139, 16.4), Vector2(4.2, 3)); c.hazard_move(Vector2(131.4, 17.8), Vector2(144, 17.8), 3.0); c.hazard_move(Vector2(144, 23.4), Vector2(131.4, 23.4), 3.4)
	c.block(Vector2(146.4, 22), Vector2(8, 1.6)); c.checkpoint(Vector2(150, 23.6)); c.shade(Vector2(147.4, 23.6), Vector2(5, 4)); c.shade(Vector2(122.6, 12), Vector2(5, 4)); c.timer(Vector2(153, 23.6), "yawn", 4.0)
	c.span(Vector2(157, 24.4), 3.6, "yawn"); c.span(Vector2(163.4, 25.4), 3.6, "yawn")
	c.medal(Vector2(29.6, 8.4)); c.medal(Vector2(73.6, 17.4)); c.medal(Vector2(112.4, 24.0), Vector2(95, 11)); c.medal(Vector2(131.4, 22.2)); c.medal(Vector2(60.8, 2.6)); c.crumble(Vector2(59.0, 1.6), 3.4); c.cap(Vector2(65.6, 1.6), 34.0, 1.8)
	c.dust_line(Vector2(-10, 0.9), Vector2(16, 0.9), 9); c.dust_line(Vector2(30, 4.6), Vector2(44, 9), 7); for_arc(c, 5, Vector2(56.7, 9.4), Vector2(7.4, 1.0)); c.dust_line(Vector2(107, 13), Vector2(119, 14), 7, -0.5); c.dust_line(Vector2(134, 16), Vector2(134, 28), 6)
	c.land(Vector2(170, 25), 16.0); c.flat(40); c.checkpoint(Vector2(175, 25))
	c.w.kill_y = -14.0
	ways(c, [Vector2(6, 0), Vector2(46, 8), Vector2(95, 11), Vector2(125, 12), Vector2(141, 16.4), Vector2(141, 22.0), Vector2(150, 23.6)]); c.via(Vector2(153, 24.2), "yawn", 1); ways(c, [Vector2(175, 25)])
	enough(c)
	return Halo.finish(c, 14.0)

static func for_arc(c: Course, n: int, o: Vector2, step: Vector2) -> void:
	for i in n: Halo.rings(c, [o.x + step.x * i, o.y + step.y * i + 1.4])

## 5. Nine closed rooms, joined only by flowers. Find the three seeds, and the way back.
static func thornmaze() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_steps(Vector2(-32.6, 0))
	c.flat(42)
	c.checkpoint(Vector2(-8, 0))
	c.sign_at(Vector2(-10, 5.6), "Every flower leads somewhere. Bring back three seeds")
	const W := 26.0
	const H := 15.0
	var o := func(k: int) -> Vector2: return Vector2(20 + (k % 3) * 30.0, 30 + (k / 3) * 20.0)
	for k in 9:
		var r: Vector2 = o.call(k)
		c.block(r + Vector2(-1.6, -1.6), Vector2(W + 3.2, 1.6)); c.block(r + Vector2(-1.6, H), Vector2(W + 3.2, 1.6)); c.block(r + Vector2(-1.6, 0), Vector2(1.6, H)); c.block(r + Vector2(W, 0), Vector2(1.6, H))
		c.hall(r - Vector2(1.6, 1.6), Vector2(W + 3.2, H + 3.2 - 12.0), "bark", -5.0); c.room(r, Vector2(W, H)); c.checkpoint(r + Vector2(4, 0))
	var go := func(a: int, at: Vector2, b: int, to: Vector2) -> void: c.wormhole((o.call(a) as Vector2) + at, (o.call(b) as Vector2) + to + Vector2(0, 0.6))
	c.wormhole(Vector2(4, 0), (o.call(4) as Vector2) + Vector2(4, 0.6))
	# 4, the middle: four flowers, one of them high up
	var r: Vector2 = o.call(4)
	c.steps(r, [9, 2.8, 4, 15, 5.6, 4, 9, 8.4, 4]); c.hazard_move(r + Vector2(14, 4), r + Vector2(14, 12), 2.6)
	go.call(4, Vector2(23, 0), 5, Vector2(4, 0)); go.call(4, Vector2(17, 5.6), 1, Vector2(4, 0)); go.call(4, Vector2(10.4, 8.4), 7, Vector2(4, 0)); go.call(4, Vector2(23, 8.6), 0, Vector2(4, 0)); c.platform(r + Vector2(21, 8.6), 4.0)
	# 5: caps under thorns, on to 8 or 2
	r = o.call(5); c.cap(r + Vector2(9, 1.4), 24.0, 2.2); c.cap(r + Vector2(17, 1.4), 24.0, 2.2); c.platform(r + Vector2(20.6, 7.6), 4.4); c.hazard(r + Vector2(13, 3)); c.hazard_move(r + Vector2(18.4, 11), r + Vector2(18.4, 5), 2.0)
	go.call(5, Vector2(23, 7.6), 8, Vector2(4, 0)); go.call(5, Vector2(23, 0), 4, Vector2(12, 0))
	# 8: the first seed, under a turning beam
	r = o.call(8); c.lance(r + Vector2(14, 7), 6.0, 4.4, 2); c.steps(r, [7, 2.8, 3.4, 18.6, 2.8, 3.4, 12.4, 11.0, 3.4, 6.4, 8.4, 3.0, 5.4, 5.6, 3.0]); c.key(r + Vector2(14, 11.0), "seed"); go.call(8, Vector2(23, 0), 4, Vector2(12, 0))
	# 1: gravity's joke, on to 2
	r = o.call(1); c.flip_when(r, Vector2(W, H), "up1", 1); c.lever(r + Vector2(9, 0), "up1"); c.lever(r + Vector2(21, H - 1.2), "up1"); c.block(r + Vector2(12, 0), Vector2(2, 9.4)); c.hazard(r + Vector2(17, H - 0.6)); c.hazard(r + Vector2(11, H - 0.6))
	go.call(1, Vector2(23, 0), 2, Vector2(4, 0)); go.call(1, Vector2(1.6, 0), 4, Vector2(12, 0))
	# 2: the second seed, on falling leaves over a floor of thorns
	r = o.call(2)
	for i in 14: c.hazard(r + Vector2(7.4 + i * 1.1, 0.4), 0.5)
	c.crumble(r + Vector2(7, 2.4), 2.6); c.crumble(r + Vector2(12, 4.6), 2.6); c.crumble(r + Vector2(17, 6.8), 2.6); c.platform(r + Vector2(21.4, 9.0), 4.0); c.key(r + Vector2(23.4, 9.0), "seed"); c.hazard_move(r + Vector2(15.6, 12), r + Vector2(15.6, 6), 1.9); go.call(2, Vector2(24.2, 0), 4, Vector2(12, 0))
	# 7: a false room and a true one
	r = o.call(7); for i in 3: c.stamper(r + Vector2(9 + i * 5.0, 9.0), 7.4, 2.2, i * 0.55)
	go.call(7, Vector2(23, 0), 6, Vector2(4, 0)); go.call(7, Vector2(1.6, 0), 4, Vector2(12, 0))
	# 6: the third seed, for whoever can climb the walls
	r = o.call(6); c.block(r + Vector2(9, 2.6), Vector2(1.6, 9.0)); c.block(r + Vector2(14.4, 0), Vector2(1.6, 11.6)); c.hazard(r + Vector2(10.9, 8), 0.5); c.key(r + Vector2(19, 0), "seed"); c.hazard_move(r + Vector2(17, 4), r + Vector2(25, 4), 2.4); go.call(6, Vector2(24, 0), 3, Vector2(4, 0))
	# 3: a bell for the lost
	r = o.call(3); c.seat(r + Vector2(12, 6), 4.0, 6.0, 0.0, 3.0); c.seat(r + Vector2(12, 6), 4.0, 6.0, 0.5, 3.0); c.platform(r + Vector2(18.4, 9.0), 6.0); go.call(3, Vector2(22.6, 9.0), 4, Vector2(12, 0)); c.hazard(r + Vector2(12, 6), 0.7)
	# 0: out, if he has what the door wants
	r = o.call(0); c.door(r + Vector2(12, 0), Vector2(1.6, H), "seed", 3); c.wormhole(r + Vector2(20, 0), Vector2(124, 31.6)); go.call(0, Vector2(8.4, 0), 4, Vector2(12, 0))
	c.medal((o.call(4) as Vector2) + Vector2(3.6, 11.6)); c.platform((o.call(4) as Vector2) + Vector2(4.4, 9.0), 3.0); c.medal((o.call(5) as Vector2) + Vector2(9, 9.6)); c.medal((o.call(1) as Vector2) + Vector2(18, 3.0)); c.medal((o.call(7) as Vector2) + Vector2(24.0, 7.8), (o.call(7) as Vector2) + Vector2(4, 0)); c.platform((o.call(7) as Vector2) + Vector2(22.4, 3.4), 3.4); c.medal((o.call(3) as Vector2) + Vector2(4, 9.6))
	for k in 9: Halo.rings(c, [(o.call(k) as Vector2).x + 16.0, (o.call(k) as Vector2).y + 5.6])
	c.dust_line(Vector2(-30, 0.9), Vector2(-2, 0.9), 12)
	c.land(Vector2(118, 31), 14.0); c.flat(42); c.checkpoint(Vector2(124, 31))
	c.w.kill_y = -20.0
	c.via((o.call(4) as Vector2) + Vector2(4, 0.5)); c.via((o.call(5) as Vector2) + Vector2(4, 0.5)); c.via((o.call(8) as Vector2) + Vector2(14, 11.6), "seed", 1); c.via((o.call(4) as Vector2) + Vector2(12, 0.5)); c.via((o.call(1) as Vector2) + Vector2(4, 0.5)); c.via((o.call(2) as Vector2) + Vector2(23.4, 9.6), "seed", 2)
	c.via((o.call(4) as Vector2) + Vector2(12, 0.5)); c.via((o.call(7) as Vector2) + Vector2(4, 0.5)); c.via((o.call(6) as Vector2) + Vector2(19, 0.6), "seed", 3); c.via((o.call(3) as Vector2) + Vector2(4, 0.5)); c.via((o.call(4) as Vector2) + Vector2(12, 0.5)); c.via((o.call(0) as Vector2) + Vector2(4, 0.5)); c.via(Vector2(124, 31.5))
	enough(c)
	return Halo.finish(c, 14.0)

## 6. The whole herd is behind him and the leader is in front. Nobody sets the pace but them.
static func stampede() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(40)
	c.checkpoint(Vector2(4, 0)); c.creature("ride", Vector2(9, 0), 1.0)
	c.sign_at(Vector2(6, 5.6), "Hold run to charge. Go through whatever is in the way")
	var x := c.at.x
	for part in 5:
		var y := c.at.y
		var from: Vector2 = c.w.checkpoints[-1].pos      # there is no going back
		match part:
			0:      # walls of brick, and logs to leap
				c.flat(70)
				for i in 3:
					for j in 3: c.row(Vector2(x + 12 + i * 20.0, y + j * 1.2), "b")
				for i in 3: c.block(Vector2(x + 21 + i * 20.0, y), Vector2(2.4, 2.2))
				c.creature("trundler", Vector2(x + 28, y)); c.creature("trundler", Vector2(x + 48, y)); c.medal(Vector2(x + 43, y + 6.8), from)
			1:      # broken ground
				for i in 5: c.gap(8.0 + (i % 2) * 2.0, [2.0, -3.0, 2.0, 2.0, -3.0][i]); c.flat(9.0)
				for i in 4: c.hazard_move(Vector2(x + 22.4 + i * 18.0, y + 10), Vector2(x + 22.4 + i * 18.0, y + 3.0), 2.0)
				c.medal(Vector2(x + 31.4, y + 8.4), from)
			2:      # over the ridge and under the roots
				c.hill(22, 9); c.flat(8); c.hill(22, -9); c.flat(30)
				c.ceiling(Vector2(x + 58, y + 3.4), Vector2(18, 3)); c.hazard(Vector2(x + 26, y + 10.0)); c.row(Vector2(x + 64, y), "b"); c.row(Vector2(x + 64, y + 1.2), "b"); c.medal(Vector2(x + 67, y + 8.0), from)
			3:      # logs over a river of thorns, that roll away under the hooves
				for i in 6: c.crumble(Vector2(x + 4 + i * 11.0, y + [0.6, 1.8, 3.0, 1.8, 3.0, 4.2][i]), 6.4)
				for i in 2: c.hazard_move(Vector2(x + 23.4 + i * 22.0, y + 10.6), Vector2(x + 23.4 + i * 22.0, y + 6.2), 2.2)
				c.gap(70, 4); c.medal(Vector2(x + 39.6, y + 5.4), from)
			4:      # everything at once
				c.flat(24); c.gap(9, 2); c.flat(20); c.gap(10, -2); c.flat(26)
				for j in 4: c.row(Vector2(x + 14, y + j * 1.2), "b")
				for j in 4: c.row(Vector2(x + 46, y + 2 + j * 1.2), "b")
				c.stamper(Vector2(x + 40, y + 11), 7.4, 2.0); c.hazard_move(Vector2(x + 28.4, y + 9), Vector2(x + 28.4, y + 3), 1.8); c.block(Vector2(x + 72, y), Vector2(2.6, 2.4)); c.medal(Vector2(x + 58, y + 7.0), from)
		c.dust_line(Vector2(x + 6, y + 3.6), Vector2(x + 60, y + 4.6), 18, 0.6)
		c.flat(22)
		c.checkpoint(c.at + Vector2(-16, 0)); c.creature("ride", c.at + Vector2(-11, 0), 1.0)
		x = c.at.x
	c.flat(30)
	c.w.chase = {x = -36.0, from = 24.0, speed = 11.4, to = c.at.x - 34.0, lead = 52.0}
	c.w.kill_y = -16.0
	c.bend(60, 160, 40); c.bend(220, 330, -50)
	for q in c.w.checkpoints: c.via(q.pos + Vector2(0, 0.5))
	enough(c)
	return Halo.finish(c, 12.0)

## 7. Three hollows round one great tree, each kept by a different dream. Then the root of it all.
static func rootmother() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_full(Vector2(-32.6, 0))
	c.flat(96)
	c.checkpoint(Vector2(-10, 0)); c.row(Vector2(-4, 3.0), "bPb")
	c.sign_at(Vector2(-12, 5.8), "Wake the three hollows")
	c.hall(Vector2(0, -2), Vector2(56, 40), "bark", -8.0)
	c.checkpoint(Vector2(26, 0)); c.cap(Vector2(20, 1.4), 34.0, 2.6); c.cap(Vector2(34, 1.4), 34.0, 2.6)
	# left hollow: falling leaves and a swinging root
	c.block(Vector2(6, 11), Vector2(9, 1.6)); c.checkpoint(Vector2(12, 12.6)); c.steps(Vector2.ZERO, [3, 15.4, 3.0]); c.crumble(Vector2(8.6, 18.0), 2.8); c.crumble(Vector2(2.8, 20.6), 2.8); c.crumble(Vector2(8.6, 23.2), 2.8); c.hazard_move(Vector2(1.6, 18.4), Vector2(12.6, 18.4), 2.2); c.platform(Vector2(2, 26.0), 4.4); c.key(Vector2(3.6, 26.0), "dream"); c.medal(Vector2(10.4, 29.4))
	# right hollow: a wheel, and beams
	c.block(Vector2(40, 11), Vector2(8, 1.6)); c.checkpoint(Vector2(43, 12.6))
	for i in 3: c.seat(Vector2(50, 21), 5.4, 7.0, i / 3.0, 3.0)
	c.lance(Vector2(50, 21), 7.4, -9.0, 1); c.platform(Vector2(40.4, 27.4), 4.4); c.key(Vector2(42.4, 27.4), "dream"); c.medal(Vector2(55.6, 28.6))
	# the crown: caps against the clock
	c.block(Vector2(22.4, 11), Vector2(9.4, 1.6)); c.checkpoint(Vector2(27, 12.6)); c.timer(Vector2(24.4, 12.6), "leaf", 7.0)
	c.span(Vector2(30.6, 15.6), 3.0, "leaf"); c.span(Vector2(22.6, 18.4), 3.0, "leaf"); c.span(Vector2(30.6, 21.2), 3.0, "leaf"); c.span(Vector2(22.6, 24.0), 3.0, "leaf"); c.platform(Vector2(26, 26.8), 4.0); c.key(Vector2(28, 26.8), "dream"); c.hazard_move(Vector2(24, 21), Vector2(33, 21), 2.6); c.medal(Vector2(28, 30.2), Vector2(27, 26.8))
	c.door(Vector2(59, 0), Vector2(1.6, 40), "dream", 3)
	for q: Vector2 in [Vector2(20, 6), Vector2(34, 6), Vector2(7, 17), Vector2(5, 23.4), Vector2(50, 21), Vector2(43, 18), Vector2(27, 18), Vector2(27, 23)]: Halo.rings(c, [q.x, q.y])
	c.dust_line(Vector2(-30, 0.9), Vector2(16, 0.9), 14)
	c.checkpoint(Vector2(66, 0)); c.row(Vector2(68, 3.0), "bPb")
	c.land(Vector2(62, 0), 16.0); c.flat(16)
	c.boss(c.at, 42.0, 3, 5, "The Rootmother")
	c.medal(c.at + Vector2(9, 9.6)); c.platform(c.at + Vector2(7, 4.6), 4.4); c.platform(c.at + Vector2(31, 4.6), 4.4); c.medal(c.at + Vector2(33, 9.6))
	c.flat(42); c.flat(40)
	c.w.kill_y = -20.0
	c.via(Vector2(26, 0.5)); c.via(Vector2(3.6, 26.6), "dream", 1); c.via(Vector2(26, 0.5)); c.via(Vector2(42.4, 28), "dream", 2); c.via(Vector2(27, 13.1)); c.via(Vector2(28, 27.4), "dream", 3); c.via(Vector2(66, 0.5))
	enough(c)
	return Halo.finish(c, 14.0)

## Secret. A garden walked twice: out along the ground, and home again along its own roots, upside down.
static func upside() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-128, 0))
	c.flat(22)
	c.w.start = Vector2(4, 0.5)
	c.sign_at(Vector2(2, 5.6), "Go and pick the flower. Then come home")
	# the way out, right to left
	c.gap(100); c.flat(26); c.checkpoint(Vector2(4, 0))
	c.steps(Vector2.ZERO, [-13, 0.4, 5, -21, 2.4, 4, -36, 1.2, 7, -45, 3.6, 4, -53, 5.4, 4, -70, 2.0, 8, -79, 0.6, 4, -88, 1.6, 4, -98, 1.0, 6])
	c.crumble(Vector2(-28, 3.0), 3.6); c.crumble(Vector2(-60.6, 4.4), 3.4); c.hazard_move(Vector2(-15.4, 6.6), Vector2(-15.4, 1.6), 2.4); c.hazard_move(Vector2(-40, 7), Vector2(-40, 2.6), 2.2); c.hazard_move(Vector2(-56, 11), Vector2(-56, 6.4), 2.0); c.hazard_move(Vector2(-63.4, 8.6), Vector2(-63.4, 3.6), 2.2); c.hazard_move(Vector2(-83, 7), Vector2(-83, 1.6), 2.1)
	c.checkpoint(Vector2(-33, 1.2)); c.checkpoint(Vector2(-66.8 - 1.6, 2.0)); c.key(Vector2(-115, 0), "home"); c.checkpoint(Vector2(-112, 0))
	# the way home: the same garden's ceiling
	c.flip_when(Vector2(-128, -14), Vector2(140, 40), "home", 1)
	for q: Array in [[-126, 20], [-99, 8], [-84, 7], [-70, 10], [-54, 6], [-41, 8], [-27, 7], [-13, 9]]: c.ceiling(Vector2(q[0], 14.0 + absf(sin(q[0] * 0.21)) * 2.0), Vector2(q[1], 1.6))
	for q: Vector2 in [Vector2(-95, 13.4), Vector2(-66, 13.4), Vector2(-60.6, 13.2), Vector2(-37, 14.4), Vector2(-23.6, 14.4)]: c.hazard(q, 0.6)
	for i in 5: c.hazard_move(Vector2(-88.4 + i * 14.4, 14.4), Vector2(-88.4 + i * 14.4, 9.6), 1.9 + i * 0.1)
	c.w.kill_top = 20.4
	c.ceiling(Vector2(-2, 14.0), Vector2(14, 1.6))
	c.medal(Vector2(-25, 7.6)); c.medal(Vector2(-51, 10.0), Vector2(-33, 1.2)); c.medal(Vector2(-74, 7.4)); c.medal(Vector2(-91, 5.2), Vector2(-112, 0)); c.medal(Vector2(-102.6, 10.6), Vector2(-112, 0))
	c.dust_line(Vector2(-10, 2), Vector2(-60, 7), 20); c.dust_line(Vector2(-64, 4), Vector2(-108, 2), 16); c.dust_line(Vector2(-122, 12.4), Vector2(-64, 12.4), 24); c.dust_line(Vector2(-58, 12.4), Vector2(8, 12.4), 24)
	c.door(Vector2(13, 0), Vector2(1.6, 14.0), "home", 1); c.flat(26); c.checkpoint(Vector2(20, 0))
	c.w.kill_y = -16.0
	ways(c, [Vector2(4, 0), Vector2(-33, 1.2), Vector2(-68.4, 2.0)]); c.via(Vector2(-115, 0.6), "home", 1); c.via(Vector2(20, 0.5))
	enough(c)
	return Halo.finish(c, 12.0)
