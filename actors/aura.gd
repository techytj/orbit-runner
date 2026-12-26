class_name Aura
extends Node3D
## What a power-up looks like while you have it: crystals, flames or steel rings, and the moment it takes hold.

const TINT := [Color(0.75, 0.85, 1.0), Color(0.35, 0.80, 1.0), Color(1.0, 0.46, 0.12), Color(0.74, 0.32, 1.0), Color(1.0, 0.82, 0.36)]
var _sets: Array[Node3D] = []
var _flames: GPUParticles3D
var _sparks: GPUParticles3D
var _flash: MeshInstance3D
var _ring: MeshInstance3D
var _flash_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _t := 0.0
var _kind := 0
var _show := 0.0
var _hand: Node3D
var slowed := false
var _burst := 9.0

func _mesh(m: Mesh, at: Vector3, mat: Material, up: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	up.add_child(n)
	return n

static func _light(c: Color, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(c, a)
	return m

func _fire(up: Node3D, count: int, col: Color, size: float, rise: float, life: float, spread: float) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = spread
	m.direction = Vector3.UP
	m.spread = 16.0
	m.initial_velocity_min = rise * 0.6; m.initial_velocity_max = rise
	m.gravity = Vector3(0, rise * 0.8, 0)
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35)); c.add_point(Vector2(0.2, 1.0)); c.add_point(Vector2(1, 0.0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.92, 0.60, 0.95)); gr.set_color(1, Color(col, 0.0))
	gr.add_point(0.35, Color(col, 0.75))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	m.color_ramp = gt
	g.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(size, size * 1.5)
	var mat := _light(Color.WHITE, 1.0)
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5); soft.fill_to = Vector2(0.5, 0.0)
	var sg := Gradient.new()
	sg.set_color(0, Color.WHITE); sg.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = sg
	mat.albedo_texture = soft
	q.material = mat
	g.draw_pass_1 = q
	g.amount = count
	g.lifetime = life
	g.local_coords = false
	g.emitting = false
	g.visibility_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
	up.add_child(g)
	return g

## Breath, for when he is under water.
static func bubbles() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.3
	m.direction = Vector3.UP
	m.spread = 35.0
	m.initial_velocity_min = 0.6; m.initial_velocity_max = 1.6
	m.gravity = Vector3(0, 2.4, 0)
	m.scale_min = 0.35; m.scale_max = 1.2
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	g.process_material = m
	var s := SphereMesh.new()
	s.radius = 0.075; s.height = 0.15; s.radial_segments = 12; s.rings = 6
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.75, 0.95, 1.0, 0.35)
	mat.roughness = 0.05
	mat.rim_enabled = true
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.65, 0.75)
	s.material = mat
	g.draw_pass_1 = s
	g.amount = 26
	g.lifetime = 1.6
	g.local_coords = false
	g.emitting = false
	g.position = Vector3(0, 0.45, 0)
	g.visibility_aabb = AABB(Vector3.ONE * -5.0, Vector3.ONE * 10.0)
	return g

