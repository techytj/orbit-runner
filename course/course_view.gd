class_name CourseView
extends Node3D
## Draws a level: track, springs, drones, rings, dust.

var w: WorldSim
var path: CoursePath
var _mat: ShaderMaterial
var _dust: Array[MeshInstance3D] = []
var _targets: Array[Node3D] = []
var _anchors: Array[Node3D] = []
var _flags: Array[MeshInstance3D] = []

static func glow(c: Color, e := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	m.roughness = 0.3
	return m

func setup(world: WorldSim, p: CoursePath) -> void:
	w = world
	path = p
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://render/grid.gdshader")
	for c in w.terrain.chains:
		_chain(c)
	var dust_mesh := SphereMesh.new()
	dust_mesh.radius = 0.16; dust_mesh.height = 0.32
	dust_mesh.radial_segments = 12; dust_mesh.rings = 6
	dust_mesh.material = glow(Color(1.0, 0.78, 0.35), 2.6)
	for d in w.dust:
		_dust.append(_mesh(dust_mesh, path.to3(d.pos)))
	for t in w.targets:
		var n := _mesh(_ball(0.5), path.to3(t.pos))
		n.material_override = glow(Color(1.0, 0.28, 0.33), 1.2)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.72; ring.outer_radius = 0.84
		ring.material = glow(Color(1.0, 0.5, 0.45), 1.6)
		var r := MeshInstance3D.new()
		r.mesh = ring
		n.add_child(r)
		_targets.append(n)
	for a in w.anchors:
		var n := Node3D.new()
		add_child(n)
		n.position = path.to3(a.pos)
		n.rotation.y = path.yaw(a.pos.x)
		for k in 2:
			var ring := TorusMesh.new()
			ring.outer_radius = [1.05, 3.65][k]
			ring.inner_radius = [0.85, 3.58][k]
			ring.rings = 64
			ring.material = glow(Color(0.45, 0.75, 1.0), [3.0, 0.7][k])
			var r := MeshInstance3D.new()
			r.mesh = ring
			r.rotation.x = PI / 2.0
			n.add_child(r)
		_anchors.append(n)
	for s in w.springs:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.8; cyl.bottom_radius = 0.6; cyl.height = 0.4
		cyl.material = glow(Color(0.35, 1.0, 0.6), 1.5)
		_mesh(cyl, path.to3(s.pos + Vector2(0, -0.2)))
	for b in w.boosters:
		for k in 3:
			var tri := PrismMesh.new()
			tri.size = Vector3(2.4, 0.9, 0.06)
			tri.material = glow(Color(0.3, 0.85, 1.0), 1.6)
			var n := _mesh(tri, path.to3(b.pos + Vector2(k * 1.1 - 1.1, -0.40)))
			n.basis = Basis(Vector3.UP, path.yaw(b.pos.x)) * Basis(Vector3.UP, -PI / 2.0 * signf(b.speed)) * Basis(Vector3.RIGHT, -PI / 2.0)
	for c in w.checkpoints:
		var post := BoxMesh.new()
		post.size = Vector3(0.12, 3.4, 0.12)
		post.material = glow(Color(0.5, 0.6, 0.8), 0.4)
		_flags.append(_mesh(post, path.to3(c.pos + Vector2(0, 1.7), -1.7)))
	for s in w.signs:
		var l := Label3D.new()
		l.text = s.text
		l.font_size = 96
		l.pixel_size = 0.0075
		l.outline_size = 0
		l.modulate = Color(0.86, 0.93, 1.0, 0.92)
		add_child(l)
		l.position = path.to3(s.pos + Vector2(3, 0), -3.2)
		l.rotation.y = path.yaw(s.pos.x + 3.0)
	if w.goal_x < INF:
		var gate := TorusMesh.new()
		gate.inner_radius = 2.8; gate.outer_radius = 3.1
		gate.material = glow(Color(1.0, 0.85, 0.45), 2.5)
		var y := w.terrain.floor_below(Vector2(w.goal_x, 200), 500)
		var g := _mesh(gate, path.to3(Vector2(w.goal_x, y + 1.6)))
		g.basis = Basis(Vector3.UP, path.yaw(w.goal_x)) * Basis(Vector3.BACK, PI / 2.0)

func _ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r; m.height = r * 2.0
	return m

func _mesh(m: Mesh, at: Vector3) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	add_child(n)
	return n

func _quad(st: SurfaceTool, p: Array, n: Array, uv: Array, col: Color) -> void:
	var order := [0, 1, 2, 0, 2, 3]
	# Godot's front faces are clockwise
	if (p[1] - p[0]).cross(p[2] - p[0]).dot(n[0]) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i in order:
		st.set_normal(n[i]); st.set_uv(uv[i]); st.set_color(col)
		st.add_vertex(p[i])

func _chain(c: Terrain.Chain) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := c.seg_count()
	var thick := 0.35 if c.one_way else 0.6
	var tint := Color(1, 1, 1, 1)
	if c.kind == "planet": tint = Color(1.25, 1.05, 0.9, 1)
	elif c.kind != "ground": tint = Color(1.15, 1.2, 1.3, 1)
	for i in count:
		var t := c.tangent(i)
		var n := Vector2(-t.y, t.x)
		var ends: Array[Vector2] = [n, n]
		for k in 2:
			var j := i + (k * 2 - 1)
			if c.closed: j = posmod(j, count)
			if j >= 0 and j < count and absf(t.angle_to(c.tangent(j))) < 0.5:
				var o := c.tangent(j)
				ends[k] = (n + Vector2(-o.y, o.x)).normalized()
		var P := []; var N := []; var L := []
		for k in 2:
			var q := c.pts[i + k]
			N.append(path.dir3(ends[k], q.x))
			for sgn in [1.0, -1.0]:
				P.append(path.to3(q, c.z[i + k] + sgn * c.half[i + k]))
				L.append(path.to3(q - ends[k] * thick, c.z[i + k] + sgn * c.half[i + k]))
		var u0 := c.cum[i]; var u1 := c.cum[i + 1]
		var h0 := c.half[i]; var h1 := c.half[i + 1]
		_quad(st, [P[0], P[1], P[3], P[2]], [N[0], N[0], N[1], N[1]], [Vector2(u0, h0), Vector2(u0, -h0), Vector2(u1, -h1), Vector2(u1, h1)], tint)
		if c.closed:
			continue
		var s0 := path.side(c.pts[i].x); var s1 := path.side(c.pts[i + 1].x)
		var dark := Color(0.7, 0.72, 0.8, 0.3)
		_quad(st, [P[0], P[2], L[2], L[0]], [s0, s1, s1, s0], [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, thick), Vector2(u0, thick)], dark)
		_quad(st, [P[1], P[3], L[3], L[1]], [-s0, -s1, -s1, -s0], [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, thick), Vector2(u0, thick)], dark)
		_quad(st, [L[0], L[1], L[3], L[2]], [-N[0], -N[0], -N[1], -N[1]], [Vector2(u0, h0), Vector2(u0, -h0), Vector2(u1, -h1), Vector2(u1, h1)], dark)
	if c.closed:
		var poly := c.pts.slice(0, count)
		var tris := Geometry2D.triangulate_polygon(poly)
		for sgn: float in [1.0, -1.0]:
			for k in range(0, tris.size(), 3):
				var q := [poly[tris[k]], poly[tris[k + 1]], poly[tris[k + 2]]]
				if ((q[1] - q[0]).cross(q[2] - q[0]) > 0.0) == (sgn > 0.0):
					q.reverse()
				for v: Vector2 in q:
					st.set_normal(path.side(v.x) * sgn); st.set_uv(v); st.set_color(tint * Color(0.8, 0.8, 0.85, 0.5))
					st.add_vertex(path.to3(v, sgn * c.half[0]))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _mat
	add_child(m)

func _process(dt: float) -> void:
	for i in _dust.size():
		_dust[i].visible = not w.dust[i].taken
	for i in _targets.size():
		var n := _targets[i]
		var on: bool = w.targets[i].alive
		n.scale = n.scale.lerp(Vector3.ONE if on else Vector3.ONE * 0.001, 1.0 - exp(-14.0 * dt)) if on else Vector3.ONE * 0.001
		n.rotation += Vector3(0.7, 1.3, 0) * dt
	for n in _anchors:
		n.rotate_object_local(Vector3.BACK, dt * 0.8)
	for i in _flags.size():
		if w.checkpoints[i].lit:
			(_flags[i].mesh as BoxMesh).material = glow(Color(0.4, 1.0, 0.7), 2.5)
