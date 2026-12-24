class_name WorldTwo
extends RefCounted
## World 2, The Sunken Comet: ice above, a hidden ocean inside, and something burning at the core.

const LEVELS: Array[String] = ["Frostfall", "Bell Reef", "The Drowned Choir", "Ironvein", "The Cold Heart"]

static func build(i: int) -> WorldSim:
	var w: WorldSim = [frostfall, bell_reef, drowned_choir, ironvein, cold_heart][i].call()
	w.name = LEVELS[i]
	return w

## A basin full of water between two slopes. Returns its floor as a box: position is the left end.
static func _pool(c: Course, deep: float, length: float, push := Vector2.ZERO) -> Rect2:
	var a := c.at
	c.hill(12, -deep)
	var foot := c.at
	c.flat(length)
	c.hill(12, deep)
	c.water(Vector2(a.x + 1.0, foot.y - 2.0), Vector2(length + 22.0, deep + 0.8), push)
	return Rect2(foot, Vector2(length, deep))

## Level 1: ropes of light, a first swim, a wind that lifts you.
static func frostfall() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(38)
	c.dust_line(Vector2(7, 0.9), Vector2(17, 0.9), 6)
	c.row(Vector2(19, 3.0), "?P?")
	c.creature("trundler", Vector2(24, 0))
	var x := c.at.x
	c.sign_at(Vector2(x - 9, 5.4), "Ropes of light: jump into one, swing, then jump off")
	c.rope(Vector2(x + 7.5, 9.4), 6.4)      # the first rope hangs low over a short gap
	c.dust_line(Vector2(x + 11, 5.0), Vector2(x + 16, 3.4), 4)
	c.gap(16)
	c.flat(24)
	c.checkpoint(c.at + Vector2(-20, 0))
	c.creature("shellback", c.at + Vector2(-8, 0))
	c.sign_at(c.at + Vector2(-9, 5.4), "In water, each jump is a stroke  ·  hold down to dive")
	var q := _pool(c, 9.0, 34.0)
	c.medal(q.position + Vector2(17, 1.6))
	c.dust_line(q.position + Vector2(4, 4.5), q.position + Vector2(30, 4.5), 9, 1.0)
	c.creature("flutter", q.position + Vector2(10, 4.0))
	c.creature("flutter", q.position + Vector2(25, 5.0))
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	x = c.at.x
	c.rope(Vector2(x + 7.5, 9.8), 6.6)
	c.rope(Vector2(x + 23.0, 11.2), 6.6)
	c.medal(Vector2(x + 15.0, 8.0))
	c.gap(34, 1)
	c.moonlock(3)
	c.flat(28)
	x = c.at.x
	c.creature("trundler", Vector2(x - 18, 1)); c.creature("trundler", Vector2(x - 14, 1))
	for i in 3: c.block(Vector2(x - 9 + i * 1.8, 1), Vector2(1.8, 1.3 * (i + 1)))
	c.medal(Vector2(x - 4.5, 8.8))
	c.hill(32, -13); c.booster(c.at + Vector2(1, 0), 27); c.flat(5)
	c.loop(6)
	c.flat(16)
	c.checkpoint(c.at + Vector2(-5, 0))
	x = c.at.x
	var y := c.at.y
	for i in 4: c.crumble(Vector2(x + 1.8 + i * 5.4, y + 0.6 + (i % 2) * 0.8), 3.2)
	c.gap(23)
	c.flat(16)
	c.checkpoint(c.at + Vector2(-12, 0))
	x = c.at.x
	c.wind(Vector2(x + 0.5, y - 6), Vector2(10, 23), Vector2(0, 13))      # up the chimney
	c.dust_line(Vector2(x + 5, y + 2), Vector2(x + 5, y + 14), 7)
	c.platform(Vector2(x - 5.5, y + 13.5), 4.5)
	c.medal(Vector2(x - 3.2, y + 15.2))
	c.gap(11, 14)
	c.flat(24)
	c.checkpoint(c.at + Vector2(-20, 0))
	c.creature("shellback", c.at + Vector2(-8, 0))
	c.row(c.at + Vector2(-15, 3.0), "b?b")
	x = c.at.x; y = c.at.y
	for i in 3: c.rope(Vector2(x + 7.5 + i * 15.5, y + 9.8 + (i % 2) * 1.0), 6.6)
	c.medal(Vector2(x + 30.6, y + 8.2))
	c.gap(50)
	c.moonlock(0)
	c.flat(46)
	WorldOne._thorns(c, -32.0, 2.6)
	c.w.kill_y = -32.0
	c.bend(40, 110, 28); c.bend(230, 300, -40)
	c.w.theme = "frost"
	return WorldOne._finish(c)

