class_name Halo
extends RefCounted
## World 1, The Shattered Halo. See docs/levels.md: every level has its own shape and its own rule.

const LEVELS: Array[String] = ["First Light", "Ringway", "Hollow Moon", "Skyhook", "Starfall Symphony", "The Old Observatory", "The Magnetar", "The Far Side"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [first_light, ringway, hollow_moon, skyhook, starfall, observatory, magnetar, far_side][i].call()
	w.name = LEVELS[i]
	return w

static func finish(c: Course, back := 14.0) -> WorldSim:
	c.w.goal_x = c.at.x - back
	c.w.goal_y = c.at.y
	c.open_end()
	return c.w

## Little flowers of eight small stars.
static func rings(c: Course, at: Array) -> void:
	for i in range(0, at.size(), 2): arc(c, Vector2(at[i], at[i + 1]), 1.3, 0, 315, 8)

static func arc(c: Course, o: Vector2, r: float, from: float, to: float, n: int) -> void:
	for i in n:
		c.w.dust.append({pos = o + Vector2.from_angle(deg_to_rad(lerpf(from, to, float(i) / maxi(n - 1, 1)))) * r, taken = false})

## 1. A valley with three heights in it, in any order. Each beacon lights one span of the bridge out.
static func first_light() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-66, 0))
	# an open meadow first: room to run, a low rise, a prize, one easy creature
	c.flat(18); c.hill(12, 1.8); c.flat(7); c.hill(12, -1.8); c.flat(147)
	c.w.start = Vector2(-56, 0.5)
	c.dust_line(Vector2(-51, 0.9), Vector2(-46, 0.9), 4)
	arc(c, Vector2(-32.5, 1.8), 4.0, 160, 20, 7)
	c.row(Vector2(-19, 3.0), "b?b")
	c.creature("trundler", Vector2(-10, 0))
	c.checkpoint(Vector2(-1, 0)); c.checkpoint(Vector2(44, 0))
	c.nook_little(Vector2(104, 0))
	c.sign_at(Vector2(-3, 5.6), "Light the three beacons to build the bridge")
	c.dust_line(Vector2(-6, 0.9), Vector2(34, 0.9), 14)
	c.creature("trundler", Vector2(30, 0)); c.creature("trundler", Vector2(74, 0)); c.creature("shellback", Vector2(82, 0))
	c.row(Vector2(37, 3.0), "bPb")
	# the broken stair: ledges up to the right, then back over your own head. The valley runs on beneath them
	c.platform(Vector2(6, 2.6), 4.0); c.platform(Vector2(12, 5.2), 4.0); c.platform(Vector2(18.5, 7.8), 5.5)
	c.creature("trundler", Vector2(21, 7.8))
	c.crumble(Vector2(14.2, 10.0), 2.8); c.crumble(Vector2(9.4, 12.0), 2.8)
	c.hazard_move(Vector2(13.2, 13.4), Vector2(13.2, 17.6), 2.6)
	c.platform(Vector2(2, 14.4), 5.0)
	c.key(Vector2(4.4, 14.4), "dawn")
	c.dust_line(Vector2(7, 3.6), Vector2(20, 8.8), 9)
	c.medal(Vector2(-1.6, 17.6), Vector2(5.6, 14.4))      # out past the beacon
	# the chimney, in the middle
	c.block(Vector2(54, 3.0), Vector2(3.4, 14.6)); c.block(Vector2(61.6, 3.0), Vector2(3.4, 14.6))
	c.hazard(Vector2(57.3, 9.0), 0.5); c.hazard(Vector2(61.3, 13.4), 0.5)
	c.key(Vector2(63.3, 17.6), "dawn")
	c.dust_line(Vector2(59.3, 2.0), Vector2(59.3, 16.0), 12)
	c.medal(Vector2(49.4, 19.2))
	c.platform(Vector2(47.6, 14.6), 3.4)
	for i in 4: c.crumble(Vector2(50.4 if i % 2 == 0 else 45.8, 3.0 + i * 2.9), 2.6)
	c.checkpoint(Vector2(69, 0))
	# two small worlds, to the right
	c.block(Vector2(91, 0), Vector2(3.4, 2.6))
	c.planet(Vector2(100, 7.6), 3.0, 4.2); c.planet(Vector2(111, 13.4), 3.0, 4.2)
	arc(c, Vector2(100, 7.6), 3.8, 200, 20, 10); arc(c, Vector2(111, 13.4), 3.8, 220, 40, 10)
	c.hazard_move(Vector2(105.6, 13.8), Vector2(105.6, 9.0), 2.8)
	c.platform(Vector2(118, 17.2), 5.0)
	c.key(Vector2(120.4, 17.2), "dawn")
	c.medal(Vector2(111, 8.8))                    # under the second one
	c.checkpoint(Vector2(124, 0))
	c.creature("flutter", Vector2(116, 4.0))
	# the bridge
	c.gap(46)
	c.span(Vector2(132.5, 0.4), 7.0, "dawn", 1); c.span(Vector2(145, 2.2), 6.0, "dawn", 2); c.span(Vector2(157, 4.0), 6.0, "dawn", 3)
	c.crumble(Vector2(141, 1.4), 2.6); c.crumble(Vector2(152.6, 3.2), 2.6)
	c.hazard_move(Vector2(148, 2.8), Vector2(148, 7.4), 2.4); c.hazard_move(Vector2(165.4, 8.8), Vector2(165.4, 3.6), 2.6)
	c.dust_line(Vector2(134, 1.5), Vector2(161, 5.2), 14, 0.6)
	c.block(Vector2(147, -8), Vector2(5, 1.6)); c.cap(Vector2(150.6, -5.6), 33.0, 2.0)
	c.medal(Vector2(148.2, -5.2))                 # below the bridge; the cap throws you back
	c.at.y = 0.0
	c.flat(16)
	c.checkpoint(Vector2(178, 0))
	c.creature("shellback", Vector2(188, 0))
	c.door(Vector2(191, 0), Vector2(1.4, 20), "dawn", 3)
	c.row(Vector2(182, 4.6), "??"); c.medal(Vector2(183.2, 9.0))
	c.flat(24)
	rings(c, [-41, 3.6, 28, 4.4, 75, 3.4, 86, 3.4, 141, 4.4, 184, 3])
	c.w.kill_y = -20.0
	c.via(Vector2(-32, 2.3)); c.via(Vector2(8, 3.1)); c.via(Vector2(21, 8.3)); c.via(Vector2(4.4, 15.0), "dawn", 1); c.via(Vector2(44, 0.5))
	c.via(Vector2(63.3, 18.2), "dawn", 2); c.via(Vector2(69, 0.5)); c.via(Vector2(120.4, 17.8), "dawn", 3)
	c.via(Vector2(124, 0.5)); c.via(Vector2(148, 2.7)); c.via(Vector2(178, 0.5))
	c.bend(20, 110, 34); c.bend(128, 190, -30)
	return finish(c, 14.0)

