extends SceneTree
## Saves (kept away from the real file) and Hollow Moon's hidden exit.
var ok := true
func check(what: String, good: bool) -> void:
	print("PASS " if good else "FAIL ", what)
	ok = ok and good
func hold(p: PlayerSim, w: WorldSim, x: float, down: bool, secs: float) -> void:
	for t in int(secs * 120):
		var k := PlayerInput.new()
		k.x = x; k.down = down
		p.step(k, 1.0 / 120.0); w.step(1.0 / 120.0)
		if p.finished: return
func _init() -> void:
	Save.live = false
	check("only the first door is open at the start", Save.unlocked() == 1 and Save.early() == -1)
	Save.finish(0, 50.0, 5, 20)
	var r := Save.finish(0, 40.0, 2, 10)
	check("best time, medals and dust are kept", r.record and Save.level(0) == {time = 40.0, medals = 7, dust = 20})
	check("a slower run changes nothing", not Save.finish(0, 60.0, 0, 0).record and Save.level(0).time == 40.0)
	check("finishing opens the next door", Save.unlocked() == 2)
	Save.finish(1, 60.0, 0, 0)
	Save.finish(2, 12.0, 0, 0, true)
	check("the hidden exit opens the last door and sets no time", Save.early() == 4 and not Save.level(2).has("time"))
	check("it survives being written and read", JSON.parse_string(JSON.stringify(Save.data)) is Dictionary)
	# walk off the cliff edge, fall to the ledge, enter, and leave by the star door
	var w := WorldOne.build(2)
	var door: Dictionary = w.portals[0]
	var way: Dictionary = {}
	for q in w.warps:
		if absf(q.to.y - 47) < 1.0 and absf(q.to.x - door.pos.x) < 30.0: way = q
	w.start = Vector2(way.pos.x - 6.0, 11.5)
	var p := PlayerSim.new(w)
	for t in 1800:
		var k := PlayerInput.new()
		var goal: float = door.pos.x if p.pos.y > 40.0 else way.pos.x
		var gap := goal - p.pos.x
		k.x = clampf(gap, -1.0, 1.0) * (0.5 if p.pos.y < 11.0 or p.pos.y > 40.0 else 0.3) if absf(gap) > 0.3 else 0.0
		k.down = absf(gap) < 0.5 and p.mode == PlayerSim.GROUND and t % 30 < 4
		p.step(k, 1.0 / 120.0); w.step(1.0 / 120.0)
		if p.finished: break
	check("the hidden exit can be reached from the cliff edge, at %s, %d lost" % [p.pos, p.deaths], p.finished and p.secret and p.portal == 4 and p.deaths == 0)
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
