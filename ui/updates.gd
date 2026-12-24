class_name Updates
extends Node
## Looks for a newer version, and only when asked to. It sends nothing about the player.

const FEED := "https://api.github.com/repos/techytj/orbit-runner/releases/latest"
const PAGE := "https://github.com/techytj/orbit-runner/releases/"
var text := "Check for updates"
var page := ""
var asking := false
var _http: HTTPRequest

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_http = HTTPRequest.new()
	_http.timeout = 12.0
	_http.body_size_limit = 1 << 20
	add_child(_http)
	_http.request_completed.connect(_answer)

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

## The first press looks; when there is something new, the next opens its page.
func press() -> void:
	if asking: return
	if page != "":
		OS.shell_open(page)
		return
	asking = true
	text = "Checking…"
	if _http.request(FEED, ["Accept: application/vnd.github+json", "User-Agent: game"]) != OK: _fail()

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
	if newer(tag, mine()):
		text = "Version %s is out. Open the download page" % tag.trim_prefix("v").left(12)
		var url := str(got.get("html_url", ""))
		page = url if url.begins_with(PAGE) else PAGE + "latest"      # never anywhere but the game's own page
	else:
		text = "You have the newest version (%s)" % mine()
