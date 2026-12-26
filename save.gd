class_name Save
extends RefCounted
## Progress, kept in the user's data folder. Pictures and tests never touch it.

const FILE := "user://progress.json"
const LIVES := 3
const LAYOUT := 2           # 1 had three worlds of five levels
const PER_LIFE := 100       # small stars for another life
static var data := {levels = {}, stars = {}, dust = 0, lives = LIVES, toward = 0, tutorial = 0, beams = 0, shown = 0, layout = LAYOUT, opened = 1, moonlings = {}, settings = {buttons = {}, hand = 0, stick = 1, fps = 0, window = 0, rumble = 1, quality = 2, music = 0.8, sound = 1.0, ambience = 0.9, shake = 1.0}}
static var live := true

static func load_all() -> void:
	if not live or not FileAccess.file_exists(FILE):
		return
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if got is Dictionary:
		if int(got.get("layout", 1)) < LAYOUT: got = renew(got)
		for k: String in data:
			if got.has(k) and typeof(got[k]) == typeof(data[k]) or got.get(k) is float:
				if data[k] is Dictionary: (data[k] as Dictionary).merge(got[k], true)
				else: data[k] = int(got[k])

## Every level is new since layout 1, so its times and stars begin again. The old file is kept beside the new one, and
## the worlds that had been reached stay open.
static func renew(old: Dictionary) -> Dictionary:
	if live: DirAccess.copy_absolute(FILE, "user://progress-before-five-worlds.json")
	var reached := 1
	for which in 3:
		var n := 0
		for i in 5: n += int((old.get("levels", {}) as Dictionary).has(str(which * 5 + i)))
		if n == 5: reached = which + 2
	var out := old.duplicate(true)
	for k: String in ["levels", "stars", "beams", "shown"]: out.erase(k)
	out.layout = LAYOUT
	out.opened = reached
	return out

static func store() -> void:
	if not live:
		return
	var f := FileAccess.open(FILE + ".new", FileAccess.WRITE)      # write beside it, then swap, so a crash can't spoil it
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	DirAccess.rename_absolute(FILE + ".new", FILE)

static func level(i: int) -> Dictionary:
	return data.levels.get(str(i), {})

## Small stars caught, towards the next life. Returns how many lives that brought.
static func earn(n: int) -> int:
	var all := int(data.toward) + n
	data.toward = all % PER_LIFE
	var more := all / PER_LIFE
	if more > 0:
		data.lives = mini(int(data.lives) + more, 99)
		store()
	return more

## The Moonlings set free in a world, out of eight.
static func moonlings(which: int) -> int:
	var n := 0
	for k in Worlds.PER: n += int(data.moonlings.has(str(which * Worlds.PER + k)))
	return n

static func rescue(i: int) -> void:
	data.moonlings[str(i)] = 1
	store()

## One life gone. False when that was the last: three new ones, and the level starts over.
static func lose() -> bool:
	data.lives = int(data.lives) - 1
	var left := int(data.lives) > 0
	if not left: data.lives = LIVES
	store()
	return left

## Which of a level's five stars have ever been caught, one bit each.
static func stars(i: int) -> int:
	return int(level(i).get("medals", 0)) | int(data.stars.get(str(i), 0))

## A star is yours the moment you catch it, whether or not you reach the end.
static func keep(i: int, mask: int) -> void:
	data.stars[str(i)] = stars(i) | mask
	store()

## How many of a world's seven doors are open.
static func unlocked(which := 0) -> int:
	var n := 1
	while n < Worlds.LEVELS and not level(which * Worlds.PER + n - 1).is_empty():
		n += 1
	return n

## Keep the best of each. Returns what was beaten.
static func finish(i: int, secs: float, medals: int, dust: int, secret := false) -> Dictionary:
	var old := level(i)
	var best := {time = minf(secs, old.get("time", INF)), medals = int(old.get("medals", 0)) | medals, dust = maxi(dust, int(old.get("dust", 0)))}
	if old.get("secret", false) or secret:
		best.secret = true
	if secret:      # leaving by the hidden exit doesn't count as a time for the whole level
		best.erase("time")
		if old.has("time"): best.time = old.time
	data.levels[str(i)] = best
	data.dust = int(data.dust) + dust
	store()
	return {record = not secret and old.has("time") and secs < old.time, first = old.is_empty()}
