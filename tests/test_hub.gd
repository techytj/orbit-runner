extends SceneTree
## Every world's square: has an end, opens the right doors, and every open door can be walked to and entered.
func _init() -> void:
	var ok := true
	for k: Array in [[0, 1], [0, 4], [1, 7], [2, 7], [3, 7], [4, 7]]:
		var n: int = k[1]
		var w := Worlds.make_hub(k[0], n)
		var open := 0
		for q in w.portals: open += 1 if q.open and q.level < Worlds.WAY else 0
		var fine: bool = w.reach() < 1000.0 and w.portals.size() == (9 if k[0] in [0, 4] else 10) and open == n
		print("PASS" if fine else "FAIL", " square ", k[0] + 1, " with ", n, " open: reach ", w.reach(), ", doors open ", open)
		ok = ok and fine
	for j in Worlds.WORLDS * Worlds.LEVELS:      # start two metres short of each door, walk to it, press down
		var i := j % Worlds.LEVELS
		var w := Worlds.make_hub(j / Worlds.LEVELS, Worlds.LEVELS)
		w.start = w.portals[i].pos + Vector2(-3.0, 0.3)
		var p := PlayerSim.new(w)
		for t in 600:
			var k := PlayerInput.new()
			var gap: float = w.portals[i].pos.x - p.pos.x
			k.x = 0.5 if gap > 0.6 else 0.0
			k.down = gap <= 0.6 and t % 40 < 4
			p.step(k, 1.0 / 120.0)
			w.step(1.0 / 120.0)
			if p.portal >= 0: break
		print("PASS" if p.portal == w.portals[i].level else "FAIL", " door ", i + 1, " entered: ", p.portal + 1, " at ", p.pos)
		ok = ok and p.portal == w.portals[i].level
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
