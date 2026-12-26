class_name School
extends RefCounted
## The tutorial: one move at a time, each used as soon as it is learned.

static func _bay(c: Course, what: String, need: int, title: String, pad: String, keys: String, from: float) -> void:
	c.flat(4)
	c.block(c.at + Vector2(-1.0, 0), Vector2(0.8, 34))
	c.w.terrain.chains[-1].kind = "veil"
	c.w.locks.append({x = c.at.x - 0.6, x0 = from, y = c.at.y, chain = c.w.terrain.chains.size() - 1, open = false, stones = [],
		what = what, need = need, count = 0, title = title, pad = pad, keys = keys})
	c.flat(2)

static func build() -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-12, 0))
	c.flat(54)
	c.dust_line(Vector2(6, 0.9), Vector2(32, 0.9), 9)
	_bay(c, "run", 1, "Run", "Push the {move}, and hold {dash} to run", "Hold → or D, and hold K or Shift to run", -40.0)
	var x := c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(26)
	c.block(Vector2(x + 12, 0), Vector2(3, 1.6)); c.block(Vector2(x + 15, 0), Vector2(3, 3.4))
	_bay(c, "jump", 3, "Jump", "Press {jump}. Hold it longer to jump higher", "Press Space. Hold it longer to jump higher", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(44)
	_bay(c, "jump3", 1, "Triple jump", "Keep running one way. The moment you land, press {jump} again, then once more", "Keep running one way. The moment you land, press Space again, then once more", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(12)
	c.dust_line(Vector2(x + 13, 4), Vector2(x + 21, 2.2), 5)
	c.gap(9); c.flat(16)
	_bay(c, "glide", 1, "Glide", "In the air, let go of {jump}, then press and hold it again", "In the air, let go of Space, then press and hold it again", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(24)
	c.block(Vector2(x + 9, 2.6), Vector2(1.4, 7.5)); c.block(Vector2(x + 14, 0), Vector2(1.4, 6.4))
	_bay(c, "walljump", 2, "Wall jump", "Jump against a wall, then press {jump} to spring off it. Climb between the two", "Jump against a wall, then press Space to spring off it. Climb between the two", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(26)
	c.creature("trundler", Vector2(x + 14, 0)); c.creature("trundler", Vector2(x + 19, 0))
	_bay(c, "stomp", 2, "Stomp", "Land on top of a creature. Hold {jump} to bounce higher", "Land on top of a creature. Hold Space to bounce higher", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(26)
	for i in 3: c.target(Vector2(x + 11 + i * 5.0, 3.2))
	_bay(c, "strike", 2, "Star strike", "Jump, then press {strike} near a red orb to fly straight at it", "Jump, then press J near a red orb to fly straight at it", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(26)
	c.creature("trundler", Vector2(x + 22, 0))
	c.dust_line(Vector2(x + 9, 1.0), Vector2(x + 15, 1.0), 5)
	_bay(c, "fist", 1, "Comet Fist", "Hold {strike} until your fist lights up, then let go. It flies out and comes back", "Hold J until your fist lights up, then let go. It flies out and comes back", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(50)
	_bay(c, "dash", 1, "Charge", "Stand still and hold Down. Tap {dash} to build power, then let go of Down", "Stand still and hold ↓. Tap K to build power, then let go of ↓", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(22)
	_bay(c, "slam", 1, "Slam", "Jump, then press Down in the air", "Jump, then press ↓ in the air", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(26)
	c.row(Vector2(x + 9, 3.0), "?P?")
	_bay(c, "power", 1, "Power up", "Jump into the middle block from below, then touch what comes out", "Jump into the middle block from below, then touch what comes out", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(14)
	c.anchor(Vector2(x + 22, 5.0), 10.0)
	c.gap(17); c.flat(14)
	_bay(c, "sling", 1, "Orbit", "Jump towards the blue ring and hold {orbit} to swing round it. Let go to fly", "Jump towards the blue ring and hold L to swing round it. Let go to fly", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(26)
	c.starry(Vector2(x + 13, -0.8), Vector2(4.0, 10.8))
	c.dust_line(Vector2(x + 12, 2.5), Vector2(x + 12, 9.0), 5)
	_bay(c, "starstep", 1, "Starlight steps", "Stone with stars in it holds you. Run straight up it and over the top", "Stone with stars in it holds you. Run straight up it and over the top", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(28)
	c.burrow(Vector2(x + 11, 0), 7.0)
	c.dust_line(Vector2(x + 12.4, 0.55), Vector2(x + 16.6, 0.55), 6)
	_bay(c, "shrink", 1, "Little Moon", "Hold {orbit} to curl up small, and run through the low way", "Hold L to curl up small, and run through the low way", x)
	x = c.at.x
	c.checkpoint(Vector2(x + 2, 0)); c.flat(12)
	c.crack(Vector2(x + 12, -0.7), 5.0); c.block(Vector2(x + 12, -8.0), Vector2(5.0, 5.8))
	c.dust_line(Vector2(x + 13.2, -1.5), Vector2(x + 15.8, -1.5), 5)
	c.gap(5); c.flat(14)
	_bay(c, "smash", 1, "Full Moon", "Jump over the cracked stone, hold {orbit}, and press Down to slam", "Jump over the cracked stone, hold L, and press ↓ to slam", x)
	c.moonlock(0)
	c.flat(12)
	c.medal(c.at + Vector2(-2, 3.0))
	c.flat(16)
	c.w.goal_x = c.at.x - 4.0
	c.w.goal_y = c.at.y
	c.open_end()
	c.bend(60, 180, 30); c.bend(260, 380, -40)
	c.w.kill_y = -14.0
	c.w.theme = "dawn"
	c.w.name = "Learn the moves"
	return c.w
