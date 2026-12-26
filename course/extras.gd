class_name Extras
extends Node3D
## Draws rails, crumbling stones, beat platforms, hazards, shock waves, the chase and the boss.

var w: WorldSim
var path: CoursePath
var _crumbles: Array[Node3D] = []
var _pulses: Array[MeshInstance3D] = []
var _marks := {}
var _hazards: Array[Node3D] = []
var _waves: Array[MeshInstance3D] = []
var _gates: Array[Node3D] = []
var _wall: Node3D
var _veils: Array[Dictionary] = []      # {l, mat, cards, stones, gems, open}
var _crowns: Array[Node3D] = []
var _boss: Node3D
var _maw: ShaderMaterial
var _roots: Array[Node3D] = []
var _gear: Array[Node3D] = []
var _core: MeshInstance3D
var _core_mat: ShaderMaterial
var _plates: Array[Node3D] = []
var _rings: Array[MeshInstance3D] = []
var _clock := 0.0
var _open := 0.0

func _mesh(m: Mesh, at: Vector3, mat: Material, up: Node3D = null) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	n.material_override = mat
	(up if up else self).add_child(n)
	return n

func _thorn(r: float, spikes: int, col: Color) -> Node3D:
	var n := Node3D.new()
	var s := SphereMesh.new()
	s.radius = r * 0.62; s.height = r * 1.24
	_mesh(s, Vector3.ZERO, CreatureView._rocky("thorn", Color(0.16, 0.12, 0.17)), n)
	for i in spikes:
		var y := 1.0 - 2.0 * (i + 0.5) / spikes
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var k := CylinderMesh.new()
		k.top_radius = 0.0; k.bottom_radius = r * 0.17; k.height = r * 0.85; k.radial_segments = 5
		var m := _mesh(k, d * r * 0.80, Materials.crystal(col, 1.5), n)
		m.basis = Basis(Quaternion(Vector3.UP, d))
	return n

func setup(world: WorldSim, p: CoursePath) -> void:
	w = world
	path = p
	var bronze := Materials.stone("metal_plate_02", 0.9, Color(1.9, 1.75, 1.5), false, true)
	for c in w.terrain.chains:
		if c.kind == "rail":
			_rail(c, bronze)
		elif c.kind == "gate":
			var size := Vector3(c.pts[1].x - c.pts[0].x, c.pts[1].y - c.pts[2].y, 5.0)
			var mid := (c.pts[0] + c.pts[2]) * 0.5
			var g := Node3D.new()      # great shards of the Magnetar's own crystal, driven up through the ground
			add_child(g)
			g.position = path.to3(mid)
			var r := RandomNumberGenerator.new()
			r.seed = int(mid.x)
			for k in 13:
				var tall := size.y * r.randf_range(0.45, 1.12) * (1.0 if k < 5 else 0.55)
				var wide := r.randf_range(0.55, 0.95) * (1.0 if k < 5 else 0.6)
				var at := Vector3(r.randf_range(-0.35, 0.35), -size.y * 0.5 - 0.6, lerpf(-3.2, 1.7, (k % 5) / 4.0) if k < 5 else r.randf_range(-4.0, 1.9))
				var n := _mesh(_shard(tall, wide, r), at, Materials.crystal(Color(1.0, 0.16, 0.20) if k % 3 else Color(0.62, 0.20, 0.85), 0.8), g)
				n.rotation = Vector3(r.randf_range(-0.10, 0.10) + at.z * 0.035, r.randf() * TAU, r.randf_range(-0.05, 0.05) if k < 5 else r.randf_range(-0.30, 0.30))
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.25, 0.25)
			l.light_energy = 3.0
			l.omni_range = 9.0
			l.position = Vector3(0, -size.y * 0.35, 2.5)
			g.add_child(l)
			g.rotation.y = path.yaw(mid.x)
			_gates.append(g)
			g.set_meta("chain", c)
			g.set_meta("home", g.position)
	for l in w.locks: _veil(l, bronze)
	for k in w.crumbles:
		var c := w.terrain.chains[k.chain]
		var n := Node3D.new()
		add_child(n)
		var mid := (c.pts[0] + c.pts[1]) * 0.5
		n.position = path.to3(mid)
		n.rotation.y = path.yaw(mid.x)
		var wide := c.pts[1].x - c.pts[0].x
		var count := maxi(roundi(wide / 0.95), 2)
		for i in count:      # a slab in pieces, ready to come apart
			for j in 2:
				var s := Vector3(wide / count - 0.05, 0.42 + 0.12 * ((i + j) % 2), 1.18)
				var q := _mesh(CourseView.bevel(s, 0.07), Vector3(-wide * 0.5 + wide * (i + 0.5) / count, -s.y * 0.5, -0.6 + j * 1.2), Materials.stone("rock_boulder_dry", 0.5, Color(0.78, 0.74, 0.80), false, true), n)
				q.set_meta("home", q.position)
				q.set_meta("spin", Vector3(sin(i * 7.0 + j), 0, cos(i * 5.0 + j * 3.0)))
		_crumbles.append(n)
	for k in w.pulses:
		var c := w.terrain.chains[k.chain]
		var m := ShaderMaterial.new()
		m.shader = load("res://render/pulse.gdshader")
		if k.has("side"): m.set_shader_parameter("tint", [Color(1.0, 0.72, 0.28), Color(0.58, 0.34, 1.0)][k.side])
		else: m.set_shader_parameter("tint", [Color(0.42, 0.62, 1.0), Color(1.0, 0.45, 0.85), Color(0.40, 1.0, 0.85)][_pulses.size() % 3])
		var mid := (c.pts[0] + c.pts[1]) * 0.5
		var n := _mesh(CourseView.bevel(Vector3(c.pts[1].x - c.pts[0].x, 0.3, 2.6), 0.08), path.to3(mid - Vector2(0, 0.15)), m)
		n.rotation.y = path.yaw(mid.x)
		_pulses.append(n)
	for h in w.hazards:
		if h.has("drop"):
			_hazards.append(_meteor(h))
			continue
		var n := _thorn(h.r * 1.15, 26, Color(1.0, 0.16, 0.22))
		add_child(n)
		_hazards.append(n)
	for q in w.portals:
		if q.level < Worlds.WAY: _portal(q, bronze)      # the ways to other worlds are rockets: see voyage.gd
	if not w.chase.is_empty():
		_wall = Node3D.new()
		add_child(_wall)
		for i in 4:
			var q := QuadMesh.new()
			q.size = Vector2(26, 80)
			var m := ShaderMaterial.new()
			m.shader = load("res://render/chase.gdshader")
			m.set_shader_parameter("noise", Materials.noise())
			var n := _mesh(q, Vector3(-12.5 - i * 1.2, 0, 3.0 - i * 4.0), m, _wall)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.25, 0.2)
		l.light_energy = 9.0
		l.omni_range = 26.0
		l.position = Vector3(-2, 3, 3)
		_wall.add_child(l)
	if not w.boss.is_empty():
		_make_boss()

