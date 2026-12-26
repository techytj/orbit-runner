class_name Atlas
extends Tale
## The star map, where every game begins: all five worlds hang in space, the locked ones behind their
## shields. He waits on a small rock with his rocket. Pick a world and he climbs in and flies there.

signal chosen(world: int)      # he has flown there
signal turned(n: StringName)
const ID := 130                # its course number
const AT: Array[Vector3] = [Vector3(-25, 2.5, -66), Vector3(-10.5, 10.5, -78), Vector3(4, -1.0, -70), Vector3(17, 9.5, -80), Vector3(30, -1.5, -76)]
const SIZE: Array[float] = [5.0, 3.7, 3.7, 3.9, 3.8]
const ROCK := Vector3(-15.5, -10.4, -33.0)
const WORDS: Array[String] = ["A broken ring-moon", "Ice, and the water under it", "Gears round a red giant", "A living, glowing forest", "The edge of everything"]

## Where the worlds hang behind the title: an arch round the name and the menu. They drift to their places on the map.
const ARCH: Array[Vector3] = [Vector3(-27, 0.5, -60), Vector3(-20, -9.5, -70), Vector3(25, -13.0, -72), Vector3(31, 2.5, -74), Vector3(46, -10.0, -82)]
var _risen := 0.0               # 0 behind the title, 1 on the map
var at := 0                    # the world he is looking at
var awake := false             # false behind the title
var pad := false
var _open: Array[bool] = []
var _shields: Array[MeshInstance3D] = []
var _hit: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _ship: Dictionary
var _yard: Voyage
var _go := -1.0                # seconds since he chose; below zero, still choosing
var _look := Vector3.ZERO
var _eye := Vector3.ZERO
var _mark: MeshInstance3D
var _beads: Array[Dictionary] = []
var _over: CanvasLayer
var _names: Array[Label] = []
var _title: Label
var _line: Label
var _keys: Label
var _held := Vector2i.ZERO
var _seen := 0.0      # seconds since he looked at another world
var _up := 0.0        # and since the map woke
var _from := Vector3.ZERO
var _said := {}

static func is_map(course: int) -> bool: return course == ID

func setup(p: CoursePath, i: int, h: Hero) -> void:
	hero = h
	if not made: make(p, i)
	_ship.base.rotation = Vector3.ZERO

var made := false
## Everything he will see here. It takes a while, so it is done on another thread, before this is on stage.
func make(p: CoursePath, i: int) -> void:
	made = true
	path = p; which = 0; at = i
	_r.seed = 77
	_right = Vector3.RIGHT; _in = Vector3.FORWARD
	for k in 5:
		_open.append(Worlds.open(k))
		var b := _body(k, SIZE[k])
		b.at = FAR + ARCH[k]
		b.node.position = b.at
		var n := Worlds.finished(k) / float(Worlds.LEVELS)      # an open world is awake, and shines more with every level
		b.heal = 1.0 if n == 1.0 else 0.88 + 0.07 * n if _open[k] else 0.0
		if k == 4 and b.heal < 1.0: b.heal = 0.0      # the black hole stays one until it is beaten
		_move(b, b.heal)
		b.corona.set_shader_parameter("power", b.strong * (0.75 if _open[k] else 0.03))
		var brass := StandardMaterial3D.new()      # quieter gears than in its own story, and quieter still when locked
		brass.albedo_color = Color(0.52, 0.34, 0.14) if _open[k] else Color(0.16, 0.12, 0.09)
		brass.metallic = 0.4; brass.roughness = 0.7; brass.disable_fog = true
		for q: Array in b.turn:
			if k == 2: q[0].material_override = brass
		var cage := SphereMesh.new()
		var far: float = SIZE[k] * [1.95, 1.5, 1.7, 1.5, 2.1][k]
		cage.radius = far; cage.height = far * 2.0; cage.radial_segments = 64; cage.rings = 32
		var m := ShaderMaterial.new()
		m.shader = load("res://render/shield.gdshader")
		m.render_priority = 3      # in front of the ring of the black hole
		m.set_shader_parameter("tint", (HUES[k] as Color).lerp(Color(0.55, 0.45, 1.0), 0.15))
		var s := _mesh(cage, b.at, m, self)
		s.visible = not _open[k]
		_shields.append(s)
	_way_marks()
	_perch()
	_mark = _ring()
	_streaks = _dust()
	_sun()
	_writing()
	_look = AT[at]
	_eye = FAR