## 2. The ring comes apart behind you at its own pace; the road ahead forks, and one way is always worse.
static func ringway() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0), 9.0)
	c.flat(40)
	c.checkpoint(Vector2(6, 0))
	c.sign_at(Vector2(12, 5.4), "The ring is full of forks. Pick your road")
	c.creature("ride", Vector2(4, 0), 1.0)
	c.dust_line(Vector2(10, 0.9), Vector2(26, 0.9), 8)
	var x := 28.0
	# one: over or under
	c.gap(4); c.flat(16)
	c.block(Vector2(x + 14, 0), Vector2(2.2, 3.0))
	c.steps(Vector2(x + 18, 0), [0, 5.4, 7, 9.6, 7.2, 6, 18.4, 5.6, 7])
	c.dust_line(Vector2(x + 20, 6.4), Vector2(x + 42, 6.6), 12, 0.6)
	c.gap(5, -1.5); c.flat(7); c.gap(5); c.flat(8)
	for i in 2: c.hazard_move(Vector2(x + 29 + i * 13, -1.0), Vector2(x + 29 + i * 13, 2.2), 1.9)
	c.gap(5, 1.5); c.flat(26)
	x = c.at.x
	c.checkpoint(Vector2(x - 20, 0))
	# two: a wall of brick, the ram goes through it, anyone else hops over
	for j in 3: c.row(Vector2(x - 8, j * 1.2), "b")
	c.block(Vector2(x - 8.6, 3.6), Vector2(2.4, 1.6))
	c.sign_at(Vector2(x - 14, 8.0), "Over the top, or straight through on the ram")
	c.steps(Vector2(x, 0), [-13.6, 2.6, 3.8, -6.6, 8.0, 4])      # two easy hops up and over; the star is one more
	c.medal(Vector2(x - 4.6, 11.0))
	c.booster(Vector2(x - 2, 0), 24.0)
	arc(c, c.at + Vector2(9.0, 6.0), 5.1, -45, 225, 16)      # for going right round
	c.loop(6.0)
	c.flat(16)
	x = c.at.x
	c.dust_line(Vector2(x - 10, 0.9), Vector2(x - 1, 0.9), 6)
	# three: rails crossing over a drop
	c.rail([Vector2(x + 2, 1.0), Vector2(x + 12, 4.5), Vector2(x + 24, 1.4), Vector2(x + 36, 3.6), Vector2(x + 46, 2.0)])
	c.rail([Vector2(x + 14, 9.4), Vector2(x + 24, 7.4), Vector2(x + 34, 9.8), Vector2(x + 44, 6.8)])
	c.hazard(Vector2(x + 20, 3.4)); c.hazard(Vector2(x + 33, 4.0)); c.hazard(Vector2(x + 29, 9.7))
	c.dust_line(Vector2(x + 16, 10.4), Vector2(x + 42, 9.2), 10)
	c.medal(Vector2(x + 34, 12.6))
	c.gap(49, 0); c.flat(30)
	x = c.at.x
	c.checkpoint(Vector2(x - 26, 0))
	# four: the road is a flight of falling stones
	c.creature("trundler", Vector2(x - 14, 0)); c.creature("trundler", Vector2(x - 10, 0)); c.creature("shellback", Vector2(x - 5, 0))
	for i in 7: c.crumble(Vector2(x + 2.2 + i * 6.4, [0.6, 2.2, 3.6, 2.2, 3.8, 5.4, 6.4][i]), 3.0)
	c.hazard_move(Vector2(x + 19.2, 9.0), Vector2(x + 19.2, 4.0), 2.0)
	c.dust_line(Vector2(x + 3, 2.0), Vector2(x + 42, 8.0), 12)
	c.medal(Vector2(x + 26, -1.2)); c.block(Vector2(x + 21.6, -4.2), Vector2(5.4, 1.6)); c.cap(Vector2(x + 23, -1.2), 34.0, 2.2)
	c.gap(47, 6); c.flat(10); c.hill(20, -6); c.flat(14)
	x = c.at.x
	c.checkpoint(Vector2(x - 40, 6))
	for i in 3:      # down to his height and up again: wait for each one, then run under
		var road: float = [4.36, 0.88, 0.0][i]
		c.hazard_move(Vector2(x - 27 + i * 8, road + 1.0), Vector2(x - 27 + i * 8, road + 3.8), 2.2)
	# five: orbit rings over nothing, or two slow lifts beneath them
	c.anchor(Vector2(x + 7, 4.5)); c.anchor(Vector2(x + 24, 7.0)); c.anchor(Vector2(x + 42, 6.0))
	c.mover(Vector2(x + 5, -1.0), Vector2(x + 15, -1.0), 3.2, 4.0); c.mover(Vector2(x + 31, 0.0), Vector2(x + 21, 0.0), 3.2, 4.0); c.mover(Vector2(x + 37, 0.0), Vector2(x + 48, 0.0), 3.2, 4.0)
	c.medal(Vector2(x + 33, 13.0))
	c.gap(54); c.flat(22)
	x = c.at.x
	c.checkpoint(Vector2(x - 18, 0))
	# six: the last arch, folding shut
	c.block(Vector2(x - 6, 0), Vector2(3, 2.8)); c.block(Vector2(x - 3, 0), Vector2(3, 5.6))
	c.gap(6, 5.6); c.flat(6); c.gap(7, 2); c.flat(6); c.gap(7, 2); c.flat(6)
	for i in 3: c.hazard_move(Vector2(x + 2.4 + i * 13, 14.4 + i * 2), Vector2(x + 2.4 + i * 13, 7.0 + i * 2), 2.1)
	c.medal(Vector2(x + 9, 13.4)); c.platform(Vector2(x + 7.4, 10.0), 3.0)
	c.dust_line(c.at + Vector2(-30, 1.2), c.at + Vector2(-2, 1.4), 10)
	c.gap(6, -3); c.flat(46)
	x = c.at.x
	c.checkpoint(Vector2(x - 40, c.at.y))
	rings(c, [0, 2.6, 20, 2.6, 88, 2.6, 197, 2.6, 203, 2.6, 272, 8.8, 362, 2.8])
	c.w.kill_y = -16.0
	c.bend(60, 200, 50); c.bend(260, 400, -60)
	return finish(c, 14.0)

