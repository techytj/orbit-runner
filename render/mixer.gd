class_name Mixer
extends RefCounted
## The mixing desk: a channel each for music, the air of the level, effects and menus,
## an echo on the effects that suits the place, and a limiter so nothing ever clips.

static var _wall := 0.0

static func setup() -> void:
	if AudioServer.get_bus_index("Music") >= 0:
		return
	for name: String in ["Music", "Ambience", "Effects", "Menu"]:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, name)
		AudioServer.set_bus_send(i, "Master")
	for name: String in ["Music", "Ambience"]:
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = 20000.0
		f.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(AudioServer.get_bus_index(name), f)
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(name), 0, false)
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Effects"), AudioEffectReverb.new())
	var l := AudioEffectHardLimiter.new()
	l.ceiling_db = -0.8
	AudioServer.add_bus_effect(0, l)

static func volume(name: String, v: float) -> void:
	var i := AudioServer.get_bus_index(name)
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)))      # squared, so the slider feels even

## How much the place itself answers back.
static func place(theme: String) -> void:
	var r: AudioEffectReverb = AudioServer.get_bus_effect(AudioServer.get_bus_index("Effects"), 0)
	var k: Array = {"hollow": [0.86, 0.45, 0.20, 90.0], "storm": [0.72, 0.55, 0.10, 60.0], "gold": [0.70, 0.60, 0.09, 70.0], "aurora": [0.78, 0.35, 0.11, 60.0],
		"comet": [0.85, 0.40, 0.12, 80.0], "frost": [0.74, 0.35, 0.10, 60.0], "reef": [0.86, 0.60, 0.17, 80.0], "abyss": [0.92, 0.65, 0.22, 110.0], "vein": [0.86, 0.45, 0.20, 90.0], "ember": [0.80, 0.55, 0.15, 80.0],
		"brass": [0.70, 0.50, 0.10, 50.0], "loom": [0.88, 0.35, 0.18, 90.0], "engine": [0.76, 0.45, 0.14, 60.0], "corona": [0.80, 0.50, 0.13, 80.0]}.get(theme, [0.50, 0.70, 0.05, 40.0])
	r.room_size = k[0]; r.damping = k[1]; r.wet = k[2]; r.predelay_msec = k[3]
	r.dry = 1.0; r.spread = 1.0; r.hipass = 0.25

## 0 is clear, 1 is heard through a wall. For menus and for losing a life.
static func muffle(to: float, dt: float, speed := 9.0) -> void:
	_wall = lerpf(_wall, to, 1.0 - exp(-speed * dt))
	for name: String in ["Music", "Ambience"]:
		var i := AudioServer.get_bus_index(name)
		var on := _wall > 0.01
		AudioServer.set_bus_effect_enabled(i, 0, on)
		if on:
			(AudioServer.get_bus_effect(i, 0) as AudioEffectLowPassFilter).cutoff_hz = 20000.0 * pow(0.02, _wall)
