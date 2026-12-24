class_name Farewell
extends Node3D
## Losing a life, seen: time thickens, he bursts into stardust, the last of him drifts up as a
## small star, and night closes round it and opens again at the checkpoint.

var _veil: ColorRect
var _v: ShaderMaterial
var _cards: Array[MeshInstance3D] = []      # star, ring, pillar, second ring
var _shards: GPUParticles3D
var _glitter: GPUParticles3D
var _gather: GPUParticles3D
var _light: OmniLight3D
var _soul: MeshInstance3D
var _t := -1.0            # real seconds since the burst
var _from := Vector3.ZERO
var _reborn := 9.0        # seconds since he came back
var _tall := false
var _now := 0.0

func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_v = ShaderMaterial.new()
	_v.shader = load("res://render/farewell.gdshader")
	_v.set_shader_parameter("noise", Materials.noise())
	_veil.material = _v
	_veil.visible = false
	layer.add_child(_veil)
	for k: int in [0, 1, 2, 1]:
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		var m := ShaderMaterial.new()
		m.shader = load("res://render/flare.gdshader")
		m.set_shader_parameter("kind", k)
		m.render_priority = 10
		q.material = m
		var n := MeshInstance3D.new()
		n.mesh = q
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 20.0
		n.visible = false
		add_child(n)
		_cards.append(n)
	_shards = _spray(140, 1.5, 0.19, Color(1.0, 0.78, 0.36))
	var m := _shards.process_material as ParticleProcessMaterial
	m.initial_velocity_min = 5.0; m.initial_velocity_max = 19.0
	m.damping_min = 5.0; m.damping_max = 11.0
	m.gravity = Vector3(0, -3.5, 0)
	_glitter = _spray(420, 2.2, 0.075, Color(0.55, 0.78, 1.0))
	m = _glitter.process_material
	m.initial_velocity_min = 1.0; m.initial_velocity_max = 13.0
	m.damping_min = 3.0; m.damping_max = 8.0
	m.gravity = Vector3(0, 1.4, 0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 2.6
	m.turbulence_noise_scale = 2.2
	_gather = _spray(160, 0.55, 0.10, Color(0.65, 0.85, 1.0))      # dust falling inwards to make him again
	m = _gather.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE_SURFACE
	m.emission_sphere_radius = 3.2
	m.initial_velocity_min = 0.0; m.initial_velocity_max = 0.0
	m.radial_velocity_min = -7.5; m.radial_velocity_max = -5.0
	m.orbit_velocity_min = 0.0; m.orbit_velocity_max = 0.0
	m.gravity = Vector3.ZERO
	_gather.explosiveness = 0.7
	_light = OmniLight3D.new()
	_light.omni_range = 22.0
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)
	_soul = MeshInstance3D.new()
	_soul.mesh = CourseView._star_mesh(0.24, Color(0.75, 0.88, 1.0))
	_soul.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_soul.visible = false
	add_child(_soul)

func _spray(n: int, secs: float, size: float, col: Color) -> GPUParticles3D:
	var g := GPUParticles3D.new()
	g.amount = n
	g.lifetime = secs
	g.one_shot = true
	g.explosiveness = 1.0
	g.emitting = false
	g.local_coords = false
	g.visibility_aabb = AABB(Vector3.ONE * -25.0, Vector3.ONE * 50.0)
	var m := ParticleProcessMaterial.new()
	m.spread = 180.0
	m.direction = Vector3.UP
	m.angle_min = -180.0; m.angle_max = 180.0
	m.angular_velocity_min = -420.0; m.angular_velocity_max = 420.0
	m.scale_min = 0.35; m.scale_max = 1.25
	var c := Curve.new()
	c.add_point(Vector2(0, 1)); c.add_point(Vector2(0.55, 0.8)); c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	g.process_material = m
	g.draw_pass_1 = CourseView._star_mesh(size, col)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	return g

const SNAP := 2.0      # how briskly the light plays out