## 3. A shaft, top to bottom, from the pull of one small moon to the next.
static func hollow_moon() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-30, 0), 7.0)
	c.flat(30)
	c.sign_at(Vector2(-12, 5.4), "Let go, and fall from moon to moon")
	c.checkpoint(Vector2(-6, 0))
	c.shaft(0, 36, -126, -7, 9.0)
	c.block(Vector2(-9, -7.2), Vector2(9, 6.5))      # closes the edge of the slab above
	c.block(Vector2(36, -8), Vector2(9, 26))
	c.dust_line(Vector2(3, -2), Vector2(14, -8), 6)
	c.planet(Vector2(17, -15), 4.0, 6.0)
	arc(c, Vector2(17, -15), 4.8, 90, -200, 14)
	for i in 19: c.hazard(Vector2(1.0 + i * 1.35, -27.0))          # thorns: only the right is open
	c.planet(Vector2(29.5, -34), 3.4, 6.0)
	c.key(Vector2(29.5, -39.6), "moon")
	c.platform(Vector2(18.4, -35.4), 3.6); c.platform(Vector2(9.8, -34.6), 3.6)
	c.medal(Vector2(4, -31), Vector2(29.5, -30.4)); c.block(Vector2(0, -34.6), Vector2(6, 1.8))
	c.block(Vector2(0, -47.6), Vector2(8, 2.0)); c.checkpoint(Vector2(4, -45.6))
	for i in 17: c.hazard(Vector2(13.6 + i * 1.35, -50.0))
	c.dust_line(Vector2(10.5, -44), Vector2(10.5, -56), 7)
	# two moons that change places
	c.wanderer(Vector2(18, -64), 3.0, 5.6, Vector2(9.5, 3.0), 12.0); c.wanderer(Vector2(18, -64), 3.0, 5.6, Vector2(9.5, 3.0), 12.0, 0.5)
	c.key(Vector2(18, -65), "moon")
	c.medal(Vector2(33.4, -60)); c.hazard(Vector2(33.6, -56.4)); c.hazard(Vector2(33.6, -63.6))
	c.block(Vector2(27, -80), Vector2(9, 2.0)); c.checkpoint(Vector2(32, -78))
	c.row(Vector2(30.0, -73.6), "?P?")
	for i in 5: c.hazard_move(Vector2(3 + i * 5.2, -84), Vector2(3 + i * 5.2, -88.5), 2.2 + i * 0.15)
	# the turning light
	c.lance(Vector2(18, -99), 12.5, 8.5, 2)
	c.planet(Vector2(6.5, -99), 2.8, 4.6); c.planet(Vector2(29.5, -99), 2.8, 4.6)
	c.key(Vector2(18, -92.5), "moon"); c.platform(Vector2(16, -93.2), 4.0)
	arc(c, Vector2(6.5, -99), 3.6, 200, -20, 9); arc(c, Vector2(29.5, -99), 3.6, 200, -20, 9)
	c.medal(Vector2(34.2, -94.0))
	c.medal(Vector2(18, -111)); c.hazard(Vector2(14.6, -111)); c.hazard(Vector2(21.4, -111))
	c.block(Vector2(0, -114), Vector2(6, 1.8)); c.checkpoint(Vector2(3, -112.2))
	# the floor, and the way out under the wall
	c.land(Vector2(-10, -140), 12.0); c.flat(62)
	c.block(Vector2(-10, -140), Vector2(10, 15))
	c.creature("trundler", Vector2(14, -140)); c.creature("shellback", Vector2(24, -140))
	c.checkpoint(Vector2(18, -140))
	c.door(Vector2(38, -140), Vector2(1.6, 14.4), "moon", 3)
	c.cap(Vector2(6, -138.4), 40.0, 2.4)
	c.medal(Vector2(6, -118.4))
	c.flat(24)
	rings(c, [8, -8, 28, -8, 29, -20, 6, -20, 22, -43, 18, -56, 8, -73, 28, -88])
	c.w.kill_y = -156.0
	c.via(Vector2(17, -10.4)); c.via(Vector2(29.5, -38.4), "moon", 1); c.via(Vector2(4, -45.0)); c.via(Vector2(18, -65), "moon", 2); c.via(Vector2(32, -77.4)); c.via(Vector2(18, -92.6), "moon", 3); c.via(Vector2(18, -139.4))
	return finish(c, 12.0)