## Level 2: down into the warm sea under the ice. Almost all of it is swimming.
static func bell_reef() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(32)
	c.dust_line(Vector2(6, 0.9), Vector2(14, 0.9), 5)
	c.creature("trundler", Vector2(16, 0))
	c.checkpoint(c.at + Vector2(-6, 0))
	var top := c.at.x
	c.hill(16, -14); c.flat(40)
	var x := c.at.x
	var y := -14.0
	c.row(Vector2(x - 30, y + 3.2), "?5?")
	c.creature("flutter", Vector2(x - 22, y + 5)); c.creature("flutter", Vector2(x - 12, y + 8))
	c.dust_line(Vector2(x - 34, y + 7), Vector2(x - 10, y + 7), 9, 1.5)
	c.ceiling(Vector2(x - 20, y + 4.2), Vector2(9, 1.4))      # a shelf with a star tucked beneath
	c.medal(Vector2(x - 15.5, y + 1.6))
	c.checkpoint(Vector2(x - 6, y))
	c.hill(10, -8); c.flat(34)      # deeper: a tunnel under a roof of coral
	x = c.at.x; y = c.at.y
	c.ceiling(Vector2(x - 32, y + 7.0), Vector2(30, 3.0))
	c.hazard_move(Vector2(x - 24, y + 0.8), Vector2(x - 24, y + 6.0), 3.4)
	c.hazard_move(Vector2(x - 14, y + 6.0), Vector2(x - 14, y + 0.8), 3.4)
	c.dust_line(Vector2(x - 28, y + 3), Vector2(x - 6, y + 3), 9)
	c.medal(Vector2(x - 19, y + 11.8))      # over the roof, not under it
	c.checkpoint(Vector2(x - 1, y))
	c.gap(26, 4)      # across the trench
	c.creature("flutter", Vector2(x + 8, y + 5)); c.creature("flutter", Vector2(x + 17, y + 3))
	c.medal(Vector2(x + 13, y - 1.6))
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	y = c.at.y
	x = c.at.x
	c.flat(44)      # a bell-shaped hall
	for i in 3:
		c.platform(Vector2(x + 6 + i * 12, y + 4.0 + (i % 2) * 4.0), 5.0)
		c.creature("flutter", Vector2(x + 12 + i * 10, y + 7.0 - (i % 2) * 3.0))
	c.medal(Vector2(x + 20.5, y + 12.5))
	c.hazard(Vector2(x + 17, y + 11)); c.hazard(Vector2(x + 24, y + 11))
	var deep := c.at.x
	c.checkpoint(c.at + Vector2(-4, 0))
	c.hill(26, -y)      # and up into the air again
	c.water(Vector2(top + 1.0, -34), Vector2(c.at.x - top - 3.0, 32.6))
	c.flat(16)
	c.checkpoint(c.at + Vector2(-12, 0))
	c.moonlock(4)
	c.flat(20)
	c.creature("shellback", c.at + Vector2(-8, 0))
	var q := _pool(c, 10.0, 26.0)
	c.medal(q.position + Vector2(13, 2.0))
	for i in 3: c.hazard_move(q.position + Vector2(5 + i * 8.0, 1.0), q.position + Vector2(5 + i * 8.0, 7.5), 3.0 + i * 0.3)
	c.flat(44)
	WorldOne._thorns(c, -30.0, 2.8)
	c.w.kill_y = -36.0
	c.bend(60, 130, -34); c.bend(200, 270, 30)
	c.w.theme = "reef"
	return WorldOne._finish(c)

