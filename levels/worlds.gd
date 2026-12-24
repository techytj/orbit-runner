class_name Worlds
extends RefCounted
## All the worlds and how they join up. Levels 0 to 14 are the worlds in order, 15 to 17 their
## secret levels, 100 and 101 the practice courses. Hubs count down: -1, -2, -3.

const NAMES: Array[String] = ["The Shattered Halo", "The Sunken Comet", "The Clockwork Sun"]
const SHORT: Array[String] = ["the Halo", "the Comet", "the Sun"]
const THEMES: Array[String] = ["dawn", "gold", "hollow", "aurora", "storm", "frost", "reef", "abyss", "vein", "ember",
	"brass", "wind", "loom", "engine", "corona", "farside", "tail", "eclipse"]
const HUBS: Array[String] = ["hub", "comet", "sun"]
const ALL := 18
const SECRET := 15
const TUTORIAL := 102
const WAY := 1000      # a door that leads to another world's hub: WAY + world

static func is_level(i: int) -> bool:
	return i >= 0 and i < ALL

static func world(i: int) -> int:
	return -1 - i if i < 0 else i - SECRET if i >= SECRET and i < ALL else mini(i / 5, 2) if i < SECRET else 0

static func name(i: int) -> String:
	if i < 0: return NAMES[-1 - i]
	if i == TUTORIAL: return "Learn the moves"
	if i >= ALL: return "Practice"
	if i >= SECRET: return Secrets.LEVELS[i - SECRET]
	return ([WorldOne.LEVELS, WorldTwo.LEVELS, WorldThree.LEVELS][i / 5] as Array)[i % 5]

## The small line under the name.
static func place(i: int) -> String:
	if i < 0: return "World %d" % (-i)
	if i >= ALL: return ""
	return "World %d  ·  %s" % [world(i) + 1, "Secret level" if i >= SECRET else "Level %d" % (i % 5 + 1)]

## What the top of the screen says all the way through.
static func sign(i: int) -> String:
	if i < 0: return "WORLD %d   %s" % [-i, name(i)]
	if i >= ALL: return name(i)
	return "WORLD %d-%s   %s" % [world(i) + 1, "SECRET" if i >= SECRET else str(i % 5 + 1), name(i)]

static func build(i: int) -> WorldSim:
	if i < 0: return hub(-1 - i)
	if i >= SECRET and i < ALL: return Secrets.build(i - SECRET)
	if i < 5: return WorldOne.build(i)
	if i < 10: return WorldTwo.build(i - 5)
	if i < 15: return WorldThree.build(i - 10)
	if i == TUTORIAL: return School.build()
	if i == 110: return Gallery.build()
	if i >= 120 and i < 160: return [Halo][(i - 120) / 8].build((i - 120) % 8)      # the new levels, until they take their places
	return PlatformCourse.build() if i == 100 else TestCourse.build()

static func track(i: int) -> String:
	if i < 0: return HUBS[-1 - i]
	return {15: "hollow", 16: "comet", 17: "engine", 100: "dawn", 101: "gold", TUTORIAL: "dawn"}.get(i, THEMES[mini(i, ALL - 1)])

## Stars caught in a world's five levels, out of 25.
static func stars(which: int) -> int:
	var n := 0
	for i in 5:
		for k in 5: n += (Save.stars(which * 5 + i) >> k) & 1
	return n

static func secret_open(which: int) -> bool:
	return stars(which) == 25

## How many of a world's five levels have been finished.
static func finished(which: int) -> int:
	var n := 0
	for i in 5: n += 0 if Save.level(which * 5 + i).is_empty() else 1
	return n

## A world opens when all five levels of the one before are finished, and stays open once played.
static func open(which: int) -> bool:
	return which == 0 or finished(which - 1) == 5 or finished(which) > 0

static func hub(which: int) -> WorldSim:
	var w := make_hub(which, Save.unlocked(which), Save.early() if which == 0 else -1, secret_open(which), which < 2 and open(which + 1))
	return w

## The hub of a world: five doors, a sixth that only shows itself to those with every star, and the ways on and back.
static func make_hub(which: int, unlocked: int, also := -1, secret := false, onward := false) -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-16, 0))
	c.flat(38); c.hill(12, 2); c.flat(18); c.hill(12, 2); c.flat(22); c.hill(14, -4); c.flat(38 if which == 2 else 58)
	var xs: Array[float] = [14.0, 42.0, 72.0, 104.0, 124.0]
	var ys: Array[float] = [0.0, 2.0, 4.0, 0.0, 0.0]
	for i in 5:
		c.w.portals.append({pos = Vector2(xs[i], ys[i] + 0.45), level = which * 5 + i, open = i < unlocked or i == also})
	c.w.portals.append({pos = Vector2(57.0, 11.45), level = SECRET + which, open = secret, hidden = true})
	c.platform(Vector2(52, 11), 10.0)
	c.platform(Vector2(47.5, 7.6), 4.0)
	c.platform(Vector2(62.5, 7.6), 4.0)
	c.dust_line(Vector2(48, 9), Vector2(66, 9), 6, 1.6)
	if which < 2: c.w.portals.append({pos = Vector2(146.0, 0.45), level = WAY + which + 1, open = onward})
	if which > 0: c.w.portals.append({pos = Vector2(-4.0, 0.45), level = WAY + which - 1, open = true})
	if which == 0: c.creature("ride", Vector2(85, 4), 1.0)
	elif which == 1: c.rope(Vector2(85, 14.0), 6.6)
	else: c.gear(Vector2(85, 1.0), 4.4, 4.0)
	c.row(Vector2(25, 3.0), "?5?" if which == 0 else "?P?")
	c.open_end()
	c.bend(20, 110, 40 if which != 1 else -40)
	c.w.kill_y = -14.0
	c.w.theme = "dawn" if which == 0 else HUBS[which]
	c.w.name = NAMES[which]
	return c.w

## What to call the place a door leads to.
static func door(level: int) -> String:
	return NAMES[level - WAY] if level >= WAY else name(level)