## Small lights strung from world to world; the ones he may follow are lit.
func _way_marks() -> void:
	for k in 4:
		var a := AT[k]; var b := AT[k + 1]
		var mid := (a + b) * 0.5 + Vector3(0, [3.0, -3.0, 3.0, -3.0][k], 6.0)
		for i in range(1, 14):
			var t := i / 14.0
			var q := a.lerp(mid, t).lerp(mid.lerp(b, t), t)
			if q.distance_to(a) < SIZE[k] * 1.6 or q.distance_to(b) < SIZE[k + 1] * 1.55: continue
			var lit := _open[k + 1]
			var n := _mesh(CourseView.gem_mesh(), FAR + q, Materials.crystal(HUES[k + 1] if lit else Color(0.34, 0.38, 0.50), 3.0 if lit else 0.5), self)
			n.scale = Vector3.ONE * (0.42 if lit else 0.26)
			_beads.append({node = n, t = k + t, lit = lit, size = n.scale.x})

## The rock he waits on, with the rocket ready.
func _perch() -> void:
	var o := FAR + ROCK
	var rock := _rock(Color(0.27, 0.27, 0.36), 0.0)
	for i in 7:
		var n := _mesh(_pebble(i % 3), o + [Vector3(0, -2.5, 0), Vector3(-3.6, -2.2, -0.6), Vector3(3.8, -2.3, 0.3), Vector3(1.6, -4.0, -0.8), Vector3(-1.8, -4.2, 0.4), Vector3(6.6, -2.6, -1.8), Vector3(-6.4, -2.9, -1.4)][i], rock, self)
		n.scale = [Vector3(4.6, 2.5, 3.4), Vector3(3.0, 2.1, 2.7), Vector3(3.3, 2.2, 2.9), Vector3(2.8, 2.6, 2.3), Vector3(2.4, 2.3, 2.2), Vector3(0.9, 0.7, 0.8), Vector3(0.7, 0.6, 0.6)][i]
		n.rotation = Vector3(0.0, i * 1.3, 0.05 * i)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for i in 6:
		var g := _mesh(CourseView.gem_mesh(), o + [Vector3(-5.2, -0.2, 0.9), Vector3(-4.7, -0.4, 1.4), Vector3(-5.6, -0.6, 0.4), Vector3(5.5, -0.3, 1.0), Vector3(6.0, -0.6, 0.6), Vector3(5.1, -0.6, 1.5)][i], Materials.crystal(Color(0.45, 0.85, 1.0) if i < 3 else Color(0.75, 0.55, 1.0), 2.2), self)
		g.scale = Vector3(0.45, 1.1 - 0.12 * i, 0.45)
		g.rotation.z = [0.2, -0.3, 0.5, -0.2, -0.5, 0.25][i]
	_yard = Voyage.new()      # only for the rocket it knows how to build
	_yard.path = path
	add_child(_yard)
	_ship = _yard._rocket({pos = Vector2.ZERO, open = true})
	_ship.base.position = o + Vector3(1.6, 0.0, 0.0)
	_ship.base.rotation = Vector3.ZERO
	_ship.lamp.light_energy = 0.35
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 16.0; _lamp.light_energy = 1.1; _lamp.light_color = Color(0.70, 0.82, 1.0)
	add_child(_lamp)
	_lamp.position = o + Vector3(-5, 5, 7)

## Points at the world he is looking at.
func _ring() -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = 0.985; t.outer_radius = 1.0; t.rings = 128; t.ring_segments = 10
	return _mesh(t, FAR, Materials.crystal(Color(1.0, 0.82, 0.45), 3.4).duplicate(), self)

func _sun() -> void:
	_star_lamp = DirectionalLight3D.new()
	_star_lamp.light_color = Color(1.0, 0.94, 0.84)
	_star_lamp.light_energy = 0.45
	_star_lamp.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_star_lamp.shadow_enabled = true
	add_child(_star_lamp)
	_star_lamp.transform = Transform3D(Basis.looking_at(Vector3(30, -40, -105)), FAR + Vector3(-30, 40, 45))