## 4. Nothing to stand on: ring to ring, right, then back overhead, then right again.
static func skyhook() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(30)
	c.checkpoint(Vector2(8, 0))
	c.sign_at(Vector2(8, 5.6), "Hold {orbit} or L near a ring to orbit. Let go to fly")
	var rings: Array[Vector2] = [Vector2(26, 5), Vector2(43, 7), Vector2(60, 5), Vector2(92, 8), Vector2(110, 6), Vector2(126, 12)]
	for r in rings: c.anchor(r)
	for i in 5: arc(c, rings[i], 3.4, 160, 20, 5)
	c.block(Vector2(72, 0.6), Vector2(9, 1.6)); c.checkpoint(Vector2(76, 2.2))
	c.hazard_move(Vector2(51.5, 3.0), Vector2(51.5, 11.0), 2.8)
	c.medal(Vector2(60, -2.6))
	c.lance(Vector2(101, 7), 5.0, 5.0, 2)
	# up the right-hand side
	c.block(Vector2(134, 14), Vector2(9, 1.6)); c.checkpoint(Vector2(139, 15.6))
	c.row(Vector2(136, 19.0), "bPb")
	c.anchor(Vector2(146, 23)); c.anchor(Vector2(135, 33))
	c.block(Vector2(120, 38), Vector2(8, 1.6)); c.checkpoint(Vector2(124, 39.6))
	c.dust_line(Vector2(143, 26), Vector2(130, 38), 10)
	c.medal(Vector2(150, 34))
	# back to the left, with thorns turning round every ring
	for i in 3:
		var o := Vector2(107 - i * 19, 43 + (i % 2) * 3)
		c.anchor(o)
		c.lance(o, 7.5, -6.5 - i, 1, i * 2.0)
		arc(c, o, 3.4, 20, 160, 5)
	c.medal(Vector2(88, 54))
	c.block(Vector2(44, 40), Vector2(9, 1.6)); c.checkpoint(Vector2(48, 41.6))
	c.creature("flutter", Vector2(57, 47))
	c.anchor(Vector2(36, 50)); c.anchor(Vector2(48, 60))
	c.block(Vector2(58, 62), Vector2(8, 1.6)); c.checkpoint(Vector2(61, 63.6))
	c.medal(Vector2(27, 58))
	# and right again, high above it all: rings that only shine for a moment each
	for i in 5:
		c.anchor(Vector2(78 + i * 18.5, 67 + (i % 3) * 3))
		c.hazard_move(Vector2(87 + i * 18.5, 64), Vector2(87 + i * 18.5, 75), 2.4 + i * 0.2)
	c.dust_line(Vector2(80, 71), Vector2(152, 72), 16, 1.0)
	c.block(Vector2(113, 58.4), Vector2(6, 1.6)); c.checkpoint(Vector2(116, 60)); c.cap(Vector2(118, 60.6), 28.0, 1.6)
	c.medal(Vector2(134, 60))
	c.land(Vector2(166, 66), 14.0); c.flat(40)
	c.checkpoint(Vector2(170, 66))
	for q: Vector2 in [Vector2(36, 50), Vector2(48, 60), Vector2(146, 23), Vector2(135, 33)]: arc(c, q, 3.4, 0, 324, 10)
	c.w.kill_y = -18.0
	c.via(Vector2(76, 2.8)); c.via(Vector2(139, 16.2)); c.via(Vector2(124, 40.2)); c.via(Vector2(48, 42.2)); c.via(Vector2(61, 64.2)); c.via(Vector2(116, 60.6)); c.via(Vector2(170, 66.5))
	return finish(c, 14.0)

