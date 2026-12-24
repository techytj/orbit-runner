class_name Water
extends Node3D
## One body of water. Its waves are worked out along the course, so anything that touches it leaves
## ripples that travel, meet the banks and come back.

const CELL := 0.25
const NEAR := 2.95           # the face of the water, just in front of the land
const FAR := -10.4
var zone: Dictionary
var path: CoursePath
var x0 := 0.0
var wide := 0.0
var level := 0.0
var _n := 0
var _h := PackedFloat32Array()
var _v := PackedFloat32Array()
var _foam := PackedFloat32Array()
var _out := PackedFloat32Array()
var _img: Image
var _tex: ImageTexture
var _mats: Array[ShaderMaterial] = []
var _crown: Array[GPUParticles3D] = []
var _next := 0
var _wait := 0.0
var _moved := 0.0

func setup(w: WorldSim, p: CoursePath, z: Dictionary) -> void:
	zone = z
	path = p
	var r: Rect2 = z.rect
	x0 = r.position.x
	wide = r.size.x
	level = r.end.y
	_n = ceili(wide / CELL) + 1
	_h.resize(_n); _v.resize(_n); _foam.resize(_n); _out.resize(_n * 2)
	_img = Image.create(_n, 1, false, Image.FORMAT_RGF)
	_tex = ImageTexture.create_from_image(_img)
	var t := Themes.now
	var tint: Color = (t.far as Color).lerp(t.zenith, 0.35)
	var strong := maxf(maxf(tint.r, tint.g), maxf(tint.b, 0.05))
	var body := Color(tint.r / strong * 0.05, tint.g / strong * 0.25, tint.b / strong * 0.32)
	for f: String in ["face", "top"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://render/water_%s.gdshader" % f)
		for k: Array in [["noise", Materials.noise()], ["cells", Materials.cells()], ["waves", _tex], ["x0", x0], ["wide", wide], ["level", level], ["body", body],
				["sunlight", Vector3(t.sun.r, t.sun.g, t.sun.b)]]:
			m.set_shader_parameter(k[0], k[1])
		_mats.append(m)
	_mats[0].render_priority = -1
	_mats[1].render_priority = -2
	_face(w, r)
	_top(r)
	for i in 4: _crown.append(_drops())

## The bed of the pool under x, or the bottom of the box where there is none.
static func bed(w: WorldSim, lines: Array, x: float, r: Rect2) -> Vector2:
	var best := -INF
	for line: PackedVector2Array in lines:
		if x >= line[0].x and x <= line[line.size() - 1].x: best = maxf(best, Land.height_at(line, x))
	return Vector2(best - 0.35, 0.0) if best > -INF else Vector2(r.position.y, 1.0)

func _face(w: WorldSim, r: Rect2) -> void:
	var lines := []
	for c in w.terrain.chains:
		if c.base < INF and c.kind == "ground" and c.pts[c.pts.size() - 1].x > r.position.x and c.pts[0].x < r.end.x: lines.append(Land.heights(c))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(ceili(r.size.x / 0.3), 2)
	for i in n + 1:
		var x := r.position.x + r.size.x * i / n
		var b := bed(w, lines, x, r)
		for k in 2:
			st.set_normal(path.side(x))
			st.set_uv(Vector2(x, k))
			st.set_uv2(b)
			st.add_vertex(path.to3(Vector2(x, r.end.y if k else b.x), NEAR))
	for i in n:
		for q: int in [0, 1, 3, 0, 3, 2]: st.add_index(i * 2 + q)
	_mesh(st.commit(), _mats[0])

func _top(r: Rect2) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(ceili(r.size.x / 0.3), 2)
	var zs: Array[float] = [NEAR, 2.4, 1.8, 1.2, 0.6, 0.0, -0.7, -1.5, -2.5, -3.7, -5.2, -7.0, -8.7, FAR]
	for i in n + 1:
		var x := r.position.x + r.size.x * i / n
		for z in zs:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(x, z))
			st.add_vertex(path.to3(Vector2(x, r.end.y), z))
	var m := zs.size()
	for i in n:
		for k in m - 1:
			var a := i * m + k
			for q: int in [a, a + 1, a + m, a + 1, a + m + 1, a + m]: st.add_index(q)
	_mesh(st.commit(), _mats[1])

func _mesh(m: Mesh, mat: Material) -> void:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.extra_cull_margin = 24.0      # tides move it
	add_child(n)

## Beads of water, thrown up and falling back.
static func bead() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 0.034; s.height = 0.11; s.radial_segments = 8; s.rings = 5
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.80, 0.94, 1.0, 0.45)
	m.roughness = 0.04
	m.metallic_specular = 0.9
	m.rim_enabled = true
	m.emission_enabled = true
	m.emission = Color(0.16, 0.24, 0.27)
	s.material = m
	return s

