class_name Comet
extends RefCounted
## World 2, The Sunken Comet. See docs/levels.md: every level has its own shape and its own rule.

const LEVELS: Array[String] = ["Frostfall", "Bell Reef", "The Drowned Choir", "Ironvein", "The Thaw", "The Ray Road", "The Cold Heart", "The Comet's Tail"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [frostfall, bell_reef, choir, ironvein, thaw, ray_road, cold_heart, tail][i].call()
	w.name = LEVELS[i]
	return w

static func ways(c: Course, list: Array) -> void:
	for v: Vector2 in list: c.via(v + Vector2(0, 0.5))

## 1. Up a frozen canyon, wall to wall, on ropes.
static func frostfall() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_full(Vector2(-32.6, 0))
	c.flat(78)
	c.checkpoint(Vector2(-12, 0))
	c.sign_at(Vector2(-14, 5.4), "The only way out is up")
	c.block(Vector2(-10, 9), Vector2(10, 74)); c.block(Vector2(44, -6), Vector2(12, 80))
	c.hall(Vector2(-6, -2), Vector2(56, 68), "ice", -7.0)
	c.creature("trundler", Vector2(14, 0)); c.creature("shellback", Vector2(24, 0))
	c.platform(Vector2(29.4, 2.8), 3.4); c.platform(Vector2(32.6, 5.4), 3.0)
	c.block(Vector2(36, 6.4), Vector2(8, 1.6)); c.checkpoint(Vector2(41, 8))
	c.medal(Vector2(26.6, 7.2))
	c.rope(Vector2(27, 18.2), 7.0)
	c.block(Vector2(0, 6.6), Vector2(18, 1.6)); c.creature("trundler", Vector2(8, 8.2))
	c.steps(Vector2.ZERO, [1.0, 11.2, 4.0, 7.0, 14.2, 3.4, 1.0, 17.2, 4.0])
	c.block(Vector2(10, 18.4), Vector2(9, 1.6)); c.checkpoint(Vector2(14, 20))
	c.medal(Vector2(16, 24.6))
	c.rope(Vector2(26.5, 30), 7.0); c.hazard_move(Vector2(31.4, 30), Vector2(31.4, 24.4), 2.4)
	c.block(Vector2(34, 20.4), Vector2(10, 1.6)); c.checkpoint(Vector2(36, 22))
	# a howling shaft of wind
	c.wind(Vector2(38, 22), Vector2(6, 19), Vector2(0, 13)); c.hazard(Vector2(39.2, 28)); c.hazard(Vector2(42.8, 32.4))
	c.medal(Vector2(42.4, 41.6))
	c.block(Vector2(24, 34.4), Vector2(10, 1.6)); c.checkpoint(Vector2(27, 36))
	for i in 4: c.crumble(Vector2(18.4 - i * 5.8, 37.4 + i * 2.2), 3.0)
	c.hazard_move(Vector2(10.8, 44.8), Vector2(10.8, 41.4), 2.2)
	c.block(Vector2(5, 45.4), Vector2(9, 1.6)); c.checkpoint(Vector2(9, 47))
	# a chimney of ice
	c.block(Vector2(16.6, 45.4), Vector2(15.4, 1.6))
	c.block(Vector2(19, 51.2), Vector2(2.6, 10.8)); c.block(Vector2(26.6, 47), Vector2(2.6, 15.0))
	c.hazard(Vector2(21.9, 56.4), 0.5); c.hazard(Vector2(26.3, 60), 0.5)
	c.block(Vector2(29.2, 60.4), Vector2(6, 1.6)); c.checkpoint(Vector2(32, 62))
	c.medal(Vector2(38, 50.4)); c.block(Vector2(35.6, 46), Vector2(8.4, 1.6)); c.cap(Vector2(41, 49), 38.0, 2.4)
	c.rope(Vector2(13.6, 72.4), 7.0)
	c.block(Vector2(0, 60.8), Vector2(8, 1.6)); c.checkpoint(Vector2(4, 62.4))
	c.steps(Vector2.ZERO, [0.6, 65.4, 3.4, 5.4, 68.4, 3.4, 0.6, 71.4, 3.4])
	c.medal(Vector2(2, 75.6))
	c.block(Vector2(7.6, 72.6), Vector2(7, 1.6)); c.checkpoint(Vector2(11, 74.2))
	c.rope(Vector2(22.4, 84.4), 7.0); c.rope(Vector2(36, 85.4), 7.0); c.hazard_move(Vector2(29, 85), Vector2(29, 77), 2.6)
	c.land(Vector2(44, 76), 16.0); c.flat(36); c.checkpoint(Vector2(49, 76))
	c.dust_line(Vector2(-6, 0.9), Vector2(22, 0.9), 12); c.dust_line(Vector2(35, 11), Vector2(19, 11), 9, -0.6); c.dust_line(Vector2(3, 12.4), Vector2(3, 19), 4)
	c.dust_line(Vector2(41, 24), Vector2(41, 38), 9); c.dust_line(Vector2(24, 38), Vector2(4, 46), 10); c.dust_line(Vector2(24.1, 49), Vector2(24.1, 61), 8)
	c.dust_line(Vector2(18, 65), Vector2(8, 66), 7, -0.5); c.dust_line(Vector2(15, 77), Vector2(42, 79), 14, -0.6)
	Halo.rings(c, [5, 23, 38, 11.4, 29, 40, 32, 65.4])
	ways(c, [Vector2(41, 8), Vector2(14, 20), Vector2(36, 22), Vector2(27, 36), Vector2(9, 47), Vector2(32, 62), Vector2(4, 62.4), Vector2(11, 74.2), Vector2(49, 76)])
	return Halo.finish(c, 14.0)

## 2. One wide bay with four bells in it. They open the sea gate, but only when rung in order.
static func bell_reef() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(24)
	c.checkpoint(Vector2(0, 0))
	c.sign_at(Vector2(0, 5.6), "Ring the four bells in order, from low to high. Bubbles are breath")
	c.block(Vector2(2, -44), Vector2(8, 43.5)); c.block(Vector2(122, -44), Vector2(8, 43.5)); c.block(Vector2(2, -50), Vector2(128, 6.4))
	c.water(Vector2(10, -43.6), Vector2(112, 42.2))
	c.w.air = 16.0
	var y := -43.6
	# coral: rooms, chimneys and roofs that make every line a crooked one
	c.block(Vector2(10, -17), Vector2(16, 3)); c.block(Vector2(23, -28), Vector2(3, 11)); c.block(Vector2(34, y), Vector2(3, 17)); c.block(Vector2(34, -14), Vector2(3, 10))
	c.block(Vector2(37, -29.6), Vector2(14, 3)); c.block(Vector2(48, -22), Vector2(3, 14)); c.block(Vector2(60, y), Vector2(3, 20)); c.block(Vector2(51, -12), Vector2(20, 3))
	c.block(Vector2(72, -36), Vector2(3, 18)); c.block(Vector2(75, -21), Vector2(16, 3)); c.block(Vector2(88, y), Vector2(3, 14)); c.block(Vector2(98, -34), Vector2(3, 22)); c.block(Vector2(101, -15), Vector2(12, 3)); c.block(Vector2(110, -30), Vector2(12, 3))
	for q: Vector2 in [Vector2(23, y), Vector2(77.4, -18), Vector2(49.4, y), Vector2(112, -27)]: c.checkpoint(q)      # one by every bell
	c.bell(Vector2(18, y), "tune", 0, 4); c.bell(Vector2(82, -18), "tune", 1, 4); c.bell(Vector2(44, y), "tune", 2, 4); c.bell(Vector2(115, -27), "tune", 3, 4)
	for v: Vector2 in [Vector2(29, y), Vector2(18, -14), Vector2(54, y), Vector2(60, -9), Vector2(67, y), Vector2(80, y), Vector2(94, y), Vector2(107, -12), Vector2(118, y), Vector2(42, -26.6)]: c.vent(v)
	for q: Array in [[30, -34, 30, -20, 4.0], [43, -20, 43, -10, 3.4], [56, -36, 56, -18, 4.4], [68, -30, 68, -16, 3.8], [82, -40, 82, -28, 3.6], [94, -30, 94, -14, 4.2], [105, -38, 105, -22, 3.8], [22, -36, 12, -30, 4.0]]:
		c.hazard_move(Vector2(q[0], q[1]), Vector2(q[2], q[3]), q[4])
	for q: Vector2 in [Vector2(16, -8), Vector2(56, -6), Vector2(78, -32), Vector2(106, -20)]: c.creature("flutter", q)
	c.medal(Vector2(13, -24)); c.medal(Vector2(43, -34)); c.medal(Vector2(66, -40)); c.medal(Vector2(86, -10)); c.medal(Vector2(119, -36))
	for o: Vector2 in [Vector2(29, -8), Vector2(43, -6), Vector2(66, -6), Vector2(94, -8), Vector2(116, -8), Vector2(54, -26), Vector2(30, -26), Vector2(68, -24), Vector2(82, -26), Vector2(105, -30), Vector2(94, -38), Vector2(50, -39), Vector2(26, -40)]: Halo.rings(c, [o.x, o.y])
	c.dust_line(Vector2(-10, 0.9), Vector2(4, 0.9), 7)
	c.land(Vector2(122, 0), 8.0); c.flat(38)
	c.checkpoint(Vector2(126, 0))
	c.door(Vector2(133, 0), Vector2(1.6, 18), "tune", 4)
	c.w.kill_y = -60.0
	c.via(Vector2(18, y + 0.6), "tune", 1); c.via(Vector2(82, -17.4), "tune", 2); c.via(Vector2(44, y + 0.6), "tune", 3); c.via(Vector2(115, -26.4), "tune", 4); c.via(Vector2(126, 0.5))
	return Halo.finish(c, 12.0)

## 3. A drowned tower. You decide how deep the water is, and it carries you up or lets you in.
static func choir() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_little(Vector2(-32.6, 0))
	c.flat(33)
	c.checkpoint(Vector2(-12, 0))
	c.sign_at(Vector2(-14, 5.6), "The levers set the water. Three voices open the choir")
	c.block(Vector2(-1, -7), Vector2(40, 7)); c.block(Vector2(-1.4, 5.4), Vector2(1.4, 55)); c.block(Vector2(36, 0), Vector2(1.4, 43.4)); c.block(Vector2(36, 50), Vector2(1.4, 10.4))
	for f in 4: c.hall(Vector2(-1.4, f * 15.0), Vector2(38.8, 15.0), "stone")
	c.tank(Vector2(0, -0.2), 36.0, "deep", [1.0, 15.2, 29.6, 43.6], 4.0)
	c.w.air = 14.0
	c.checkpoint(Vector2(6, 0)); c.lever(Vector2(31, 0), "deep", 4, 1); c.vent(Vector2(18, 0)); c.vent(Vector2(2.4, 0))
	# the first voice hangs in a cage only open from below
	c.ceiling(Vector2(13, 11.4), Vector2(10, 1.2)); c.block(Vector2(13, 6.4), Vector2(1.2, 5.0)); c.block(Vector2(21.8, 6.4), Vector2(1.2, 5.0))
	c.key(Vector2(18, 9.4), "voice"); c.hazard_move(Vector2(9, 3), Vector2(9, 12), 3.6); c.hazard_move(Vector2(27, 12), Vector2(27, 3), 3.6)
	# first gallery: up on one side, back down on the other
	c.block(Vector2(0, 13.4), Vector2(8, 1.4)); c.lever(Vector2(2.4, 14.8), "deep", 4, 2); c.checkpoint(Vector2(6, 14.8))
	c.block(Vector2(28, 13.4), Vector2(8, 1.4)); c.lever(Vector2(33.6, 14.8), "deep", 4, 0); c.vent(Vector2(30, 14.8))
	c.medal(Vector2(34.4, 8.0))
	# second gallery: a gate of thorns that turns, and the second voice behind a wall you can only pass dry
	c.ceiling(Vector2(8, 21.6), Vector2(11, 1.4)); c.lance(Vector2(23.4, 22.4), 4.0, 5.0, 2)
	c.block(Vector2(28, 18.6), Vector2(1.4, 9.4)); c.key(Vector2(33, 20.4), "voice"); c.platform(Vector2(31.4, 19.6), 3.4); c.platform(Vector2(30, 17.0), 3.0)
	c.block(Vector2(28, 28), Vector2(8, 1.4)); c.lever(Vector2(33.6, 29.4), "deep", 4, 1); c.checkpoint(Vector2(30.4, 29.4))
	c.block(Vector2(0, 28), Vector2(9, 1.4)); c.lever(Vector2(6.6, 29.4), "deep", 4, 3); c.checkpoint(Vector2(3, 29.4)); c.vent(Vector2(1.6, 29.4))
	c.medal(Vector2(13.4, 25.2))
	# the loft: the third voice needs a high tide, a breath and a steady hand
	c.steps(Vector2(0, 0), [11, 32.2, 3.4, 17, 35.0, 3.4]); c.medal(Vector2(18.6, 39.4), Vector2(3, 29.4))
	c.ceiling(Vector2(4, 40.4), Vector2(24, 1.4)); c.block(Vector2(4, 34.4), Vector2(1.4, 6.0)); c.key(Vector2(7.4, 38.4), "voice")
	for i in 3: c.hazard_move(Vector2(11.5 + i * 6.0, 33.0), Vector2(11.5 + i * 6.0, 39.4), 2.8 + i * 0.3)
	c.block(Vector2(28, 42.0), Vector2(8, 1.4)); c.checkpoint(Vector2(30, 43.4)); c.vent(Vector2(31, 29.4))
	c.door(Vector2(36, 43.4), Vector2(1.4, 6.6), "voice", 3)
	c.medal(Vector2(2.4, 48.4)); c.platform(Vector2(1, 45.0), 3.4)
	c.medal(Vector2(33.4, 2.6 + 22.0))
	for o: Vector2 in [Vector2(6, 9), Vector2(30, 6), Vector2(18, 4), Vector2(4, 20), Vector2(13, 18), Vector2(23, 26.6), Vector2(4, 24.6), Vector2(24, 32), Vector2(32, 34), Vector2(32, 39), Vector2(2.4, 36), Vector2(16, 45)]: Halo.rings(c, [o.x, o.y])
	c.dust_line(Vector2(-30, 0.9), Vector2(-4, 0.9), 10)
	c.land(Vector2(37.4, 43.4), 20.0); c.flat(36)
	c.via(Vector2(6, 0.5)); c.via(Vector2(31, 0.6), "deep", 1); c.via(Vector2(18, 9.4), "voice", 1); c.via(Vector2(6, 15.3)); c.via(Vector2(31.4, 15.3)); c.via(Vector2(33, 20.4), "voice", 2); c.via(Vector2(6, 15.3)); c.via(Vector2(2.4, 15.4), "deep", 2)
	c.via(Vector2(3, 29.9)); c.via(Vector2(6.6, 30), "deep", 3); c.via(Vector2(7.4, 38.4), "voice", 3); c.via(Vector2(2.6, 45.5)); c.via(Vector2(30, 43.9))
	return Halo.finish(c, 12.0)

## 4. An iron mine in three storeys: right along the roof, back left beneath it, and right again at the bottom.
static func ironvein() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_steps(Vector2(-32.6, 0))
	c.flat(38)
	c.checkpoint(Vector2(-12, 0))
	c.sign_at(Vector2(-10, 5.6), "With the Magnet, jump up to the iron and walk on it")
	c.row(Vector2(-6, 3.0), "bMb")
	c.hall(Vector2(4, -41), Vector2(104, 52), "cave", -7.0)
	# storey one: thorns below, iron above, and stampers in between
	c.block(Vector2(4, -7), Vector2(82, 1.6)); c.block(Vector2(98, -36), Vector2(9, 48))
	for i in 24: c.hazard(Vector2(9 + i * 3.1, -4.9), 0.6)
	c.iron(Vector2(-1, 6.6), Vector2(24, 1.6)); c.iron(Vector2(27, 8.4), Vector2(16, 1.6)); c.iron(Vector2(47, 6.6), Vector2(18, 1.6)); c.iron(Vector2(69, 7.6), Vector2(18, 1.6))
	c.hazard(Vector2(14, 5.9)); c.hazard_move(Vector2(35, 7.6), Vector2(35, 3.6), 2.2); c.hazard(Vector2(53, 5.9)); c.hazard(Vector2(59.5, 5.9)); c.hazard_move(Vector2(77, 6.8), Vector2(77, 2.6), 2.0)
	c.platform(Vector2(43, 1.0), 4.0); c.row(Vector2(43.4, 4.2), "M"); c.checkpoint(Vector2(44, 1.0))
	c.medal(Vector2(45, -1.6)); c.platform(Vector2(65.2, 1.6), 3.4)
	c.block(Vector2(86, -4.6), Vector2(6, 1.6)); c.key(Vector2(88, -3.0), "ore"); c.checkpoint(Vector2(90.4, -3.0))
	# storey two: back to the left. Belts of stampers, with iron over the pits
	c.block(Vector2(76, -21), Vector2(22, 1.6)); c.checkpoint(Vector2(93, -19.4)); c.row(Vector2(88, -16.4), "?M?")
	for i in 3: c.stamper(Vector2(84 - i * 3.6, -13.6), 5.6, 2.4, i * 0.5)
	c.iron(Vector2(48, -13.4), Vector2(28, 1.6)); c.hazard(Vector2(70, -14.1)); c.hazard_move(Vector2(62, -14.4), Vector2(62, -18.4), 2.0); c.hazard(Vector2(54, -14.1))
	c.medal(Vector2(58, -20.4)); c.crumble(Vector2(56.2, -21.6), 3.6)
	c.block(Vector2(36, -21), Vector2(12, 1.6)); c.checkpoint(Vector2(45, -19.4)); c.row(Vector2(40, -16.4), "?M?")
	c.iron(Vector2(14, -13.4), Vector2(22, 1.6)); c.lance(Vector2(25, -17.4), 3.0, 4.4, 2)
	c.block(Vector2(4, -21), Vector2(10, 1.6)); c.key(Vector2(9, -19.4), "ore"); c.checkpoint(Vector2(11.4, -19.4))
	c.medal(Vector2(5.4, -14.6)); c.block(Vector2(-5, -42), Vector2(9, 39.4))
	for i in 9: c.hazard(Vector2(15.4 + i * 2.5, -23.4), 0.6)      # thorns in the pits: no dropping past a storey
	for i in 11: c.hazard(Vector2(49.4 + i * 2.5, -23.8), 0.6)
	# storey three: the magnet and the floor take turns
	c.block(Vector2(-5, -41), Vector2(28, 5)); c.checkpoint(Vector2(18, -36)); c.row(Vector2(12, -33), "?M?")
	c.iron(Vector2(20, -29.4), Vector2(16, 1.6)); c.block(Vector2(38, -41), Vector2(6, 5)); c.iron(Vector2(44, -29.4), Vector2(14, 1.6)); c.block(Vector2(60, -41), Vector2(6, 5)); c.iron(Vector2(66, -29.4), Vector2(20, 1.6))
	c.hazard_move(Vector2(29, -30.2), Vector2(29, -34.6), 1.9); c.hazard_move(Vector2(51, -34.6), Vector2(51, -30.2), 1.9); c.hazard(Vector2(72, -30.1)); c.hazard(Vector2(79, -30.1))
	c.creature("shellback", Vector2(63, -36)); c.checkpoint(Vector2(41, -36)); c.row(Vector2(39.4, -33), "M"); c.checkpoint(Vector2(61.4, -36)); c.row(Vector2(62, -32.8), "M")
	c.medal(Vector2(76, -37.6)); c.platform(Vector2(73.6, -39.0), 4.4)
	c.medal(Vector2(95.6, -8.8))
	c.block(Vector2(107, -31), Vector2(10, 43))
	c.land(Vector2(86, -40), 14.0); c.flat(66); c.checkpoint(Vector2(92, -40)); c.key(Vector2(96, -40), "ore")
	c.block(Vector2(98, -36), Vector2(9, 4)); c.door(Vector2(107, -40), Vector2(1.6, 9.4), "ore", 3)
	for a: Array in [[2, 22], [28, 42], [48, 64], [70, 86]]: c.dust_line(Vector2(a[0], 5.0), Vector2(a[1], 5.6), 8)
	for a: Array in [[74, 50], [34, 16]]: c.dust_line(Vector2(a[0], -15), Vector2(a[1], -15), 9)
	for a: Array in [[22, 35], [45, 57], [68, 85]]: c.dust_line(Vector2(a[0], -31), Vector2(a[1], -31), 8)
	Halo.rings(c, [-20, 3, 95, -14, 8, -26, 90, -34, 7, -31])
	c.w.kill_y = -56.0
	c.via(Vector2(88, -2.4), "ore", 1); ways(c, [Vector2(93, -19.4), Vector2(45, -19.4)]); c.via(Vector2(9, -18.8), "ore", 2); ways(c, [Vector2(18, -36), Vector2(41, -36), Vector2(61.4, -36), Vector2(92, -40)]); c.via(Vector2(96, -39.4), "ore", 3)
	return Halo.finish(c, 14.0)

## 5. A chimney of ice with the melt coming up it. Six ways to climb, and no time to think about any of them.
static func thaw() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_full(Vector2(-32.6, 0))
	c.flat(66)
	c.checkpoint(Vector2(-10, 0))
	c.sign_at(Vector2(-12, 5.6), "It is melting. Climb!")
	c.block(Vector2(-9, 8), Vector2(9, 112)); c.block(Vector2(28, 0), Vector2(9, 113))
	c.hall(Vector2(-5, -2), Vector2(38, 104), "ice", -6.5)
	c.checkpoint(Vector2(5, 0))
	c.steps(Vector2.ZERO, [9, 2.8, 4, 16, 5.6, 4, 22.6, 8.4, 4, 15, 11.2, 3.6, 8, 14.0, 3.6, 1, 16.8, 4])      # a stair
	c.block(Vector2(7, 18.2), Vector2(8, 1.4)); c.checkpoint(Vector2(10, 19.6))
	for i in 5: c.crumble(Vector2(16.6 + (i % 2) * 6.6, 21.6 + i * 2.7), 3.2)                                       # that crumbles
	c.block(Vector2(8, 34.2), Vector2(9, 1.4)); c.checkpoint(Vector2(12, 35.6))
	c.mover(Vector2(4, 36.0), Vector2(4, 45.6), 4.0, 3.4); c.mover(Vector2(11, 54.4), Vector2(11, 45.0), 4.4, 3.4)     # two lifts
	c.hazard_move(Vector2(7.6, 44.4), Vector2(7.6, 49.6), 2.0)
	c.block(Vector2(15.4, 52.8), Vector2(12.6, 1.4)); c.checkpoint(Vector2(18, 54.2))
	c.block(Vector2(19.4, 58.4), Vector2(2.2, 12.6)); c.hazard(Vector2(21.9, 64.4), 0.5); c.hazard(Vector2(27.7, 61), 0.5)      # a crack
	c.block(Vector2(10, 69.6), Vector2(9.4, 1.4)); c.checkpoint(Vector2(13, 71))
	c.cap(Vector2(11.4, 72.4), 34.0, 2.0)
	c.crumble(Vector2(3.4, 82), 3.4); c.crumble(Vector2(16.6, 84), 3.4); c.crumble(Vector2(8.6, 86.6), 3.4)
	c.block(Vector2(18, 87.6), Vector2(10, 1.4)); c.checkpoint(Vector2(24, 89))
	c.steps(Vector2.ZERO, [22.4, 92.0, 3.0, 15.4, 94.8, 3.0, 8.4, 97.6, 3.0, 1.0, 100.4, 3.4, 8.0, 103.2, 3.0])
	for i in 3: c.hazard_move(Vector2(19.6 - i * 7.0, 92 + i * 3.0), Vector2(19.6 - i * 7.0, 99 + i * 3.0), 2.1)
	c.steps(Vector2.ZERO, [15, 106, 3.4, 21.6, 109, 3.4])
	c.medal(Vector2(2.4, 5.4)); c.medal(Vector2(4.4, 25.0)); c.platform(Vector2(1.6, 22.2), 3.4); c.medal(Vector2(25.6, 40)); c.crumble(Vector2(20.4, 37.4), 3.4); c.medal(Vector2(24.6, 74.6)); c.crumble(Vector2(22.8, 72.4), 3.6); c.medal(Vector2(25.6, 101)); c.platform(Vector2(23.8, 97.2), 3.6)
	c.dust_line(Vector2(-8, 0.9), Vector2(8, 0.9), 8); c.dust_line(Vector2(11, 4), Vector2(24.6, 9.6), 7); c.dust_line(Vector2(17, 12.6), Vector2(3, 18.2), 7)
	c.dust_line(Vector2(18, 23), Vector2(24, 34), 8); c.dust_line(Vector2(4, 38), Vector2(4, 48), 8); c.dust_line(Vector2(11, 47), Vector2(11, 57), 8); c.dust_line(Vector2(24.7, 56), Vector2(24.7, 71), 11)
	c.dust_line(Vector2(11.4, 75), Vector2(11.4, 85), 8); c.dust_line(Vector2(23.8, 93.2), Vector2(3, 101.6), 12); c.dust_line(Vector2(9.4, 104.4), Vector2(23.4, 110.2), 8)
	Halo.rings(c, [14, 26, 20, 47, 6, 65, 24, 81])
	c.rising(-5.0, 2.5, 116.0, 8.0, -1.0, 29.0)
	c.land(Vector2(28, 113), 20.0); c.flat(38); c.checkpoint(Vector2(34, 113))
	ways(c, [Vector2(5, 0), Vector2(10, 19.6), Vector2(12, 35.6), Vector2(18, 54.2), Vector2(13, 71), Vector2(24, 89), Vector2(9.4, 103.2), Vector2(34, 113)])
	return Halo.finish(c, 12.0)

## 6. A long ride on a swimming ray. It never stops; everything it swims through is your problem.
static func ray_road() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(26)
	c.checkpoint(Vector2(4, 0))
	c.sign_at(Vector2(3, 5.6), "Step onto its back, and stay there")
	c.raft([Vector2(15.5, 0), Vector2(40, 2), Vector2(62, -3), Vector2(86, 3), Vector2(108, 0)] as Array[Vector2], 7.4, 7.0, "ray")
	for i in 6: c.hazard(Vector2(30 + i * 12.0, [2.6, 3.4, 1.0, 0.6, 5.0, 3.6][i]))
	c.hazard_move(Vector2(48, 6.6), Vector2(48, 1.4), 2.0); c.hazard_move(Vector2(98, 7.0), Vector2(98, 2.4), 2.0)
	c.block(Vector2(70, 2.4), Vector2(3, 8))                          # swim under this, or go round over it
	c.medal(Vector2(37, 5.4)); c.dust_line(Vector2(22, 2.4), Vector2(104, 3.4), 26, 0.6)
	c.block(Vector2(114, -2), Vector2(13, 2)); c.checkpoint(Vector2(119, 0)); c.row(Vector2(120, 3.0), "?P?")
	# two rays: change from one to the other in the middle
	c.raft([Vector2(130.5, 0), Vector2(156, 5), Vector2(176, 1), Vector2(200, -12)] as Array[Vector2], 7.8, 7.0, "ray")
	c.raft([Vector2(168, 8), Vector2(188, 10), Vector2(212, 6), Vector2(234, 9)] as Array[Vector2], 7.4, 7.0, "ray")
	c.steps(Vector2(0, 0), [171.4, 5.0, 3.0])
	for q: Vector2 in [Vector2(143, 5.4), Vector2(150, 7.4), Vector2(160, 7.0), Vector2(182, 12.6), Vector2(190, 13.0), Vector2(199, 11.0), Vector2(207, 9.8), Vector2(222, 10.4)]: c.hazard(q)
	c.hazard_move(Vector2(214, 13.4), Vector2(214, 8.0), 2.1); c.creature("flutter", Vector2(195, 15))
	c.medal(Vector2(165.5, 7.0), Vector2(119, 0)); c.medal(Vector2(237, 13.4)); c.crumble(Vector2(235.6, 10.6), 3.0); c.dust_line(Vector2(135, 3), Vector2(166, 8), 12, 0.5); c.dust_line(Vector2(174, 11), Vector2(232, 11.4), 18, -0.3)
	c.block(Vector2(240, 6), Vector2(13, 2)); c.checkpoint(Vector2(245, 8)); c.row(Vector2(246, 11), "?P?")
	# the last ray dives through a wreck of broken rock, and turns back on itself
	c.raft([Vector2(256.5, 8), Vector2(280, 0), Vector2(306, 0), Vector2(315, 9)] as Array[Vector2], 8.0, 7.0, "ray")
	c.block(Vector2(319.4, 6.4), Vector2(7, 2.6)); c.checkpoint(Vector2(321.6, 9))      # a rock to catch his breath on; the next ray waits beyond it
	c.raft([Vector2(331.7, 9), Vector2(328.8, 14), Vector2(317, 15.4), Vector2(300, 17), Vector2(280, 17), Vector2(270, 25), Vector2(296, 30), Vector2(330, 28)] as Array[Vector2], 8.0, 7.0, "ray")
	c.block(Vector2(284, 4.4), Vector2(12, 7.4)); c.hazard(Vector2(290, 0.8)); c.hazard(Vector2(301, 1.0)); c.hazard_move(Vector2(311, 11), Vector2(311, 4.6), 2.2)
	c.hazard(Vector2(292, 17.8)); c.hazard_move(Vector2(285, 23), Vector2(285, 18), 1.9); c.hazard(Vector2(276, 21.6)); c.hazard(Vector2(286, 28.8)); c.hazard_move(Vector2(302, 36), Vector2(302, 30.6), 2.0); c.hazard(Vector2(314, 29.8)); c.hazard(Vector2(322, 29.4))
	c.medal(Vector2(268, 8.0), Vector2(245, 8)); c.medal(Vector2(334, 21.8)); c.block(Vector2(329.8, 18.6), Vector2(5.8, 1.6)); c.cap(Vector2(331.2, 21.6), 34.0, 2.2)
	c.dust_line(Vector2(262, 8), Vector2(280, 2), 7); c.dust_line(Vector2(300, 2.6), Vector2(318, 11), 8); c.dust_line(Vector2(312, 14.4), Vector2(282, 19), 9); c.dust_line(Vector2(274, 27.4), Vector2(328, 31.4), 18, 0.5)
	c.land(Vector2(336, 28), 16.0); c.flat(38); c.checkpoint(Vector2(341, 28))
	Halo.rings(c, [119, 5.6, 245, 13.6])
	c.w.kill_y = -26.0
	ways(c, [Vector2(4, 0), Vector2(40, 2), Vector2(62, -3), Vector2(86, 3), Vector2(119, 0), Vector2(156, 5), Vector2(188, 10), Vector2(212, 6), Vector2(245, 8), Vector2(280, 0), Vector2(306, 0), Vector2(321.6, 9), Vector2(300, 17), Vector2(270, 25), Vector2(341, 28)])
	return Halo.finish(c, 13.0)

## 7. Down through the shells of the core, each with its lock on the clock, to what sleeps in it.
static func cold_heart() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-34, 0))
	c.nook_full(Vector2(-32.6, 0))
	c.flat(40)
	c.checkpoint(Vector2(-8, 0))
	c.shaft(6, 46, -66, -7, 9.0); c.block(Vector2(-3, -7.2), Vector2(9, 6.5)); c.block(Vector2(46, -8), Vector2(9, 20))
	# shell one: a floor with one hatch, opened from the far side
	c.block(Vector2(6, -14), Vector2(24, 1.6)); c.door(Vector2(30, -14), Vector2(6, 1.6), "h1"); c.block(Vector2(36, -14), Vector2(10, 1.6))
	c.checkpoint(Vector2(10, -12.4)); c.timer(Vector2(43.6, -12.4), "h1", 3.4)
	c.steps(Vector2.ZERO, [14, -9.8, 3.4, 20, -7.2, 3.4]); c.stamper(Vector2(26, -4.6), 6.0, 2.2, 0.0); c.stamper(Vector2(39, -4.6), 6.0, 2.2, 1.1); c.medal(Vector2(21.6, -2.8))
	# shell two: the hatch is on the other side now, and the clock is meaner
	c.block(Vector2(6, -30), Vector2(4, 1.6)); c.door(Vector2(10, -30), Vector2(6, 1.6), "h2"); c.block(Vector2(16, -30), Vector2(30, 1.6))
	c.checkpoint(Vector2(33, -28.4)); c.timer(Vector2(43.6, -20.0), "h2", 5.4); c.platform(Vector2(41.6, -20.0), 4.4); c.steps(Vector2.ZERO, [37.6, -25.6, 3.4, 34.6, -22.8, 3.4])
	c.hazard_move(Vector2(29, -27.8), Vector2(29, -22.4), 1.9); c.hazard_move(Vector2(22.4, -22.4), Vector2(22.4, -27.8), 1.9); c.creature("shellback", Vector2(18, -28.4)); c.medal(Vector2(8, -20.6), Vector2(33, -28.4)); c.platform(Vector2(12.6, -25.4), 3.0)
	# shell three: beams on the beat, and a hatch between them
	c.block(Vector2(6, -48), Vector2(15, 1.6)); c.door(Vector2(21, -48), Vector2(6, 1.6), "h3", 2); c.block(Vector2(27, -48), Vector2(19, 1.6))
	c.checkpoint(Vector2(9, -46.4)); c.key(Vector2(8, -37.0), "h3"); c.key(Vector2(44, -37.0), "h3")
	c.steps(Vector2.ZERO, [12, -43.6, 3.4, 6.4, -40.6, 3.4, 36.6, -43.6, 3.4, 42.0, -40.6, 3.4])
	for i in 3: c.lance(Vector2(18.6 + i * 6.0, -33.0), 13.0, 0.0, 1, -PI / 2.0, 2.4, 1.1, i * 0.8)
	c.medal(Vector2(24, -39.4), Vector2(9, -46.4)); c.platform(Vector2(22.4, -43.4), 3.2)
	c.dust_line(Vector2(8, -2), Vector2(8, -12), 6); c.dust_line(Vector2(33, -15), Vector2(33, -27), 8); c.dust_line(Vector2(13, -31), Vector2(13, -45), 8); c.dust_line(Vector2(24, -49), Vector2(24, -64), 9)
	Halo.rings(c, [33, -9, 14, -19, 40, -17, 26, -24, 10, -34, 42, -33, 30, -57, 16, -57])
	c.land(Vector2(-4, -70), 0.0); c.flat(60); c.block(Vector2(-4, -70), Vector2(10, 10)); c.checkpoint(Vector2(40, -70)); c.row(Vector2(34, -67), "bPb")
	c.block(Vector2(46, -60), Vector2(9, 8))
	c.boss(c.at, 40.0, 1, 5, "The Cold Heart")
	Halo.rings(c, [74, -62, 84, -62]); c.medal(Vector2(66, -61.4)); c.platform(Vector2(63.6, -65.4), 4.4)
	c.flat(40); c.flat(40)
	c.medal(Vector2(84, -61.4)); c.platform(Vector2(81.6, -65.4), 4.4)
	c.w.kill_y = -86.0
	c.via(Vector2(10, -11.9)); c.via(Vector2(33, -27.9)); c.via(Vector2(43.6, -19.4), "h2", 1); c.via(Vector2(9, -45.9)); c.via(Vector2(8, -36.4), "h3", 1); c.via(Vector2(44, -36.4), "h3", 2); c.via(Vector2(40, -69.5))
	return Halo.finish(c, 12.0)

