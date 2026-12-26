class_name Sfx
extends Node
## Plays the game's effects (made by tools/sound/effects.py). His own sounds fill the
## stereo picture; everything else comes from where it is in the level.

const NAMES: Array[String] = ["fist_ready", "fist", "fist_home", "starstep", "shrink", "grow", "fullmoon", "smash", "nova", "timehold", "rescue", "switch", "switch_off", "lever", "key", "wrong", "bell0", "bell1", "bell2", "bell3", "bell4", "gate", "cap", "breath", "flood", "glare", "near", "wrapped", "root", "boss_inhale", "boss_spit", "boss_blink",
	"step", "step_stone", "jump", "jump3", "walljump", "land", "land_hard", "slam", "wallrun", "glide", "dash", "airdash", "boost",
	"spring", "charge", "homing", "hit", "orbit", "sling", "twirl", "stomp", "pop", "kick", "grab", "throw", "mount", "ram", "leap", "clack", "crack", "crumble",
	"spark", "fire", "dust", "pod_dust", "pod_item", "power", "medal", "moonstone", "veil", "allstars", "life", "over", "checkpoint", "finish", "warp", "warp_out", "hurt", "death", "burst", "reborn", "comet",
	"warp_in", "stroke", "splash", "surface", "flip", "rope", "shatter", "swap", "geyser", "meteor", "laser", "unlock", "launch", "touchdown", "boss_wake", "boss_warn", "boss_slam", "boss_hit", "boss_dead", "menu_move", "menu_pick", "menu_back"]
const LEVEL := {&"dust": -3.0, &"step": -1.0, &"step_stone": -4.0, &"glide": -2.0, &"land": -1.0, &"menu_move": -1.0, &"death": -4.0, &"burst": -4.0, &"reborn": -4.0}
const TUNES := {"hub": [2, true], "dawn": [2, true], "gold": [4, false], "hollow": [-3, false], "aurora": [1, false], "storm": [2, false],
	"comet": [-1, false], "frost": [-1, false], "reef": [-1, false], "abyss": [-1, false], "vein": [-1, false], "ember": [-1, false],
	"sun": [2, false], "brass": [2, false], "wind": [2, false], "loom": [2, false], "engine": [2, false], "corona": [2, false], "grove": [1, false], "spore": [1, false], "vine": [1, false], "night": [1, false], "giant": [1, false], "thorn": [1, false], "herd": [1, false], "root": [1, false], "upside": [1, false], "brink": [0, false], "broken": [0, false], "echo": [0, false], "lances": [0, false], "fold": [0, false], "heavy": [0, false], "memory": [0, false], "maw": [0, false], "first": [0, false], "outro": [2, true]}      # key of each level's music
var _bank := {}
var _last := {}
var _when := {}
var _flat: Array[AudioStreamPlayer] = []
var _placed: Array[AudioStreamPlayer3D] = []
var _nf := 0
var _np := 0
var _dust_step := 0
var _dust_t := 0.0
var _key := 2
var _major := true
var played := {}      # how often each has sounded, for the tests

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in NAMES:
		var takes: Array[AudioStream] = []
		for k in range(0, 9):
			var at := "res://art/sfx/%s%s.ogg" % [n, "" if k == 0 else "_%d" % k]
			if ResourceLoader.exists(at):
				takes.append(load(at))
		_bank[StringName(n)] = takes
	for i in 20:
		var a := AudioStreamPlayer.new()
		a.bus = "Effects"
		add_child(a)
		_flat.append(a)
	for i in 14:
		var a := AudioStreamPlayer3D.new()
		a.bus = "Effects"
		a.unit_size = 22.0
		a.max_distance = 80.0
		a.panning_strength = 1.3
		a.attenuation_filter_cutoff_hz = 9000.0
		add_child(a)
		_placed.append(a)

func has(e: StringName) -> bool:
	return _bank.has(e) and not (_bank[e] as Array).is_empty()

## Dust rings up the scale the level's music is in.
func tune(theme: String) -> void:
	var k: Array = TUNES.get(theme, [2, true])
	_key = k[0]; _major = k[1]

func _process(dt: float) -> void:
	_dust_t -= dt
	if _dust_t < 0.0:
		_dust_step = 0

func play(e: StringName, step := 0, at := Vector3.INF, gain := 0.0) -> void:
	if e == &"lost": e = &"reborn"
	if not has(e):
		return
	var now := Time.get_ticks_msec()
	if now - int(_when.get(e, -1000)) < 28:      # a pile of the same sound at once is only louder
		return
	_when[e] = now
	played[e] = int(played.get(e, 0)) + 1
	var takes: Array = _bank[e]
	var k := randi() % takes.size()
	if takes.size() > 1 and k == int(_last.get(e, -1)):
		k = (k + 1) % takes.size()
	_last[e] = k
	var pitch := randf_range(0.975, 1.025)
	if e == &"stomp":      # each stomp in a chain rings higher
		pitch = pow(2.0, mini(step, 9) * 2.0 / 12.0)
	elif e in [&"dust", &"pod_dust"]:
		var scale: Array = [0, 2, 4, 7, 9] if _major else [0, 3, 5, 7, 10]
		pitch = pow(2.0, (_key + scale[_dust_step % 5] + 12 * (_dust_step / 5)) / 12.0)
		_dust_step = mini(_dust_step + 1, 10)
		_dust_t = 0.8
	elif e in [&"medal", &"moonstone", &"veil", &"allstars", &"checkpoint", &"power", &"finish", &"reborn", &"burst"] or String(e).begins_with("menu") or String(e).begins_with("bell"):
		pitch = 1.0
	var loud: float = LEVEL.get(e, 0.0) + gain
	if at != Vector3.INF:
		var p := _placed[_np]
		_np = (_np + 1) % _placed.size()
		p.stream = takes[k]
		p.position = at
		p.volume_db = loud + 2.0
		p.pitch_scale = pitch
		p.play()
		return
	if e == &"reborn":      # he is back: whatever was still ringing gets out of the way
		for old in _flat:
			if old.playing and old.has_meta("dying"):
				create_tween().tween_property(old, "volume_db", -50.0, 0.6)
	var a := _flat[_nf]
	a.remove_meta("dying")
	if e in [&"death", &"burst"]: a.set_meta("dying", true)
	_nf = (_nf + 1) % _flat.size()
	a.stream = takes[k]
	a.bus = "Menu" if String(e).begins_with("menu") else "Effects"
	a.volume_db = loud
	a.pitch_scale = pitch
	a.play()

## One footfall. hard is 0 to 1 with speed.
func foot(stone: bool, hard: float) -> void:
	play(&"step_stone" if stone else &"step", 0, Vector3.INF, lerpf(-9.0, 0.0, hard))
