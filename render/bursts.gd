class_name Bursts
extends Node3D
## Short particle bursts: dust, sparks, brick chips.

var _pool: Array[GPUParticles3D] = []
var _next := 0

func _ready() -> void:
	for i in 14:
		var g := GPUParticles3D.new()
		g.one_shot = true
		g.emitting = false
		g.explosiveness = 0.95
		g.process_material = ParticleProcessMaterial.new()
		add_child(g)
		_pool.append(g)

## Every kind once, unseen behind the curtain: the first time one is made the picture would stop for it.
const KINDS: Array[StringName] = [&"boss_dead", &"boss_hit", &"boss_slam", &"boss_wake", &"boss_warn", &"crack", &"crumble", &"land", &"medal", &"moonstone", &"pod_item", &"pop", &"power", &"spark", &"veil", &"warp", &"dust"]
var _ready_made := false
func rehearse(at: Vector3) -> bool:
	if _ready_made: return false
	_ready_made = true
	for k in KINDS: burst(at, k)
	return true

func burst(at: Vector3, kind: StringName) -> void:
	var g := _pool[_next]
	_next = (_next + 1) % _pool.size()
	var m: ParticleProcessMaterial = g.process_material
	m.spread = 180.0
	m.direction = Vector3.UP
	m.gravity = Vector3(0, -14, 0)
	m.damping_min = 1.0; m.damping_max = 3.0
	m.scale_min = 0.4; m.scale_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1)); curve.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = curve
	m.scale_curve = ct
	var col := Color(1.0, 0.8, 0.4)
	var size := 0.09
	g.amount = 14
	g.lifetime = 0.55
	m.initial_velocity_min = 2.0; m.initial_velocity_max = 6.0
	match kind:
		&"crumble": col = Color(0.50, 0.50, 0.56); size = 0.24; g.amount = 18; m.initial_velocity_max = 8.0; g.lifetime = 0.8
		&"pop": col = Color(0.80, 0.55, 1.0); g.amount = 20
		&"pod_item", &"power": col = Color(0.5, 0.8, 1.0); g.amount = 26; m.gravity = Vector3(0, 2, 0)
		&"medal": col = Color(0.6, 1.0, 0.95); g.amount = 34; size = 0.12; m.gravity = Vector3.ZERO; g.lifetime = 0.9
		&"moonstone": col = Color(0.72, 0.84, 1.0); g.amount = 40; m.gravity = Vector3(0, 2, 0); g.lifetime = 1.0
		&"veil": col = Color(0.72, 0.80, 1.0); g.amount = 110; size = 0.11; m.initial_velocity_max = 15.0; m.gravity = Vector3(0, 3, 0); g.lifetime = 1.5
		&"crack": col = Color(0.6, 0.58, 0.6); g.amount = 8; m.initial_velocity_max = 2.0
		&"boss_slam": col = Color(1.0, 0.45, 0.25); g.amount = 60; size = 0.16; m.initial_velocity_max = 13.0; g.lifetime = 0.9
		&"boss_hit", &"boss_dead": col = Color(1.0, 0.35, 0.8); g.amount = 90; size = 0.18; m.initial_velocity_max = 17.0; g.lifetime = 1.4; m.gravity = Vector3(0, -4, 0)
		&"boss_wake", &"boss_warn": col = Color(1.0, 0.3, 0.3); g.amount = 20
		&"spark": col = Color(1.0, 0.5, 0.15)
		&"land": col = Color(0.65, 0.68, 0.80); g.amount = 8; m.initial_velocity_max = 2.5; m.gravity = Vector3(0, 1, 0); g.lifetime = 0.4
		&"warp": col = Color(0.65, 0.45, 1.0); g.amount = 40; m.gravity = Vector3(0, 6, 0); g.lifetime = 0.8
	var q: PrimitiveMesh = BoxMesh.new() if kind == &"crumble" else SphereMesh.new()
	if q is BoxMesh:
		q.size = Vector3.ONE * size
	else:
		q.radius = size; q.height = size * 2.0; q.radial_segments = 8; q.rings = 4
	var sm := StandardMaterial3D.new()
	sm.albedo_color = col
	if kind != &"crumble" and kind != &"land":
		sm.emission_enabled = true
		sm.emission = col
		sm.emission_energy_multiplier = 2.5
	q.material = sm
	if kind == &"land":      # soft smoke instead of balls
		var card := QuadMesh.new()
		card.size = Vector2.ONE * 0.75
		sm.albedo_color = Color(0.72, 0.70, 0.66, 0.22)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		sm.albedo_texture = _soft()
		sm.proximity_fade_enabled = true
		sm.proximity_fade_distance = 0.4
		q = card
		q.material = sm
	g.draw_pass_1 = q
	g.position = at
	g.restart()

static var _dot: GradientTexture2D
static func _soft() -> GradientTexture2D:
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.gradient = Gradient.new()
		_dot.gradient.set_color(0, Color.WHITE)
		_dot.gradient.set_color(1, Color(1, 1, 1, 0))
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(0.5, 0.0)
	return _dot