## 5. Three voices, one above the other. Only the one that is singing holds you up.
static func starfall() -> WorldSim:
	var c := Course.new()
	c.w.bpm = 120.0
	c.open_start(Vector2(-12, 0))
	c.flat(36)
	c.checkpoint(Vector2(10, 0))
	c.sign_at(Vector2(12, 5.6), "Three voices take turns. Stand on the one that sings")
	var x := 26.0
	var song := [["low", "mid", "low", "high"], ["mid", "high", "low", "mid", "high"], ["high", "low", "high", "mid", "low", "high"], ["low", "high", "mid", "high", "low", "mid", "high"]]
	for part in 4:
		var bars: Array = song[part]
		var span: float = [8.0, 6.0, 4.0, 4.0][part]          # beats each voice holds
		for i in bars.size():
			for v in 3:
				var name: String = ["low", "mid", "high"][v]
				var y := v * 3.0
				if name == bars[i] or part == 0 and v == 1:
					c.pulse(Vector2(x + i * 8.5, y), 6.6, i * span * 0.5, span, span * 2.0)
				else: c.pulse(Vector2(x + i * 8.5 + 1.6, y), 3.4, (i + 1) * span * 0.5, span, span * 2.0)
			if part > 0: c.hazard_move(Vector2(x + i * 8.5 - 0.9, -0.5), Vector2(x + i * 8.5 - 0.9, 7.5), 4.0)
			c.dust_line(Vector2(x + i * 8.5 + 1.0, ["low", "mid", "high"].find(bars[i]) * 3.0 + 1.0), Vector2(x + i * 8.5 + 5.6, ["low", "mid", "high"].find(bars[i]) * 3.0 + 1.0), 4)
		x += bars.size() * 8.5 + 1.0
		c.medal(Vector2(x - [6.0, 12.0, 9.8, 6.0][part], [9.2, 10.0, -2.4, 9.4][part]))
		if part == 2:      # under the song, with a cap to get back up
			c.block(Vector2(x - 14.5, -5.2), Vector2(6.0, 1.6)); c.cap(Vector2(x - 12.8, -2.2), 32.0, 2.2)
		c.land(Vector2(x, 2.0), 12.0); c.flat(15)
		c.checkpoint(Vector2(x + 2, 2.0))
		if part == 1: c.row(Vector2(x + 7, 5.0), "?P?")
		elif part == 2: c.creature("shellback", Vector2(x + 9, 2)); c.creature("trundler", Vector2(x + 12, 2))
		x += 17.0
	# the finale: a stair that plays itself upwards, a note at a time
	for i in 12:
		c.pulse(Vector2(x + 1.0 + (i % 4) * 5.0 if (i / 4) % 2 == 0 else x + 16.0 - (i % 4) * 5.0, 3.6 + i * 2.1), 4.0, i * 1.0, 4.0, 8.0)
	c.dust_line(Vector2(x + 2, 8), Vector2(x + 18, 26), 10)
	c.block(Vector2(x + 21.6, 8.4), Vector2(4.4, 1.8)); c.medal(Vector2(x - 4, 14), Vector2(x + 23.4, 10.2)); c.crumble(Vector2(x - 5.6, 11.6), 3.2); rings(c, [x + 10, 14.0])
	for q in c.w.checkpoints: c.via(q.pos + Vector2(0, 0.5))
	for i: int in [3, 7, 11]: c.via(Vector2(x + 18.0 if i != 7 else x + 3.0, 4.1 + i * 2.1))
	c.via(Vector2(x + 26, 28.5))
	c.land(Vector2(x + 23, 28), 14.0); c.flat(34)
	c.checkpoint(Vector2(x + 26, 28))
	c.w.kill_y = -14.0
	c.bend(20, 120, 40); c.bend(150, 260, -40)
	return finish(c, 14.0)