## Level 3: a flooded cathedral. Currents carry you up its shafts and along its halls.
static func drowned_choir() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(34)
	c.sign_at(Vector2(27, 4.4), "The tide comes and goes")
	c.row(Vector2(14, 3.0), "?P?")
	c.creature("shellback", Vector2(20, 0))
	c.checkpoint(c.at + Vector2(-5, 0))
	var f := _basin(c, 12.0, 46.0, 5.0, 11.0)
	for i in 2: c.block(f + Vector2(13 + i * 18.0, 0), Vector2(2.4, 7.4))      # walls only the high water clears
	c.dust_line(f + Vector2(5, 9.0), f + Vector2(42, 9.0), 12)
	c.medal(f + Vector2(23, 1.2))
	c.creature("flutter", f + Vector2(24, 9.6))
	c.flat(18)
	c.checkpoint(c.at + Vector2(-14, 0))
	var x := c.at.x      # a well: let the water lift you
	c.tide(Vector2(x + 0.5, -8), Vector2(9, 23.6), 7.0, 9.0)
	c.dust_line(Vector2(x + 5, 1), Vector2(x + 5, 13), 7)
	c.gap(10, 14)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.platform(Vector2(x - 6.5, 14.0), 5.0)
	c.medal(Vector2(x + 5.0, -5.4))      # at the bottom of the well
	c.medal(Vector2(x - 4.0, 16.0))
	c.moonlock(1)
	c.flat(10)
	c.checkpoint(c.at + Vector2(-7, 0))
	f = _basin(c, 13.0, 48.0, 5.4, 9.0)      # thorns on the floor for low water, thorns on the roof for high
	c.ceiling(f + Vector2(5, 9.6), Vector2(38, 1.6))
	for i in 4: c.hazard(f + Vector2(9 + i * 9.4, 0.4), 0.7)
	for i in 4: c.hazard(f + Vector2(13.5 + i * 9.4, 9.0), 0.7)
	c.dust_line(f + Vector2(8, 5.0), f + Vector2(40, 5.0), 10)
	c.medal(f + Vector2(24, 12.6))
	c.flat(22)
	c.checkpoint(c.at + Vector2(-18, 0))
	c.moonlock(2)
	c.flat(10)
	c.checkpoint(c.at + Vector2(-7, 0))
	x = c.at.x      # a drowned hall: walk its pillars when it is empty, swim over them when it is full
	var y := c.at.y
	c.tide(Vector2(x + 0.5, y - 16), Vector2(45, 15.4), 4.0, 12.0)
	for i in 4: c.platform(Vector2(x + 3 + i * 11.0, y - [3.0, 7.0, 7.0, 3.0][i]), 5.0)
	c.hazard_move(Vector2(x + 22.5, y - 12.0), Vector2(x + 22.5, y - 2.0), 5.0)
	c.medal(Vector2(x + 23, y - 14.0))
	c.gap(46)
	c.flat(46)
	WorldOne._thorns(c, -32.0, 2.6)
	c.w.kill_y = -30.0
	c.bend(50, 120, 30); c.bend(230, 310, -36)
	c.w.theme = "abyss"
	return WorldOne._finish(c)

## A pool whose water falls to `low` above its floor and climbs back to the brim.
static func _basin(c: Course, deep: float, length: float, low: float, secs: float) -> Vector2:
	var f := _pool(c, deep, length)
	c.w.zones[-1].merge({tide = [low, c.w.zones[-1].rect.size.y], secs = secs, lag = 0.0})
	return f.position

