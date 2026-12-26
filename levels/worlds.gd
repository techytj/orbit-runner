class_name Worlds
extends RefCounted
## All the worlds and how they join up. Five worlds of eight: seven levels in order, then the secret one,
## so level 0 to 39 is world * 8 + place. 100 and up are the practice courses. Hubs count down: -1 to -5.

const NAMES: Array[String] = ["The Shattered Halo", "The Sunken Comet", "The Clockwork Sun", "The Dreaming Grove", "The Event Horizon"]
const SHORT: Array[String] = ["the Halo", "the Comet", "the Sun", "the Grove", "the Horizon"]
const THEMES: Array[String] = [
	"dawn", "gold", "hollow", "skyhook", "aurora", "lens", "storm", "farside",
	"frost", "reef", "abyss", "vein", "thaw", "rays", "ember", "tail",
	"brass", "wind", "loom", "engine", "balance", "orrery", "corona", "eclipse",
	"spore", "vine", "night", "giant", "thorn", "herd", "root", "upside",
	"broken", "echo", "lances", "fold", "heavy", "memory", "maw", "first"]
const HUBS: Array[String] = ["hub", "comet", "sun", "grove", "brink"]
const WORLDS := 5
const PER := 8          # levels in a world, the secret one included
const LEVELS := 7       # and without it
const ALL := 40
const STARS := LEVELS * 5
const TUTORIAL := 102
const GALLERY := 110
const MAP := 1100      # a rocket back to the star map
const WAY := 1000      # a door that leads to another world's hub: WAY + world

static func is_level(i: int) -> bool:
	return i >= 0 and i < ALL

static func is_secret(i: int) -> bool:
	return is_level(i) and i % PER == LEVELS

## The boss's level, the last of a world's seven.
static func is_last(i: int) -> bool:
	return is_level(i) and i % PER == LEVELS - 1

static func world(i: int) -> int:
	if Tale.is_tale(i): return i - Tale.FIRST
	return -1 - i if i < 0 else i / PER if i < ALL else 0

static func _names(which: int) -> Array[String]:
	return [Halo.LEVELS, Comet.LEVELS, Clock.LEVELS, Grove.LEVELS, Brink.LEVELS][which]

static func name(i: int) -> String:
	if i < 0: return NAMES[-1 - i]
	if i == TUTORIAL: return "Learn the moves"
	if Tale.is_tale(i): return NAMES[world(i)]
	if i == Atlas.ID: return "The Star Map"
	if i >= ALL: return "Practice"
	return _names(i / PER)[i % PER]

## The small line under the name.
static func place(i: int) -> String:
	if i < 0: return "World %d" % (-i)
	if i >= ALL: return ""
	return "World %d  ·  %s" % [world(i) + 1, "Secret level" if is_secret(i) else "Level %d" % (i % PER + 1)]

## What the top of the screen says all the way through.
static func sign(i: int) -> String:
	if i < 0: return "WORLD %d   %s" % [-i, name(i)]
	if i >= ALL: return name(i)
	return "WORLD %d-%s   %s" % [world(i) + 1, "SECRET" if is_secret(i) else str(i % PER + 1), name(i)]

static func build(i: int) -> WorldSim:
	if i < 0: return hub(-1 - i)
	if i == TUTORIAL: return School.build()
	if i == GALLERY: return Gallery.build()
	if Tale.is_tale(i): return Tale.stage(world(i))
	if i == Atlas.ID:
		var w := Tale.stage(0)
		w.bare = true
		return w
	if i >= ALL: return PlatformCourse.build() if i == 100 else TestCourse.build()
	var w: WorldSim
	match i / PER:
		0: w = Halo.build(i % PER)
		1: w = Comet.build(i % PER)
		2: w = Clock.build(i % PER)
		3: w = Grove.build(i % PER)
		_: w = Brink.build(i % PER)
	w.theme = THEMES[i]
	Tidy.stars(w)
	Tidy.stampers(w)
	Bounds.close(w)
	w.trail = Trail.of(i)
	Tidy.captive(w, i)
	if not w.swell.is_empty(): w.pull = w.swell.low      # as it is at the first moment
	return w

