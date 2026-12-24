class_name Save
extends RefCounted
## Progress, kept in the user's data folder. Pictures and tests never touch it.

const FILE := "user://progress.json"
static var data := {levels = {}, dust = 0, settings = {quality = 2, music = 0.8, sound = 1.0, shake = 1.0}}
static var live := true

static func load_all() -> void:
	if not live or not FileAccess.file_exists(FILE):
		return
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if got is Dictionary:
		for k: String in data:
			if got.has(k) and typeof(got[k]) == typeof(data[k]) or got.get(k) is float:
				if data[k] is Dictionary: (data[k] as Dictionary).merge(got[k], true)
				else: data[k] = int(got[k])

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

static func unlocked() -> int:
	var n := 1
	while n < 5 and not level(n - 1).is_empty():
		n += 1
	return n

## Keep the best of each. Returns what was beaten.
static func finish(i: int, secs: float, medals: int, dust: int) -> Dictionary:
	var old := level(i)
	var best := {time = minf(secs, old.get("time", INF)), medals = int(old.get("medals", 0)) | medals, dust = maxi(dust, int(old.get("dust", 0)))}
	data.levels[str(i)] = best
	data.dust = int(data.dust) + dust
	store()
	return {record = not old.is_empty() and secs < old.time, first = old.is_empty()}