## One tall crystal: six uneven sides to a slanted point.
static func _shard(tall: float, wide: float, r: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var foot: Array[Vector3] = []
	var neck: Array[Vector3] = []
	for k in 6:
		var d := Vector3(cos(TAU * k / 6.0), 0, sin(TAU * k / 6.0)) * wide * r.randf_range(0.8, 1.15)
		foot.append(d * 1.1)
		neck.append(d * 0.78 + Vector3(0, tall * r.randf_range(0.74, 0.86), 0))
	var tip := Vector3(wide * r.randf_range(-0.3, 0.3), tall, wide * r.randf_range(-0.3, 0.3))
	for k in 6:
		var j := (k + 1) % 6
		for v: Vector3 in [foot[k], neck[j], foot[j], foot[k], neck[k], neck[j], neck[k], tip, neck[j]]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _rail(c: Terrain.Chain, mat: Material) -> void:
	for lane: float in [-0.22, 0.22]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var g := []
		for i in c.pts.size():
			var t := c.tangent(clampi(i, 0, c.pts.size() - 2))
			var n := Vector2(-t.y, t.x)
			var row := PackedVector3Array()
			for k in 9:
				var a := TAU * k / 8.0
				row.append(path.to3(c.pts[i] + n * (sin(a) * 0.075 - 0.075), lane + cos(a) * 0.075))
			g.append(row)
		Land._grid(st, g, false)
		st.generate_normals()
		var strip := StandardMaterial3D.new()
		strip.albedo_color = Color(0.85, 0.80, 0.70)
		strip.metallic = 1.0
		strip.roughness = 0.22
		_mesh(st.commit(), Vector3.ZERO, strip)
	# ties between the rails, with a light on every third
	var u := 0.8
	var i := 0
	var tie := CourseView.bevel(Vector3(0.14, 0.10, 0.75), 0.03)
	var bulb := SphereMesh.new()
	bulb.radius = 0.07; bulb.height = 0.14
	while u < c.length - 0.5:
		var p := c.point(u)
		var t := c.tangent(c.seg_at(u))
		var n := _mesh(tie, path.to3(p - Vector2(-t.y, t.x) * 0.17), mat)
		n.basis = Basis(Vector3.UP, path.yaw(p.x)) * Basis(Vector3.BACK, t.angle())
		if i % 3 == 0:
			_mesh(bulb, Vector3(0, -0.05, 0.40), CourseView.glow(Color(0.4, 0.8, 1.0), 3.5), n)
		u += 1.5
		i += 1

const MOON := Color(0.72, 0.84, 1.0)
## The veil across the way, a standing stone with a gem for each moonstone, and the stones themselves.
func _veil(l: Dictionary, bronze: Material) -> void:
	var v := {l = l, cards = [], stones = [], gems = [], open = 0.0, lit = 0.0}
	var foot := Vector2(l.x, l.y)
	var root := Node3D.new()
	add_child(root)
	root.position = path.to3(foot)
	root.rotation.y = path.yaw(l.x)
	var m := ShaderMaterial.new()
	m.shader = load("res://render/veil.gdshader")
	m.set_shader_parameter("noise", Materials.noise())
	v.mat = m
	for turn: float in [0.0, PI / 2.0, PI / 4.0]:
		var q := QuadMesh.new()
		q.size = Vector2(3.2 if turn == 0.0 else 5.0, 24.0)
		var n := _mesh(q, Vector3(0, 12.0, -0.3), m, root)
		n.rotation.y = turn
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-2.6, 1.9]:      # a carved stone on each side of the way
		var post := _mesh(CourseView.bevel(Vector3(0.9, 4.6 if side < 0.0 else 1.1, 0.7), 0.12), Vector3(0, 2.2 if side < 0.0 else 0.45, side), Materials.stone("rock_tile_floor", 0.5), root)
		if side < 0.0:
			for k in 3:
				_mesh(CourseView.bevel(Vector3(0.62, 0.62, 0.1), 0.05), Vector3(0, -0.6 + k * 1.05, 0.36), bronze, post)
				var g := _mesh(CourseView.gem_mesh(), Vector3(0, -0.6 + k * 1.05, 0.44), Materials.crystal(Color(0.25, 0.28, 0.35), 0.3), post)
				g.scale = Vector3.ONE * 0.5
				v.gems.append(g)
	var lamp := OmniLight3D.new()
	lamp.light_color = MOON
	lamp.light_energy = 2.2
	lamp.omni_range = 9.0
	lamp.position = Vector3(0, 2.5, 1.5)
	root.add_child(lamp)
	v.lamp = lamp
	for s in l.stones:
		var n := Node3D.new()
		add_child(n)
		n.position = path.to3(s.pos)
		n.rotation.y = path.yaw(s.pos.x)
		var orb := SphereMesh.new()
		orb.radius = 0.40; orb.height = 0.80
		var body := _mesh(orb, Vector3.ZERO, Materials.crystal(Color(0.30, 0.36, 0.52), 0.5), n)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.56; ring.outer_radius = 0.66
		var r := _mesh(ring, Vector3.ZERO, bronze, n)
		var halo := TorusMesh.new()
		halo.inner_radius = 0.86; halo.outer_radius = 0.90
		var h := _mesh(halo, Vector3.ZERO, CourseView.glow(MOON, 1.6), n)
		h.rotation.x = PI / 2.0
		v.stones.append({s = s, body = body, ring = r, halo = h, on = false})
	_veils.append(v)

