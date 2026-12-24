class_name HeroStandIn
extends Node3D
## Simple stand-in for tuning movement. The real hero replaces this in stage 2.

var p: PlayerSim
var path: CoursePath
var draw_pos := Vector2.ZERO
var _prev := Vector2.ZERO
var _prev_n := Vector2(0, 1)
var _prev_z := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _spin := 0.0
var _turn := 0.0
var _angle := 0.0
var _body: Node3D
var _feet: Array[MeshInstance3D] = []
var _stride := 0.0
var _trail: Array[Vector3] = []
var _ribbon := ImmediateMesh.new()

func setup(sim: PlayerSim, cp: CoursePath) -> void:
	p = sim
	path = cp
	_prev = p.pos
	_body = Node3D.new()
	add_child(_body)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.95, 0.96, 1.0)
	skin.roughness = 0.35
	skin.rim_enabled = true
	skin.emission_enabled = true
	skin.emission = Color(0.35, 0.55, 1.0)
	skin.emission_energy_multiplier = 0.25
	_ball(Vector3(0, 0.12, 0), Vector3(0.42, 0.46, 0.42), skin, _body)
	for s in [-1.0, 1.0]:
		var eye := StandardMaterial3D.new()
		eye.albedo_color = Color(0.03, 0.04, 0.12)
		eye.roughness = 0.08
		var e := _ball(Vector3(0.33, 0.2, 0.15 * s), Vector3(0.09, 0.15, 0.09), eye, _body)
		_ball(Vector3(0.7, 0.45, 0.3 * s), Vector3(0.3, 0.22, 0.3), CourseView.glow(Color.WHITE, 1.5), e)
		var f := _ball(Vector3.ZERO, Vector3(0.18, 0.12, 0.13), CourseView.glow(Color(0.35, 0.6, 1.0), 0.6), self)
		_feet.append(f)
	_ball(Vector3(-0.05, 0.62, 0), Vector3(0.1, 0.22, 0.1), CourseView.glow(Color(1.0, 0.75, 0.35), 3.0), _body)
	var light := OmniLight3D.new()
	light.light_color = Color(0.6, 0.78, 1.0)
	light.light_energy = 1.4
	light.omni_range = 5.0
	light.position = Vector3(0, 0.5, 0.6)
	add_child(light)
	var r := MeshInstance3D.new()
	r.mesh = _ribbon
	r.top_level = true
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	r.material_override = m
	add_child(r)

func _ball(at: Vector3, size: Vector3, mat: Material, parent: Node3D) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 1.0; m.height = 2.0
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.position = at
	n.scale = size
	parent.add_child(n)
	return n

## Call before each logic step so drawing can blend between steps.
func remember() -> void:
	_prev = p.pos
	_prev_n = p.normal
	_prev_z = p.z

func react(e: StringName) -> void:
	match e:
		&"jump", &"walljump", &"spring", &"hit": _squash_v = 7.0
		&"jump3": _squash_v = 9.0; _spin = TAU
		&"land": _squash_v = -5.0
		&"land_hard", &"slam": _squash_v = -10.0
		&"dash", &"airdash", &"boost": _squash_v = -4.0
		&"lost": _trail.clear(); _prev = p.pos

func update(f: float, dt: float) -> void:
	draw_pos = _prev.lerp(p.pos, f) if _prev.distance_to(p.pos) < 3.0 else p.pos
	var n := _prev_n.lerp(p.normal, f).normalized()
	position = path.to3(draw_pos, lerpf(_prev_z, p.z, f))
	var want := Vector2(0, 1).angle_to(n)
	_angle = lerp_angle(_angle, want, 1.0 - exp(-(26.0 if p.mode == PlayerSim.GROUND else 11.0) * dt))
	_turn = lerpf(_turn, 0.0 if p.facing > 0.0 else PI, 1.0 - exp(-18.0 * dt))
	basis = Basis(Vector3.UP, path.yaw(draw_pos.x)) * Basis(Vector3.BACK, _angle) * Basis(Vector3.UP, _turn - 0.35 * cos(_turn))

	_squash_v += (-_squash * 420.0 - _squash_v * 24.0) * dt
	_squash = clampf(_squash + _squash_v * dt, -0.4, 0.45)
	var charge := p.charge * 0.28 if p.charging else 0.0
	var tall := 1.0 + _squash - charge
	var ball := p.rolling or p.charging or p.mode == PlayerSim.HOMING
	if ball:
		_spin -= (p.speed() * 1.4 + (30.0 * p.charge if p.charging else 0.0)) * dt
	else:
		_spin = lerpf(_spin - TAU * roundf(_spin / TAU), 0.0, 1.0 - exp(-10.0 * dt)) if p.jump_count != 2 or p.mode != PlayerSim.AIR else move_toward(_spin, 0.0, 13.0 * dt)
	var lean := -clampf(absf(p.gs) * 0.018, 0.0, 0.4) if p.mode == PlayerSim.GROUND and not ball else 0.0
	_body.transform = Transform3D(Basis(Vector3.BACK, _spin + lean).scaled_local(Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall))), Vector3(0, -charge * 0.35 + minf(_squash, 0.0) * 0.4, 0))

	_stride += absf(p.gs) * dt * 2.1
	for k in 2:
		var ph := _stride + PI * k
		var amp := clampf(absf(p.gs) / PlayerSim.RUN_TOP, 0.0, 1.0)
		var at := Vector3(cos(ph) * 0.42 * amp, -0.34 + maxf(sin(ph), 0.0) * 0.3 * amp, 0.17 * (k * 2 - 1))
		if p.mode != PlayerSim.GROUND:
			at = Vector3(-0.12 + 0.2 * k, -0.42, 0.15 * (k * 2 - 1))
		_feet[k].position = _feet[k].position.lerp(at, 1.0 - exp(-30.0 * dt))
		_feet[k].visible = not ball

	_trail.push_front(to_global(Vector3(-0.1, 0.1, 0)))
	var keep := clampi(int(0.28 / maxf(dt, 0.002)), 6, 60)
	if _trail.size() > keep:
		_trail.resize(keep)
	_ribbon.clear_surfaces()
	var power := clampf((p.speed() - 9.0) / 18.0, 0.0, 1.0)
	if _trail.size() > 3 and power > 0.01:
		_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in _trail.size():
			var k := 1.0 - float(i) / (_trail.size() - 1)
			var along := _trail[maxi(i - 1, 0)] - _trail[mini(i + 1, _trail.size() - 1)]
			var side := along.cross(path.side(p.pos.x)).normalized() * 0.34 * k
			_ribbon.surface_set_color(Color(0.25, 0.55, 1.0, 1).lerp(Color(0.8, 0.9, 1.0), k * k) * k * k * power * 0.8)
			_ribbon.surface_add_vertex(_trail[i] + side)
			_ribbon.surface_set_color(Color(0.25, 0.3, 1.0, 1) * k * k * power * 0.6)
			_ribbon.surface_add_vertex(_trail[i] - side)
		_ribbon.surface_end()
