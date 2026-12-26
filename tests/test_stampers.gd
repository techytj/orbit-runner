extends SceneTree
## A stamper has to reach the ground: anyone who stands under one gets squashed.
func _initialize() -> void:
	var bad := 0
	var n := 0
	for l in Worlds.ALL:
		var w := Worlds.build(l)
		for q in w.presses:
			n += 1
			var low: float = q.pos.y - q.drop
			var under := w.terrain.floor_below(q.pos, 40.0, 0.0)
			if under == -INF: print("     %s at %.0f hangs over a gap" % [w.name, q.pos.x]); continue
			if low - under > 0.3 or low < under - 0.05: bad += 1; print("FAIL %s at %.0f stops %.2f above the ground" % [w.name, q.pos.x, low - under])
	print("PASS %d stampers measured" % n)
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