func _label(size: int, weight: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", Hud.font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
	l.add_theme_constant_override("shadow_outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over.add_child(l)
	return l

func _writing() -> void:
	_over = CanvasLayer.new()
	_over.layer = 1
	add_child(_over)
	for k in 5:
		var l := _label(23, 600)
		l.text = "%s\n%s" % [Worlds.NAMES[k], _state(k)]
		_names.append(l)
	_title = _label(58, 800)
	_line = _label(28, 500)
	_keys = _label(26, 800)
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.10, 0.38, 1.0, 0.86); pill.border_color = Color(1.0, 0.84, 0.46)
	pill.set_border_width_all(2); pill.set_corner_radius_all(9); pill.skew = Vector2(0.17, 0)
	pill.content_margin_left = 26; pill.content_margin_right = 26; pill.content_margin_top = 8; pill.content_margin_bottom = 8
	pill.shadow_color = Color(0.16, 0.55, 1.0, 0.42); pill.shadow_size = 16
	_keys.add_theme_stylebox_override("normal", pill)
	_title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); _title.offset_top = 54.0
	_line.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); _line.offset_top = 130.0
	_over.hide()

func _state(k: int) -> String:
	return "Locked" if not _open[k] else "%d of %d levels" % [Worlds.finished(k), Worlds.LEVELS]

func _say(n: StringName) -> void:
	if sound: sound.play(n)

# ---------------------------------------------------------------- choosing

## The nearest world in the direction pushed.
static func toward(from: int, way: Vector2) -> int:
	var best := from
	var least := INF
	for k in 5:
		if k == from: continue
		var to := Vector2(AT[k].x - AT[from].x, AT[k].y - AT[from].y)
		var along := to.dot(way)
		if along <= 0.5 or along < to.length() * 0.42: continue
		var cost := to.length() + (to.length() - along) * 1.5
		if cost < least: least = cost; best = k
	return best

func look(k: int) -> void:
	if k == at or _go >= 0.0: return
	at = k
	_seen = 0.0
	_say(&"menu_move")

## Behind the title he only waits; the press that starts the game must not choose a world too.
func rouse(on: bool) -> void:
	if on and not awake: _up = 0.0
	awake = on

func pick() -> void:
	if _go >= 0.0 or not awake: return
	if not _open[at]:
		_hit[at] = 1.0
		_say(&"menu_back")
		if shake.is_valid(): shake.call(0.25)
		return
	_go = 0.0
	_from = _ship.base.global_position
	_said = {}
	_say(&"menu_pick")

func _unhandled_input(e: InputEvent) -> void:
	if not awake or _go >= 0.0 or get_tree().paused: return
	if e is InputEventMouseMotion or e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var cam := get_viewport().get_camera_3d()
		for k in 5:
			if cam.unproject_position(FAR + AT[k]).distance_to(e.position) > get_viewport().get_visible_rect().size.y * 0.13: continue
			look(k)
			if e is InputEventMouseButton: pick()
			return