## Secret. Nothing but geysers over the dark: read them, ride them, and never miss one.
static func tail() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-14, 0))
	c.flat(26)
	c.checkpoint(Vector2(4, 0))
	c.sign_at(Vector2(3, 5.6), "Ride the breath of the comet")
	var x := 12.0
	var y := 0.0
	var k := 0
	for part in 4:
		for i: int in [3, 4, 4, 5][part]:
			var up: float = [15.0, 18.0, 16.0, 20.0][part]
			c.geyser(Vector2(x + 3, y - 14), Vector2(5.0, up + 16), Vector2(0, 14.0), [3.2, 3.0, 2.8, 2.6][part], [2.2, 1.9, 1.7, 1.5][part], k * 0.8)
			c.dust_line(Vector2(x + 5.5, y), Vector2(x + 5.5, y + 9), 5)
			if part > 0: c.hazard_move(Vector2(x + 10, y + 1), Vector2(x + 10, y + 11), 2.6 + (k % 3) * 0.3)
			if part == 2: c.crumble(Vector2(x + 8.8, y + 4.0), 2.6)
			x += 10.0; y += [1.5, 2.5, -1.0, 3.0][part]
			k += 1
		c.medal(Vector2(x - 4.5, y + [13.0, -7.0, 13.0, 14.0][part]))
		if part == 1: c.block(Vector2(x - 6.8, y - 10.6), Vector2(4.6, 1.6)); c.cap(Vector2(x - 4.6, y - 7.6), 32.0, 2.0)
		c.block(Vector2(x + 1, y - 0.8), Vector2(9, 1.8)); c.checkpoint(Vector2(x + 5, y + 1.0))
		x += 11.0
	# the plume: one great breath that swings from side to side
	for i in 4: c.wind(Vector2(x + 2 + i * 1.0, y + i * 9.0), Vector2(7, 9), Vector2(3.0 if i % 2 == 0 else -3.0, 14.0))
	c.hazard(Vector2(x + 4, y + 12)); c.hazard(Vector2(x + 9, y + 21)); c.hazard(Vector2(x + 4.4, y + 28))
	c.medal(Vector2(x + 1.0, y + 32)); c.dust_line(Vector2(x + 6, y + 2), Vector2(x + 7, y + 34), 16)
	c.land(Vector2(x + 14, y + 34), 14.0); c.flat(38); c.checkpoint(Vector2(x + 18, y + 34))
	Halo.rings(c, [0, 3.4])
	c.w.kill_y = -24.0
	for q in c.w.checkpoints: c.via(q.pos + Vector2(0, 0.5))
	return Halo.finish(c, 12.0)