func _ready() -> void:
	for i in 5:
		var n := Node3D.new()
		add_child(n)
		n.visible = false
		_sets.append(n)
	# star core: a crown of six floating crystals
	for i in 6:
		var a := TAU * i / 6.0
		var c := _mesh(CourseView.gem_mesh(), Vector3(cos(a) * 0.86, 0.12 + 0.10 * (i % 2), sin(a) * 0.86), Materials.crystal(TINT[1], 3.2), _sets[1])
		c.scale = Vector3(0.20, 0.38, 0.20)
	_sparks = _fire(_sets[1], 14, Color(0.45, 0.85, 1.0), 0.16, 0.8, 0.9, 0.6)
	# solar: he burns, and a ring of sparks goes round him
	_flames = _fire(_sets[2], 46, Color(1.0, 0.34, 0.05), 0.50, 2.4, 0.55, 0.34)
	for i in 3:
		var a := TAU * i / 3.0
		var s := SphereMesh.new()
		s.radius = 0.11; s.height = 0.22
		_mesh(s, Vector3(cos(a) * 0.95, 0.1, sin(a) * 0.95), CourseView.glow(Color(1.0, 0.55, 0.15), 5.0), _sets[2])
	# magnet: two steel rings that never touch him
	for i in 2:
		var t := TorusMesh.new()
		t.inner_radius = 0.84 + i * 0.16; t.outer_radius = t.inner_radius + 0.075
		t.rings = 48; t.ring_segments = 6
		var r := _mesh(t, Vector3.ZERO, Materials.stone("metal_plate_02", 1.2, Color(0.50, 0.42, 0.72), false, true), _sets[3])
		var e := TorusMesh.new()
		e.inner_radius = t.outer_radius - 0.012; e.outer_radius = t.outer_radius + 0.018
		_mesh(e, Vector3.ZERO, CourseView.glow(TINT[3], 1.8), r)
	# time: a clock's ring of twelve gold marks, with one hand
	for i in 12:
		var a := TAU * i / 12.0
		var g := _mesh(CourseView.gem_mesh(), Vector3(cos(a) * 1.0, sin(a) * 1.0, 0), CourseView.glow(TINT[4], 2.4 if i % 3 == 0 else 1.2), _sets[4])
		g.scale = Vector3(0.07, 0.20 if i % 3 == 0 else 0.11, 0.07)
		g.rotation.z = a - PI / 2.0
	_hand = Node3D.new()
	_sets[4].add_child(_hand)
	_mesh(CourseView.gem_mesh(), Vector3(0, 0.62, 0), CourseView.glow(TINT[4], 3.0), _hand).scale = Vector3(0.05, 0.34, 0.05)
	var ball := SphereMesh.new()
	ball.radius = 1.0; ball.height = 2.0
	_flash_mat = _light(Color.WHITE, 0.0)
	_flash = _mesh(ball, Vector3.ZERO, _flash_mat, self)
	var wave := TorusMesh.new()
	wave.inner_radius = 0.93; wave.outer_radius = 1.0; wave.rings = 64
	_ring_mat = _light(Color.WHITE, 0.0)
	_ring = _mesh(wave, Vector3.ZERO, _ring_mat, self)
	_ring.rotation.x = PI / 2.0

## The moment of change.
func begin(kind: int) -> void:
	_burst = 0.0
	_flash_mat.albedo_color = Color(TINT[kind], 0.0)
	_ring_mat.albedo_color = Color(TINT[kind], 0.0)

func update(kind: int, shown: bool, ball: bool, dt: float) -> void:
	_t += dt
	if kind != _kind:
		_kind = kind
		_show = 0.0
	_show = minf(_show + dt * 2.6, 1.0)
	for i in _sets.size():
		_sets[i].visible = i == kind and kind > 0 and shown
	_flames.emitting = kind == 2 and shown
	_sparks.emitting = kind == 1 and shown
	var grow := 1.0 + sin(_show * PI) * 0.45
	var k := smoothstep(0.0, 1.0, _show) * grow * (0.86 if ball else 1.0)
	_sets[1].scale = Vector3.ONE * maxf(k, 0.01)
	_sets[1].rotation.y = _t * 1.5
	_sets[2].rotation.y = _t * 3.4
	_sets[3].scale = Vector3.ONE * maxf(k, 0.01)
	if kind == 3:
		(_sets[3].get_child(0) as Node3D).basis = Basis(Vector3(0.35, 1, 0.2).normalized(), _t * 1.7) * Basis(Vector3.RIGHT, 0.95)
		(_sets[3].get_child(1) as Node3D).basis = Basis(Vector3(-0.3, 1, 0.3).normalized(), -_t * 1.3) * Basis(Vector3.BACK, 1.15)
	_sets[4].scale = Vector3.ONE * maxf(k, 0.01)
	_hand.rotation.z -= dt * (0.9 if slowed else 5.0)
	_burst += dt
	var b := clampf(_burst / 0.6, 0.0, 1.0)
	_flash.visible = b < 1.0
	_ring.visible = b < 1.0
	_flash.scale = Vector3.ONE * lerpf(0.5, 1.5, b)
	_flash_mat.albedo_color.a = pow(1.0 - b, 2.0) * 0.6
	_ring.scale = Vector3.ONE * lerpf(0.4, 5.0, 1.0 - pow(1.0 - b, 3.0))
	_ring_mat.albedo_color.a = (1.0 - b) * 0.9
