extends SceneTree
## The star map: every world can be reached with the d-pad from every other, and back again.
func _init() -> void:
	var ok := true
	for from in 5:
		var seen := {from: true}
		var next := [from]
		while not next.is_empty():
			var a: int = next.pop_back()
			for way in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
				var b := Atlas.toward(a, way)
				if not seen.has(b): seen[b] = true; next.append(b)
		print("PASS" if seen.size() == 5 else "FAIL", " from world ", from + 1, " to ", seen.size())
		ok = ok and seen.size() == 5
	for k in 4:
		var step: bool = Atlas.toward(k, Vector2.RIGHT) == k + 1 and Atlas.toward(k + 1, Vector2.LEFT) == k
		print("PASS" if step else "FAIL", " right and left go along the path at world ", k + 1)
		ok = ok and step
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