## Level 4: seams of magnetic iron in the roof. The Magnet lets you walk along them.
static func ironvein() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(40)
	c.dust_line(Vector2(6, 0.9), Vector2(14, 0.9), 5)
	c.row(Vector2(15, 3.0), "bMb")
	var x := c.at.x
	c.checkpoint(Vector2(10, 0))
	c.sign_at(Vector2(x - 16, 5.6), "With the Magnet, jump up to the iron and walk on it")
	c.iron(Vector2(x - 6, 6.6), Vector2(38, 1.6))      # the first walk upside down
	c.dust_line(Vector2(x + 2, 5.6), Vector2(x + 24, 5.6), 9)
	c.gap(26)
	c.flat(26)
	c.checkpoint(c.at + Vector2(-20, 0))
	c.creature("trundler", c.at + Vector2(-10, 0))
	c.row(c.at + Vector2(-15, 3.0), "?M?")
	x = c.at.x
	c.iron(Vector2(x - 5, 6.6), Vector2(20, 1.6))
	c.iron(Vector2(x + 17.5, 6.6), Vector2(24, 1.6))      # a gap in the iron: leap it upside down
	c.hazard(Vector2(x + 27, 5.9))
	c.medal(Vector2(x + 34, 1.6))
	c.platform(Vector2(x + 31.5, -0.2), 5.0)
	c.gap(38)
	c.moonlock(0)
	c.flat(26)
	c.checkpoint(c.at + Vector2(-22, 0))
	c.creature("shellback", c.at + Vector2(-9, 0))
	for i in 3: c.block(c.at + Vector2(-7 + i * 1.8, 0), Vector2(1.8, 1.3 * (i + 1)))
	c.medal(c.at + Vector2(-2.6, 7.8))
	c.hill(30, -10); c.booster(c.at + Vector2(1, 0), 27); c.flat(5)
	c.loop(6.5)
	c.flat(26)
	c.checkpoint(c.at + Vector2(-20, 0))
	c.row(c.at + Vector2(-14, 3.0), "bMb")
	x = c.at.x
	var y := c.at.y
	for i in 3:      # stairs of iron, climbing
		c.iron(Vector2(x - 4 + i * 15.0, y + 6.6 + i * 2.2), Vector2(13.5, 1.4))
	c.hazard_move(Vector2(x + 18, y + 3.2), Vector2(x + 18, y + 8.0), 2.8)
	c.medal(Vector2(x + 11.0, y + 5.0))
	c.platform(Vector2(x + 41.5, y + 9.0), 4.0)
	c.gap(48, 4)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	c.creature("trundler", c.at + Vector2(-7, 0))
	x = c.at.x; y = c.at.y
	c.rope(Vector2(x + 7.5, y + 9.8), 6.6); c.rope(Vector2(x + 23, y + 10.4), 6.6)
	c.medal(Vector2(x + 15.0, y + 8.0))
	c.gap(35)
	c.moonlock(3)
	c.flat(24)
	c.checkpoint(c.at + Vector2(-20, 0))
	c.row(c.at + Vector2(-14, 3.0), "?M?")
	x = c.at.x; y = c.at.y
	c.iron(Vector2(x - 5, y + 7.0), Vector2(46, 1.6))
	for i in 3: c.hazard_move(Vector2(x + 8 + i * 10.0, y + 6.4), Vector2(x + 8 + i * 10.0, y + 2.6), 2.6)
	c.dust_line(Vector2(x + 3, y + 6.0), Vector2(x + 33, y + 6.0), 10)
	c.platform(Vector2(x + 19, y - 1.0), 5.0)
	c.medal(Vector2(x + 21.5, y + 0.8))
	c.gap(37)
	c.flat(44)
	WorldOne._thorns(c, -30.0, 2.6)
	c.w.kill_y = -34.0
	c.bend(60, 130, -30); c.bend(230, 300, 36)
	c.w.theme = "vein"
	return WorldOne._finish(c)

## Level 5: the core wakes. Outrun the melt, then face what sleeps in it.
static func cold_heart() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-30, 0))
	c.flat(56)
	c.row(Vector2(12, 3.0), "?P?")
	c.creature("trundler", Vector2(18, 0))
	c.medal(Vector2(22, 4.6))
	var x := c.at.x
	c.rope(Vector2(x + 7.5, 9.6), 6.4)
	c.gap(16)
	c.flat(26)
	c.checkpoint(c.at + Vector2(-20, 0))
	c.creature("shellback", c.at + Vector2(-9, 0))
	c.land(c.at, 0.0)
	c.hill(36, -10); c.booster(c.at + Vector2(1, 0), 26); c.flat(5)
	c.loop(6)
	c.flat(14)
	c.checkpoint(c.at + Vector2(-4, 0))
	var e := c.at
	c.rail([e + Vector2(0.5, 0.8), e + Vector2(14, 3.4), e + Vector2(30, -1.5), e + Vector2(44, 1.4)])
	c.medal(e + Vector2(14, 7.4))
	c.gap(46)
	c.land(c.at, 16.0)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	x = c.at.x
	var y := c.at.y
	c.wind(Vector2(x + 0.5, y - 6), Vector2(10, 20), Vector2(0, 13))
	c.medal(Vector2(x + 5.5, y + 16.0))
	c.gap(11, 11)
	c.flat(20)
	c.checkpoint(c.at + Vector2(-16, 0))
	x = c.at.x; y = c.at.y
	for i in 4: c.crumble(Vector2(x + 1.8 + i * 5.6, y + 0.6 + (i % 2) * 0.8), 3.2)
	c.medal(Vector2(x + 14.4, y + 5.4))
	c.gap(24)
	var safe := c.at.x - 8.0
	c.moonlock(4)
	c.flat(26)
	c.checkpoint(c.at + Vector2(-20, 0))
	c.row(c.at + Vector2(-14, 3.0), "PP")
	c.block(c.at + Vector2(-17.6, 0), Vector2(1.6, 1.4))
	c.medal(c.at + Vector2(-12.8, 8.0))
	c.w.chase = {x = -26.0, from = 8.0, speed = 8.4, to = safe}
	c.boss(c.at, 38.0, 1, 4, "The Cold Heart")
	c.flat(38)
	c.flat(44)
	c.w.kill_y = -30.0
	c.bend(40, 110, -30); c.bend(170, 240, 40)
	c.w.theme = "ember"
	return WorldOne._finish(c)
