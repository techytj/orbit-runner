class_name CreatureView
extends Node3D
## One creature or item. Simple built shapes for now; final models come with the art pass.

var c: Dictionary
var _parts := {}
var _kind := ""
var _gone := 0.0
var _yaw := 0.0
static var _mats := {}

static func mat(name: String, col: Color, rough := 0.5, glow := 0.0, metal := 0.0) -> StandardMaterial3D:
	if not _mats.has(name):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = glow
		_mats[name] = m
	return _mats[name]

func _ball(name: String, at: Vector3, size: Vector3, m: Material, parent: Node3D = null) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 1.0; s.height = 2.0; s.radial_segments = 32; s.rings = 16
	var n := MeshInstance3D.new()
	n.mesh = s; n.material_override = m; n.position = at; n.scale = size
	(parent if parent else _parts.body if _parts.has("body") else self).add_child(n)
	_parts[name] = n
	return n

## A lump of stone, knocked about so no two sides match.
func _rock(name: String, at: Vector3, size: Vector3, seed_v: float) -> void:
	var key := "mesh%s" % seed_v
	if not _mats.has(key):
		var s := SphereMesh.new()
		s.radius = 1.0; s.height = 2.0; s.radial_segments = 48; s.rings = 24
		var arr := s.get_mesh_arrays()
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in v.size():
			var d := v[i].normalized()
			var cut := absf(Land.noise(d.x * 1.3 + seed_v, d.y * 1.3, d.z * 1.3)) * 0.42 + Land.noise(d.x * 5.0, d.y * 5.0 + seed_v, d.z * 5.0) * 0.07
			v[i] = d * (1.05 - cut * (1.0 - 0.75 * smoothstep(0.35, 0.8, d.x)))
		arr[Mesh.ARRAY_VERTEX] = v
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var st := SurfaceTool.new()
		st.create_from(m, 0)
		st.generate_normals()
		_mats[key] = st.commit()
	var n := MeshInstance3D.new()
	n.mesh = _mats[key]
	n.material_override = _parts.shell_mat
	n.position = at; n.scale = size
	_parts.body.add_child(n)
	_parts[name] = n

static func _wing(side: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge: Array[Vector2] = [Vector2(0.10, 0.05), Vector2(0.42, 0.45), Vector2(0.40, 0.85), Vector2(0.10, 0.98), Vector2(-0.18, 0.74), Vector2(-0.30, 0.62), Vector2(-0.52, 0.55), Vector2(-0.50, 0.28), Vector2(-0.16, 0.05)]
	for i in edge.size() - 1:
		for v: Vector2 in [Vector2(-0.05, 0.04), edge[i], edge[i + 1]]:
			var tip := v.length()
			st.set_color(Color(0.25, 0.05, 0.12).lerp(Color(1.0, 0.75, 0.45), smoothstep(0.15, 0.55, tip) * (1.0 - smoothstep(0.80, 0.98, tip))))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(v.x, tip * 0.12, v.y * side))
	return st.commit()

static func _rocky(key: String, col: Color) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = Materials.tex("rock_boulder_dry", "diff")
		m.albedo_color = col
		m.normal_enabled = true
		m.normal_texture = Materials.tex("rock_boulder_dry", "nor")
		m.normal_scale = 1.6
		m.roughness = 0.75
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.45
		_mats[key] = m
	return _mats[key]

func _spike(at: Vector3, r: float, h: float, m: Material, tilt: Vector3) -> void:
	var k := CylinderMesh.new()
	k.top_radius = 0.0; k.bottom_radius = r; k.height = h; k.radial_segments = 6
	var n := MeshInstance3D.new()
	n.mesh = k; n.material_override = m; n.position = at; n.rotation = tilt
	_parts.body.add_child(n)

func _eyes(x: float, y: float, z: float, r: float) -> void:
	for s: float in [-1.0, 1.0]:
		_ball("eye%d" % s, Vector3(x, y, z * s), Vector3(r * 0.7, r * 1.15, r), mat("eye", Color(0.96, 0.97, 1.0), 0.2))
		_ball("pupil%d" % s, Vector3(x + r * 0.55, y - r * 0.1, z * s * 0.92), Vector3(r * 0.35, r * 0.6, r * 0.5), mat("pupil", Color(0.02, 0.02, 0.06), 0.1))
		var lid := _ball("lid%d" % s, Vector3(x + r * 0.12, y + r * 0.95, z * s), Vector3(r * 0.85, r * 0.42, r * 1.15), _parts.shell_mat)
		lid.rotation.x = 0.35 * s

