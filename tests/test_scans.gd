extends SceneTree
## Every scanned surface and model the code asks for is on the download list and goes into the packages,
## so a fresh copy of the game never misses one that happens to be on this computer.
func _init() -> void:
	var bad := 0
	var have := Materials.SURFACES + Materials.MODELS
	var fetch := FileAccess.get_file_as_string("res://tools/fetch_assets.py")
	var packed := FileAccess.get_file_as_string("res://export_presets.cfg")
	for n: String in have:
		if not fetch.contains('"%s"' % n) or packed.contains("scans/%s" % n): bad += 1; print("FAIL %s is not fetched, or left out of the packages" % n)
	var asked := {}
	var re := RegEx.create_from_string('(?:stone\\(|tex\\(|scans\\(|top_scan = |side_scan = |dress\\([^,]+, )"([a-z0-9_]+)"')
	for dir: String in ["course", "actors", "ui", "levels", "render", "camera"]:
		for f in DirAccess.get_files_at("res://" + dir):
			if not f.ends_with(".gd"): continue
			for m in re.search_all(FileAccess.get_file_as_string("res://%s/%s" % [dir, f])): asked[m.get_string(1)] = f
	for n: String in asked:
		if not n in have: bad += 1; print("FAIL %s asks for %s, which is not on the list" % [asked[n], n])
	if asked.size() < 8: bad += 1; print("FAIL only %d found: the search is broken" % asked.size())
	print("PASS %d surfaces and models asked for" % asked.size())
	print("ALL PASS" if bad == 0 else "FAILED")
	quit(1 if bad else 0)