func _update_veils(dt: float) -> void:
	for v in _veils:
		var l: Dictionary = v.l
		var n := 0
		for q in v.stones:
			if q.s.lit:
				v.gems[n].material_override = Materials.crystal(MOON, 3.0)
				n += 1
				if not q.on:
					q.on = true
					q.body.material_override = Materials.crystal(MOON, 3.4)
			q.ring.rotation += Vector3(1.1, 0.7, 0) * dt * (3.0 if q.on else 1.0)
			q.halo.scale = Vector3.ONE * (1.25 if q.on else 1.0 + 0.10 * sin(_clock * 3.0))
		if l.has("what"):      # a lesson: the gems fill as it is done
			var part := ceili(3.0 * l.count / l.need)
			while n < part:
				v.gems[n].material_override = Materials.crystal(MOON, 3.0)
				n += 1
		v.lit = lerpf(v.lit, n / 3.0, 1.0 - exp(-4.0 * dt))
		v.open = move_toward(v.open, 1.0 if l.open else 0.0, dt * 0.9)
		v.mat.set_shader_parameter("lit", v.lit)
		v.mat.set_shader_parameter("open", v.open)
		v.lamp.light_energy = 2.2 * (1.0 + v.lit) * (1.0 - v.open * 0.7)

## A burning stone with a tail, and a ring on the ground that says where it will land.
func _meteor(h: Dictionary) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var ball := SphereMesh.new()
	ball.radius = 0.85; ball.height = 1.7; ball.radial_segments = 14; ball.rings = 8
	_mesh(ball, Vector3.ZERO, Materials.crystal(Color(1.0, 0.42, 0.12), 2.2), n)
	var fire := ShaderMaterial.new()
	fire.shader = load("res://render/plume.gdshader")
	fire.set_shader_parameter("noise", Materials.noise())
	fire.set_shader_parameter("power", 1.3)
	var tail := _mesh(Voyage.lathe(PackedVector2Array([Vector2(0.9, 0.0), Vector2(0.8, 2.0), Vector2(0.45, 5.0), Vector2(0.02, 9.0)]), 24), Vector3.ZERO, fire, n)
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tail.rotation = Vector3(0, path.yaw(h.b.x), (h.a - h.b).angle() - PI / 2.0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.22)
	l.light_energy = 5.0
	l.omni_range = 12.0
	n.add_child(l)
	var t := TorusMesh.new()
	t.inner_radius = 1.0; t.outer_radius = 1.16; t.rings = 40; t.ring_segments = 6
	_marks[_hazards.size()] = _mesh(t, path.to3(h.b - Vector2(0, 0.28)), CourseView.glow(Color(1.0, 0.36, 0.12), 3.0))
	return n