func _drops() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.one_shot = true
	g.emitting = false
	g.explosiveness = 0.93
	g.amount = 170
	g.lifetime = 1.15
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = 0.55; m.emission_ring_inner_radius = 0.15; m.emission_ring_height = 0.05
	m.direction = Vector3.UP
	m.particle_flag_align_y = true
	m.gravity = Vector3(0, -19.0, 0)
	m.scale_min = 0.3; m.scale_max = 1.5
	g.process_material = m
	g.draw_pass_1 = bead()
	g.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 14, 16))
	add_child(g)
	return g

func holds(x: float) -> bool:
	return x > x0 and x < x0 + wide

## Something has gone through the surface at x with this much speed.
func splash(at: Vector2, vel: Vector2) -> void:
	var hard := clampf(vel.length() / 16.0, 0.25, 1.5)
	push(at.x, signf(vel.y) * hard * 5.5, 0.75)
	stir(at.x, hard, 1.3)
	var g := _crown[_next]
	_next = (_next + 1) % _crown.size()
	var m: ParticleProcessMaterial = g.process_material
	m.direction = (Vector3.UP + path.dir3(Vector2(clampf(vel.x * 0.05, -0.6, 0.6), 0), at.x)).normalized()
	m.spread = 34.0
	m.initial_velocity_min = 1.6 + 2.4 * hard; m.initial_velocity_max = 4.0 + 5.5 * hard
	m.radial_velocity_min = 0.4; m.radial_velocity_max = 1.4 + 1.6 * hard
	g.amount_ratio = clampf(0.35 + hard * 0.55, 0.0, 1.0)
	g.position = path.to3(Vector2(at.x, level), 0.0)
	g.restart()

func push(x: float, speed: float, reach: float) -> void:
	for i in range(maxi(int((x - reach * 3.0 - x0) / CELL), 1), mini(int((x + reach * 3.0 - x0) / CELL) + 1, _n - 1)):
		var d := (x0 + i * CELL - x) / reach
		_v[i] += speed * (1.0 - 1.2 * d * d) * exp(-d * d)      # as much water goes up as down

func stir(x: float, much: float, reach: float) -> void:
	for i in range(maxi(int((x - reach * 2.0 - x0) / CELL), 0), mini(int((x + reach * 2.0 - x0) / CELL) + 1, _n)):
		var d := (x0 + i * CELL - x) / reach
		_foam[i] = minf(_foam[i] + much * exp(-d * d), 1.2)

## A body moving through or just under the surface: a hump ahead of it, a dip behind.
func wake(at: Vector2, vel: Vector2, dt: float) -> void:
	if not holds(at.x): return
	var close := 1.0 - absf(at.y - level) / 1.5
	if close <= 0.0 or vel.length() < 0.6: return
	push(at.x + signf(vel.x) * 0.6, absf(vel.x) * close * dt * 4.5, 0.55)
	push(at.x - signf(vel.x) * 0.5, -absf(vel.x) * close * dt * 3.2, 0.7)
	push(at.x, vel.y * close * dt * 6.0, 0.6)
	stir(at.x - signf(vel.x) * 0.4, vel.length() * close * dt * 0.32, 0.6)

func update(dt: float, focus: float) -> void:
	level = (zone.rect as Rect2).end.y
	for m in _mats: m.set_shader_parameter("level", level)
	if focus < x0 - 45.0 or focus > x0 + wide + 45.0: return
	_wait += minf(dt, 0.05)
	var from := maxi(int((focus - 32.0 - x0) / CELL), 1)
	var to := mini(int((focus + 32.0 - x0) / CELL), _n - 1)
	while _wait >= 1.0 / 60.0:      # a fixed pace, however fast the game is drawn
		_wait -= 1.0 / 60.0
		var k := 42.0 / (CELL * CELL) / 60.0
		for go in 2:
			for i in range(from, to): _v[i] = (_v[i] + (_h[i - 1] + _h[i + 1] - 2.0 * _h[i]) * k * 0.5) * 0.994 - _h[i] * 0.012
			for i in range(from, to): _h[i] = clampf(_h[i] + _v[i] / 120.0, -0.9, 0.9)
		_h[0] = _h[1]; _h[_n - 1] = _h[_n - 2]      # the banks send waves back
		for i in range(from, to): _foam[i] *= 0.982
	for i in range(from - 1, to + 1):      # carried on to this very moment, so it is smooth at any frame rate
		_out[i * 2] = _h[i] + _v[i] * _wait
		_out[i * 2 + 1] = _foam[i]
	_img.set_data(_n, 1, false, Image.FORMAT_RGF, _out.to_byte_array())
	_tex.update(_img)