func _build() -> void:
	for n in get_children():
		n.queue_free()
	_parts = {}
	var body := Node3D.new()
	add_child(body)
	_parts.body = body
	match _kind:
		"trundler":       # a grumpy lump of moon rock
			_parts.shell_mat = mat("rock", Color(0.36, 0.25, 0.45), 0.85)
			_parts.shell_mat = _rocky("trundler", Color(0.62, 0.50, 0.80))
			_rock("rock", Vector3(0, 0.10, 0), Vector3(0.50, 0.44, 0.48), 1.0)
			for k in 5:
				_spike(Vector3(-0.05 - 0.10 * absf(k - 2), 0.50 - 0.05 * absf(k - 2), (k - 2) * 0.17), 0.10, 0.26, Materials.crystal(Color(0.62, 0.32, 1.0), 1.4), Vector3((k - 2) * 0.35, 0, 0.3))
			_eyes(0.40, 0.14, 0.17, 0.12)
		"shellback":      # a one-eyed geode: closes up into a ball of crystal
			_parts.shell_mat = mat("slate", Color(0.16, 0.20, 0.34), 0.5, 0.0, 0.3)
			_parts.shell_mat = _rocky("geode", Color(0.36, 0.42, 0.62))
			_rock("shell", Vector3(-0.04, 0.04, 0), Vector3(0.48, 0.45, 0.46), 9.0)
			_ball("heart", Vector3(0.12, 0.06, 0), Vector3(0.38, 0.33, 0.36), Materials.crystal(Color(0.20, 0.80, 1.0), 1.5))
			_ball("eye", Vector3(0.44, 0.10, 0), Vector3(0.10, 0.15, 0.15), mat("eye", Color(0.96, 0.97, 1.0), 0.2))
			_ball("pupil", Vector3(0.52, 0.09, 0), Vector3(0.04, 0.08, 0.06), mat("pupil", Color(0.02, 0.02, 0.06), 0.1))
			for k in 7:
				var a := TAU * k / 7.0
				_spike(Vector3(-0.10 - 0.08 * cos(a * 2.0), 0.08 + sin(a) * 0.40, cos(a) * 0.40), 0.12, 0.30, Materials.crystal(Color(0.35, 0.85, 1.0), 1.2), Vector3(PI / 2.0 - a, 0, 0.35))
		"flutter":        # a moth of light
			_parts.shell_mat = mat("fuzz", Color(0.75, 0.22, 0.34), 0.9)
			if not _mats.has("fluff"):
				_mats.fluff = Fur.coat(14, {baked = false, reach = 0.38, density = 17.0, coat = Color(0.90, 0.30, 0.42), tips = Color(1.0, 0.8, 0.7)})
			_ball("fuzz", Vector3(0, 0, 0), Vector3(0.34, 0.32, 0.32), _mats.fluff)
			_eyes(0.30, 0.08, 0.15, 0.12)
			for s: float in [-1.0, 1.0]:
				var hinge := Node3D.new()
				hinge.position = Vector3(-0.1, 0.2, 0.15 * s)
				body.add_child(hinge)
				_parts["wing%d" % s] = hinge
				var wing := MeshInstance3D.new()
				wing.mesh = _wing(s)
				wing.material_override = mat("wing", Color(1.0, 0.62, 0.42), 0.3, 0.55)
				(wing.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
				(wing.material_override as StandardMaterial3D).vertex_color_use_as_albedo = true
				hinge.add_child(wing)
		"core", "solar":
			var hot := _kind == "solar"
			_ball("orb", Vector3.ZERO, Vector3.ONE * 0.36, mat(_kind, Color(1.0, 0.40, 0.10) if hot else Color(0.35, 0.70, 1.0), 0.15, 1.6))
			for k in 2:
				var t := TorusMesh.new()
				t.inner_radius = 0.42; t.outer_radius = 0.50
				var n := MeshInstance3D.new()
				n.mesh = t; n.material_override = mat("gold", Color(1.0, 0.72, 0.28), 0.25, 0.5, 0.8)
				n.rotation = Vector3(PI / 2.0 * k, 0, 0.5)
				body.add_child(n)
				_parts["ring%d" % k] = n
	if _kind in ["trundler", "shellback"]:
		for s: float in [-1.0, 1.0]:
			_ball("foot%d" % s, Vector3(0, -0.36, 0.2 * s), Vector3(0.20, 0.10, 0.13), mat("boot", Color(0.20, 0.16, 0.30), 0.6), self)

func update(path: CoursePath, dt: float) -> void:
	if c.kind != _kind:
		_kind = c.kind
		_build()
	if not c.alive:
		_gone += dt
		visible = _gone < 0.16 and not _kind in ["core", "solar"]
		_parts.body.scale = Vector3(1.35, 0.25, 1.35)
		_parts.body.position.y = -0.3
		return
	_gone = 0.0
	visible = true
	_parts.body.position.y = 0.0
	var small := 0.80 if _kind in ["trundler", "shellback", "flutter"] else 1.0
	scale = Vector3.ONE * small
	position = path.to3(c.pos - Vector2(0, (1.0 - small) * 0.45 if _kind != "flutter" else 0.0))
	var t: float = c.t
	var want := -0.45 if c.dir > 0.0 else PI + 0.45      # faces its way, a little towards you
	_yaw = lerp_angle(_yaw, path.yaw(c.pos.x) + want, 1.0 - exp(-12.0 * dt))
	rotation = Vector3(0, _yaw, 0)
	var body: Node3D = _parts.body
	match _kind:
		"trundler", "shellback":
			var hidden: bool = c.state in ["shell", "slide", "held"]
			for s: float in [-1.0, 1.0]:
				var f: Node3D = _parts["foot%d" % s]
				f.visible = not hidden
				f.position = Vector3(sin(t * 9.0 + s * PI / 2.0) * 0.16, -0.36 + maxf(cos(t * 9.0 + s * PI / 2.0), 0.0) * 0.10, 0.2 * s)
			body.rotation.x = 0.0 if hidden else sin(t * 9.0) * 0.09
			body.scale = Vector3.ONE * (1.0 + (0.0 if hidden else 0.03 * sin(t * 18.0)))
			if _kind == "shellback":
				for n: String in ["eye", "pupil"]:
					_parts[n].visible = not hidden
				body.position.y = -0.03
				body.rotation.z = body.rotation.z - 22.0 * dt if c.state == "slide" else 0.0
		"flutter":
			for s: float in [-1.0, 1.0]:
				_parts["wing%d" % s].rotation.x = -s * (0.15 + sin(t * 21.0) * 0.75)
		"core", "solar":
			_parts.ring0.rotate_y(dt * 2.5)
			_parts.ring1.rotate_z(dt * 3.1)
			body.scale = Vector3.ONE * (0.4 + 0.6 * smoothstep(0.0, 0.5, t) if c.state == "rise" else 1.0 + sin(t * 6.0) * 0.05)