func _choose() -> void:
	var v := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_down", "ui_up"))
	var way := Vector2i.ZERO
	if v.length() > 0.5: way = Vector2i(int(signf(v.x)), 0) if absf(v.x) >= absf(v.y) else Vector2i(0, int(signf(v.y)))
	if way != _held:
		_held = way
		if way != Vector2i.ZERO: look(toward(at, Vector2(way)))
	if _up > 0.15 and (Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept")): pick()

# ---------------------------------------------------------------- every frame

func step(dt: float) -> void:
	_t += dt
	_seen += dt
	_up += dt
	if awake and dt > 0.0 and _go < 0.0: _choose()
	if dt > 0.0: _risen = move_toward(_risen, 1.0 if awake else 0.0, dt * 0.9)
	var settled := smoothstep(0.0, 1.0, _risen)
	for k in 5:
		var b := _bodies[k]
		b.at = FAR + ARCH[k].lerp(AT[k], settled)
		_move(b, b.heal)
		b.corona.set_shader_parameter("wave", 0.0)
		if not _open[k]:
			for q: Array in b.fade: q[0].set_shader_parameter("power", 0.02)
		var strong: float = b.strong * ((0.75 if _open[k] else 0.03) + (0.25 if k == at and awake else 0.0))
		b.corona.set_shader_parameter("power", strong if k < 4 or b.heal >= 1.0 else 0.0)
		b.globe.rotation.y = b.spin + _t * 0.05
		b.node.global_position = b.at + Vector3.UP * sin(_t * 0.5 + k * 1.7) * 0.35
		_hit[k] = move_toward(_hit[k], 0.0, dt * 1.8)
		_shields[k].rotation = Vector3(0.2, -_t * 0.08, 0.1)
		(_shields[k].material_override as ShaderMaterial).set_shader_parameter("hit", _hit[k])
		_shields[k].global_position = b.node.global_position + Vector3.RIGHT * sin(_t * 60.0) * 0.25 * _hit[k]
	for q in _beads:
		var glow := pow(0.5 + 0.5 * cos(_t * 2.6 - q.t * 9.0), 5.0) if q.lit else 0.0
		q.node.scale = Vector3.ONE * maxf(q.size * (1.0 + glow * 0.9) * smoothstep(0.7, 1.0, _risen), 0.001)
		q.node.rotation.y = _t * 1.4 + q.t
	var want: float = SIZE[at] * [2.05, 1.62, 1.82, 1.62, 2.3][at]
	_mark.visible = awake and _go < 1.6
	_mark.global_position = _bodies[at].node.global_position
	_mark.scale = Vector3.ONE * want * (1.0 + 0.25 * (1.0 - smoothstep(0.0, 0.25, _seen)) + 0.02 * sin(_t * 3.0))
	_mark.rotation = Vector3(PI / 2.0, 0, 0)
	if _go < 0.0: _rest(dt)
	else: _fly(dt)
	var r := _ship
	r.flame.scale = Vector3(1, 1.0 + 0.12 * sin(_t * 50.0), 1) * maxf(r.power, 0.001)
	r.flame.visible = r.power > 0.01
	r.fire.set_shader_parameter("power", 0.6 + r.power)
	r.glow.light_energy = r.power * 9.0
	_write(dt)

func _rest(dt: float) -> void:
	hide_hero = false
	hero_pose = "idle"
	hero_at = _ship.base.global_position + Vector3(-3.6, 0.0, 0.7)
	var ease_ := 1.0 - exp(-4.0 * dt) if dt > 0.0 else 0.0
	_look = _look.lerp(AT[at] if awake else Vector3(0, 0, -72), ease_)
	var c := Vector3(_look.x * 0.10, _look.y * 0.08, 0.0) + Vector3(sin(_t * 0.21) * 0.5, sin(_t * 0.17) * 0.3, 0)
	_eye = FAR + c
	film_at = _eye
	film_to = FAR + Vector3(1.8 + _look.x * 0.16, 1.4 + _look.y * 0.12, -70.0)

func _once_at(key: String, when: float, what: Callable) -> void:
	if _go >= when and not _said.has(key):
		_said[key] = true
		what.call()

const HOP := 0.75
const LIFT := 1.75
const AWAY := 2.9
const THERE := 6.4
func _fly(dt: float) -> void:
	var was := _go
	_go += dt
	if was > 0.4 and Input.is_action_just_pressed("jump"): _go = THERE
	var r := _ship
	var near := _from + Vector3(-1.5, 3.2, 14.0)
	var goal: Vector3 = _bodies[at].node.global_position
	var x := smoothstep(0.0, HOP + 0.3, _go)
	film_at = _eye.lerp(near, x)
	film_to = (FAR + AT[at]).lerp(_from + Vector3(0, 2.6, 0), x)
	if _go < HOP:
		var k := _go / HOP
		_once_at("jump", 0.0, func() -> void: _say(&"jump"))
		hero_at = (_from + Vector3(-3.6, 0.0, 0.7)).lerp(_from + Vector3(0, 2.3, 1.3), k) + Vector3.UP * sin(PI * k) * 1.5
		return
	hide_hero = true
	_once_at("in", HOP, func() -> void: _say(&"grab"))
	_once_at("fire", HOP + 0.05, func() -> void: _say(&"launch"); r.puff.emitting = true)
	if _go < LIFT:
		var k := (_go - HOP) / (LIFT - HOP)
		r.power = 0.45 * k
		r.node.position = Vector3(sin(_t * 71.0) * 0.03 * k, 0.95, 0)
		if shake.is_valid(): shake.call(0.15 + 0.25 * k)
		return
	r.power = 0.45 + 0.55 * minf((_go - LIFT) * 3.0, 1.0)
	# off the rock, then one long bend across space to the world he chose
	var start := _from + Vector3(0, 0.95, 0)
	var top := start + Vector3(0, 13.0, 0)
	var end := goal + (start - goal).normalized() * SIZE[at] * 1.3
	var k := clampf((_go - LIFT) / (THERE - LIFT), 0.0, 1.0)
	var u := k * k * (2.2 - 1.2 * k)
	var spot := func(t: float) -> Vector3:
		var a := start.lerp(top, t); var b := top.lerp(end, t)
		return a.lerp(b, t)
	var here: Vector3 = spot.call(u)
	var ahead: Vector3 = spot.call(minf(u + 0.02, 1.02)) - here
	var up := ahead.normalized()
	var side := up.cross(Vector3.BACK).normalized()
	r.node.global_transform = Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * 1.12 * lerpf(1.0, 0.7, smoothstep(0.7, 1.0, k))), here)
	if _go > AWAY - 0.6: r.puff.emitting = false
	if shake.is_valid(): shake.call(0.5 * (1.0 - k))
	var behind := here - up * 11.0 + Vector3(0, 2.6, 5.0)
	var j := smoothstep(0.0, 0.45, k)
	film_at = near.lerp(behind, j)
	film_to = here.lerp(goal, smoothstep(0.25, 0.9, k) * 0.6)
	_streaks.visible = _go > AWAY
	_streaks.emitting = _streaks.visible
	_streaks.global_position = here
	_streaks.global_basis = Basis(up, up.cross(Vector3.BACK).normalized(), Vector3.BACK).orthonormalized() if absf(up.z) < 0.95 else Basis(Vector3.BACK, -PI / 2.0)
	if _go >= THERE and not _said.has("there"):
		_said.there = true
		chosen.emit(at)

