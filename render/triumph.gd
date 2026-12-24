class_name Triumph
extends Node3D
## All five stars of a level: time slows, five stars wheel out of him, rise and burst into light,
## and then stay with him as a small crown until the level ends.

const GOLD := Color(1.0, 0.76, 0.30)
const TEAL := Color(0.45, 1.0, 0.92)
var _stars: Array[MeshInstance3D] = []
var _cards: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _shower: GPUParticles3D
var _t := -1.0      # real seconds since the fifth star
var _burst := false

func _ready() -> void:
	for i in 5:
		var n := MeshInstance3D.new()
		n.mesh = CourseView._star_mesh(0.34, GOLD if i % 2 == 0 else TEAL)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		_stars.append(n)
	for k: int in [0, 1, 2]:
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		var m := ShaderMaterial.new()
		m.shader = load("res://render/flare.gdshader")
		m.set_shader_parameter("kind", k)
		m.set_shader_parameter("tint", GOLD)
		m.render_priority = 9
		q.material = m
		var n := MeshInstance3D.new()
		n.mesh = q
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin = 20.0
		n.visible = false
		add_child(n)
		_cards.append(n)
	_light = OmniLight3D.new()
	_light.omni_range = 18.0
	_light.light_color = GOLD
	_light.visible = false
	add_child(_light)

func ready_with(bye: Farewell) -> void:
	_shower = bye._spray(260, 2.6, 0.13, GOLD)
	var m := _shower.process_material as ParticleProcessMaterial
	m.initial_velocity_min = 3.0; m.initial_velocity_max = 15.0
	m.damping_min = 3.0; m.damping_max = 7.0
	m.gravity = Vector3(0, -2.2, 0)

func begin() -> void:
	_t = 0.0
	_burst = false

func clear() -> void:
	_t = -1.0
	for n: Node3D in _stars + _cards: n.visible = false
	_light.visible = false

func on() -> bool:
	return _t >= 0.0

## How fast the game runs meanwhile.
func pace() -> float:
	if _t < 0.0 or _t > 1.5: return 1.0
	return lerpf(1.0, 0.32, smoothstep(0.0, 0.12, _t) * (1.0 - smoothstep(0.95, 1.5, _t)))

## True at the moment the stars burst.
func update(at: Vector3, dt: float) -> bool:
	if _t < 0.0: return false
	_t += dt
	var out := smoothstep(0.0, 0.45, _t)
	var rise := smoothstep(0.75, 1.15, _t)
	var crown := smoothstep(1.35, 2.1, _t)
	var wide := lerpf(lerpf(0.2, 2.3, out), 0.15, rise)
	var high := lerpf(0.4, 3.1, rise)
	wide = lerpf(wide, 0.78, crown)
	high = lerpf(high, 1.28, crown)
	for i in 5:
		var a := TAU * i / 5.0 + _t * lerpf(6.5, 1.5, crown) - 5.0 * crown
		var n := _stars[i]
		n.visible = _t < 1.17 or _t > 1.4
		# upright while they show off, then flat round his head
		var p := Vector3(cos(a), sin(a), 0.0).lerp(Vector3(cos(a), sin(a) * 0.10, sin(a) * 0.95), crown)
		n.position = at + p * wide + Vector3(0, high, 0.3 * (1.0 - crown))
		n.rotation = Vector3(0, _t * 3.0 + i, 0)
		n.scale = Vector3.ONE * lerpf(lerpf(0.4, 1.25, out), 0.42, crown)
	var k := (_t - 1.15) / 0.9
	for i in 3:
		var n := _cards[i]
		n.visible = k >= 0.0 and k < 1.0
		n.position = at + Vector3(0, 3.1 if i < 2 else 6.0, 0)
		n.scale = [Vector3.ONE * 11.0, Vector3.ONE * 19.0, Vector3(4.0, 24.0, 1.0)][i]
		((n.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter("t", clampf(k, 0.0, 1.0))
	_light.visible = true
	_light.position = at + Vector3(0, 2.0, 2.0)
	_light.light_energy = 1.1 + 9.0 * smoothstep(1.0, 1.15, _t) * (1.0 - smoothstep(1.15, 2.2, _t))
	if not _burst and _t >= 1.15:
		_burst = true
		_shower.position = at + Vector3(0, 3.1, 0)
		_shower.restart()
		return true
	return false