## 6. A house of rooms round one stairwell. Three lenses, each behind its own puzzle, open the dome.
static func observatory() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_little(Vector2(-32.6, 0))
	c.flat(32.8)
	c.block(Vector2(-1.2, -7), Vector2(90.4, 7))      # the house stands on its own floor
	c.checkpoint(Vector2(-12, 0))
	c.sign_at(Vector2(-14, 5.8), "Find the three lenses to open the dome")
	# walls and floors: rooms are 32 wide and 14 high, the stairwell 24
	const T := 1.2
	for f in 3: c.hall(Vector2(-1.2, f * 14.8), Vector2(90.4, 14.8), "stone")
	for f in 4: 
		if f == 1:      # a hole in the top room's floor: the only way into the sealed room below
			c.ceiling(Vector2(-T, 28.4), Vector2(18 + T, T)); c.ceiling(Vector2(23.5, 28.4), Vector2(8.5, T))
		elif f < 3: c.ceiling(Vector2(-T, f * 14.8 + 13.6), Vector2(32 + T, T))
		c.ceiling(Vector2(56, f * 14.8 + 13.6), Vector2(33.2, T)) if f < 3 else null
	c.block(Vector2(-T, 5.2), Vector2(T, 38.0))                      # the front wall, with a way in under it
	c.block(Vector2(88, 0), Vector2(T, 29.6)); c.block(Vector2(88, 36.0), Vector2(T, 7.2))
	for f in 3:
		var y := f * 14.8
		c.room(Vector2(0, y), Vector2(31, 13.6)); c.room(Vector2(57, y), Vector2(31, 13.6))
		if f > 0: c.block(Vector2(31, y), Vector2(T, 13.6)) if f == 1 else c.block(Vector2(31, y + 5.0), Vector2(T, 8.6))
	c.block(Vector2(31, 5.0), Vector2(T, 8.6))
	c.block(Vector2(56, 5.0), Vector2(T, 8.6)); c.block(Vector2(56, 19.8), Vector2(T, 8.6)); c.block(Vector2(56, 34.6), Vector2(T, 8.6))
	c.ceiling(Vector2(32, 43.2), Vector2(24, T))
	# ground floor, left: against the clock
	c.timer(Vector2(4, 0), "gate1", 5.0)
	c.steps(Vector2(0, 0), [8, 2.8, 4, 14, 5.2, 4, 20, 2.8, 4])
	c.hazard_move(Vector2(13, 3.4), Vector2(13, 8.0), 2.0); c.hazard_move(Vector2(19, 8.0), Vector2(19, 3.4), 2.0)
	c.door(Vector2(31, 0), Vector2(T, 5.0), "gate1")
	c.medal(Vector2(16, 9.2), Vector2(2, 0))
	c.dust_line(Vector2(9, 4), Vector2(23, 4), 8, 0.6)
	# the stairwell: two lifts that one lever sends opposite ways
	c.checkpoint(Vector2(36, 0))
	c.lever(Vector2(44, 0), "lift")
	c.lift(Vector2(36, 0.4), Vector2(36, 14.8), "lift", 1, 3.0, 4.4); c.lift(Vector2(52, 14.8), Vector2(52, 0.4), "lift", 1, 3.0, 4.4)
	c.platform(Vector2(39, 14.8), 10.0); c.lever(Vector2(44, 14.8), "lift")
	c.checkpoint(Vector2(41, 14.8))
	c.lift(Vector2(52, 15.4), Vector2(52, 29.6), "lens", 2, 3.0, 4.4)
	c.steps(Vector2(32, 0), [0.4, 17.6, 3.0, 6.0, 20.2, 3.0, 0.4, 23.0, 3.0, 6.0, 25.8, 3.0, 0.4, 28.0, 3.0])
	c.platform(Vector2(39, 29.6), 10.0); c.checkpoint(Vector2(42, 29.6))
	c.dust_line(Vector2(36, 2), Vector2(36, 13), 7); c.dust_line(Vector2(34, 19), Vector2(40, 28), 6)
	# ground floor, right: three stones to stand on the right heights, sent by three levers
	c.lever(Vector2(60, 0), "a"); c.lever(Vector2(66, 0), "b"); c.lever(Vector2(72, 0), "d")
	c.lift(Vector2(64, 3.0), Vector2(64, 8.6), "a", 1, 1.2, 3.4); c.lift(Vector2(71, 9.0), Vector2(71, 5.4), "b", 1, 1.2, 3.4); c.lift(Vector2(78, 0.5), Vector2(78, 8.0), "d", 1, 1.2, 3.4)
	c.hazard(Vector2(67.5, 10.6)); c.hazard(Vector2(74.5, 3.0)); c.hazard(Vector2(74.5, 11.4))
	c.platform(Vector2(82, 8.4), 5.4); c.key(Vector2(85, 8.4), "lens")
	c.medal(Vector2(85.6, 1.6)); c.creature("shellback", Vector2(82, 0))
	# first floor, right: a timed door on each side, and never enough time to dawdle
	c.checkpoint(Vector2(59, 14.8))
	c.block(Vector2(66, 14.8), Vector2(T, 8.0)); c.block(Vector2(76, 19.6), Vector2(T, 8.8))
	c.timer(Vector2(62, 14.8), "gate2", 4.4)
	c.steps(Vector2(57, 14.8), [1.0, 3.0, 3.0, 5.0, 5.6, 3.6])
	c.door(Vector2(76, 14.8), Vector2(T, 4.8), "gate2")
	c.hazard_move(Vector2(71.6, 15.4), Vector2(71.6, 20.6), 1.8)
	c.key(Vector2(84, 14.8), "lens")
	c.dust_line(Vector2(78, 15.8), Vector2(82, 15.8), 4)
	c.medal(Vector2(82, 24.6), Vector2(84, 14.8)); c.platform(Vector2(79, 18.0), 3.0); c.platform(Vector2(84, 20.8), 3.0)
	c.timer(Vector2(86.4, 14.8), "gate2", 4.4)
	# first floor, left, reached from above: bricks, creatures and a drop you must judge
	c.crumble(Vector2(18.8, 25.0), 4.0); c.crumble(Vector2(12.4, 22.6), 3.6); c.crumble(Vector2(6.4, 20.0), 3.6)
	for hx: float in [6.0, 11.0, 16.0, 26.0]: c.hazard(Vector2(hx, 15.4))
	c.block(Vector2(0, 14.8), Vector2(4, 2.2)); c.key(Vector2(2, 17.0), "lens")
	c.cap(Vector2(20.8, 16.2), 36.0, 2.2)
	c.dust_line(Vector2(21, 26.2), Vector2(8, 21), 8)
	c.medal(Vector2(27.6, 20.4))
	# top floor: the dome
	c.row(Vector2(8, 33.0), "b?b?b"); c.creature("trundler", Vector2(12, 29.6)); c.creature("trundler", Vector2(15.5, 29.6))
	c.medal(Vector2(3, 37.6)); c.checkpoint(Vector2(24, 29.6))
	c.lance(Vector2(72.5, 36.0), 6.4, 7.0, 2)
	c.shelter(Vector2(64.5, 32.0), Vector2(3.0, 0.8)); c.shelter(Vector2(77.5, 32.0), Vector2(3.0, 0.8))
	c.checkpoint(Vector2(59, 29.6))
	c.door(Vector2(88, 29.6), Vector2(T, 6.4), "lens", 3)
	c.dust_line(Vector2(62, 30.6), Vector2(84, 30.6), 10)
	rings(c, [26, 2.6, 44, 8, 44, 22, 44, 36, 61, 4.6, 16, 37, 80, 39, 84, 17.4])
	c.land(Vector2(89.2, 29.6), 20.0); c.flat(40)
	c.via(Vector2(34, 0.6)); c.via(Vector2(59, 0.6)); c.via(Vector2(85, 9.0), "lens", 1); c.via(Vector2(44, 0.8)); c.via(Vector2(41, 15.4)); c.via(Vector2(59, 15.4)); c.via(Vector2(84, 15.4), "lens", 2); c.via(Vector2(59, 15.4))
	c.via(Vector2(42, 30.2)); c.via(Vector2(24, 30.2)); c.via(Vector2(2, 17.6), "lens", 3); c.via(Vector2(42, 30.2)); c.via(Vector2(59, 30.2)); c.via(Vector2(84, 30.2))
	return finish(c, 14.0)

