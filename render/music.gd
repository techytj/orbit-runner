class_name Music
extends Node
## Cross-fades between tracks, and keeps the beat levels locked to the song.

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _name := ""
var loud := 0.8

func _ready() -> void:
	_a = AudioStreamPlayer.new(); _b = AudioStreamPlayer.new()
	add_child(_a); add_child(_b)

func play(track: String) -> void:
	if track == _name and _a.playing:
		return
	_name = track
	var was := _a
	_a = _b
	_b = was
	var s: AudioStreamOggVorbis = load("res://art/music/%s.ogg" % track)
	s.loop = true
	_a.stream = s
	_a.volume_db = -60.0
	_a.pitch_scale = 1.0
	_a.play()

func restart() -> void:
	if _a.playing: _a.seek(0.0)

func _process(dt: float) -> void:
	var full := linear_to_db(maxf(loud * 0.55, 0.0001))
	_a.volume_db = lerpf(_a.volume_db, full, 1.0 - exp(-5.0 * dt))
	_b.volume_db -= 26.0 * dt
	if _b.playing and _b.volume_db < -50.0:
		_b.stop()

## Nudge the song's speed so its beats land with the level's clock.
func follow(time: float) -> void:
	if not _a.playing or _a.stream == null:
		return
	var length := _a.stream.get_length()
	var at := _a.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var off := fposmod(time - at + length * 0.5, length) - length * 0.5
	if absf(off) > 0.35:
		_a.seek(fposmod(time, length))
		_a.pitch_scale = 1.0
	else:
		_a.pitch_scale = 1.0 + clampf(off * 0.35, -0.02, 0.02)
