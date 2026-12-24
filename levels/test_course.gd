class_name TestCourse
extends RefCounted
## The plain grey course for tuning how movement feels.

static func build() -> WorldSim:
	var c := Course.new()
	c.sign_at(Vector2(8, 4), "RUN")
	c.flat(30)
	c.dust_line(Vector2(12, 0.6), Vector2(26, 0.6), 8)
	c.hill(18, 4); c.flat(6); c.hill(18, -4); c.flat(8)
	c.sign_at(c.at + Vector2(2, 5), "JUMP  ·  hold for height")
	c.block(c.at + Vector2(5, 0), Vector2(3, 1.5))
	c.block(c.at + Vector2(12, 0), Vector2(3, 2.8))
	c.dust_line(c.at + Vector2(3, 2.5), c.at + Vector2(10, 2.5), 5, 1.5)
	c.flat(26)
	c.gap(6)
	c.flat(10)
	c.gap(7, 1)
	c.flat(16)
	c.platform(c.at + Vector2(-12, 3), 5)
	c.platform(c.at + Vector2(-6, 5.6), 5)
	c.dust_line(c.at + Vector2(-5.5, 6.3), c.at + Vector2(-1.5, 6.3), 4)

	c.checkpoint(c.at + Vector2(2, 0))
	c.sign_at(c.at + Vector2(8, 5), "RUN UP THE WALL")
	c.flat(18)
	c.wall(6)
	c.flat(12)
	c.sign_at(c.at + Vector2(2, 5), "DOWN = roll  ·  roll downhill for speed")
	c.hill(40, -16)
	c.flat(4)
	c.booster(c.at, 27)
	c.flat(4)
	c.loop(6)
	c.flat(14)

	c.checkpoint(c.at)
	c.sign_at(c.at + Vector2(6, 6), "STRIKE in the air near a drone")
	c.flat(14)
	c.ramp(14, 28)
	var e := c.at
	for i in 4:
		c.target(e + Vector2(9 + i * 8.0, 3.0 + (i % 2) * 1.0))
	c.gap(42, -3)
	c.flat(16)

	c.checkpoint(c.at)
	c.sign_at(c.at + Vector2(4, 6), "HOLD ORBIT near a ring, let go to fly")
	c.flat(14)
	e = c.at
	c.anchor(e + Vector2(8, 4))
	c.anchor(e + Vector2(27, 6))
	c.gap(42, 0)
	c.flat(20)

	c.checkpoint(c.at)
	c.sign_at(c.at + Vector2(4, 6), "TINY PLANETS pull you in")
	c.flat(10)
	e = c.at
	c.planet(e + Vector2(12, 0), 5, 5.0)
	c.planet(e + Vector2(30, 3), 6, 5.0)
	c.planet(e + Vector2(49, 1), 4.5, 4.0)
	for k in 3:
		var pl: Dictionary = c.w.planets[k]
		for i in 7:
			c.w.dust.append({pos = pl.pos + Vector2.from_angle(PI - PI * i / 6.0) * (pl.r + 0.7), taken = false})
	c.gap(60, -5)
	c.flat(16)

	c.checkpoint(c.at)
	c.sign_at(c.at + Vector2(4, 6), "HOLD DASH, let go to launch")
	c.flat(20)
	c.hill(26, -8)
	c.flat(6)
	c.booster(c.at, 34)
	c.flat(4)
	c.loop(9)
	c.flat(10)
	c.spring(c.at, Vector2(9, 29))
	c.flat(2)
	c.wall(9)
	c.flat(24)
	c.w.goal_x = c.at.x - 12.0
	c.w.goal_y = c.at.y
	c.flat(20)
	c.wall(14)
	c.end()
	c.bend(40, 110, 28)
	c.bend(190, 260, -55)
	c.bend(330, 420, 40)
	c.bend(560, 640, -35)
	c.w.kill_y = -45.0
	return c.w