## 7. Up the storm spire, one trial a landing, to the thing at the top.
static func magnetar() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(34)
	c.checkpoint(Vector2(8, 0))
	c.row(Vector2(12, 3.0), "bPb")
	c.dust_line(Vector2(2, 0.9), Vector2(20, 0.9), 8)
	# a spire of turning wheels
	c.crag_at(Vector2(44, -14), -16.0, 13.0, 60.0)
	for i in 4: c.seat(Vector2(32, 5), 5.0, 9.0, i / 4.0)
	c.block(Vector2(41, 8.0), Vector2(9, 1.8)); c.checkpoint(Vector2(46, 9.8))
	c.creature("shellback", Vector2(48, 9.8))
	c.dust_line(Vector2(28, 11), Vector2(38, 11), 8, 0.6)
	c.medal(Vector2(32, 5.0 + 9.0))
	for i in 4: c.seat(Vector2(58, 18.5), 6.0, -8.0, i / 4.0)
	c.hazard_move(Vector2(54, 20), Vector2(62, 20), 2.6)
	c.medal(Vector2(66.5, 12.0)); c.crumble(Vector2(64.6, 10.0), 3.6)
	c.block(Vector2(68.6, 5.6), Vector2(5, 1.6)); c.cap(Vector2(70.4, 8.6), 34.0, 2.2)      # the way back up
	c.block(Vector2(44, 25.0), Vector2(8, 1.8)); c.checkpoint(Vector2(48, 26.8))
	c.row(Vector2(45, 30.6), "?P?")
	c.dust_line(Vector2(53, 24), Vector2(63, 24), 8)
	# the storm picks up: beams on a count
	for i in 4:
		c.block(Vector2(57 + i * 8.5, 27.0 + i * 1.6), Vector2(4.4, 1.6))
		c.lance(Vector2(54.6 + i * 8.5, 38.0 + i * 1.6), 14.0, 0.0, 1, -PI / 2.0, 2.4, 1.2, i * 0.6)
	c.medal(Vector2(76, 36.0)); c.dust_line(Vector2(58, 30), Vector2(86, 35), 10)
	arc(c, Vector2(32, 5), 6.6, 0, 340, 18); arc(c, Vector2(58, 18.5), 4.2, 0, 337, 16)
	rings(c, [32, 5, 58, 18.5, 10, 6.6, 122, 40, 132, 40])
	c.land(Vector2(94, 32), 18.0); c.flat(76)
	c.checkpoint(Vector2(98, 32))
	c.row(Vector2(100, 35.0), "bPb")
	c.boss(Vector2(108, 32), 40.0, 0, 5, "The Magnetar")
	c.medal(Vector2(113, 41.0)); c.platform(Vector2(110.5, 36.6), 4.4); c.platform(Vector2(141, 36.6), 4.4)
	c.medal(Vector2(143.4, 41.0))
	c.w.kill_y = -18.0
	c.via(Vector2(46, 10.4)); c.via(Vector2(48, 27.4)); c.via(Vector2(98, 32.5))
	return finish(c, 12.0)

