class_name Marvels
extends Node3D
## Draws what the later worlds are made of: water, wind, reversed gravity, iron, ropes, wheels, belts and falling things.

var _geysers: Array[Array] = []
var w: WorldSim
var path: CoursePath
var _gears: Array = []      # [node, turn per second]
var _ropes: Array[RopeView] = []
var _waters: Array[Water] = []
var grips := {}               # rope -> the hero holding it
var _near := Vector2.INF
var _near_vel := Vector2.ZERO
var _bolts: Array[Node3D] = []
var _marks: Array[MeshInstance3D] = []

func _add(m: Mesh, at: Vector3, mat: Material, up: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	if mat: n.material_override = mat
	up.add_child(n)
	return n

func setup(world: WorldSim, p: CoursePath) -> void:
	w = world
	path = p
	for z in w.zones:
		if z.kind != "shade": _zone(z)      # those are leaves: see Works
	var brass := Materials.stone("metal_plate_02", 0.7, Color(1.9, 1.35, 0.72), false, true)
	var iron := Materials.stone("metal_plate_02", 0.5, Color(0.62, 0.58, 0.72), false, true)
	for c in w.terrain.chains:
		if c.kind == "gear": _gear(c, brass, iron)
		elif c.kind == "belt": _belt(c, brass)
	for r in w.ropes: _rope(r)

## An upright sheet that follows the bend of the course.
func _sheet(r: Rect2, z: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(int(r.size.x / 2.0), 1)
	for i in n:
		var x0 := r.position.x + r.size.x * i / n
		var x1 := r.position.x + r.size.x * (i + 1) / n
		for q: Array in [[x0, 0], [x1, 0], [x1, 1], [x0, 0], [x1, 1], [x0, 1]]:
			st.set_normal(path.side(q[0]))
			st.set_uv(Vector2(q[0] - r.position.x, q[1] * r.size.y))
			st.add_vertex(path.to3(Vector2(q[0], r.position.y + q[1] * r.size.y), z))
	var n2 := _add(st.commit(), Vector3.ZERO, mat)
	n2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n2

func _flow(z: Dictionary, strength: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://render/flow.gdshader")
	m.set_shader_parameter("noise", Materials.noise())
	m.set_shader_parameter("kind", {"water": 0, "wind": 1, "flip": 2, "magnet": 3}[z.kind])
	m.set_shader_parameter("size", (z.rect as Rect2).size)
	m.set_shader_parameter("push", z.push)
	m.set_shader_parameter("strength", strength)
	var cr: Color = Themes.now.crystals[0]
	match z.kind:
		"water":
			m.set_shader_parameter("tint", Color(0.22, 0.74, 0.86).lerp(Themes.now.far, 0.35))
			m.set_shader_parameter("deep", Color(0.01, 0.09, 0.20).lerp(Themes.now.zenith, 0.4))
		"wind": m.set_shader_parameter("tint", (Themes.now.motes as Color).lerp(Color(0.8, 0.95, 1.0), 0.4))
		"flip": m.set_shader_parameter("tint", Color(0.66, 0.42, 1.0))
		"magnet": m.set_shader_parameter("tint", Color(0.80, 0.34, 1.0).lerp(cr, 0.15))
	return m

func _zone(z: Dictionary) -> void:
	var r: Rect2 = z.rect
	if z.kind == "water" and (z.push == Vector2.ZERO or r.size.y > 6.0):
		var q := Water.new()
		add_child(q)
		q.setup(w, path, z)
		_waters.append(q)
		if z.push != Vector2.ZERO: _sheet(r, 0.9, _flow(z, 0.8))
	elif z.has("full"):
		var mats := [_flow(z, 0.0), _flow(z, 0.0)]
		_sheet(r, -1.7, mats[0]); _sheet(r, 1.5, mats[1])
		_geysers.append([z, mats, _vent(z)])
	elif z.kind == "water": _sheet(r, 0.9, _flow(z, 0.8))      # a current inside a larger pool: only its streaks
	else:
		_sheet(r, -1.7, _flow(z, 0.8))
		_sheet(r, 1.5, _flow(z, 0.6))

## Where a jet comes from: a ring of stone, and spray.
func _vent(z: Dictionary) -> GPUParticles3D:
	var r: Rect2 = z.rect
	var way: Vector2 = z.full.normalized()
	var from := r.get_center() - way * absf(way.dot(r.size)) * 0.5
	var wide := absf(way.orthogonal().dot(r.size))
	var ring := TorusMesh.new()
	ring.inner_radius = wide * 0.24; ring.outer_radius = wide * 0.34; ring.rings = 28; ring.ring_segments = 6
	var hold := _add(ring, path.to3(from, -0.2), Materials.stone("rock_boulder_dry", 0.5, Color(0.70, 0.84, 0.95)))
	hold.rotation = Vector3(0, path.yaw(from.x), way.angle() - PI / 2.0)
	var g := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = wide * 0.26
	m.direction = path.dir3(way, from.x)
	m.spread = 7.0
	var far := absf(way.dot(r.size))
	m.initial_velocity_min = far * 0.9; m.initial_velocity_max = far * 1.5
	m.gravity = -path.dir3(way, from.x) * far * 0.7
	m.scale_min = 0.5; m.scale_max = 1.6
	var fade := GradientTexture1D.new()
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.9, 1.0, 1.0, 0.75), Color(0.7, 0.92, 1.0, 0.0)])
	fade.gradient = gr
	m.color_ramp = fade
	g.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.9
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = Voyage._soft()
	q.material = mat
	g.draw_pass_1 = q
	g.amount = 90
	g.lifetime = 1.0
	g.emitting = false
	g.position = path.to3(from, -0.2)
	g.visibility_aabb = AABB(Vector3.ONE * -40.0, Vector3.ONE * 80.0)
	add_child(g)
	return g