var doors := {}      # level -> its door, for the show that reveals a hidden one

func _portal(q: Dictionary, bronze: Material) -> void:
	var way: bool = q.level >= Worlds.WAY
	var t: Dictionary = Themes.get_look("dawn" if q.level in [Worlds.WAY, Worlds.MAP] else Worlds.HUBS[q.level - Worlds.WAY] if way else Worlds.THEMES[q.level])
	var n := Node3D.new()
	add_child(n)
	n.position = path.to3(q.pos + Vector2(0, 2.2), -2.0)
	doors[q.level] = n
	n.rotation.y = path.yaw(q.pos.x)
	var ring := TorusMesh.new()
	if q.get("hidden", false) and not q.open:      # not found yet: a breath of light where it will be
		var hush := TorusMesh.new()
		hush.inner_radius = 2.20; hush.outer_radius = 2.24; hush.rings = 72
		_mesh(hush, Vector3.ZERO, CourseView.glow(Color(0.45, 0.60, 0.85), 0.35), n).rotation.x = PI / 2.0
		return
	ring.inner_radius = 2.25; ring.outer_radius = 2.95; ring.rings = 36; ring.ring_segments = 4
	_mesh(ring, Vector3.ZERO, Materials.stone("rock_tile_floor", 0.55), n).rotation.x = PI / 2.0
	var trim := TorusMesh.new()
	trim.inner_radius = 2.16; trim.outer_radius = 2.30; trim.rings = 72
	_mesh(trim, Vector3(0, 0, 0.12), bronze, n).rotation.x = PI / 2.0
	var disc := QuadMesh.new()
	disc.size = Vector2.ONE * 4.5
	var m := ShaderMaterial.new()
	m.shader = load("res://render/portal.gdshader")
	m.set_shader_parameter("noise", Materials.noise())
	m.set_shader_parameter("a", t.crystals[0])
	m.set_shader_parameter("b", t.sun)
	m.set_shader_parameter("open", 1.0 if q.open else 0.0)
	_mesh(disc, Vector3.ZERO, m, n)
	for i in 0 if way else 5:      # a gem for each level finished well: lit when open
		var a := PI * (0.18 + 0.16 * i)
		var got: bool = (Save.stars(q.level) >> i) & 1 == 1
		var g := _mesh(CourseView.gem_mesh(), Vector3(cos(a), sin(a), 0) * 2.62 + Vector3(0, 0, 0.38), Materials.crystal(Color(0.45, 1.0, 0.92) if got else Color(0.25, 0.28, 0.35), 2.6 if got else 0.3), n)
		g.scale = Vector3.ONE * 0.42
	if q.open:
		var l := OmniLight3D.new()
		l.light_color = t.crystals[0]
		l.light_energy = 3.0
		l.omni_range = 8.0
		l.position = Vector3(0, -0.5, 1.5)
		n.add_child(l)
	if not way and Save.stars(q.level) == 31:      # all five: the door wears a crown of golden stars
		var halo := TorusMesh.new()
		halo.inner_radius = 3.06; halo.outer_radius = 3.13; halo.rings = 72
		_mesh(halo, Vector3(0, 0, 0.1), CourseView.glow(Color(1.0, 0.74, 0.28), 2.4), n).rotation.x = PI / 2.0
		var crown := Node3D.new()
		crown.position.z = 0.35
		n.add_child(crown)
		for i in 10:
			var a := TAU * i / 10.0
			var s := _mesh(CourseView._star_mesh(0.30 if i % 2 == 0 else 0.15, Color(1.0, 0.76, 0.30)), Vector3(cos(a), sin(a), 0) * 3.1, null, crown)
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_crowns.append(crown)
	var name3 := Label3D.new()
	name3.text = Worlds.door(q.level)
	name3.font = Hud.font(700)
	name3.font_size = 96
	name3.pixel_size = 0.0062
	name3.outline_size = 18
	name3.outline_modulate = Color(0.02, 0.04, 0.12, 0.75)
	name3.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	name3.position = Vector3(0, 3.6, 0.2)
	name3.modulate = Color.WHITE if q.open else Color(0.6, 0.65, 0.75)
	n.add_child(name3)

