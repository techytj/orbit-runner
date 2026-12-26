extends SceneTree
## Updating the game: only the right file, from the right place, and only if it is whole.
var ok := true
func check(what: String, good: bool, more := "") -> void:
	print("PASS " if good else "FAIL ", what, "  ", more)
	ok = ok and good
func release(change := {}) -> Dictionary:
	var a := {name = "orbit-runner-9.1.0-1.x86_64.rpm", size = 4096, digest = "sha256:" + "ab".repeat(32), browser_download_url = Updates.PAGE + "download/v9.1.0/orbit-runner-9.1.0-1.x86_64.rpm"}
	a.merge(change, true)
	return {tag_name = "v9.1.0", html_url = Updates.PAGE + "tag/v9.1.0", assets = [{name = "SHA256SUMS-9.1.0.txt"}, a]}
func _init() -> void:
	_run()
func _run() -> void:
	await process_frame
	Save.live = false
	check("finds the file for this system", Updates.pick(release(), "rpm").get("sum") == "ab".repeat(32))
	check("and nothing for a system the release has no file for", Updates.pick(release(), "deb").is_empty() and Updates.pick(release(), "").is_empty())
	for bad: Array in [["from another address", {browser_download_url = "https://example.com/orbit-runner-9.1.0-1.x86_64.rpm"}], ["with no checksum", {digest = ""}],
			["with a broken checksum", {digest = "sha256:xyz"}], ["with no size", {size = 0}]]:
		check("never one %s" % bad[0], Updates.pick(release(bad[1]), "rpm").is_empty())
	var odd := release()
	odd.tag_name = "v9.1.0/../../x"
	check("nor one with an odd version", Updates.pick(odd, "rpm").is_empty())
	var u := Updates.new()
	root.add_child(u)
	u.exe = "/somewhere/else"
	check("a copy that wasn't installed is left alone", u.way() == "")
	u.read(JSON.stringify(release()))
	check("and is shown the page", u.page == Updates.PAGE + "tag/v9.1.0" and u.stage == &"" and "download page" in u.text, u.text)
	# a file that arrived, whole or not
	var body := "a new game".to_utf8_buffer()
	for whole: bool in [false, true]:
		var v := Updates.new()
		root.add_child(v)
		v._way = "none"
		v._file = {url = "", size = body.size(), sum = "a new game".sha256_text() if whole else "00".repeat(32), name = "orbit-test.bin", version = "9.1.0"}
		DirAccess.make_dir_recursive_absolute(Updates.DIR)
		var f := FileAccess.open(v._path(), FileAccess.WRITE)
		f.store_buffer(body)
		f.close()
		v.set_process(false)
		v.stage = &"fetch"
		v._http = HTTPRequest.new()
		v.add_child(v._http)
		v._fetched(HTTPRequest.RESULT_SUCCESS, 200, [], [])
		check("what arrives is looked over first", v.stage == &"check")
		if whole:
			v._process(0.0)
			check("a whole one matches its checksum", v._hash.finish().hex_encode() == v._file.sum)
			v._drop()
		else:
			for i in 3: v._process(0.0)
			check("a damaged one is never installed", v.stage == &"" and v._pid == -1 and "damaged" in v.text, v.text)
		check("and nothing is left behind", not FileAccess.file_exists(v._path()))
	print("ALL PASS" if ok else "FAILED")
	quit(0 if ok else 1)