func _gear(c: Terrain.Chain, brass: Material, iron: Material) -> void:
	var mid := Vector2.ZERO
	for i in c.seg_count(): mid += c.pts[i]
	mid /= c.seg_count()
	var r := c.pts[0].distance_to(mid)
	var hold := Node3D.new()
	add_child(hold)
	hold.position = path.to3(mid)
	hold.rotation.y = path.yaw(mid.x)
	var n := Node3D.new()
	hold.add_child(n)
	var rim := TorusMesh.new()
	rim.outer_radius = r - 0.22; rim.inner_radius = r - 1.05; rim.rings = 64; rim.ring_segments = 4
	for z: float in [-0.95, 0.0, 0.95]:
		var q := _add(rim, Vector3(0, 0, z), iron if z == 0.0 else brass, n)
		q.rotation.x = PI / 2.0
	var drum := CylinderMesh.new()
	drum.top_radius = r - 0.24; drum.bottom_radius = r - 0.24; drum.height = 2.3; drum.radial_segments = 64
	drum.cap_top = false; drum.cap_bottom = false
	_add(drum, Vector3.ZERO, brass, n).rotation.x = PI / 2.0
	var teeth := maxi(roundi(TAU * r / 1.15), 14)
	var tooth := CourseView.bevel(Vector3(0.68, 0.46, 2.9), 0.07)
	for i in teeth:
		var a := TAU * i / teeth
		var q := _add(tooth, Vector3(cos(a), sin(a), 0) * (r - 0.23), brass, n)
		q.rotation.z = a - PI / 2.0
	var spoke := CourseView.bevel(Vector3(0.55, r - 1.0, 0.5), 0.08)
	for i in 6:
		var a := TAU * i / 6.0
		for z: float in [-0.75, 0.75]:
			var q := _add(spoke, Vector3(cos(a), sin(a), 0) * (r - 0.6) * 0.5 + Vector3(0, 0, z), iron, n)
			q.rotation.z = a - PI / 2.0
	var hub := CylinderMesh.new()
	hub.top_radius = r * 0.24; hub.bottom_radius = r * 0.24; hub.height = 2.7
	_add(hub, Vector3.ZERO, brass, n).rotation.x = PI / 2.0
	var eye := SphereMesh.new()
	eye.radius = r * 0.13; eye.height = r * 0.26
	_add(eye, Vector3(0, 0, 1.35), CourseView.glow(Color(1.0, 0.62, 0.22), 3.0), n)
	_gears.append([n, -c.drift / r])

func _belt(c: Terrain.Chain, brass: Material) -> void:
	var a := c.pts[0]
	var b := c.pts[c.pts.size() - 1]
	var mid := (a + b) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in [[a, -1], [b, -1], [b, 1], [a, -1], [b, 1], [a, 1]]:
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(q[0].x - a.x, q[1] * 0.5 + 0.5))
		st.add_vertex(path.to3(q[0] + Vector2(0, 0.025), q[1] * 1.25))
	var m := ShaderMaterial.new()
	m.shader = load("res://render/belt.gdshader")
	m.set_shader_parameter("speed", c.drift)
	m.set_shader_parameter("tint", Color(1.0, 0.60, 0.18) if c.drift > 0.0 else Color(0.35, 0.75, 1.0))
	_add(st.commit(), Vector3.ZERO, m)
	var roll := CylinderMesh.new()
	roll.top_radius = 0.27; roll.bottom_radius = 0.27; roll.height = 3.0
	var n := maxi(roundi((b.x - a.x) / 1.3), 2)
	for i in n:
		var x := lerpf(a.x + 0.2, b.x - 0.2, i / float(n - 1))
		var q := _add(roll, path.to3(Vector2(x, mid.y - 0.32)), brass)
		q.basis = Basis(Vector3.UP, path.yaw(x)) * Basis(Vector3.RIGHT, PI / 2.0)