func _make_boss() -> void:
	_boss = Node3D.new()
	add_child(_boss)
	var r: float = w.boss.r
	var s := SphereMesh.new()
	s.radius = r * 0.66; s.height = r * 1.32
	var which: int = w.boss.kind      # 0 the Magnetar, 1 the Cold Heart, 2 the Regulator, 3 the Rootmother, 4 the Devourer
	var glow: Color = [Color(1.0, 0.22, 0.45), Color(1.0, 0.36, 0.10), Color(1.0, 0.72, 0.22), Color(0.62, 1.0, 0.30), Color(0.72, 0.42, 1.0)][which]
	_core_mat = Materials.crystal(glow, 2.0).duplicate()
	_core = _mesh(s, Vector3.ZERO, _core_mat, _boss)
	var stone := CreatureView._rocky("magnetar", Color(0.34, 0.27, 0.34))
	for i in 14:      # armour of broken moon that opens like a flower
		var y := 1.0 - 2.0 * (i + 0.5) / 14.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
		var hinge := Node3D.new()
		_boss.add_child(hinge)
		hinge.basis = Basis(Quaternion(Vector3.UP, d))
		var meshes := Materials.scans(["moon_rock_01", "moon_rock_03", "moon_rock_05", "moon_rock_07"][i % 4])
		var box := meshes[0].get_aabb()
		var k := r * 1.15 / maxf(box.size.x, box.size.z)
		if which == 1:      # armour of blue ice
			var ice := _mesh(Growth.spires(i % 5), Vector3(0, r * 0.62, 0), Growth.ice(), hinge)
			ice.scale = Vector3(r * 0.30, r * 0.17, r * 0.30)
		elif which == 2:      # a plate of wheels
			var cog := _mesh(Growth.gear(3.0, 22, 0.7), Vector3(0, r * 0.80, 0), Growth.brass() if i % 2 else Growth.steel(), hinge)
			cog.scale = Vector3.ONE * r * 0.17
			cog.rotation.x = PI / 2.0
			cog.set_meta("cog", 1.0 if i % 2 else -1.0)
		elif which == 3:      # a bud of living wood: bark, and petals under it
			var limb := _mesh(_briar(i, r), Vector3(0, r * 0.52, 0), Materials.stone("rock_boulder_dry", 0.8, Color(0.46, 0.34, 0.24), false, true), hinge)
			limb.rotation.y = i * 1.7
			var petal := SphereMesh.new()
			petal.radius = r * 0.42; petal.height = r * 0.20
			var leaf := _mesh(petal, Vector3(0, r * 0.66, r * 0.10), Growth.life(Color(0.95, 0.34, 0.56) if i % 2 else Color(0.34, 0.62, 0.22), 0.05, 0.5), hinge)
			leaf.scale = Vector3(0.8, 1.0, 1.6)
		if which in [0, 4]:
			var m := _mesh(meshes[0], Vector3(0, r * 0.72, 0) - box.get_center() * k, stone, hinge)
			m.scale = Vector3.ONE * k
		var spike := CylinderMesh.new()
		spike.top_radius = 0.0; spike.bottom_radius = r * 0.14; spike.height = r * 0.75; spike.radial_segments = 6
		_mesh(spike, Vector3(0, r * 1.12, 0), Materials.crystal([Color(1.0, 0.22, 0.30), Color(0.40, 0.82, 1.0), Color(1.0, 0.45, 0.12), Color(1.0, 0.42, 0.70), Color(0.60, 0.36, 1.0)][which], 1.7), hinge)
		_plates.append(hinge)
	if which == 4:
		_maw = ShaderMaterial.new()
		_maw.shader = preload("res://render/maw.gdshader")
		_maw.set_shader_parameter("noise", Materials.noise())
		var card := QuadMesh.new()
		card.size = Vector2(1, 1) * r * 6.4
		var face := _mesh(card, Vector3.ZERO, _maw, _boss)
		face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_core.visible = false
		for h in _plates: h.scale = Vector3.ONE * 0.42
	for i in (0 if which in [3, 4] else 3):
		var t := TorusMesh.new()
		t.inner_radius = r * (1.36 + i * 0.20); t.outer_radius = t.inner_radius + 0.13
		t.rings = 72; t.ring_segments = 5
		_rings.append(_mesh(t, Vector3.ZERO, Materials.stone("metal_plate_02", 0.9, Color(1.9, 1.75, 1.5), false, true), _boss))
	var l := OmniLight3D.new()
	l.light_color = glow
	l.light_energy = 5.0
	l.omni_range = 13.0
	_boss.add_child(l)

## A thick crooked root that ends in a point, growing along +Y.
static func _briar(i: int, r: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91 + i
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var at := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2)) * r
		var dir := Vector3(rng.randf_range(-0.8, 0.8), 1.0, rng.randf_range(-0.8, 0.8)).normalized()
		var wide := r * rng.randf_range(0.16, 0.24)
		for j in 6:
			var to := at + dir * r * 0.17
			Growth._limb(st, at, to, wide * (1.0 - j / 6.0), wide * (1.0 - (j + 1) / 6.0) + 0.01, j / 6.0, (j + 1) / 6.0, 9)
			at = to
			dir = (dir + Vector3(rng.randf_range(-0.5, 0.5), 0.1, rng.randf_range(-0.5, 0.5))).normalized()
	st.generate_normals()
	return st.commit()

