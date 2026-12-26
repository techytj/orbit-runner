extends SceneTree
## Light that is added to the picture must leave fog out of it, or a pale square shows round it wherever there is mist.
func _init() -> void:
	var bad: Array[String] = []
	var n := 0
	for f in DirAccess.get_files_at("res://render"):
		if not f.ends_with(".gdshader"): continue
		var s := FileAccess.get_file_as_string("res://render/" + f)
		if not "shader_type spatial" in s or not "blend_add" in s: continue
		n += 1
		if not "fog_disabled" in s: bad.append(f)
	for d: String in ["course", "actors", "render", "ui"]:      # and the glows made in code, which say so close by
		for f in DirAccess.get_files_at("res://" + d):
			if not f.ends_with(".gd"): continue
			var lines := FileAccess.get_file_as_string("res://%s/%s" % [d, f]).split("\n")
			for i in lines.size():
				if not "BLEND_MODE_ADD" in lines[i]: continue
				n += 1
				if not "disable_fog = true" in "\n".join(lines.slice(maxi(i - 8, 0), i + 9)): bad.append("%s:%d" % [f, i + 1])
	print("PASS " if bad.is_empty() and n > 5 else "FAIL ", "no glow of %d draws fog  " % n, ", ".join(bad))
	print("ALL PASS" if bad.is_empty() else "FAILED")
	quit(0 if bad.is_empty() else 1)
