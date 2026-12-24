class_name PlatformCourse
extends RefCounted
## Classic platforming: careful jumps, blocks, creatures, power-ups and secrets.

static func build() -> WorldSim:
	var c := Course.new()
	c.cliff = 16.0
	c.begin(Vector2(-12, 0))
	c.block(Vector2(-14, 0), Vector2(2.5, 9))      # the edge of the world
	c.sign_at(Vector2(3, 4.6), "HIT PODS from below")
	c.flat(72)
	c.row(Vector2(13, 3.0), "?")
	c.row(Vector2(17, 3.0), "b?bPb")
	c.row(Vector2(19.4, 6.8), "5")
	c.creature("trundler", Vector2(27, 0))
	c.sign_at(Vector2(27, 4.6), "STOMP  ·  hold jump to spring higher")
	c.creature("trundler", Vector2(35, 0))
	c.creature("trundler", Vector2(37, 0))
	for i in 3:      # steps
		c.block(Vector2(44 + i * 2.0, 0), Vector2(2.0, 1.2 * (i + 1)))
	c.block(Vector2(50, 0), Vector2(3, 3.6))
	c.medal(Vector2(51.5, 8.4))
	c.creature("flutter", Vector2(56, 4.6))

	c.checkpoint(Vector2(54, 0))
	c.gap(7)      # ride across, or jump with a run-up
	c.mover(Vector2(61.8, 0.2), Vector2(65.2, 0.2), 4.0, 2.8)
	c.dust_line(Vector2(60.5, 2.6), Vector2(66.5, 2.6), 5, 0.5)
	c.flat(46)
	var x := 67.0
	c.checkpoint(Vector2(x + 2, 0))
	c.sign_at(Vector2(x + 3, 5.4), "Hold STRIKE to carry a shell, let go to throw")
	c.creature("shellback", Vector2(x + 13, 0))
	for i in 3:
		c.creature("trundler", Vector2(x + 21 + i * 1.8, 0))
	c.row(Vector2(x + 14, 3.0), "bb?bb")
	# a lift to the high road, with a medal behind bricks
	c.mover(Vector2(x + 31, 0.6), Vector2(x + 31, 8.6), 5.0, 3.0)
	c.platform(Vector2(x + 34, 8.2), 9)
	c.row(Vector2(x + 38, 8.2), "b")
	c.row(Vector2(x + 38, 9.4), "b")
	c.medal(Vector2(x + 41, 9.2))
	c.sign_at(Vector2(x + 34, 4.6), "WORMHOLE  ·  stand on it, press down")
	c.wormhole(Vector2(x + 41, 0), Vector2(x + 34, 40))

	# hidden pocket in the sky
	var sky := Vector2(x + 30, 40)
	c.block(sky + Vector2(-1.2, 0), Vector2(1.2, 9))
	c.block(sky + Vector2(26, 0), Vector2(1.2, 9))
	c.block(sky + Vector2(0, -1.2), Vector2(26, 1.2))
	for j in 3:
		c.dust_line(sky + Vector2(7, 0.8 + j * 1.3), sky + Vector2(17, 0.8 + j * 1.3), 8)
	c.medal(sky + Vector2(12, 6.4))
	c.row(sky + Vector2(18.5, 3.0), "P")
	c.wormhole(sky + Vector2(23, 0), Vector2(x + 62, 3.4))

	c.gap(5)      # stepping stones over a drop
	c.at = Vector2(x + 51, 0)
	c.platform(Vector2(x + 49, 1.2), 3)
	c.platform(Vector2(x + 55, 2.4), 3)
	c.creature("flutter", Vector2(x + 53, 4.5))
	c.begin(Vector2(x + 60, 2.4))
	c.flat(44)
	x += 60.0
	c.checkpoint(Vector2(x + 3, 2.4))
	c.row(Vector2(x + 9, 5.4), "?P?")
	c.sign_at(Vector2(x + 8, 7.6), "SOLAR POWER  ·  STRIKE throws fire")
	# a ride, then things that are fun to charge through
	c.creature("ride", Vector2(x + 14.5, 2.4), 1.0)
	for i in 4:
		c.creature("trundler" if i % 2 == 0 else "shellback", Vector2(x + 20 + i * 3.0, 2.4))
	# stomp ladder: spring from one flutter to the next to reach the top medal
	for i in 3:
		c.creature("flutter", Vector2(x + 30 + i * 3.0, 6.4 + i * 2.6), 1.0)
	c.medal(Vector2(x + 39.5, 15.6))
	for i in 5:
		c.block(Vector2(x + 38 + i * 1.2, 2.4), Vector2(1.2, 1.2 * (i + 1)))
	c.gap(5)
	c.flat(12)
	c.gap(13)      # a running leap and a second one, or a long glide
	c.flat(64)
	c.checkpoint(Vector2(x + 76, 2.4))
	for i in 2:      # low enough to clear on foot, more fun to charge
		c.row(Vector2(x + 86, 2.4 + i * 1.2), "bb")
		c.row(Vector2(x + 90, 2.4 + i * 1.2), "b")
	for i in 3:
		c.creature("trundler", Vector2(x + 94 + i * 2.2, 2.4))
	c.block(Vector2(x + 104, 2.4), Vector2(3, 3.0))
	c.medal(Vector2(x + 105.5, 10.4))
	c.sign_at(Vector2(x + 116, 8), "CATCH THE STAR")
	c.w.goal_x = x + 122.0
	c.w.goal_y = 2.4
	c.end()
	c.block(Vector2(x + 134, 2.4), Vector2(2.5, 14))
	c.bend(60, 110, 22)
	c.bend(130, 170, -30)
	c.w.kill_y = -12.0
	return c.w
