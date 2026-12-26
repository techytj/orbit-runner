class_name Updates
extends Node
## Looks for a newer version, and only when asked to. When there is one, the next press fetches it, makes sure it is
## the very file that was published, and hands it to the system's own installer. It sends nothing about the player.

const FEED := "https://api.github.com/repos/techytj/orbit-runner/releases/latest"
const PAGE := "https://github.com/techytj/orbit-runner/releases/"
const DIR := "user://updates"
const LINUX_EXE := "/usr/lib/orbit-runner/orbit-runner"
## For each way of installing it: the file, the program that knows whether that is how it got here, and what installs it.
const WAYS := {
	rpm = ["orbit-runner-%s-1.x86_64.rpm", "/usr/bin/rpm", ["-qf"], ["/usr/bin/dnf", "install", "-y"]],
	deb = ["orbit-runner_%s_amd64.deb", "/usr/bin/dpkg", ["-S"], ["/usr/bin/apt-get", "install", "-y"]],
	arch = ["orbit-runner-%s-1-x86_64.pkg.tar.zst", "/usr/bin/pacman", ["-Qo"], ["/usr/bin/pacman", "-U", "--noconfirm"]],
	windows = ["OrbitRunner-%s-Setup.exe"]}
const GULP := 1 << 23      # how much of the file is checked each frame

signal leaving(run: String)      # the game should close, and this should start if it isn't empty

var text := "Check for updates"
var page := ""
var asking := false
var stage := &""      # "", offer, fetch, check, install or done
var exe := OS.get_executable_path()      # as it was at the start: installing puts a new one in its place
var _http: HTTPRequest
var _way := ""
var _file := {}      # {url, size, sum, name}
var _pid := -1
var _hash: HashingContext
var _open: FileAccess
var _windowed := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Save.live: _tidy()

static func mine() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))

## Whether version a comes after version b.
static func newer(a: String, b: String) -> bool:
	var x := a.trim_prefix("v").split(".")
	var y := b.trim_prefix("v").split(".")
	for i in maxi(x.size(), y.size()):
		var p := int(x[i]) if i < x.size() else 0
		var q := int(y[i]) if i < y.size() else 0
		if p != q: return p > q
	return false

## How this copy was installed, or "" if that can't be told: then only the page can help.
func way() -> String:
	if OS.get_name() == "Windows": return "windows" if FileAccess.file_exists(exe.get_base_dir().path_join("Uninstall.exe")) else ""
	if exe != LINUX_EXE or not FileAccess.file_exists("/usr/bin/pkexec"): return ""
	for k: String in ["rpm", "deb", "arch"]:
		if FileAccess.file_exists(WAYS[k][1]) and FileAccess.file_exists(WAYS[k][3][0]) and OS.execute(WAYS[k][1], WAYS[k][2] + [exe]) == 0: return k
	return ""

func press() -> void:
	match stage:
		&"offer": _fetch()
		&"fetch":
			_drop()
			_offer()
		&"check", &"install": pass
		&"done": leaving.emit("" if _way == "windows" else exe)
		_:
			if asking: return
			if page != "": OS.shell_open(page)
			else: _look()

func _look() -> void:
	asking = true
	text = "Checking…"
	_line(12.0, 1 << 20)
	_http.request_completed.connect(_answer)
	if _http.request(FEED, ["Accept: application/vnd.github+json", "User-Agent: game"]) != OK: _fail()

func _line(patience: float, most: int) -> void:
	if _http: _http.queue_free()
	_http = HTTPRequest.new()
	_http.timeout = patience
	_http.body_size_limit = most
	add_child(_http)

func _fail() -> void:
	asking = false
	text = "Couldn't check. Try again"

