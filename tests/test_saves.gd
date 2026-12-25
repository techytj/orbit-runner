extends SceneTree
## Saves, kept away from the real file, and what becomes of one from before there were five worlds.
var ok := true
func check(what: String, good: bool) -> void:
	print("PASS " if good else "FAIL ", what)
	ok = ok and good
func _init() -> void:
	Save.live = false
	check("only the first door is open at the start", Save.unlocked() == 1)
	Save.finish(0, 50.0, 5, 20)
	var r := Save.finish(0, 40.0, 2, 10)
	check("best time, medals and dust are kept", r.record and Save.level(0) == {time = 40.0, medals = 7, dust = 20})
	check("a slower run changes nothing", not Save.finish(0, 60.0, 0, 0).record and Save.level(0).time == 40.0)
	check("finishing opens the next door", Save.unlocked() == 2)
	check("it survives being written and read", JSON.parse_string(JSON.stringify(Save.data)) is Dictionary)
	var old := {beams = 32767, dust = 545, tutorial = 1, settings = {quality = 3.0}, levels = {}, stars = {"0": 31, "14": 31}}
	for i in 15: old.levels[str(i)] = {time = 60.0, medals = 31}
	var new := Save.renew(old)
	check("an old save starts the new levels afresh", not new.has("levels") and not new.has("stars") and not new.has("beams") and new.layout == Save.LAYOUT)
	check("keeps the settings and small stars", new.settings.quality == 3.0 and new.dust == 545 and new.tutorial == 1)
	check("and every world it had reached", new.opened == 4)
	old.levels = {"0": {time = 60.0}}
	check("but none that it had not", Save.renew(old).opened == 1)
	Save.data.opened = 3
	check("the reached worlds are open", Worlds.open(1) and Worlds.open(2) and not Worlds.open(3))
	for i in 7: Save.finish(i, 50.0, 31, 0)
	check("every star of seven levels opens the secret one", Worlds.secret_open(0) and Worlds.stars(0) == 35 and not Worlds.secret_open(1))
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
