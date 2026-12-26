class_name Music
extends Node
## Two layers that fit together exactly: harmony and tune, and drums. The drums ease back
## when nothing is happening and drop away when he falls. Beat levels are locked to the song.

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _name := ""
var _drive := 0.0       # drums, in decibels
var _lull := 0.0        # seconds without much going on
var _bend := 1.0        # the tape slowing down when a life is lost
var _keep := false      # the beat is the level: never thin it out
var _clock := -1.0      # the level's time when last followed
var _sought := -1000    # when the song was last moved: it takes a moment to get there

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_a = AudioStreamPlayer.new(); _b = AudioStreamPlayer.new()
	for p in [_a, _b]:
		p.bus = "Music"
		add_child(p)

func play(track: String) -> void:
	_keep = track in ["aurora", "engine"]
	if not ResourceLoader.exists("res://art/music/%s_bed.ogg" % track): track = "hub"
	if track == _name and _a.playing:
		return
	_name = track
	var was := _a
	_a = _b
	_b = was
	var both := AudioStreamSynchronized.new()
	both.stream_count = 2
	for i in 2:
		var s: AudioStreamOggVorbis = load("res://art/music/%s_%s.ogg" % [track, ["bed", "drive"][i]])
		s.loop = true
		both.set_sync_stream(i, s)
	_a.stream = both
	_a.volume_db = -50.0
	_a.pitch_scale = 1.0
	_drive = 0.0
	_lull = 0.0
	_a.play()

func restart() -> void:
	if _a.playing: _a.seek(0.0)

func length() -> float:
	return (_a.stream as AudioStreamSynchronized).get_sync_stream(0).get_length()

func update(p: PlayerSim, dt: float) -> void:
	_a.volume_db = lerpf(_a.volume_db, -2.0, 1.0 - exp(-5.0 * dt))
	_b.volume_db -= 26.0 * dt
	if _b.playing and _b.volume_db < -50.0:
		_b.stop()
	var dying := p.dead_t > 0.0
	_lull = 0.0 if p.speed() > 3.0 or not p.world.boss.is_empty() and not p.world.boss.state in ["sleep", "dead"] else _lull + dt
	var want := -50.0 if dying else -10.0 if _lull > 6.0 and not _keep else 0.0
	_drive = lerpf(_drive, want, 1.0 - exp(-(9.0 if dying else 1.2 if want < _drive else 4.0) * dt))
	(_a.stream as AudioStreamSynchronized).set_sync_stream_volume(1, _drive)
	_bend = lerpf(_bend, 0.55 if dying else 0.72 if p.world.slow > 0.0 else 1.0, 1.0 - exp(-(3.0 if dying else 9.0) * dt))
	if dying or absf(_bend - 1.0) > 0.004:
		_a.pitch_scale = _bend
	elif not _keep:
		_a.pitch_scale = 1.0

## Nudge the song's speed so its beats land with the level's clock, in the levels built on their song.
func follow(time: float, back := false) -> void:
	var still := time == _clock      # paused or in a film: seeking to a stopped clock holds one note for ever
	_clock = time
	if not _keep or still and not back or not _a.playing or _a.stream == null or _bend < 0.99 and not back:
		return
	if not back and Time.get_ticks_msec() - _sought < 150: return
	var long := length()
	var at := _a.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var off := fposmod(time - at + long * 0.5, long) - long * 0.5
	if back or absf(off) > 0.18:
		_a.seek(fposmod(time + (AudioServer.get_output_latency()), long))
		_sought = Time.get_ticks_msec()
		if back: _bend = 1.0
		_a.pitch_scale = 1.0
	else:
		_a.pitch_scale = 1.0 + clampf(off * 0.35, -0.02, 0.02)