## The song for a place. A few levels share one with a neighbour of the same mood.
static func track(i: int) -> String:
	if i < 0: return HUBS[-1 - i]
	if Tale.is_tale(i): return HUBS[world(i) + 1] if world(i) < WORLDS - 1 else "outro"
	if i == Atlas.ID: return "first"
	if i >= ALL: return "gold" if i == 101 else "dawn"
	var t := THEMES[i]
	return {"skyhook": "wind", "lens": "loom", "farside": "hollow", "thaw": "ember", "rays": "frost", "tail": "comet", "balance": "sun", "orrery": "loom", "eclipse": "engine",
		"vine": "grove", "night": "lantern", "giant": "lantern", "thorn": "spore", "upside": "grove", "broken": "brink", "lances": "echo", "fold": "echo", "memory": "heavy", "first": "outro"}.get(t, t)

## Stars caught in a world's seven levels, out of 35.
static func stars(which: int) -> int:
	var n := 0
	for i in LEVELS:
		for k in 5: n += (Save.stars(which * PER + i) >> k) & 1
	return n

static func secret_open(which: int) -> bool:
	return stars(which) == STARS

## How many of a world's seven levels have been finished.
static func finished(which: int) -> int:
	var n := 0
	for i in LEVELS: n += 0 if Save.level(which * PER + i).is_empty() else 1
	return n

## A world opens when all seven levels of the one before are finished, and stays open once played.
static func open(which: int) -> bool:
	return which == 0 or which < int(Save.data.opened) or finished(which - 1) == LEVELS or finished(which) > 0

static func hub(which: int) -> WorldSim:
	return make_hub(which, Save.unlocked(which), secret_open(which), which < WORLDS - 1 and open(which + 1))

## The square of a world: seven doors, an eighth that only shows itself to those with every star, and the ways on
## and back. Each has its own lie of the land and something of its world to play with.
static func make_hub(which: int, unlocked: int, secret := false, onward := false) -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-16, 0))
	var last := which == WORLDS - 1
	c.flat(38); c.hill(12, 2); c.flat(18); c.hill(12, 2); c.flat(26); c.hill(14, -4); c.flat(44 if last else 64)
	c.platform(Vector2(55.5, 13), 10.0)
	c.platform(Vector2(51.4, 6.4), 3.6)
	c.platform(Vector2(67.4, 6.6), 3.6)
	c.platform(Vector2(51.4, 9.8), 3.6)
	c.dust_line(Vector2(52, 11.4), Vector2(69, 11.4), 6, 2.6)
	match which:
		0: c.creature("ride", Vector2(82, 4), 1.0)
		1: c.rope(Vector2(104, 13.0), 6.6)
		2: c.gear(Vector2(104, 0.4), 3.6, 4.0)
		3: c.cap(Vector2(82, 4.6), 27.0, 2.4)
		4: c.near(Vector2(80.4, 8.6), 3.6, 7.0)
	c.row(Vector2(22, 3.4), "?5?" if which == 0 else "?P?")
	c.open_end()
	var xs: Array[float] = [14.0, 30.0, 47.0, 74.0, 90.0, 118.0, 134.0]
	for i in LEVELS:
		var y := c.w.terrain.floor_below(Vector2(xs[i], 20.0), 60.0)
		c.w.portals.append({pos = Vector2(xs[i], y + 0.45), level = which * PER + i, open = i < unlocked})
	c.w.portals.append({pos = Vector2(60.5, 13.45), level = which * PER + LEVELS, open = secret, hidden = true})
	if not last: c.w.portals.append({pos = Vector2(156.0, 0.45), level = WAY + which + 1, open = onward})
	c.w.portals.append({pos = Vector2(-4.0, 0.45), level = MAP, open = true})
	c.bend(20, 120, -40 if which % 2 else 40)
	c.w.guests = Save.moonlings(which)
	c.w.kill_y = -14.0
	c.w.theme = ["dawn", "comet", "sun", "grove", "brink"][which]
	c.w.name = NAMES[which]
	return c.w

## What to call the place a door leads to.
static func door(level: int) -> String:
	return "The Star Map" if level == MAP else NAMES[level - WAY] if level >= WAY else name(level)
