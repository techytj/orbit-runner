class_name Soundscape
extends Node3D
## The air of the level, and the steady sounds in it: waterfalls, doors, the rail under his
## feet, wind in his ears, the fire wall and the Magnetar. Each comes from where it is.

const SHARED := {"skyhook": "wind", "lens": "gold", "farside": "hollow", "thaw": "reef", "rays": "frost", "tail": "comet", "balance": "brass", "orrery": "loom", "eclipse": "corona",
	"spore": "grove", "vine": "grove", "night": "deep", "giant": "grove", "thorn": "deep", "herd": "gold", "root": "deep", "upside": "grove",
	"broken": "brink", "echo": "brink", "lances": "maw", "fold": "deep", "heavy": "brink", "memory": "aurora", "first": "brink"}
var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _bed := ""
var _own := {}          # name -> [player, wanted loudness 0 to 1]
var _falls: Array[Vector3] = []
var _doors: Array[Vector3] = []
var _pick := 0.0
var path: CoursePath

static func _loop(name: String) -> AudioStreamOggVorbis:
	name = SHARED.get(name, name)      # themes that sound alike share one
	if not ResourceLoader.exists("res://art/ambience/%s.ogg" % name): name = "dawn"
	var s: AudioStreamOggVorbis = load("res://art/ambience/%s.ogg" % name)
	s.loop = true
	return s

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_a = AudioStreamPlayer.new(); _b = AudioStreamPlayer.new()
	for p in [_a, _b]:
		p.bus = "Ambience"
		add_child(p)
	for name: String in ["rush", "grind"]:
		var p := AudioStreamPlayer.new()
		p.stream = _loop(name)
		p.bus = "Effects" if name == "grind" else "Ambience"
		p.volume_db = -60.0
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		_own[name] = [p, 0.0]
	for name: String in ["falls", "falls2", "door", "roar", "magnet"]:
		var p := AudioStreamPlayer3D.new()
		p.stream = _loop(name.trim_suffix("2"))
		p.bus = "Ambience"
		p.volume_db = -60.0
		p.unit_size = {"falls": 30.0, "falls2": 30.0, "door": 9.0, "roar": 24.0, "magnet": 18.0}[name]
		p.max_distance = {"falls": 130.0, "falls2": 130.0, "door": 34.0, "roar": 110.0, "magnet": 90.0}[name]
		p.attenuation_filter_cutoff_hz = 6000.0
		p.panning_strength = 1.4
		if name == "falls2": p.pitch_scale = 0.93      # so two falls never sound as one
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		_own[name] = [p, 0.0]

func level(theme: String, w: WorldSim, cp: CoursePath, falls: Array[Vector3]) -> void:
	path = cp
	_falls = falls
	_doors.clear()
	for q in w.portals:
		if q.open: _doors.append(cp.to3(q.pos))
	Mixer.place(theme)
	_pick = 0.0
	if theme == _bed and _a.playing:
		return
	_bed = theme
	var was := _a
	_a = _b
	_b = was
	_a.stream = _loop(theme)
	_a.volume_db = -50.0
	_a.play(randf() * 40.0)

func _near(all: Array[Vector3], to: Vector3, skip := Vector3.INF) -> Vector3:
	var best := Vector3.INF
	for p in all:
		if p != skip and (best == Vector3.INF or p.distance_squared_to(to) < best.distance_squared_to(to)):
			best = p
	return best

func _place(name: String, at: Vector3, loud: float) -> void:
	var p: AudioStreamPlayer3D = _own[name][0]
	if at == Vector3.INF:
		_own[name][1] = 0.0
		return
	if p.position.distance_to(at) > 12.0 and p.volume_db > -45.0:
		_own[name][1] = 0.0      # fade away here before starting there
		return
	p.position = at
	_own[name][1] = loud

func update(p: PlayerSim, ear: Vector3, dt: float) -> void:
	_a.volume_db = lerpf(_a.volume_db, 3.0, 1.0 - exp(-2.0 * dt))
	_b.volume_db -= 18.0 * dt
	if _b.playing and _b.volume_db < -50.0:
		_b.stop()
	var w := p.world
	var alive := p.dead_t <= 0.0
	_own.rush[1] = clampf((p.speed() - 9.0) / 26.0, 0.0, 1.0) * (1.0 if alive else 0.0)
	(_own.rush[0] as AudioStreamPlayer).pitch_scale = 0.8 + 0.5 * _own.rush[1]
	var railing := alive and p.mode == PlayerSim.GROUND and p.chain >= 0 and w.terrain.chains[p.chain].kind == "rail"
	_own.grind[1] = 0.8 if railing else 0.0
	(_own.grind[0] as AudioStreamPlayer).pitch_scale = 0.75 + clampf(absf(p.gs) / 40.0, 0.0, 0.8)
	_pick -= dt
	if _pick <= 0.0:
		_pick = 0.4
		var one := _near(_falls, ear)
		_place("falls", one, 0.8)
		_place("falls2", _near(_falls, ear, one), 0.6)
		_place("door", _near(_doors, ear), 0.8)
	if not w.chase.is_empty() and w.watch > w.chase.from and w.watch - w.chase.x < 60.0:
		(_own.roar[0] as Node3D).position = path.to3(Vector2(w.chase.x, p.pos.y))
		_own.roar[1] = 1.0
	else:
		_own.roar[1] = 0.0
	if not w.boss.is_empty() and not w.boss.state in ["sleep", "dead"]:
		(_own.magnet[0] as Node3D).position = path.to3(w.boss.pos)
		_own.magnet[1] = 0.8
	else:
		_own.magnet[1] = 0.0
	for k: String in _own:
		var n: Node = _own[k][0]
		var want := linear_to_db(maxf(float(_own[k][1]), 0.0001))
		n.volume_db = lerpf(n.volume_db, maxf(want, -60.0), 1.0 - exp(-(14.0 if k == "grind" else 5.0) * dt))
		var on: bool = n.volume_db > -48.0 or want > -48.0
		if on != n.playing:
			if on: n.play()      # from the start: finding a place inside the file would hold up the picture
			else: n.stop()
