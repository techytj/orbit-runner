class_name Moonling
extends Node3D
## A small round creature of moonlight. One waits in a crystal in every level; a blow sets it free, it circles him
## for joy and is off home, and from then on it can be met on its world's square.

const TINTS := [Color(0.62, 0.84, 1.0), Color(0.50, 0.95, 0.92), Color(1.0, 0.80, 0.42), Color(0.72, 1.0, 0.55), Color(0.82, 0.64, 1.0)]
var _body := Node3D.new()
var _cage := Node3D.new()
var _shards: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _lamp := OmniLight3D.new()
var _t := 0.0
var _seed := 0.0

func setup(tint: Color, caged: bool, n := 0) -> void:
	_seed = n * 2.399
	_t = _seed
	add_child(_body)
	var skin := StandardMaterial3D.new()
	skin.albedo_color = tint.lerp(Color.WHITE, 0.25)
	skin.roughness = 0.55
	skin.emission_enabled = true
	skin.emission = tint
	skin.emission_energy_multiplier = 0.12
	skin.rim_enabled = true
	_ball(Vector3.ZERO, Vector3(0.36, 0.34, 0.36), skin)
	var dent: StandardMaterial3D = skin.duplicate()
	dent.albedo_color = tint.darkened(0.25)
	for q: Vector3 in [Vector3(-0.16, 0.22, 0.22), Vector3(0.24, 0.10, -0.22), Vector3(-0.27, -0.08, -0.12)]: _ball(q, Vector3(0.09, 0.09, 0.09), dent)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.03, 0.05, 0.12)
	dark.roughness = 0.08
	var white := CourseView.glow(Color.WHITE, 1.4)
	for s: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(0.12 * s + 0.03, 0.03, 0.315)
		_body.add_child(eye)
		_lids.append(eye)
		_ball(Vector3.ZERO, Vector3(0.052, 0.078, 0.034), dark, eye)
		_ball(Vector3(0.016, 0.028, 0.030), Vector3(0.017, 0.017, 0.010), white, eye)
		_ball(Vector3(0.17 * s, -0.33, 0.05), Vector3(0.10, 0.06, 0.13), dent)
	_ball(Vector3(0, 0.40, 0), Vector3(0.020, 0.10, 0.020), dent)
	var star := MeshInstance3D.new()
	star.mesh = CourseView._star_mesh(0.13, tint.lerp(Color(1.0, 0.92, 0.6), 0.5))
	star.position = Vector3(0, 0.56, 0)
	_body.add_child(star)
	_lamp.light_color = tint
	_lamp.light_energy = 0.7
	_lamp.omni_range = 4.0
	add_child(_lamp)
	if not caged: return
	add_child(_cage)
	for i in 9:
		var a := TAU * i / 9.0
		var g := MeshInstance3D.new()
		g.mesh = CourseView.gem_mesh()
		g.material_override = Materials.crystal(tint, 1.7)
		g.position = Vector3(cos(a) * 0.62, 0.05, sin(a) * 0.62)
		g.scale = Vector3(0.17, 0.85 + 0.20 * (i % 3), 0.17)
		g.rotation = Vector3(sin(a) * 0.22, 0, -cos(a) * 0.22)
		g.set_meta("home", g.position)
		_cage.add_child(g)
		_shards.append(g)

func _ball(at: Vector3, size: Vector3, m: Material, up: Node3D = null) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0; s.height = 2.0; s.radial_segments = 28; s.rings = 14
	var n := MeshInstance3D.new()
	n.mesh = s; n.position = at; n.scale = size; n.material_override = m
	(up if up else _body).add_child(n)

func _blink() -> void:
	var shut := fmod(_t + _seed, 3.7) < 0.12
	for e in _lids: e.scale.y = 0.12 if shut else 1.0

## In its crystal until then, and afterwards round him once and away. at is where it was found.
func caged(q: Dictionary, at: Vector3, hero: Vector3, dt: float) -> void:
	_t += dt
	_blink()
	if not q.free:
		global_position = at
		_body.position = Vector3(0, 0.10 + 0.05 * sin(_t * 2.6), 0)
		_body.rotation = Vector3(0, 0.45 * sin(_t * 0.9), 0.10 * sin(_t * 5.0) * smoothstep(0.8, 1.0, sin(_t * 0.7)))
		_lamp.light_energy = 0.7 + 0.3 * sin(_t * 2.6)
		return
	var t: float = q.t
	visible = t < 3.6
	for i in _shards.size():
		var out := (_shards[i].get_meta("home") as Vector3) * (1.0 + t * 7.0)
		_shards[i].position = out + Vector3(0, t * 5.0 - t * t * 11.0, 0)
		_shards[i].rotation += Vector3(5.0, 3.0, 7.0) * dt
		_shards[i].visible = t < 0.9
	_cage.global_position = at
	var a := t * 5.4
	var ring := hero + Vector3(cos(a) * 1.3, 0.7 + 0.25 * sin(a * 1.5), sin(a) * 1.3)
	var up := smoothstep(2.3, 3.6, t)
	global_position = at.lerp(ring, smoothstep(0.0, 0.6, t)) + Vector3(0, up * up * 16.0, 0)
	_cage.global_position = at
	_body.position = Vector3.ZERO
	_body.rotation.y += dt * 7.0
	_body.scale = Vector3.ONE * (1.0 - 0.8 * up)

## At home: small hops to and fro, and a look at whoever comes by.
func home(at: Vector3, side: Vector3, hero: Vector3, dt: float) -> void:
	_t += dt
	_blink()
	var near := hero.distance_to(global_position) < 4.0
	var pace := 5.6 if near else 3.4
	var hop := absf(sin(_t * pace))
	global_position = at + side * sin(_t * 0.42) * 1.5 + Vector3(0, 0.40 + hop * (0.55 if near else 0.22), 0)
	_body.scale = Vector3(1.0 + 0.10 * (1.0 - hop), 0.92 + 0.12 * hop, 1.0 + 0.10 * (1.0 - hop))
	_body.rotation.y = lerp_angle(_body.rotation.y, side.angle_to(Vector3.RIGHT) + (0.6 if cos(_t * 0.42) > 0.0 else -0.6), 1.0 - exp(-5.0 * dt))
