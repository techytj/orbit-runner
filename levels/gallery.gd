class_name Gallery
extends RefCounted
## Not part of the game: one of each device in a row, for looking at. ./play.sh -- --course=111

static func build() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(260)
	c.iron(Vector2(4, 5.2), Vector2(20, 1.8))
	c.key(Vector2(32, 0), "a"); c.timer(Vector2(35, 0), "b", 6.0); c.lever(Vector2(38, 0), "c")
	c.door(Vector2(41, 0), Vector2(1.2, 7), "a", 3); c.span(Vector2(34, 3.4), 5.0, "b")
	for i in 3: c.bell(Vector2(50 + i * 4, 0), "tune", i, 3)
	c.stamper(Vector2(70, 5.2), 4.8, 3.0); c.stamper(Vector2(74, 5.2), 4.8, 3.0, 1.0)
	c.lance(Vector2(90, 5), 8.0, 9.0, 3); c.shelter(Vector2(93, 2.4), Vector2(3.0, 0.9))
	c.cap(Vector2(106, 1.6)); c.cap(Vector2(110, 2.6), 24.0, 1.8, 3.0)
	c.lamp(Vector2(122, 3.2)); c.moth([Vector2(127, 2.4), Vector2(150, 2.4)], 2.0)
	for i in 5: c.seat(Vector2(166, 7), 5.0, 14.0, i / 5.0)
	c.scales(Vector2(182, 3.4), Vector2(191, 3.4), 2.4)
	c.w.eye = {pos = Vector2(214, 9), secs = 5.0, shut = 2.4, x0 = 200.0, x1 = 226.0}
	c.wanderer(Vector2(238, 7), 2.2, 5.0, Vector2(4, 1.5), 9.0)
	c.w.echo = {delay = 1.2, x0 = 26.0, x1 = 48.0, trail = PackedVector2Array()}
	c.checkpoint(Vector2(0, 0))
	c.w.goal_x = c.at.x - 12.0
	c.open_end()
	return c.w