## Secret. One small moon, walked all the way round while the sky falls on it.
static func far_side() -> WorldSim:
	var c := Course.new()
	c.w.pull = 0.62
	c.open_start(Vector2(-40, 14))
	c.w.start = Vector2(-27, 14.5)
	c.flat(26)
	c.checkpoint(Vector2(-20, 14))
	c.sign_at(Vector2(-20, 19.6), "Walk all the way round")
	const R := 17.0
	var o := Vector2(20, -2)
	c.planet(o, R, 15.0)
	arc(c, o, R + 0.9, 150, -20, 22); arc(c, o, R + 0.9, 200, 330, 22)
	# craters of thorns, pillars and falling stones, all pointing at the middle
	for a: float in [62.0, 28.0, -14.0, -62.0, -104.0, -150.0, 170.0]:
		c.hazard(o + Vector2.from_angle(deg_to_rad(a)) * (R + 0.35), 0.6); c.hazard(o + Vector2.from_angle(deg_to_rad(a - 4.0)) * (R + 0.35), 0.6)
	for i in 9:
		var d := Vector2.from_angle(deg_to_rad(84.0 - i * 37.0))
		c.w.hazards.append({pos = o + d * 300.0, r = 1.0, a = o + d * (R + 26.0) + d.orthogonal() * 6.0, b = o + d * (R + 0.4), secs = 4.2, lag = i * 0.9, drop = 1.15})
	c.key(o + Vector2.from_angle(deg_to_rad(-38)) * (R + 0.2) + Vector2(0, -0.6), "far"); c.key(o + Vector2.from_angle(deg_to_rad(-90)) * (R + 3.6) + Vector2(0, -0.6), "far"); c.key(o + Vector2.from_angle(deg_to_rad(-172)) * (R + 0.4) + Vector2(0, -0.6), "far")
	for q: Array in [[45, 5.6], [-24, 5.0], [-76, 5.4], [-128, 5.6], [-195, 5.4]]: c.medal(o + Vector2.from_angle(deg_to_rad(q[0])) * (R + q[1]))
	c.planet(o + Vector2(R + 13, -R - 5), 2.6, 5.0)
	c.span(Vector2(42, 17.5), 8.0, "far", 3); c.span(Vector2(55, 19), 7.0, "far", 3)
	c.dust_line(Vector2(43, 18.6), Vector2(61, 20.2), 8)
	c.land(Vector2(66, 18), 14.0); c.flat(44)
	c.checkpoint(Vector2(70, 18))
	c.door(Vector2(82, 18), Vector2(1.4, 18), "far", 3)
	arc(c, o, R + 4.4, 120, 0, 20); arc(c, o, R + 4.4, 205, 325, 20); rings(c, [-32, 16.6, -26, 16.6])
	c.w.kill_y = -60.0
	c.via(o + Vector2.from_angle(deg_to_rad(-38)) * (R + 0.4), "far", 1); c.via(o + Vector2.from_angle(deg_to_rad(-90)) * (R + 3.0), "far", 2); c.via(o + Vector2.from_angle(deg_to_rad(-172)) * (R + 0.4), "far", 3); c.via(o + Vector2(0, R + 0.5)); c.via(Vector2(70, 18.5))
	return finish(c, 14.0)
