class_name RopeView
extends Node3D
## A rope you can believe in: 24 points, each with weight, tied one to the next. The sim says where
## his weight is; everything else (the sag, the whip of the tail, the settling) comes from the points.

const N := 24
const TAIL := 1.15           # what hangs below the place he holds
var r: Dictionary
var w: WorldSim
var _p := PackedVector3Array()
var _was := PackedVector3Array()
var _seg := 0.0
var _show := PackedVector3Array()      # where the points are drawn: between two steps, so it is smooth at any frame rate
var _at := 0.0               # how far along he has hold of it, in points
var _mat: ShaderMaterial
var _charm: Node3D
var _wait := 0.0
var _t := 0.0

func setup(rope: Dictionary, world: WorldSim, path: CoursePath) -> void:
	r = rope
	w = world
	position = path.to3(r.pos)
	rotation.y = path.yaw(r.pos.x)
	_t = r.pos.x
	_seg = (r.len + TAIL) / (N - 1)
	for i in N: _p.append(Vector3(sin(r.ang), -cos(r.ang), 0) * _seg * i)
	_was = _p.duplicate()
	_show = _p.duplicate()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const S := 14
	var rows := 240
	for i in rows + 1:
		var u := i / 130.0 * 0.90 if i < 130 else 0.90 + 0.10 * (i - 130) / 110.0      # finer at the knot
		for k in S + 1:
			st.set_normal(Vector3.RIGHT)
			st.set_uv(Vector2(float(k) / S, u))
			st.add_vertex(Vector3(0, -r.len * u, 0))
	for i in rows:
		for k in S:
			var a := i * (S + 1) + k
			for q: int in [a, a + S + 1, a + 1, a + 1, a + S + 1, a + S + 2]: st.add_index(q)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://render/rope.gdshader")
	_mat.set_shader_parameter("noise", Materials.noise())
	_mat.set_shader_parameter("len", r.len + TAIL)
	_mat.set_shader_parameter("pts", _p)
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = _mat
	n.extra_cull_margin = 9.0
	add_child(n)
	# what it is tied to: an iron ring under a floating stone
	var stone := Materials.scans("moon_rock_0%d" % [1, 3, 5, 7][absi(int(r.pos.x)) % 4])[0]
	var box := stone.get_aabb()
	var k := 2.5 / maxf(box.size.x, box.size.z)
	var rock := MeshInstance3D.new()
	rock.mesh = stone
	rock.scale = Vector3(k, k * 0.8, k)
	rock.position = Vector3(-box.get_center().x * k, 0.42 - box.position.y * k * 0.8, -box.get_center().z * k)
	add_child(rock)
	var iron := Materials.stone("metal_plate_02", 0.5, Color(0.46, 0.45, 0.50), false, true)
	var bolt := CylinderMesh.new()
	bolt.top_radius = 0.10; bolt.bottom_radius = 0.07; bolt.height = 0.55
	_put(bolt, Vector3(0, 0.50, 0), iron)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.17; ring.outer_radius = 0.27
	_put(ring, Vector3(0, 0.12, 0), iron).rotation.x = PI / 2.0
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = Color(0.52, 0.38, 0.22)
	hemp.roughness = 0.95
	for i in 3:      # turns of the rope round the ring
		var turn := TorusMesh.new()
		turn.inner_radius = 0.035; turn.outer_radius = 0.155; turn.rings = 20; turn.ring_segments = 10
		_put(turn, Vector3((i - 1) * 0.085, -0.06, 0), hemp).rotation = Vector3(0, 0, PI / 2.0 + (i - 1) * 0.25)
	# a small bright charm on the knot, so it can be found in the dark
	_charm = Node3D.new()
	add_child(_charm)
	var gem := MeshInstance3D.new()
	gem.mesh = CourseView.gem_mesh()
	gem.material_override = Materials.crystal(Color(1.0, 0.80, 0.42), 2.6)
	gem.scale = Vector3.ONE * 0.20
	gem.position = Vector3(0, 0.0, 0.16)
	_charm.add_child(gem)

func _put(m: Mesh, at: Vector3, mat: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	n.material_override = mat
	add_child(n)
	return n

## A place on the rope this far below his grip, in the world.
func point(below: float) -> Vector3:
	var u := clampf(_at + below / _seg, 0.0, N - 1.001)
	return global_transform * _show[int(u)].lerp(_show[int(u) + 1], u - int(u))

## `near` brushes it aside as he passes; `him` has hold of it.
func update(dt: float, near: Vector2, vel: Vector2, him: Hero) -> void:
	_t += dt
	var blow := Vector3(sin(_t * 0.8) * 0.5 + sin(_t * 2.3) * 0.25, 0, sin(_t * 0.61 + 2.0) * 0.6)
	if not w.zones.is_empty():
		var z := w.zone(r.pos + Vector2(0, -r.len * 0.6), "wind")
		if not z.is_empty(): blow += Vector3(z.push.x, z.push.y, 0) * (0.8 + 0.4 * sin(_t * 5.0))
	_wait += minf(dt, 0.05)
	var to: float = r.len
	var hand := Vector3(sin(r.ang), -cos(r.ang), 0) * to
	if him:
		hand = to_local(him.grip())
		to = hand.length() + 0.01
	var grip := clampf(to / _seg, 1.0, N - 1.001)
	_at = grip
	var g := int(grip)
	var f := grip - g
	var touch := Vector3(near.x - r.pos.x, near.y - r.pos.y, 0)
	var foot := to_local(him.clamp_at()) if him else Vector3.ZERO
	var h := mini(g + maxi(roundi(foot.distance_to(hand) / _seg), 1), N - 1)
	const H := 1.0 / 120.0
	while _wait >= H:
		_wait -= H
		for i in range(1, N):
			var v := (_p[i] - _was[i]) * 0.9965
			_was[i] = _p[i]
			_p[i] += v + (Vector3(0, -34.0 * w.pull, 0) + blow * (float(i) / N)) * H * H
			if not him and (_p[i] - touch).length_squared() < 0.55: _p[i].x += vel.x * H * 0.10      # brushed aside
		if not him:      # keep in step with the sim, gently, where he would take hold
			var off := (hand - _p[g].lerp(_p[g + 1], f)) * 0.05
			_p[g] += off; _p[g + 1] += off
		for go in 14:
			_p[0] = Vector3.ZERO
			for i in N - 1:
				var d := _p[i + 1] - _p[i]
				var long := d.length()
				if long < 1e-5: continue
				d *= (long - _seg) / long
				if i == 0: _p[1] -= d
				else:
					_p[i] += d * 0.5
					_p[i + 1] -= d * 0.5
			if him:
				var off := hand - _p[g].lerp(_p[g + 1], f)
				_p[g] += off; _p[g + 1] += off
				_p[h] += (foot - _p[h]) * 0.03
		for i in range(1, N): _p[i].z *= 0.995
	var k2 := _wait / H
	for i in N: _show[i] = _was[i].lerp(_p[i], k2)
	if him:
		var off := hand - _show[g].lerp(_show[g + 1], f)
		for i in range(1, N): _show[i] += off * minf(i / grip, 1.0)
	_mat.set_shader_parameter("pts", _show)
	var at := 0.930 * (N - 1)
	var k := int(at)
	_charm.position = _show[k].lerp(_show[k + 1], at - k)
	var way := (_show[k + 1] - _show[k - 1]).normalized()
	_charm.rotation.z = atan2(way.x, -way.y)