## What the fight is won with, see Duel: fallen ice, coils, lifelines or stars. The last ones circle him once caught.
func _make_gear(kind: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	match kind:
		1:
			var ice := _mesh(Growth.spires(_gear.size() % 5), Vector3(0, -0.6, 0), Growth.ice(), n)
			ice.scale = Vector3(0.42, 0.40, 0.42)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.72; ring.outer_radius = 0.80; ring.rings = 40; ring.ring_segments = 6
			_mesh(ring, Vector3(0, -0.54, 0), CourseView.glow(Color(0.45, 0.85, 1.0), 2.2), n)
		2:
			for k in 4:
				var t := TorusMesh.new()
				t.inner_radius = 0.95 - k * 0.14; t.outer_radius = t.inner_radius + 0.16; t.rings = 44; t.ring_segments = 8
				_mesh(t, Vector3(0, 0.08 + k * 0.10, -0.9), Growth.brass(), n)
			var orb := SphereMesh.new()
			orb.radius = 0.34; orb.height = 0.68
			_mesh(orb, Vector3(0, 0.62, -0.9), Materials.crystal(Color(1.0, 0.78, 0.25), 1.0).duplicate(), n)
			var ray := CylinderMesh.new()      # the light over the live one
			ray.top_radius = 0.9; ray.bottom_radius = 0.6; ray.height = 7.0
			var air := CourseView.glow(Color(1.0, 0.72, 0.22), 1.2)
			air.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			air.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			air.disable_fog = true
			air.albedo_color.a = 0.10
			_mesh(ray, Vector3(0, 3.6, -0.9), air, n).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		3:
			var heart := SphereMesh.new()
			heart.radius = 0.42; heart.height = 0.84
			_mesh(heart, Vector3.ZERO, Materials.crystal(Color(0.62, 1.0, 0.30), 1.6).duplicate(), n)
			var petal := SphereMesh.new()
			petal.radius = 0.42; petal.height = 0.24
			for k in 6:
				var hinge := Node3D.new()
				n.add_child(hinge)
				hinge.rotation.z = k * TAU / 6.0
				_mesh(petal, Vector3(0, 0.45, 0.16), Growth.life(Color(0.95, 0.34, 0.56), 0.03, 0.6), hinge).scale = Vector3(0.75, 1.0, 1.5)
			var line := CylinderMesh.new()
			line.top_radius = 0.07; line.bottom_radius = 0.07; line.height = 1.0; line.radial_segments = 8
			var l := _mesh(line, Vector3.ZERO, CourseView.glow(Color(0.62, 1.0, 0.30), 1.6))
			n.set_meta("line", l)
		_:
			_mesh(CourseView._star_mesh(0.5, Color(1.0, 0.86, 0.45)), Vector3.ZERO, null, n)
	return n

func _update_gear(dt: float, hero: Node3D) -> void:
	var b := w.boss
	var held: int = b.held if b.kind == 4 and b.state != "dead" else 0
	var count: int = 0 if b.state == "dead" else b.gear.size()
	while _gear.size() < count + held: _gear.append(_make_gear(b.kind))
	for i in _gear.size():
		var n := _gear[i]
		n.visible = i < count + held
		if n.has_meta("line"): (n.get_meta("line") as Node3D).visible = false
		if not n.visible: continue
		if i >= count:      # his to throw
			var a := _clock * 3.4 + (i - count) * TAU / held
			n.position = hero.global_position + Vector3(cos(a) * 1.0, 0.75 + sin(a * 2.0) * 0.12, sin(a) * 1.0)
			n.scale = Vector3.ONE * 0.62
			n.rotate_y(dt * 4.0)
			continue
		var g: Dictionary = b.gear[i]
		n.position = path.to3(g.pos)
		match int(b.kind):
			1:
				n.rotation = Vector3(0, path.yaw(g.pos.x), 0)
				if g.fly: n.rotate_object_local(Vector3.BACK, -g.dir * PI * 0.5)
				(n.get_child(1) as Node3D).visible = not g.fly
				n.scale = Vector3.ONE * (smoothstep(0.0, 0.12, g.t) if g.t < 0.12 else 1.0 - 0.6 * smoothstep(8.0, 9.0, g.t) * float(not g.fly))
			2:
				n.rotation.y = path.yaw(g.pos.x)
				((n.get_child(4) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("glow", 5.0 + 2.0 * sin(_clock * 22.0) if g.on else 0.25)
				(n.get_child(5) as Node3D).visible = g.on
				(n.get_child(4) as Node3D).scale = Vector3.ONE * (1.25 if g.on else 0.85)
			3:
				var out := 1.0 if b.ripe and not g.cut else 0.0
				n.rotation.y = path.yaw(g.pos.x)
				var was: float = n.get_meta("out", 0.0)
				was = lerpf(was, out, 1.0 - exp(-9.0 * dt))
				n.set_meta("out", was)
				for k in range(1, 7): (n.get_child(k) as Node3D).scale = Vector3.ONE * lerpf(0.55, 1.15, was)
				n.scale = Vector3.ONE * (0.35 if g.cut else 0.85 + 0.25 * was + 0.05 * was * sin(_clock * 9.0))
				((n.get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("glow", 0.1 if g.cut else 0.5 + 4.0 * was)
				var line: Node3D = n.get_meta("line")
				line.visible = not g.cut
				var from := n.position
				var to := path.to3(b.pos)
				var long := from.distance_to(to)
				if long > 0.1:
					line.position = (from + to) * 0.5
					line.basis = Basis(Quaternion(Vector3.UP, (to - from) / long)) * Basis.from_scale(Vector3(1.0 + 0.4 * sin(_clock * 6.0 + i), long, 1.0 + 0.4 * sin(_clock * 6.0 + i)))
			4:
				n.rotate_y(dt * (9.0 if g.state == "fly" else 2.6))
				n.scale = Vector3.ONE * (1.0 if g.state != "lie" or g.t < 3.0 or fmod(_clock * 8.0, 1.0) > 0.4 else 0.6)

## Thorns that come up through the floor: a glow and a trembling first, then the thing itself.
func _update_roots() -> void:
	while _roots.size() < w.roots.size():
		var n := Node3D.new()
		add_child(n)
		_mesh(_briar(_roots.size(), 2.4), Vector3.ZERO, Materials.stone("rock_boulder_dry", 0.8, Color(0.46, 0.34, 0.24), false, true), n)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.55; ring.outer_radius = 0.72; ring.rings = 40; ring.ring_segments = 6
		_mesh(ring, Vector3.ZERO, CourseView.glow(Color(0.75, 1.0, 0.25), 3.0), n)
		_roots.append(n)
	for i in _roots.size():
		var n := _roots[i]
		n.visible = i < w.roots.size()
		if not n.visible: continue
		var q: Dictionary = w.roots[i]
		var up := smoothstep(0.0, 0.10, q.t) * (1.0 - smoothstep(0.75, 1.0, q.t))
		n.position = path.to3(Vector2(q.x, q.y))
		(n.get_child(0) as Node3D).position = Vector3(sin(_clock * 70.0) * 0.04 * float(q.t < 0.0), -2.7 + 2.7 * up + 0.25 * float(q.t < 0.0), 0)
		(n.get_child(1) as Node3D).scale = Vector3.ONE * (0.75 + 0.35 * sin(_clock * 18.0)) * (1.0 if q.t < 0.0 else maxf(1.0 - q.t * 3.0, 0.001))

func update(dt: float, hero: Node3D) -> void:
	_clock += dt
	for i in _crumbles.size():
		var t: float = w.crumbles[i].t
		var fall := maxf(t - 0.7, 0.0)
		for q: Node3D in _crumbles[i].get_children():
			var home: Vector3 = q.get_meta("home")
			var spin: Vector3 = q.get_meta("spin")
			var shake := sin(_clock * 60.0 + home.x * 9.0) * 0.03 if t > 0.0 and fall == 0.0 else 0.0
			q.position = home + Vector3(shake + spin.x * fall * 0.8, -fall * fall * 16.0, spin.z * fall)
			q.rotation = spin * fall * 3.0
			q.visible = fall < 1.6
	for i in _pulses.size():
		var k: Dictionary = w.pulses[i]
		var at := fposmod(w.beat() - k.on, k.beats)
		var on := 1.0 if at < k.len else 0.0
		var m: ShaderMaterial = _pulses[i].material_override
		if k.has("side"):
			m.set_shader_parameter("on", 1.0 if w.phase == k.side else 0.0)
			continue
		m.set_shader_parameter("on", on * (1.0 if k.len - at > 0.5 or fmod(_clock * 9.0, 1.0) > 0.4 else 0.45))
		m.set_shader_parameter("soon", smoothstep(k.beats - 1.0, k.beats, at))
		_pulses[i].scale = Vector3.ONE * (1.0 + 0.05 * exp(-fposmod(w.beat(), 1.0) * 6.0) * on)
	for i in _hazards.size():
		_hazards[i].position = path.to3(w.hazards[i].pos)
		if w.hazards[i].has("drop"):
			var h: Dictionary = w.hazards[i]
			var at := fposmod(w.time - h.lag, h.secs)
			_hazards[i].visible = at < h.drop
			_hazards[i].get_child(0).rotation += Vector3(2.1, 3.0, 1.2) * dt
			var near := maxf(1.0 - at / h.drop if at < h.drop else 0.0, 0.0)
			var warn: float = 1.0 if at < h.drop else smoothstep(h.secs - 0.7, h.secs, at)
			var ring := _marks[i] as MeshInstance3D
			ring.visible = warn > 0.01
			ring.scale = Vector3.ONE * (0.7 + near * 0.9 + (1.0 - warn) * 1.5)
			continue
		_hazards[i].rotation += Vector3(0.7, 1.1, 0.4) * dt
	while _waves.size() < w.waves.size():
		var t := TorusMesh.new()
		t.inner_radius = 0.55; t.outer_radius = 0.85
		_waves.append(_mesh(t, Vector3.ZERO, CourseView.glow(Color(1.0, 0.35, 0.25), 3.5)))
	for i in _waves.size():
		_waves[i].visible = i < w.waves.size()
		if _waves[i].visible:
			var v: Dictionary = w.waves[i]
			_waves[i].position = path.to3(v.pos - Vector2(0, 0.35))
			_waves[i].basis = Basis(Vector3.UP, path.yaw(v.pos.x)) * Basis(Vector3.RIGHT, PI / 2.0)
			_waves[i].scale = Vector3.ONE * clampf(2.6 - v.t, 0.2, 1.15)
	for g in _gates:
		var shut: bool = (g.get_meta("chain") as Terrain.Chain).solid
		var home: Vector3 = g.get_meta("home")
		g.position.y = lerpf(g.position.y, home.y if shut else home.y - 14.6, 1.0 - exp(-9.0 * dt))
		g.visible = shut or g.position.y > home.y - 14.0
	_update_veils(dt)
	for c in _crowns: c.rotation.z += dt * 0.5
	if _wall:
		_wall.position = path.to3(Vector2(w.chase.x, 0))
		_wall.rotation.y = path.yaw(w.chase.x)
		_wall.visible = w.watch > w.chase.from and w.watch - w.chase.x < 60.0
	if not w.boss.is_empty() and w.boss.kind == 3: _update_roots()
	if not w.boss.is_empty() and w.boss.kind > 0: _update_gear(dt, hero)
	if _boss:
		_update_boss(dt)

func _update_boss(dt: float) -> void:
	var b := w.boss
	_boss.position = path.to3(b.pos)
	_boss.rotation.y = path.yaw(b.pos.x)
	var want := 0.0
	match b.state:
		"open": want = 1.0
		"hit": want = 0.5
		"warn": want = 0.18 + 0.10 * sin(_clock * 45.0)
	_open = lerpf(_open, want, 1.0 - exp(-10.0 * dt))
	if b.state == "warn":
		_boss.position += Vector3(sin(_clock * 71.0), cos(_clock * 63.0), 0) * 0.07
	for i in _plates.size():
		var h := _plates[i]
		var d := h.basis.y
		var out: float = _open * (0.75 if d.y > 0.0 else 0.15) * w.boss.r * 0.55
		h.position = Vector3(d.x, d.y * 0.2, d.z) * out * 1.6
		if b.state == "dead":
			h.position = d * (b.t + 0.0) * 1.0
	for h in _plates:
		var cog := h.get_child(0) as Node3D
		if cog.has_meta("cog"): cog.rotate_object_local(Vector3.BACK, dt * 1.6 * cog.get_meta("cog"))
	for i in _rings.size():
		var speed: float = (0.7 + 0.35 * i) * (1.0 + (b.most - b.hp) * 0.6) * (0.2 if b.state == "open" else 1.0)
		_rings[i].rotate_object_local([Vector3.RIGHT, Vector3.BACK, Vector3(1, 0, 1).normalized()][i], speed * dt)
	_core_mat.set_shader_parameter("glow", (4.5 if b.state in ["open", "warn"] else 2.0) * (1.0 + 0.3 * sin(_clock * (6.0 if b.state == "open" else 3.0))))
	_core.scale = Vector3.ONE * (1.0 + 0.10 * _open + (0.3 * sin(_clock * 50.0) if b.state == "hit" else 0.0) * 0.3)
	if _maw:
		_maw.set_shader_parameter("open", _open)
		_maw.set_shader_parameter("pull", smoothstep(0.0, 0.6, b.t) if b.state == "inhale" else 0.0)
		_maw.set_shader_parameter("gone", clampf(b.t / 14.0, 0.0, 1.0) if b.state == "dead" else (smoothstep(0.25, 0.45, b.t) - smoothstep(0.45, 0.7, b.t) if b.state == "hit" else 0.0))
		for i in _plates.size():      # what is left of the worlds it ate, going round and round
			var a := _clock * (0.9 + 0.12 * (i % 5)) * (2.4 if b.state == "inhale" else 1.0) + i * 2.4
			var far: float = b.r * (1.5 + 0.13 * (i % 6)) * (1.0 + 0.25 * _open)
			_plates[i].position = Vector3(cos(a) * far, sin(a) * far * 0.30 + cos(a) * far * 0.2, sin(a) * far * 0.8)
			_plates[i].rotate_y(dt * 1.7)
	if b.state == "dead":
		b.t += dt * 9.0
		_core.scale = Vector3.ONE * maxf(1.0 - b.t * 0.05, 0.001)
		_boss.visible = b.t < 22.0
