class_name Gifts
extends Node3D
## Draws his three gifts and the places made for them: the Comet Fist in flight, starlit stone, the low ways
## and cracked slabs. Also the stardust that shows a lost player the way (see Trail).

const BLUE := Color(0.45, 0.75, 1.0)
const MOONLIGHT := Color(0.82, 0.90, 1.0)
var w: WorldSim
var path: CoursePath
var trail: Trail
var _slabs: Array = []          # [chain, node]
var _fists: Array[Dictionary] = []
var _motes: MultiMeshInstance3D
var _show := 0.0
var _flow := 0.0
static var _stone: ShaderMaterial

static func starstone() -> ShaderMaterial:
	if _stone: return _stone
	_stone = ShaderMaterial.new()
	_stone.shader = load("res://render/starstone.gdshader")
	for k: Array in [["tex_d", "diff"], ["tex_n", "nor"], ["tex_a", "arm"]]: _stone.set_shader_parameter(k[0], Materials.tex("rock_boulder_dry", k[1]))
	_stone.set_shader_parameter("noise", Materials.noise())
	return _stone

func setup(world: WorldSim, p: CoursePath) -> void:
	w = world
	path = p
	trail = w.trail
	for c in w.terrain.chains:
		if c.kind == "crack": _slab(c)
		elif c.kind == "burrow": _low(c)
	if w.dark: _moss()
	for q in w.warps:
		if q.has("home"): _flower(q)
	for i in 2: _fists.append(_make_fist())
	_make_motes()