func begin(second: bool) -> void:
	_t = -1.0
	var warm := Color(1.0, 0.74, 0.40) if second else Color(0.55, 0.76, 1.0)
	_v.set_shader_parameter("rim", warm)
	for n in _cards: (n.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("tint", warm)
	_light.light_color = warm

func burst(at: Vector3, fell: bool, facing_camera: float) -> void:
	_t = 0.0
	_from = at
	_tall = fell
	for n in _cards: n.position = at
	_cards[2].position = at + Vector3(0, 11.0, 0)
	_cards[2].rotation.y = facing_camera
	(_cards[0].mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("seed", randf() * 20.0)
	for g: GPUParticles3D in [_shards, _glitter]:
		(g.process_material as ParticleProcessMaterial).spread = 38.0 if fell else 180.0
		g.position = at
		g.restart()
	_light.position = at + Vector3(0, 0.5, 1.5)

func reborn(at: Vector3) -> void:
	_reborn = 0.0
	_t = -1.0
	_gather.position = at
	_gather.restart()
	_cards[3].position = at
	_light.position = at + Vector3(0, 0.6, 1.5)

## 1 is normal speed. How slow time runs while he goes.
static func pace(p: PlayerSim) -> float:
	if p.dead_t <= 0.0:
		return 1.0
	if p.cause == &"fall":
		return lerpf(0.5, 1.0, smoothstep(0.08, 0.2, p.dead_t))
	return lerpf(0.26, 1.0, smoothstep(0.05, 0.18, p.dead_t)) if p.dead_t < 0.21 else lerpf(0.45, 1.0, smoothstep(0.21, 0.31, p.dead_t))

## dt is real time, whatever the speed of the game.
func update(p: PlayerSim, cam: Camera3D, hero_at: Vector3, dt: float) -> void:
	_now += dt
	_reborn += dt * SNAP
	var dying := p.dead_t > 0.0
	var active := dying or _reborn < 1.6
	_veil.visible = active
	_light.visible = active
	if _t >= 0.0: _t += dt * SNAP
	for i in 3:      # star, ring, pillar
		var k: float = _t / [0.75, 0.85, 1.25][i]
		var n := _cards[i]
		n.visible = _t >= 0.0 and k < 1.0 and (i < 2 or _tall)
		if n.visible:
			n.scale = [Vector3.ONE * lerpf(9.0, 15.0, sqrt(k)), Vector3.ONE * 17.0, Vector3(5.0, 26.0, 1.0)][i]
			(n.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("t", k)
	var back := _reborn / 0.6
	_cards[3].visible = back < 1.0
	if back < 1.0:
		_cards[3].scale = Vector3.ONE * 7.0
		(_cards[3].mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("t", back)
	if not active:
		_soul.visible = false
		return
	_light.light_energy = (13.0 * exp(-_t * 5.0) if _t >= 0.0 else 0.0) + 14.0 * exp(-_reborn * 5.0) * float(not dying)
	# what is left of him
	_soul.visible = _t > 0.12
	var soul := _from + Vector3(sin(_t * 3.0) * 0.35, (5.5 if _tall else 0.0) + 2.6 * (1.0 - exp(-_t * 1.5)), 0.6)
	if _soul.visible:
		_soul.position = soul
		_soul.rotation = Vector3(0, _t * 5.0, 0)
		_soul.scale = Vector3.ONE * (1.0 + 0.25 * sin(_t * 14.0)) * smoothstep(0.12, 0.4, _t)
	var focus := soul if _soul.visible else hero_at
	var size := get_viewport().get_visible_rect().size
	var at := cam.unproject_position(focus) / size if not cam.is_position_behind(focus) else Vector2(0.5, 0.5)
	_v.set_shader_parameter("centre", at.clamp(Vector2(0.06, 0.08), Vector2(0.94, 0.92)))
	_v.set_shader_parameter("aspect", size.x / size.y)
	_v.set_shader_parameter("now", _now)
	_v.set_shader_parameter("ripple", _t * 1.5 if _t >= 0.0 and _t < 0.9 else -1.0)
	var shut := smoothstep(0.45, 0.68, p.dead_t)
	_v.set_shader_parameter("drain", smoothstep(0.0, 0.08, p.dead_t) if dying else 1.0 - smoothstep(0.0, 0.9, _reborn))
	_v.set_shader_parameter("open", lerpf(1.5, 0.0, shut) if dying else 1.7 * smoothstep(0.0, 0.75, _reborn) + 0.10)
