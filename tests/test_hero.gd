extends SceneTree
## The hero model must load with its skeleton and every bone the animation needs.
func _initialize() -> void:
	var s: PackedScene = load("res://art/models/hero.glb")
	var n := s.instantiate() if s else null
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0] if n else null
	var missing := []
	for b in ["hips", "spine", "head", "tail1", "tail5", "eye_L", "eye_R", "arm_L", "forearm_R", "hand_L", "thigh_R", "shin_L", "foot_R"]:
		if sk == null or (sk.find_bone(b) < 0 and sk.find_bone(b.replace("_", ".")) < 0):
			missing.append(b)
	print("%s hero model and skeleton  missing: %s, bones: %d" % ["PASS" if missing.is_empty() else "FAIL", missing, sk.get_bone_count() if sk else 0])
	if missing.is_empty(): print("ALL PASS")
	if n: n.free()
	quit(0 if missing.is_empty() else 1)