func _rope(r: Dictionary) -> void:
	var v := RopeView.new()
	add_child(v)
	v.setup(r, w, path)
	_ropes.append(v)

## A body in the water or among the ropes.
func touch(p: PlayerSim, him: Node3D, dt: float) -> void:
	_near = p.pos
	_near_vel = p.vel
	for q in _waters: q.wake(p.pos, p.vel, dt)
	if not him.has_meta("drip"):
		var g := GPUParticles3D.new()      # water running off him once he is out
		var m := ParticleProcessMaterial.new()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = Vector3(0.24, 0.5, 0.2)
		m.gravity = Vector3(0, -17, 0)
		m.initial_velocity_max = 0.4
		m.particle_flag_align_y = true
		m.scale_min = 0.25; m.scale_max = 0.6
		g.process_material = m
		g.draw_pass_1 = Water.bead()
		g.amount = 26
		g.lifetime = 0.7
		g.local_coords = false
		g.emitting = false
		him.add_child(g)
		him.set_meta("drip", g)
		him.set_meta("damp", 0.0)
	var damp: float = 1.6 if p.wet else maxf(him.get_meta("damp") - dt, 0.0)
	him.set_meta("damp", damp)
	var g: GPUParticles3D = him.get_meta("drip")
	g.emitting = damp > 0.0 and not p.wet and p.dead_t <= 0.0
	g.amount_ratio = clampf(damp / 1.6, 0.1, 1.0)

func splash(at: Vector2, vel: Vector2) -> void:
	for q in _waters:
		if q.holds(at.x) and absf(at.y - q.level) < 3.0: q.splash(at, vel)

func update(dt: float) -> void:
	for q: Array in _geysers:
		var z: Dictionary = q[0]
		var at := fposmod(w.time - z.lag, z.secs)
		var on: float = 1.0 - smoothstep(z.len - 0.25, z.len + 0.15, at) if at < z.secs * 0.5 + z.len * 0.5 else 0.0
		var soon := smoothstep(z.secs - 0.8, z.secs, at)      # it hisses before it blows
		for m: ShaderMaterial in q[1]: m.set_shader_parameter("strength", maxf(on * 1.5, soon * 0.5))
		q[2].emitting = on > 0.3 or soon > 0.1
		q[2].amount_ratio = maxf(on, soon * 0.25)
	for g in _gears: (g[0] as Node3D).rotation.z += g[1] * dt
	for i in _ropes.size():
		var q := _ropes[i]
		if absf(q.r.pos.x - _near.x) > 42.0: continue
		var him: Hero = grips.get(i)
		q.update(dt, _near, _near_vel, him)
		if him: him.clasp(q)
	for q in _waters: q.update(dt, _near.x)
	while _bolts.size() < w.bolts.size():
		var hot: bool = w.boss.get("kind", 1) == 2
		var n := Node3D.new()
		add_child(n)
		if hot:
			var s := SphereMesh.new()
			s.radius = 0.42; s.height = 0.84
			_add(s, Vector3.ZERO, CourseView.glow(Color(1.0, 0.42, 0.10), 4.0), n)
		else:
			var s := CylinderMesh.new()
			s.top_radius = 0.42; s.bottom_radius = 0.02; s.height = 1.9; s.radial_segments = 6
			_add(s, Vector3(0, 0.5, 0), Materials.crystal(Color(0.45, 0.85, 1.0), 1.8), n)
		_bolts.append(n)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.62; ring.outer_radius = 0.74
		_marks.append(_add(ring, Vector3.ZERO, CourseView.glow(Color(1.0, 0.35, 0.30), 3.0)))
	for i in _bolts.size():
		var on := i < w.bolts.size()
		_bolts[i].visible = on
		_marks[i].visible = false
		if not on: continue
		var b: Dictionary = w.bolts[i]
		var wait: bool = b.t < b.wait
		_bolts[i].position = path.to3(b.pos) + (Vector3(sin(b.t * 80.0) * 0.06, 0, 0) if wait else Vector3.ZERO)
		if not w.boss.is_empty() and b.vel.y <= 0.0:      # a ring on the ground says where it will land
			_marks[i].visible = true
			_marks[i].position = path.to3(Vector2(b.pos.x, w.boss.floor + 0.08))