func _write(dt: float) -> void:
	_over.visible = awake and not get_tree().paused
	if not _over.visible: return
	var cam := get_viewport().get_camera_3d()
	var on := 1.0 if _go < 0.0 else 0.0
	for k in 5:
		var l := _names[k]
		var p := cam.unproject_position(_bodies[k].node.global_position - Vector3.UP * SIZE[k] * [1.75, 1.6, 1.8, 1.65, 2.05][k])
		l.position = p - Vector2(l.size.x * 0.5, 0)
		l.modulate.a = move_toward(l.modulate.a, on * (0.0 if k == at else 0.9 if _open[k] else 0.55), dt * 5.0)
	_title.text = Worlds.NAMES[at]
	_title.add_theme_color_override("font_color", (HUES[at] as Color).lerp(Color.WHITE, 0.55))
	if _open[at]:
		var n := Worlds.stars(at)
		_line.text = "World %d  ·  %s" % [at + 1, WORDS[at]] + ("  ·  %d of %d stars" % [n, Worlds.STARS] if n > 0 else "")
	else: _line.text = "World %d  ·  Finish all %d levels of %s to unlock it" % [at + 1, Worlds.LEVELS, Worlds.NAMES[at - 1]]
	_keys.text = "%s   Fly there" % ("A" if pad else "Space")      # under the world he is looking at
	_keys.visible = _open[at]
	_keys.reset_size()
	_keys.position = cam.unproject_position(_bodies[at].node.global_position - Vector3.UP * SIZE[at] * [2.2, 1.9, 2.1, 1.9, 2.5][at]) - Vector2(_keys.size.x * 0.5, 0)
	for l: Label in [_title, _line, _keys]: l.modulate.a = move_toward(l.modulate.a, on * 1.0, dt * 5.0)