func _answer(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	asking = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_fail()
	else:
		read(body.get_string_from_utf8())

func read(json: String) -> void:
	var got: Variant = JSON.parse_string(json)
	if not got is Dictionary or not got.get("tag_name") is String:
		_fail()
		return
	var tag: String = got.tag_name
	if not newer(tag, mine()):
		text = "You have the newest version (%s)" % mine()
		return
	var url := str(got.get("html_url", ""))
	page = url if url.begins_with(PAGE) else PAGE + "latest"      # never anywhere but the game's own page
	_way = way()
	_file = pick(got, _way)
	if _file.is_empty(): text = "Version %s is out. Open the download page" % tag.trim_prefix("v").left(12)
	else: _offer()

## The one file of a release that suits this copy, or {} unless everything about it is as it should be.
static func pick(release: Dictionary, how: String) -> Dictionary:
	if not WAYS.has(how) or not release.get("assets") is Array: return {}
	var v := str(release.tag_name).trim_prefix("v")
	if RegEx.create_from_string("^[0-9]+(\\.[0-9]+){1,3}$").search(v) == null: return {}
	var name: String = WAYS[how][0] % v
	for a: Variant in release.assets:
		if not a is Dictionary or str(a.get("name")) != name: continue
		var sum := str(a.get("digest", "")).trim_prefix("sha256:")
		var size := int(a.get("size", 0))
		if str(a.get("browser_download_url")) != PAGE + "download/v%s/%s" % [v, name] or size <= 0: return {}
		if RegEx.create_from_string("^[0-9a-f]{64}$").search(sum) == null: return {}
		return {url = a.browser_download_url, size = size, sum = sum, name = name, version = v}
	return {}

func _offer() -> void:
	stage = &"offer"
	text = "Update to %s (%d MB)" % [_file.version, roundi(_file.size / 1048576.0)]

func _path() -> String:
	return DIR.path_join(_file.name)

func _fetch() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_tidy()
	var room := DirAccess.open(DIR)
	if room == null or room.get_space_left() < int(_file.size) + (1 << 28):
		_stop("Not enough room on the disk")
		return
	stage = &"fetch"
	_line(0.0, int(_file.size))
	_http.use_threads = true
	_http.download_file = _path()
	_http.request_completed.connect(_fetched)
	if _http.request(_file.url, ["User-Agent: game"]) != OK: _stop("Couldn't download it")

func _fetched(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	if stage != &"fetch": return
	_http.queue_free()      # lets go of the file
	_http = null
	_open = FileAccess.open(_path(), FileAccess.READ)
	if result != HTTPRequest.RESULT_SUCCESS or code != 200 or _open == null or _open.get_length() != int(_file.size):
		_stop("Couldn't download it")
		return
	stage = &"check"
	_hash = HashingContext.new()
	_hash.start(HashingContext.HASH_SHA256)

func _process(_dt: float) -> void:
	match stage:
		&"fetch": text = "Downloading %d%%. Press to cancel" % int(100.0 * _http.get_downloaded_bytes() / float(_file.size))
		&"check":
			text = "Checking the download…"
			if _open.get_position() < _open.get_length(): _hash.update(_open.get_buffer(GULP))
			else:
				_open.close()
				if _hash.finish().hex_encode() == _file.sum: _install()
				else: _stop("The download was damaged")
		&"install":
			if OS.is_process_running(_pid): return
			if OS.get_process_exit_code(_pid) == 0:
				stage = &"done"
				text = "Updated. Restart the game"
			else: _stop("It wasn't installed")
			_full(true)
			_tidy()

func _install() -> void:
	var at := ProjectSettings.globalize_path(_path())
	if _way == "windows":      # the installer can't replace a game that is running
		if OS.shell_open(at) != OK: _stop("It wasn't installed")
		else: leaving.emit("")
		return
	_full(false)      # or the system's password window would open behind the game
	stage = &"install"
	text = "Installing. Your password may be needed"
	var how: Array = WAYS[_way][3]
	_pid = OS.create_process("/usr/bin/pkexec", how + [at])
	if _pid <= 0:
		_full(true)
		_stop("It wasn't installed")

func _full(on: bool) -> void:
	if not on:
		_windowed = DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]
		if _windowed: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	elif _windowed: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

## It didn't work: say why, and let the next press open the page instead.
func _stop(why: String) -> void:
	_drop()
	stage = &""
	text = why + ". Open the download page"

func _drop() -> void:
	if _http: _http.queue_free()
	_http = null
	if _open: _open.close()
	_open = null
	_tidy()

## Only ever this folder, and only what an update left there.
func _tidy() -> void:
	var d := DirAccess.open(DIR)
	if d == null: return
	for f in d.get_files():
		if f.to_lower().begins_with("orbit"): d.remove(f)
