class_name Sfx
extends Node
## Temporary sounds, made in code, so movement can be judged with feedback.

const RATE := 44100
var _bank := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _dust_step := 0
var _dust_t := 0.0

func _ready() -> void:
	for i in 12:
		var a := AudioStreamPlayer.new()
		add_child(a)
		_players.append(a)
	_bank = {
		&"jump": _tone(280, 620, 0.16, 0.25), &"jump3": _tone(330, 990, 0.30, 0.28),
		&"walljump": _tone(360, 760, 0.15, 0.25), &"land": _noise(0.07, 700, 0.28),
		&"land_hard": _noise(0.16, 420, 0.5), &"slam": _noise(0.35, 260, 0.8),
		&"dash": _noise(0.32, 2600, 0.35), &"airdash": _noise(0.22, 3200, 0.3),
		&"boost": _tone(220, 880, 0.35, 0.3), &"spring": _tone(240, 1100, 0.28, 0.32),
		&"hit": _tone(880, 220, 0.16, 0.35), &"homing": _tone(700, 1300, 0.12, 0.2),
		&"orbit": _tone(180, 360, 0.4, 0.25), &"sling": _tone(360, 1200, 0.3, 0.3),
		&"charge": _tone(110, 330, 0.6, 0.2), &"checkpoint": _chord([523, 659, 784], 0.7),
		&"finish": _chord([523, 659, 784, 1047], 1.6), &"lost": _tone(420, 90, 0.5, 0.3),
		&"wallrun": _noise(0.18, 1500, 0.2), &"glide": _noise(0.4, 900, 0.14),
		&"crack": _noise(0.18, 1300, 0.5), &"boss_wake": _tone(60, 190, 0.9, 0.7), &"boss_warn": _tone(300, 900, 0.5, 0.3),
		&"boss_slam": _noise(0.6, 260, 1.0), &"boss_hit": _tone(900, 90, 0.5, 0.6), &"boss_dead": _noise(1.6, 420, 1.0),
		&"mount": _tone(180, 320, 0.16, 0.4), &"ram": _noise(0.42, 700, 0.8), &"leap": _tone(330, 880, 0.22, 0.3),
		&"stomp": _tone(520, 180, 0.13, 0.4), &"kick": _tone(300, 700, 0.12, 0.35),
		&"grab": _tone(500, 620, 0.08, 0.25), &"throw": _noise(0.16, 2200, 0.3),
		&"twirl": _noise(0.26, 2800, 0.28), &"fire": _tone(900, 260, 0.18, 0.25),
		&"power": _chord([392, 523, 659, 784, 1047], 0.7), &"hurt": _tone(500, 140, 0.4, 0.35),
		&"medal": _chord([784, 988, 1175, 1568], 0.9), &"warp": _tone(700, 120, 0.45, 0.3),
		&"warp_out": _tone(120, 700, 0.4, 0.3), &"clack": _tone(260, 200, 0.07, 0.3),
		&"crumble": _noise(0.28, 900, 0.7), &"pod_item": _chord([523, 784, 1047], 0.45),
		&"pod_dust": _chord([1318, 1976], 0.3), &"pop": _tone(700, 240, 0.14, 0.25),
		&"spark": _noise(0.10, 3000, 0.25),
		&"dust": _chord([1318, 1976], 0.22),
	}

func _wav(f: Callable, secs: float) -> AudioStreamWAV:
	var n := int(secs * RATE)
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		b.encode_s16(i * 2, int(clampf(f.call(i / float(RATE), i / float(n)), -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	return w

func _tone(f0: float, f1: float, secs: float, gain: float) -> AudioStreamWAV:
	var ph := [0.0]
	return _wav(func(_t: float, k: float) -> float:
		ph[0] += TAU * lerpf(f0, f1, sqrt(k)) / RATE
		return (sin(ph[0]) + 0.25 * sin(ph[0] * 2.0)) * gain * minf(k * 40.0, 1.0) * pow(1.0 - k, 1.6), secs)

func _noise(secs: float, cut: float, gain: float) -> AudioStreamWAV:
	var s := [0.0, 0.0]
	var g := 1.0 - exp(-TAU * cut / RATE)
	return _wav(func(_t: float, k: float) -> float:
		s[0] += g * (randf_range(-1, 1) - s[0])
		s[1] += g * (s[0] - s[1])
		return s[1] * 3.0 * gain * minf(k * 60.0, 1.0) * pow(1.0 - k, 2.0), secs)

func _chord(notes: Array, secs: float) -> AudioStreamWAV:
	return _wav(func(t: float, k: float) -> float:
		var v := 0.0
		for i in notes.size():
			var at := t - i * 0.06
			if at > 0.0:
				v += sin(TAU * notes[i] * at) * exp(-at * 7.0) * minf(at * 400.0, 1.0)
		return v * 0.2 * (1.0 - k), secs)

func _process(dt: float) -> void:
	_dust_t -= dt
	if _dust_t < 0.0:
		_dust_step = 0

var loud := 1.0

func play(e: StringName, step := 0) -> void:
	if loud <= 0.0:
		return
	if not _bank.has(e):
		return
	var a := _players[_next]
	_next = (_next + 1) % _players.size()
	a.stream = _bank[e]
	a.volume_db = linear_to_db(loud)
	a.pitch_scale = randf_range(0.97, 1.03)
	if e == &"stomp":      # each stomp in a chain rings higher
		a.pitch_scale = pow(2.0, mini(step, 9) * 2.0 / 12.0)
	if e == &"dust":
		a.pitch_scale = pow(2.0, [0, 2, 4, 7, 9, 12][_dust_step % 6] / 12.0)
		_dust_step = mini(_dust_step + 1, 5)
		_dust_t = 0.7
	a.play()
