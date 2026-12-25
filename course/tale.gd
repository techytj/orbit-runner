class_name Tale
extends Node3D
## What happens after each world's last level, played out on a real stage: he stands on a cliff in the
## world he has just saved and watches it come back to life overhead. After the last one, he flies home
## past all five. The words and the timing are in ui/epilogue.gd; this moves the camera, him and the sky.

const FIRST := 120      # course number of the first world's ending
const HUES := [Color(0.50, 0.70, 1.0), Color(0.40, 0.90, 1.0), Color(1.0, 0.60, 0.22), Color(0.45, 1.0, 0.65), Color(0.72, 0.45, 1.0), Color(1.0, 0.86, 0.62)]
const THEMES := ["dawn", "comet", "sun", "grove", "first"]
const FAR := Vector3(0, 2400, 0)      # where the scenes in open space are set, out of sight of any ground

var sound: Sfx
var shake: Callable
var space: Callable      # call with true out among the stars, false on the ground
var film_at := Vector3.ZERO
var film_to := Vector3.ZERO
var cut := false         # the camera has jumped
var hero_at := Vector3.INF
var hero_pose := "idle"
var hide_hero := false
var which := 0
var path: CoursePath
var hero: Hero
var _right: Vector3
var _in: Vector3
var _foot: Vector3
var _shot := ""
var _t := 0.0
var _bodies: Array[Dictionary] = []
var _done := {}
var _wake := 0.0
var _tail: MeshInstance3D
var _streaks: GPUParticles3D
var _lamp: OmniLight3D
var _spark: MeshInstance3D
var _star_lamp: DirectionalLight3D
var _r := RandomNumberGenerator.new()

static func is_tale(course: int) -> bool: return course >= FIRST and course < FIRST + Worlds.WORLDS

## A quiet headland with nothing on it to do.
static func stage(i: int) -> WorldSim:
	var c := Course.new()
	c.open_start(Vector2(-60, 0))
	c.flat(46); c.hill(16, 3.2); c.flat(9); c.hill(20, -2.0); c.flat(60)
	c.w.goal_x = c.at.x - 4.0      # far out of the picture
	c.open_end()
	c.w.vista = 3.0
	c.w.start = Vector2(3.0, 5.0)
	c.w.theme = THEMES[i]
	c.w.kill_y = -30.0
	return c.w

func setup(p: CoursePath, i: int, h: Hero) -> void:
	path = p; which = i; hero = h
	_r.seed = 40 + i
	var x := h.p.pos.x
	_foot = path.to3(Vector2(x, h.p.pos.y - PlayerSim.R))
	_right = (path.to3(Vector2(x + 1.0, 0)) - path.to3(Vector2(x, 0))).normalized()
	_in = -path.side(x).normalized()
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 9.0; _lamp.light_energy = 0.0; _lamp.light_color = HUES[i]
	add_child(_lamp)
	_star_lamp = DirectionalLight3D.new()      # the light the sky event throws on him and the rocks
	_star_lamp.light_color = HUES[5 if i == 4 else i]
	_star_lamp.light_energy = 0.0
	_star_lamp.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_star_lamp)
	var main := _body(i, 42.0)
	main.at = _foot + _spot(78, 74, 205)
	_star_lamp.look_at_from_position(main.at, _foot)
	if i < 4:
		var next := _body(i + 1, 15.0)
		next.at = _foot + _spot(-62, 66, 190)
		_spark = _comet_tail(0.9, 34.0, HUES[i], self)
		_spark.hide()
	else:
		for k in 5:
			var b := _body(k if k < 4 else 5, 26.0)
			b.at = FAR + _right * (k * 420.0)
			b.wake = 1.0
			_move(b, 1.0)
	_tail = _comet_tail(0.62, 9.0, Color(1.0, 0.82, 0.50), self)
	_tail.hide()
	_streaks = _dust()
	for b in _bodies: b.node.global_position = b.at

func _spot(x: float, y: float, deep: float) -> Vector3: return _right * x + Vector3.UP * y + _in * deep

# ---------------------------------------------------------------- the bodies