func _put(m: Mesh, mat: Material, up: Node3D = self, at := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.position = at
	up.add_child(n)
	return n

func _group(at: Vector2, z := 0.0) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = path.to3(at, z)
	n.rotation.y = path.yaw(at.x)
	return n

static func crescent(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 26
	for i in N + 1:
		var a := lerpf(-2.1, 2.1, float(i) / N) + PI
		var o := Vector2.from_angle(a) * r
		var q := Vector2(r * 0.46, 0) + Vector2.from_angle(lerpf(-1.72, 1.72, float(i) / N) + PI) * r * 0.86
		for v: Vector2 in [o, q]:
			st.set_normal(Vector3.BACK); st.add_vertex(Vector3(v.x, v.y, 0))
	for i in N:
		for k: int in [0, 1, 2, 1, 3, 2]: st.add_index(i * 2 + k)
	return st.commit()

func _glow(c: Color, power: float) -> StandardMaterial3D:
	var m := CourseView.glow(c, power)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _slab(c: Terrain.Chain) -> void:
	var size := Vector2(c.pts[1].x - c.pts[0].x, c.pts[1].y - c.pts[2].y)
	var g := _group((c.pts[0] + c.pts[2]) * 0.5)
	var m := ShaderMaterial.new()
	m.shader = load("res://render/cracked.gdshader")
	for k: Array in [["tex_d", "diff"], ["tex_n", "nor"], ["tex_a", "arm"]]: m.set_shader_parameter(k[0], Materials.tex("rock_boulder_dry", k[1]))
	m.set_shader_parameter("cells", Materials.cells())
	_put(CourseView.bevel(Vector3(size.x - 0.06, size.y, 3.3), 0.10), m, g)
	var disc := TorusMesh.new()      # a full moon set in the front of it
	disc.inner_radius = 0.17; disc.outer_radius = 0.25; disc.rings = 40
	_put(disc, _glow(MOONLIGHT, 2.2), g, Vector3(0, 0, 1.68)).rotation.x = PI / 2.0
	var ball := SphereMesh.new()
	ball.radius = 0.14; ball.height = 0.28
	_put(ball, _glow(MOONLIGHT, 1.6), g, Vector3(0, 0, 1.64))
	_slabs.append([c, g])

## The mouth of a low way: teeth of rock hanging over it, and a crescent to say who fits.
func _low(c: Terrain.Chain) -> void:
	var x0 := c.pts[0].x; var wide := c.pts[1].x - x0
	var y0 := c.pts[2].y; var tall := c.pts[0].y - y0
	var mid := Vector2(x0 + wide * 0.5, y0)
	var g := _group(mid)
	var r := RandomNumberGenerator.new()
	r.seed = int(x0 * 13.0)
	for i in 11:
		var long := tall * r.randf_range(0.16, 0.34)
		var cone := CylinderMesh.new()
		cone.top_radius = r.randf_range(0.13, 0.22); cone.bottom_radius = 0.02; cone.height = long
		cone.radial_segments = 7; cone.rings = 2
		var n := _put(cone, Materials.ground(), g, Vector3(r.randf_range(-0.34, 0.34) * wide, tall - long * 0.5 + 0.04, lerpf(-1.5, 1.6, i / 10.0)))
		n.rotation = Vector3(r.randf_range(-0.12, 0.12), r.randf() * TAU, r.randf_range(-0.12, 0.12))
	var sign := _put(crescent(0.34), _glow(MOONLIGHT, 2.4), g, Vector3(0, tall + 0.62, 1.95))
	sign.rotation.z = -0.35
	var l := OmniLight3D.new()
	l.light_color = MOONLIGHT; l.light_energy = 1.3; l.omni_range = 3.2
	l.position = Vector3(0, tall * 0.9, 1.5)
	g.add_child(l)

## In the dark every edge he can stand on carries a thread of light.
func _moss() -> void:
	var spots: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for c in w.terrain.chains:
		if c.kind in ["mover", "bar", "burrow", "door", "starry", "crumble"]: continue
		for i in c.seg_count():
			var a := c.pts[i]; var b := c.pts[i + 1]
			if b.x - a.x < 0.2 or absf(b.y - a.y) > b.x - a.x or a.y > 16.0: continue
			var n := maxi(int((b.x - a.x) / 0.34), 1)
			for k in n:
				var at := a.lerp(b, (k + r.randf()) / n)
				for q in 2:
					var s := r.randf_range(0.5, 1.25)
					spots.append(Transform3D(Basis().scaled(Vector3(s, s, s)), path.to3(at, c.half[i] * r.randf_range(0.84, 1.0)) + Vector3(0, 0.02 - r.randf() * 0.12 * q, 0)))
	var ball := SphereMesh.new()
	ball.radius = 0.045; ball.height = 0.07; ball.radial_segments = 8; ball.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ball
	mm.instance_count = spots.size()
	for i in spots.size(): mm.set_instance_transform(i, spots[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = _glow(Color(0.30, 0.95, 0.85), 1.5)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

## The flower that takes him back up: shut until there is somewhere to go.
var _bloom: Array = []
func _flower(q: Dictionary) -> void:
	var g := _group(q.pos - Vector2(0, 0.42))
	var skin := ShaderMaterial.new()
	skin.shader = load("res://render/leaf.gdshader")
	skin.set_shader_parameter("tint", Color(0.72, 0.50, 1.0))
	skin.set_shader_parameter("noise", Materials.noise())
	skin.set_shader_parameter("glow", 0.6)
	var petals: Array[Node3D] = []
	for k in 9:
		var arm := Node3D.new()
		g.add_child(arm)
		arm.rotation.y = TAU * k / 9.0
		var lean := Node3D.new()
		arm.add_child(lean)
		_put(Works.leaf_mesh(1.7, 0.72, 0.22), skin, lean, Vector3(0.95, 0, 0))
		petals.append(lean)
	var l := OmniLight3D.new()
	l.light_color = Color(0.75, 0.55, 1.0); l.omni_range = 5.0; l.position = Vector3(0, 0.9, 0.4)
	g.add_child(l)
	_bloom.append([q, petals, l, 0.0])

func _make_fist() -> Dictionary:
	var g := Node3D.new()
	add_child(g)
	var turn := Node3D.new()
	g.add_child(turn)
	var glove := StandardMaterial3D.new()
	glove.albedo_color = Color(0.70, 0.76, 0.86)
	glove.roughness = 0.35
	glove.emission_enabled = true; glove.emission = BLUE; glove.emission_energy_multiplier = 0.12
	glove.rim_enabled = true; glove.rim = 1.0; glove.rim_tint = 0.4
	Materials.dress(glove, "rock_boulder_dry", 0.6, 0.15)
	var palm := SphereMesh.new()
	palm.radius = 0.30; palm.height = 0.56; palm.radial_segments = 40; palm.rings = 20
	_put(palm, glove, turn).scale = Vector3(1.05, 1.0, 1.0)
	for k in 4:      # knuckles, then the thumb
		var knuckle := CapsuleMesh.new()
		knuckle.radius = 0.095; knuckle.height = 0.34
		_put(knuckle, glove, turn, Vector3(0.235, 0.165 - k * 0.11, 0.0)).rotation = Vector3(PI / 2.0, 0, 0)
	var thumb := CapsuleMesh.new()
	thumb.radius = 0.085; thumb.height = 0.32
	_put(thumb, glove, turn, Vector3(0.10, 0.10, 0.27)).rotation = Vector3(0, 0, -1.1)
	var cuff := TorusMesh.new()
	cuff.inner_radius = 0.17; cuff.outer_radius = 0.29; cuff.rings = 36
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(1.0, 0.76, 0.32); gold.metallic = 0.95; gold.roughness = 0.25
	gold.emission_enabled = true; gold.emission = Color(1.0, 0.70, 0.25); gold.emission_energy_multiplier = 0.35
	_put(cuff, gold, turn, Vector3(-0.26, 0, 0)).rotation.z = PI / 2.0
	var tails: Array = []
	for k in 3:
		var q := PlaneMesh.new()
		q.size = Vector2(3.6, 0.95 - k * 0.18); q.orientation = PlaneMesh.FACE_Z; q.subdivide_width = 4
		var m := ShaderMaterial.new()
		m.shader = load("res://render/fist_tail.gdshader")
		m.set_shader_parameter("noise", Materials.noise())
		m.set_shader_parameter("tint", [BLUE, Color(0.60, 0.55, 1.0), Color(0.75, 0.95, 1.0)][k])
		var n := _put(q, m, g)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tails.append(n)
	var l := OmniLight3D.new()
	l.light_color = BLUE; l.light_energy = 1.8; l.omni_range = 5.5
	g.add_child(l)
	g.hide()
	return {node = g, turn = turn, tails = tails, last = Vector3.ZERO, way = Vector3.RIGHT}

func _make_motes() -> void:
	var q := CourseView.gem_mesh()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = 40
	_motes = MultiMeshInstance3D.new()
	_motes.multimesh = mm
	var m := _glow(Color(1.0, 0.88, 0.60), 4.0)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_motes.material_override = m
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motes.custom_aabb = AABB(Vector3.ONE * -2000.0, Vector3.ONE * 4000.0)
	add_child(_motes)
	_motes.hide()

func update(dt: float, players: Array, hero: Vector3) -> void:
	if _stone: _stone.set_shader_parameter("hero", hero)
	for s: Array in _slabs: s[1].visible = s[0].solid
	for b: Array in _bloom:
		b[3] = lerpf(b[3], 0.0 if b[0].shut else 1.0, 1.0 - exp(-3.0 * dt))
		for k in b[1].size(): b[1][k].rotation.z = lerpf(1.35, 0.22 + 0.06 * sin(w.time * 1.6 + k), b[3])
		b[2].light_energy = 2.6 * b[3]
	for i in _fists.size():
		var f := _fists[i]
		var p: PlayerSim = players[i] if i < players.size() else null
		var n: Node3D = f.node
		if p == null or p.fist.is_empty():
			n.visible = false
			continue
		var at := path.to3(p.fist.pos)
		if not n.visible:
			f.last = at - path.side(p.fist.pos.x) * 0.0
			f.way = path.dir3(p.fist.dir, p.fist.pos.x)
			n.visible = true
		elif at.distance_to(f.last) > 0.001: f.way = (f.way as Vector3).lerp((at - f.last).normalized(), 1.0 - exp(-30.0 * dt)).normalized()
		f.last = at
		n.position = at
		var x: Vector3 = f.way
		var z := path.side(p.fist.pos.x)
		var y := z.cross(x).normalized()
		n.basis = Basis(x, y, x.cross(y).normalized())
		(f.turn as Node3D).rotation.x = w.time * 16.0
		for k in f.tails.size():
			var t: MeshInstance3D = f.tails[k]
			t.basis = Basis(Vector3.RIGHT, k * 1.05) * Basis(Vector3.UP, PI)
			t.position = Vector3(-1.75, 0, 0)
	_guide(dt)

## Lost for a while: a thread of stardust drifts off along the way he should go.
func _guide(dt: float) -> void:
	_show = move_toward(_show, 1.0 if trail and trail.lost else 0.0, dt * 1.2)
	_motes.visible = _show > 0.0 and not trail.ahead.is_empty()
	if not _motes.visible: return
	_flow = fmod(_flow + dt * 0.34, 1.0)
	var mm := _motes.multimesh
	var n := mm.instance_count
	for i in n:
		var k := fmod((i + 0.5) / n + _flow, 1.0)
		var at := trail.at(1.2 + k * minf(trail.long - 1.2, 17.0))
		var swing := Vector2(sin(i * 2.4 + w.time * 2.0), cos(i * 1.7 + w.time * 1.6)) * 0.28
		var size := (0.24 + 0.22 * fposmod(i * 0.618, 1.0)) * sin(k * PI) * _show
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, w.time * 3.0 + i).scaled(Vector3.ONE * maxf(size, 0.001)), path.to3(at + swing, 0.5)))
		mm.set_instance_color(i, Color(1, 1, 1, sin(k * PI) * _show))