func _mesh(m: Mesh, at: Vector3, mat: Material, up: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m; n.position = at
	if mat: n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	up.add_child(n)
	return n

func _mat(shader: String, sets: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://render/%s.gdshader" % shader)
	m.set_shader_parameter("noise", Materials.noise())
	for k: String in sets: m.set_shader_parameter(k, sets[k])
	return m

static func _pebble(i: int) -> ArrayMesh:
	var s := SphereMesh.new()
	s.radius = 1.0; s.height = 2.0; s.radial_segments = 22; s.rings = 12
	var n := FastNoiseLite.new()
	n.seed = 300 + i; n.frequency = 0.55
	var cell := FastNoiseLite.new()
	cell.noise_type = FastNoiseLite.TYPE_CELLULAR; cell.seed = i; cell.frequency = 0.75
	var a := s.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var long := Vector3(1.0, [0.62, 0.8, 0.5][i % 3], [0.75, 0.6, 0.9][i % 3])
	for k in v.size(): v[k] = v[k] * long * (1.0 + n.get_noise_3dv(v[k]) * 0.55 + cell.get_noise_3dv(v[k] * 1.4) * 0.35)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for k in v.size(): st.set_smooth_group(0); st.add_vertex(v[k])
	for k in idx: st.add_index(k)
	st.generate_normals()
	return st.commit()

static func _rock(tint: Color, own := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = Materials.tex("rock_boulder_dry", "diff")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = Materials.tex("rock_boulder_dry", "nor")
	m.normal_scale = 1.7
	m.roughness = 0.8
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * own
	m.disable_fog = true
	return m

## A swarm of pieces that can fly between two arrangements.
func _swarm(b: Dictionary, mesh: Mesh, mat: Material, froms: Array, tos: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = froms.size()
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.custom_aabb = AABB(Vector3.ONE * -b.r * 8.0, Vector3.ONE * b.r * 16.0)
	b.node.add_child(n)
	var spins: Array[Vector3] = []
	for k in froms.size(): spins.append(Vector3(_r.randf_range(-1, 1), _r.randf_range(-1, 1), _r.randf_range(-1, 1)))
	b.swarms.append({mm = mm, a = froms, z = tos, spins = spins})

func _comet_tail(wide: float, long: float, tint: Color, up: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	const S := 28
	for i in N + 1:
		var v := float(i) / N
		var r := wide * (smoothstep(-0.02, 0.10, v) * 0.75 + v * 1.7)
		for k in S + 1:
			var a := TAU * k / S
			st.set_uv(Vector2(float(k) / S, v))
			st.set_normal(Vector3(0, cos(a), sin(a)))
			st.add_vertex(Vector3(-v * long, cos(a) * r, sin(a) * r))
	for i in N:
		for k in S:
			var q := i * (S + 1) + k
			for j: int in [q, q + 1, q + S + 1, q + 1, q + S + 2, q + S + 1]: st.add_index(j)
	return _mesh(st.commit(), Vector3.ZERO, _mat("tail", {tint = tint}), up)

func _body(kind: int, r: float) -> Dictionary:
	var node := Node3D.new()
	add_child(node)
	var b := {kind = kind, r = r, node = node, at = Vector3.ZERO, wake = 0.0, swarms = [], turn = [], grow = [], fade = [], spin = _r.randf() * TAU}
	_bodies.append(b)
	var hue: Color = HUES[kind]
	if kind == 4:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * r * 6.4
		b.hole = _mat("hole", {warm = Color(1.0, 0.66, 0.36), cold = Color(0.50, 0.30, 1.0)})
		_mesh(quad, Vector3.ZERO, b.hole, node)
	var ball := SphereMesh.new()
	ball.radius = r; ball.height = r * 2.0; ball.radial_segments = 128; ball.rings = 64
	b.skin = _mat("planet", {kind = 5 if kind == 4 else kind, sun = (Themes.now.sun_dir as Vector3).normalized()})
	b.globe = _mesh(ball, Vector3.ZERO, b.skin, node)
	b.globe.rotation = Vector3(0.25, b.spin, 0.18)
	var glow := QuadMesh.new()
	glow.size = Vector2.ONE * r * 7.0
	b.corona = _mat("corona", {tint = HUES[5] if kind == 4 else hue, edge = 2.0 / 7.0, rays = 1.0 if kind in [2, 4, 5] else 0.12})
	b.glow = _mesh(glow, Vector3.ZERO, b.corona, node)
	b.strong = {0: 0.34, 1: 0.50, 2: 1.25, 3: 0.40, 4: 1.35, 5: 1.35}[kind]
	match kind:
		0: _halo(b)
		1: _ice(b)
		2: _clockwork(b)
		3: _garden(b)
		4: _debris(b)
	return b

## The Halo: a broken ring that finds its shape again.
func _halo(b: Dictionary) -> void:
	var r: float = b.r
	b.globe.scale = Vector3.ONE * 0.62
	b.glow.scale = Vector3.ONE * 0.62
	b.tilt = Basis.from_euler(Vector3(0.42, 0.0, 0.30))
	for shape in 3:
		var a: Array[Transform3D] = []
		var z: Array[Transform3D] = []
		for i in 330:
			var ang := _r.randf() * TAU
			var far := r * (1.12 + pow(_r.randf(), 0.8) * 0.62)
			var size := r * (0.011 + pow(_r.randf(), 5.0) * 0.060)
			var home := Vector3(cos(ang) * far, _r.randfn() * r * 0.012, sin(ang) * far)
			var lost := home * _r.randf_range(0.9, 2.3) + Vector3(_r.randfn(), _r.randfn() * 0.8, _r.randfn()) * r * 0.55
			var turn := Basis.from_euler(Vector3(_r.randf(), _r.randf(), _r.randf()) * TAU).scaled(Vector3.ONE * size)
			z.append(Transform3D(b.tilt * turn, b.tilt * home))
			a.append(Transform3D(turn, b.tilt * lost))
		_swarm(b, _pebble(shape), _rock(Color(0.92, 0.98, 1.22)), a, z)
	for k in 3:      # light that runs round it once it is whole
		var ring := TorusMesh.new()
		var at: float = r * [1.15, 1.42, 1.70][k]
		ring.inner_radius = at - r * 0.004; ring.outer_radius = at + r * 0.004
		ring.rings = 160; ring.ring_segments = 8
		var m := Materials.crystal(Color(0.55, 0.80, 1.0), 2.4).duplicate()
		var n := _mesh(ring, Vector3.ZERO, m, b.node)
		n.basis = b.tilt
		b.grow.append([n, 0.62, 0.95, true])

## The comet: its shell of ice lets go, and the tail streams again.
func _ice(b: Dictionary) -> void:
	var r: float = b.r
	b.globe.scale = Vector3(1.0, 0.86, 0.90) * 0.84
	b.glow.scale = Vector3.ONE * 0.9
	for shape in 2:
		var a: Array[Transform3D] = []
		var z: Array[Transform3D] = []
		for i in 90:
			var out := Vector3(_r.randfn(), _r.randfn(), _r.randfn()).normalized()
			var size := r * _r.randf_range(0.05, 0.20)
			var up := Basis(Quaternion(Vector3.UP, out)) * Basis(Vector3.UP, _r.randf() * TAU)
			a.append(Transform3D(up.scaled(Vector3.ONE * size), out * r * 0.78 * Vector3(1.0, 0.86, 0.90)))
			z.append(Transform3D(up.rotated(Vector3.RIGHT, _r.randf() * 3.0).scaled(Vector3.ONE * size * 0.55), out * r * _r.randf_range(1.5, 3.4) - _right * r * _r.randf_range(0.0, 3.0)))
		_swarm(b, _shard(shape), _icy(), a, z)
	var tails := Node3D.new()
	b.node.add_child(tails)
	tails.basis = Basis(_right, Vector3.UP, _right.cross(Vector3.UP)) * Basis.from_euler(Vector3(0, 0.25, -0.34))
	for q: Array in [[0.80, 8.0, Color(0.35, 0.85, 1.0)], [0.46, 10.5, Color(0.75, 0.70, 1.0)], [0.25, 6.0, Color(0.9, 1.0, 1.0)]]:
		var t := _comet_tail(r * q[0], r * q[1], q[2], tails)
		b.fade.append([t.material_override, 0.25, 1.0, 0.62])

static func _shard(i: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 11 + i
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low: Array[Vector3] = []
	var mid: Array[Vector3] = []
	for k in 6:
		var a := TAU * k / 6.0 + r.randf() * 0.4
		low.append(Vector3(cos(a), 0, sin(a)) * r.randf_range(0.5, 0.9))
		mid.append(Vector3(cos(a), 0, sin(a)) * r.randf_range(0.6, 1.0) + Vector3(0, r.randf_range(0.5, 0.9), 0))
	var top := Vector3(r.randf_range(-0.3, 0.3), r.randf_range(1.5, 2.1), 0)
	for k in 6:
		var j := (k + 1) % 6
		for t: Array in [[low[k], mid[k], low[j]], [low[j], mid[k], mid[j]], [mid[k], top, mid[j]], [low[k], low[j], Vector3(0, -0.6, 0)]]:
			for v: Vector3 in t: st.add_vertex(v)
	st.generate_normals()
	return st.commit()

static func _icy() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.80, 0.95)
	m.roughness = 0.12
	m.metallic_specular = 0.9
	m.rim_enabled = true; m.rim = 1.0
	m.emission_enabled = true; m.emission = Color(0.04, 0.20, 0.32)
	m.disable_fog = true
	return m

## The sun: the great wheels that held it let go of the light.
func _clockwork(b: Dictionary) -> void:
	var r: float = b.r
	b.globe.scale = Vector3.ONE * 0.80
	b.glow.scale = Vector3.ONE * 0.80
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.86, 0.60, 0.28); brass.metallic = 0.9; brass.roughness = 0.34; brass.disable_fog = true
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.20, 0.17, 0.18); dark.metallic = 0.85; dark.roughness = 0.42; dark.disable_fog = true
	for m: StandardMaterial3D in [brass, dark]:
		m.normal_enabled = true; m.normal_texture = Materials.tex("rock_boulder_dry", "nor"); m.normal_scale = 0.35
		m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 0.12
	for q: Array in [[1.02, 1.20, 96, 0.10, Vector3(0.45, 0, 0.32), 0.13], [1.30, 1.42, 120, 0.07, Vector3(-0.55, 0, 0.62), -0.09], [1.52, 1.72, 144, 0.09, Vector3(1.15, 0, -0.35), 0.06]]:
		var hold := Node3D.new()
		hold.rotation = q[4]
		b.node.add_child(hold)
		var n := _mesh(_wheel(r * q[0], r * q[1], q[2], r * q[3]), Vector3.ZERO, brass if q[2] != 120 else dark, hold)
		b.turn.append([n, q[5]])

## A great toothed ring lying flat, open in the middle.
static func _wheel(inner: float, outer: float, teeth: int, deep: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := teeth * 4
	var tooth := (outer - inner) * 0.28
	for i in n:
		var a := TAU * i / n
		var z := TAU * (i + 1) / n
		var ra := outer if i % 4 < 2 else outer - tooth
		var rz := outer if (i + 1) % 4 < 2 else outer - tooth
		var p := func(ang: float, rad: float, y: float) -> Vector3: return Vector3(cos(ang) * rad, y, sin(ang) * rad)
		var h := deep * 0.5
		for f: Array in [[p.call(a, inner, h), p.call(z, inner, h), p.call(z, rz, h), p.call(a, ra, h)], [p.call(a, ra, -h), p.call(z, rz, -h), p.call(z, inner, -h), p.call(a, inner, -h)],
				[p.call(a, ra, h), p.call(z, rz, h), p.call(z, rz, -h), p.call(a, ra, -h)], [p.call(a, inner, -h), p.call(z, inner, -h), p.call(z, inner, h), p.call(a, inner, h)]]:
			var nn: Vector3 = ((f[2] - f[0]) as Vector3).cross(f[1] - f[0]).normalized()
			for k: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(nn)
				st.add_vertex(f[k])
	return st.commit()

## The grove: trees taller than mountains open all over it.
func _garden(b: Dictionary) -> void:
	var r: float = b.r
	b.globe.scale = Vector3.ONE * 0.86
	b.glow.scale = Vector3.ONE * 0.86
	var up := -_in * 0.35 + Vector3.UP
	for i in 26:
		var out := (up.normalized() * 0.5 + Vector3(_r.randfn(), _r.randfn(), _r.randfn()) * 0.75).normalized() if i > 0 else up.normalized()
		var hold := Node3D.new()
		hold.basis = Basis(Quaternion(Vector3.UP, out)) * Basis(Vector3.UP, _r.randf() * TAU)
		hold.position = out * r * 0.845
		b.node.add_child(hold)
		var hue: Color = [Color(0.40, 1.0, 0.72), Color(1.0, 0.48, 0.72), Color(1.0, 0.84, 0.42)][i % 3]
		var size := r * (0.060 if i == 0 else _r.randf_range(0.016, 0.036))
		var kid := Node3D.new()
		hold.add_child(kid)
		if i % 3 != 2:
			_mesh(Growth.willow(i % 4), Vector3.ZERO, Growth.life(Color(0.36, 0.27, 0.22), 0.0, 0.0), kid)
			_mesh(Growth.willow_hair(i % 4), Vector3.ZERO, Growth.strands(hue), kid)
		else: _mesh(Growth.mushroom(i % 6), Vector3.ZERO, Growth.cap_skin(hue), kid)
		kid.set_meta("size", size * (1.0 if i % 3 != 2 else 1.6))
		var from := 0.25 + 0.5 * _r.randf()
		b.grow.append([kid, from, from + 0.25, false])

## The end of everything, and all it had swallowed coming back out.
func _debris(b: Dictionary) -> void:
	var r: float = b.r
	b.globe.scale = Vector3.ONE * 0.5
	b.glow.scale = Vector3.ONE * 0.62
	for shape in 3:
		var a: Array[Transform3D] = []
		var z: Array[Transform3D] = []
		for i in 170:
			var ang := _r.randf() * TAU
			var far := r * _r.randf_range(1.1, 2.6)
			var size := r * (0.010 + pow(_r.randf(), 4.0) * 0.05)
			var turn := Basis.from_euler(Vector3(_r.randf(), _r.randf(), _r.randf()) * TAU).scaled(Vector3.ONE * size)
			var tilt := Basis.from_euler(Vector3(0.18, 0, 0.26))
			a.append(Transform3D(turn, tilt * Vector3(cos(ang) * far, _r.randfn() * r * 0.04, sin(ang) * far)))
			z.append(Transform3D(turn, Vector3(_r.randfn(), _r.randfn(), _r.randfn()).normalized() * r * _r.randf_range(2.5, 7.0)))
		_swarm(b, _pebble(shape), _rock(Color(0.85, 0.72, 1.1)), a, z)

## Move one body to how far awake it is, 0 to 1.
func _move(b: Dictionary, k: float) -> void:
	b.wake = k
	var kind: int = b.kind
	var globe := smoothstep(0.62, 0.80, k) if kind == 4 else k
	b.skin.set_shader_parameter("wake", 1.0 if kind == 4 else globe)
	b.skin.set_shader_parameter("crack", clampf(k * 2.2, 0.0, 1.0))
	b.corona.set_shader_parameter("power", b.strong * (0.05 + 0.95 * smoothstep(0.25, 0.85, k)) if kind != 4 else b.strong * smoothstep(0.60, 0.80, k))
	b.corona.set_shader_parameter("wave", clampf((k - 0.55) / 0.45, 0.0, 1.0) if k < 1.0 else 0.0)
	if kind == 4:
		b.hole.set_shader_parameter("shut", smoothstep(0.10, 0.62, k))
		b.node.get_child(0).visible = k < 0.68
		b.globe.visible = k > 0.60
		b.globe.scale = Vector3.ONE * lerpf(0.02, 0.52, 1.0 - pow(1.0 - globe, 3.0))
	for s: Dictionary in b.swarms:
		var n: int = s.a.size()
		for i in n:
			var late := float((i * 37) % n) / n * 0.45
			var j := smoothstep(late, late + 0.55, k) if kind == 0 else pow(clampf((k - 0.45 - late * 0.4) / 0.42, 0.0, 1.0), 0.7)
			if kind == 1: j = 1.0 - pow(1.0 - clampf((k - 0.35 - late * 0.6) / 0.5, 0.0, 1.0), 2.0)
			var t: Transform3D = (s.a[i] as Transform3D).interpolate_with(s.z[i], j)
			var loose := (1.0 - j) if kind == 0 else j
			t.basis = Basis.from_euler(s.spins[i] * _t * 0.35 * loose) * t.basis
			if kind == 0: t.origin = Basis((b.tilt as Basis).y, _t * 0.022) * t.origin      # the ring goes round
			elif kind == 4: t.origin = Basis(Vector3.UP, _t * 0.12 * (1.0 - j)) * (t.origin * lerpf(1.0, 0.35, smoothstep(0.1, 0.5, k) * (1.0 - j)))
			s.mm.set_instance_transform(i, t)
	for q: Array in b.grow:
		var j := smoothstep(q[1], q[2], k)
		var over := 1.0 + sin(j * PI) * 0.12
		if q[3]:
			q[0].visible = j > 0.01
			(q[0].material_override as ShaderMaterial).set_shader_parameter("glow", 2.6 * j)
		else: q[0].scale = Vector3.ONE * maxf(float(q[0].get_meta("size")) * j * over, 0.0001)
	for q: Array in b.fade: q[0].set_shader_parameter("power", lerpf(q[1] * 0.12, q[3], smoothstep(q[1], q[2], k)))

func _dust() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(40, 16, 26)
	m.gravity = Vector3.ZERO
	m.direction = -_right; m.spread = 1.0
	m.initial_velocity_min = 22.0; m.initial_velocity_max = 46.0
	m.scale_min = 0.5; m.scale_max = 1.6
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 0.022)
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.albedo_texture = Voyage._soft()
	s.albedo_color = Color(0.85, 0.92, 1.0, 0.75)
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.disable_fog = true
	q.material = s
	p.draw_pass_1 = q
	p.amount = 420; p.lifetime = 2.6; p.preprocess = 2.6; p.local_coords = true
	p.visibility_aabb = AABB(Vector3(-90, -30, -40), Vector3(180, 60, 80))
	p.emitting = false; p.visible = false
	add_child(p)
	p.global_basis = Basis(_right, Vector3.UP, _right.cross(Vector3.UP))
	m.direction = Vector3(-1, 0, 0)
	return p

# ---------------------------------------------------------------- the camera

func _once(key: String, at: float, u: float, what: Callable) -> void:
	if u >= at and not _done.has(key):
		_done[key] = true
		what.call()

func _hear(n: StringName, big := 0.0) -> void:
	if sound: sound.play(n)
	if big > 0.0 and shake.is_valid(): shake.call(big)

## `shot` is which picture this is, `u` seconds into it, `secs` how long it is meant to last.
func update(shot: String, u: float, secs: float, dt: float) -> void:
	_t += dt
	var k := clampf(u / secs, 0.0, 1.0)
	var ease_ := smoothstep(0.0, 1.0, k)
	var main := _bodies[0]
	cut = shot != _shot
	if cut:
		_shot = shot
		var out := shot == "close" or shot.begins_with("by")
		space.call(out)
		main.node.global_position = FAR if shot == "close" else main.at
		for i in range(1, _bodies.size()): _bodies[i].node.visible = (shot.begins_with("by") or shot == "home" if which == 4 else shot == "next")
		if which < 4: _bodies[0].node.visible = true
		else: main.node.visible = not shot.begins_with("by")
		if shot == "home":      # the other four, small and far, each in its own place
			for i in 4:
				var b := _bodies[i + 1]
				b.node.global_position = _foot + _spot([-46.0, 8.0, 142.0, 168.0][i], [92.0, 122.0, 104.0, 52.0][i], 230.0)
				b.node.scale = Vector3.ONE * [0.34, 0.24, 0.30, 0.40][i]
				_move(b, 1.0)
				b.corona.set_shader_parameter("power", b.strong * 0.8)
		_streaks.visible = shot.begins_with("by"); _streaks.emitting = _streaks.visible
		_tail.visible = _streaks.visible
	hide_hero = shot == "close"
	hero_at = Vector3.INF
	hero_pose = "idle"
	var r: float = main.r
	match shot:
		"watch":      # over his shoulder: the sky, still broken
			film_at = _foot + _spot(lerpf(-3.0, -2.2, ease_), lerpf(0.35, 0.55, ease_), lerpf(-4.6, -3.7, ease_))
			film_to = _foot + _spot(5.4, 2.5 + ease_ * 0.7, 17.0)
			_wake = 0.30 * smoothstep(0.55, 1.0, k)
			_once("rumble", secs * 0.55, u, func() -> void: _hear(&"boss_wake", 0.5))
		"close":      # out beside it as it changes
			var a := lerpf(-0.62, 0.30, ease_)
			var off := (_right * sin(a) - _in * cos(a)) * r * lerpf(3.0, 4.1, ease_) + Vector3.UP * r * lerpf(0.10, 0.85, ease_)
			film_at = FAR + off
			film_to = FAR + _right * r * lerpf(0.55, 0.0, ease_)
			_wake = lerpf(0.30, 1.0, smoothstep(0.02, 0.92, k))
			_once("burst", secs * 0.45, u, func() -> void: _hear([&"shatter", &"shatter", &"geyser", &"unlock", &"boss_dead"][which], 1.2))
			_once("bloom", secs * 0.62, u, func() -> void: _hear(&"unlock", 0.5))
		"next":      # his face in the new light; far off, the next world
			_wake = 1.0
			hero_pose = "victory" if u < 2.6 else "idle"
			var q := 1.0 - pow(1.0 - clampf(u / 9.0, 0.0, 1.0), 2.0)
			film_at = _foot + _spot(lerpf(1.7, 1.5, q), lerpf(0.62, 0.40, q), lerpf(-2.5, -4.1, q))
			film_to = _foot + _spot(lerpf(-0.1, -2.6, q), lerpf(0.52, 2.15, q), lerpf(0.0, 6.0, q))
			if which < 4:
				var n := _bodies[1]
				_move(n, 0.16 * smoothstep(2.6, 4.6, u))
				var f := clampf((u - 1.4) / 1.5, 0.0, 1.0)      # a thread of light goes on ahead
				_spark.visible = f > 0.0 and f < 1.0
				var p: Vector3 = main.at.lerp(n.at, f) + Vector3.UP * sin(f * PI) * 34.0
				var z: Vector3 = main.at.lerp(n.at, f + 0.02) + Vector3.UP * sin((f + 0.02) * PI) * 34.0
				var d := (z - p).normalized()
				_spark.global_transform = Transform3D(Basis(d, d.cross(_in).normalized(), d.cross(d.cross(_in)).normalized()), p)
				_once("sent", 1.4, u, func() -> void: _hear(&"launch"))
				_once("landed", 2.9, u, func() -> void: _hear(&"laser", 0.3))
		"home":      # back on the hill, with all of it overhead
			_wake = 1.0
			hero_pose = "victory" if u < 2.4 else "idle"
			var q := 1.0 - pow(1.0 - clampf(u / 26.0, 0.0, 1.0), 2.0)
			film_at = _foot + _spot(lerpf(-2.2, -4.6, q), lerpf(0.55, 0.85, q), lerpf(-3.6, -7.4, q))
			film_to = _foot + _spot(lerpf(4.0, 4.6, q), lerpf(2.2, 4.0, q), 16.0)
		_:            # flying past one of them
			var i := int(shot.right(1))
			var b := _bodies[i + 1]
			b.node.global_position = b.at
			var x := lerpf(-46.0, 40.0, k)
			var at: Vector3 = b.at + _right * x - _in * lerpf(58.0, 50.0, k) + Vector3.UP * (sin(k * PI) * 5.0 - 4.0 + sin(_t * 1.6) * 0.18)
			hero_at = at
			hero_pose = "strike"
			var side := 1.0 if i % 2 == 0 else -1.0
			var eye := lerpf(4.6, -5.0, ease_) * side
			film_at = at + _right * eye - _in * lerpf(3.4, 4.6, ease_) + Vector3.UP * lerpf(-0.5, 1.3, ease_)
			film_to = at + _right * eye * 0.28 + _in * 3.0 + Vector3.UP * lerpf(0.9, 0.1, ease_)
			_streaks.global_position = at
			_tail.global_transform = Transform3D(Basis(_right, Vector3.UP, _right.cross(Vector3.UP)), at - _right * 0.15)
			_lamp.global_position = at - _in * 2.0 + Vector3.UP * 1.0 + _right
			_lamp.light_color = HUES[b.kind].lerp(Color.WHITE, 0.5)
			_move(b, 1.0)
			if b.kind in [2, 5]: b.corona.set_shader_parameter("power", 0.42)      # this near, its own light is enough
			b.skin.set_shader_parameter("near", 0.6)
			_once(shot, 0.0, u, func() -> void: _hear(&"boost"))
	if main.node.visible: _move(main, _wake)
	for b in _bodies:
		b.globe.rotation.y = b.spin + _t * 0.03
		var run := 1.0 - 0.96 * smoothstep(0.0, 0.35, b.wake) + 1.6 * smoothstep(0.6, 1.0, b.wake)      # the wheels seize, then run free
		for q: Array in b.turn: q[0].rotation.y += dt * q[1] * run
	_lamp.light_energy = 2.2 if _streaks.visible else 0.0
	_star_lamp.light_energy = 0.0 if shot.begins_with("by") else 1.5 * smoothstep(0.4, 1.0, _wake)
