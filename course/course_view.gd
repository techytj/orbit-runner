class_name CourseView
extends Node3D
## Draws a level: track, springs, drones, rings, dust.

var _signs: Array = []      # [label, where it belongs, half its height, how far it has stepped down]
var w: WorldSim
var path: CoursePath
var scenery: Scenery
var extras: Extras
var marvels: Marvels
var works: Works
var gifts: Gifts
var folk := 0                   # which world's Moonlings live here
var _moonlings: Array[Moonling] = []
var hero: Hero
var friend: Hero
var _dust: Array[MeshInstance3D] = []
var _targets: Array[Node3D] = []
var _anchors: Array[Node3D] = []
var _flags: Array[MeshInstance3D] = []
var _blocks: Array[MeshInstance3D] = []
var _creatures: Array[CreatureView] = []
var _movers: Array[MeshInstance3D] = []
var _medals: Array[Node3D] = []
var _warps: Array[Node3D] = []
var _shots: Array[MeshInstance3D] = []
var _star: Node3D
var _shot_mesh: SphereMesh

static var built := 0.0      # how far the level being made has got, for the curtain

## Drawn as if two metres nearer, so the front edge of a cliff never cuts it off.
static func ahead(m: StandardMaterial3D) -> StandardMaterial3D:
	m.use_z_clip_scale = true
	m.z_clip_scale = 0.88
	return m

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
	var some := 0
	for c in [] if w.bare else w.terrain.chains:
		some += 1
		built = 0.05 + 0.25 * some / w.terrain.chains.size()
		if c.block < 0 and not c.kind in ["mover", "rail", "crumble", "pulse", "gate", "veil", "gear", "iron", "door", "span", "near", "bar", "burrow", "crack"]:
			if c.base < INF:
				_mesh(Land.build(c, path), Vector3.ZERO).material_override = Materials.ground()
				for l in c.loops: _chain(_hoop(c, l))
			elif c.kind == "planet":
				_planet(c)
			else:
				_chain(c)
	built = 0.30
	_platforming()
	built = 0.42
	extras = Extras.new()
	add_child(extras)
	extras.setup(w, path)
	marvels = Marvels.new()
	add_child(marvels)
	marvels.setup(w, path)
	works = Works.new()
	add_child(works)
	works.setup(w, path)
	gifts = Gifts.new()
	add_child(gifts)
	gifts.setup(w, path)
	var tint: Color = Moonling.TINTS[clampi(folk, 0, 4)]
	if not w.captive.is_empty() and not w.captive.free: _folk(tint, true, 0)
	for i in w.guests: _folk(tint, false, i)
	built = 0.5
	scenery = Scenery.new()
	add_child(scenery)
	if not w.bare: scenery.setup(w, path)
	built = 0.95
	var dust_mesh := _star_mesh(0.27, Color(1.0, 0.74, 0.30))
	for d in w.dust:
		_dust.append(_mesh(dust_mesh, path.to3(d.pos)))
	for t in w.targets:
		var n := _mesh(_ball(0.5), path.to3(t.pos))
		n.material_override = Materials.crystal(Color(1.0, 0.16, 0.20), 2.0)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.72; ring.outer_radius = 0.84
		ring.material = Materials.stone("metal_plate_02", 0.9, Color(1.9, 1.75, 1.5))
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
	var post := bevel(Vector3(0.55, 1.5, 0.55), 0.07)
	var gem := gem_mesh()
	for c in w.checkpoints:      # a carved post with a crystal hovering over it
		var base := _mesh(post, path.to3(c.pos + Vector2(0, 0.55), -1.9))
		base.rotation.y = path.yaw(c.pos.x)
		base.material_override = Materials.stone("rock_tile_floor", 0.8)
		_flags.append(_mesh(gem, path.to3(c.pos + Vector2(0, 1.95), -1.9)))
	for s in w.signs:
		var l := Label3D.new()
		l.text = Pads.say(s.text)
		l.set_meta("text", s.text)
		l.font = Hud.font(600)
		l.font_size = 96
		l.pixel_size = 0.0062
		l.outline_size = 30
		l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		l.outline_modulate = Color(0.01, 0.02, 0.07, 0.92)
		l.modulate = Color(1.35, 1.45, 1.6)
		add_child(l)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD      # long ones take two lines, so they fit on the screen
		l.width = 1650.0
		l.line_spacing = -8.0
		l.position = path.to3(s.pos + Vector2(3, 0), -3.2)
		l.rotation.y = path.yaw(s.pos.x + 3.0)
		_signs.append([l, l.position, 0.6 if s.text.length() < 36 else 1.1, 0.0])
	if w.goal_x < INF:
		var gate := TorusMesh.new()
		gate.inner_radius = 2.65; gate.outer_radius = 3.35
		gate.rings = 40; gate.ring_segments = 4
		gate.material = Materials.stone("rock_tile_floor", 0.6)
		var inlay := TorusMesh.new()
		inlay.inner_radius = 2.60; inlay.outer_radius = 2.70
		inlay.rings = 96
		inlay.material = glow(Color(1.0, 0.80, 0.40), 3.0)
		var y := w.terrain.floor_below(Vector2(w.goal_x, 200), 500)
		w.goal_y = y
		_star = _mesh(_star_mesh(0.8, Color(1.0, 0.85, 0.45)), Vector3.ZERO)
		var g := _mesh(gate, path.to3(Vector2(w.goal_x, y + 1.6)))
		g.basis = Basis(Vector3.UP, path.yaw(w.goal_x)) * Basis(Vector3.BACK, PI / 2.0)
		var g2 := _mesh(inlay, g.position)
		g2.basis = g.basis

## A box with rounded edges, which catch the light.
static func bevel(size: Vector3, b: float) -> ArrayMesh:
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 2.0
	box.subdivide_width = 7; box.subdivide_height = 7; box.subdivide_depth = 7
	var arr := box.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var h := size * 0.5
	var core := h - Vector3.ONE * b
	for i in v.size():
		var p := Vector3.ZERO
		for k in 3:      # bunch the cuts up near the edges
			var c := v[i][k]
			p[k] = signf(c) * (h[k] - b * (1.0 - absf(c)) * 2.6 if absf(c) > 0.6 else core[k] * absf(c) * 1.2)
		var q := p.clamp(-core, core)
		var d := (p - q)
		if d.length() > 0.0001:
			n[i] = d.normalized()
			v[i] = q + n[i] * b
		else:
			v[i] = p
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

var _roving: Array[Dictionary] = []      # planets that travel: {chain, node, mat, home, r}

func _planet(c: Terrain.Chain) -> void:
	var mid := Vector2.ZERO
	for i in c.seg_count(): mid += c.pts[i]
	mid /= c.seg_count()
	var r := c.pts[0].distance_to(mid)
	var centre := path.to3(mid)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var g := []
	var basis3 := Basis(Vector3.UP, path.yaw(mid.x))
	var tufts := []
	var rng := RandomNumberGenerator.new()
	rng.seed = int(mid.x * 10.0)
	for i in 49:      # rings from the far pole to the near one; the middle ring is the exact running line
		var a := PI * i / 48.0
		var ring := PackedVector3Array()
		for j in 97:
			var t := TAU * (j % 96) / 96.0
			var d := Vector3(cos(t) * sin(a), sin(t) * sin(a), -cos(a))
			ring.append(centre + basis3 * d * _globe_r(d, r))
		g.append(ring)
	Land._grid(st, g, true)
	st.generate_normals()
	var body := _mesh(st.commit(), Vector3.ZERO)
	body.material_override = Materials.globe(centre, r)
	for o in w.orbiters:
		if w.terrain.chains[w.planets[o.planet].chain] == c: _roving.append({planet = w.planets[o.planet], node = body, home = centre, r = r})
	for i in int(r * r * 110.0):
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if Land.noise(d.x * 2.2 + mid.x, d.y * 2.2, d.z * 2.2) < -0.12:
			continue
		var s := rng.randf_range(0.5, 1.1)
		var up := basis3 * d
		var side := up.cross(Vector3(0.3, 0.2, 0.9)).normalized()
		tufts.append(Transform3D(Basis(side, up, side.cross(up)).rotated(up, rng.randf() * TAU).scaled_local(Vector3.ONE * s), centre + up * (_globe_r(d, r) - 0.02)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Scenery.tuft()
	mm.instance_count = tufts.size()
	for i in tufts.size():
		mm.set_instance_transform(i, tufts[i])
		mm.set_instance_custom_data(i, Color(rng.randf(), 0, 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = Materials.grass()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(n)

static func _globe_r(d: Vector3, r: float) -> float:
	var off := smoothstep(1.3, 3.0, absf(d.z) * r)
	var most := minf(r * 0.35, 1.7)      # a big moon must not swell up in front of him
	var bump := Land.noise(d.x * 1.6 + r, d.y * 1.6, d.z * 1.6) * most
	return r + off * (minf(bump, 0.0) - most * 0.25 if d.z > 0.0 and r > 8.0 else bump)

static func gem_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in 6:
		var a := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0)) * 0.30
		var b := Vector3(cos(TAU * (i + 1) / 6.0), 0, sin(TAU * (i + 1) / 6.0)) * 0.30
		for v: Vector3 in [a, Vector3(0, 0.62, 0), b, a, b, Vector3(0, -0.42, 0)]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

static func _star_mesh(r: float, col: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a := Vector3(sin(TAU * i / 8.0), cos(TAU * i / 8.0), 0) * (r if i % 2 == 0 else r * 0.36)
		var b := Vector3(sin(TAU * (i + 1) / 8.0), cos(TAU * (i + 1) / 8.0), 0) * (r if i % 2 == 1 else r * 0.36)
		for s: float in [1.0, -1.0]:
			var tip := Vector3(0, 0, r * 0.26 * s)
			for v: Vector3 in ([tip, a, b] if s > 0.0 else [tip, b, a]):
				st.add_vertex(v)
	st.generate_normals()
	st.set_material(ahead(glow(col, 1.4)))
	return st.commit()

func _platforming() -> void:
	for b in w.blocks:
		var box := bevel(Vector3.ONE * Course.TILE * 0.985, 0.07)
		var m := ShaderMaterial.new()
		m.shader = load("res://render/block.gdshader")
		m.set_shader_parameter("stone_d", Materials.tex("rock_boulder_dry", "diff"))
		m.set_shader_parameter("stone_a", Materials.tex("rock_boulder_dry", "arm"))
		m.set_shader_parameter("metal_d", Materials.tex("metal_plate_02", "diff"))
		m.set_shader_parameter("metal_a", Materials.tex("metal_plate_02", "arm"))
		var n := _mesh(box, path.to3(b.rect.get_center()))
		n.rotation.y = path.yaw(b.rect.get_center().x)
		n.material_override = m
		_blocks.append(n)
	for v in w.movers:
		var n := _mesh(bevel(Vector3(v.half * 2.0, 0.35, 2.6), 0.08), Vector3.ZERO)
		n.material_override = Materials.stone("metal_plate_02", 0.45, Color(1.9, 1.75, 1.5), false, true)
		var strip := BoxMesh.new()
		strip.size = Vector3(v.half * 2.0 + 0.04, 0.09, 2.66)
		strip.material = glow(Color(0.35, 0.8, 1.0), 1.8)
		var k := MeshInstance3D.new()
		k.mesh = strip
		n.add_child(k)
		n.visible = not v.has("skin")      # drawn as something else in Works
		_movers.append(n)
	for v in w.medals:
		var n := Node3D.new()
		add_child(n)
		n.position = path.to3(v.pos)
		var a := MeshInstance3D.new()
		n.add_child(a)
		if (w.seen >> _medals.size()) & 1:      # caught on an earlier visit: only its ghost is left
			var ghost := StandardMaterial3D.new()
			ahead(ghost)
			ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ghost.albedo_color = Color(0.42, 0.58, 0.72, 0.30)
			a.mesh = _star_mesh(0.62, Color(0.45, 1.0, 0.92))
			a.material_override = ghost
			a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_medals.append(n)
			continue
		a.mesh = _star_mesh(0.62, Color(0.45, 1.0, 0.92))
		var ring := TorusMesh.new()
		ring.inner_radius = 0.72; ring.outer_radius = 0.84
		var gold: Material = CreatureView.mat("gold", Color(1.0, 0.72, 0.28), 0.25, 0.5, 0.8).duplicate()
		if gold is StandardMaterial3D: ahead(gold)
		ring.material = gold
		var r := MeshInstance3D.new()
		r.mesh = ring
		r.rotation.x = PI / 2.0
		n.add_child(r)
		_medals.append(n)
	for v in w.warps:
		if v.has("home"): continue      # Gifts draws that one
		for at: Vector2 in [v.pos - Vector2(0, 0.40), v.to + Vector2(0, 0.05)]:
			var n := Node3D.new()
			add_child(n)
			n.position = path.to3(at)
			for k in 3:
				var ring := TorusMesh.new()
				ring.outer_radius = 1.05 - k * 0.27; ring.inner_radius = ring.outer_radius - 0.10
				ring.material = glow(Color(0.62, 0.38, 1.0).lerp(Color(0.4, 0.8, 1.0), k / 2.0), 1.8)
				var r := MeshInstance3D.new()
				r.mesh = ring
				r.position.y = k * 0.03
				n.add_child(r)
			_warps.append(n)
	_shot_mesh = _ball(0.2)
	_shot_mesh.material = glow(Color(1.0, 0.45, 0.10), 4.0)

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

## The part of a road that goes round, as a stone track of its own.
func _hoop(c: Terrain.Chain, l: Dictionary) -> Terrain.Chain:
	var h := Terrain.Chain.new()
	for i in c.pts.size():
		if c.cum[i] < l.u0 - 0.01 or c.cum[i] > l.u1 + 0.01: continue
		h.pts.append(c.pts[i]); h.z.append(c.z[i]); h.half.append(1.5)
	h.finish()
	return h

## Is there room for him under this block?
func _hung(c: Terrain.Chain) -> bool:
	for k: float in [0.15, 0.5, 0.85]:
		var q := Vector2(lerpf(c.pts[0].x, c.pts[1].x, k), c.pts[2].y - 0.3)
		var held := false
		for o in w.terrain.chains:
			if o == c or o.one_way or o.kind in ["bar", "burrow", "mover", "crack"]: continue
			if o.closed: held = Geometry2D.is_point_in_polygon(q, o.pts)
			elif o.base < INF and q.x >= o.pts[0].x and q.x <= o.pts[-1].x:
				for i in o.seg_count():
					if o.pts[i].x <= q.x and o.pts[i + 1].x >= q.x and lerpf(o.pts[i].y, o.pts[i + 1].y, (q.x - o.pts[i].x) / maxf(o.pts[i + 1].x - o.pts[i].x, 0.01)) >= q.y: held = true; break
			if held: break
		if not held: return true
	return false

## Words in the world stay clear of the numbers along the top of the screen.
## The buttons were changed: the signs name the new ones.
func reword() -> void:
	for s: Array in _signs: s[0].text = Pads.say(s[0].get_meta("text"))

func clear_signs(cam: Camera3D, at: Vector3, dt: float) -> void:
	var tall := cam.get_viewport().get_visible_rect().size.y
	for s in _signs:
		var home: Vector3 = s[1]
		if absf(home.x - at.x) + absf(home.z - at.z) > 60.0 or cam.is_position_behind(home): continue
		var top := cam.unproject_position(home + Vector3(0, s[2], 0)).y
		var metre := maxf(cam.unproject_position(home).y - cam.unproject_position(home + Vector3.UP).y, 1.0)
		s[3] = lerpf(s[3], clampf((tall * 0.165 - top) / metre, 0.0, 3.2), 1.0 - exp(-6.0 * dt))
		(s[0] as Label3D).position = home - Vector3(0, s[3], 0)

func _chain(c: Terrain.Chain) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := c.seg_count()
	var thick := 0.35 if c.one_way else 0.6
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
			var under := q - ends[k] * thick
			if c.base < INF:
				under = Vector2(q.x, c.base)
			for sgn in [1.0, -1.0]:
				P.append(path.to3(q, c.z[i + k] + sgn * c.half[i + k]))
				L.append(path.to3(under, c.z[i + k] + sgn * c.half[i + k]))
		var u0 := c.cum[i]; var u1 := c.cum[i + 1]
		var h0 := c.half[i]; var h1 := c.half[i + 1]
		_quad(st, [P[0], P[1], P[3], P[2]], [N[0], N[0], N[1], N[1]], [Vector2(u0, h0), Vector2(u0, -h0), Vector2(u1, -h1), Vector2(u1, h1)], Color(h0 / 4.0, 1, 0))
		if c.closed or (c.base < INF and absf(n.y) < 0.2):
			continue
		var s0 := path.side(c.pts[i].x); var s1 := path.side(c.pts[i + 1].x)
		var dark := Color(h0 / 4.0, 0, 0)
		var d0 := thick if c.base == INF else c.pts[i].y - c.base
		var d1 := thick if c.base == INF else c.pts[i + 1].y - c.base
		_quad(st, [P[0], P[2], L[2], L[0]], [s0, s1, s1, s0], [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, d1), Vector2(u0, d0)], dark)
		_quad(st, [P[1], P[3], L[3], L[1]], [-s0, -s1, -s1, -s0], [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, thick), Vector2(u0, thick)], dark)
		_quad(st, [L[0], L[1], L[3], L[2]], [-N[0], -N[0], -N[1], -N[1]], [Vector2(u0, h0), Vector2(u0, -h0), Vector2(u1, -h1), Vector2(u1, h1)], dark)
		if i == 0:      # and its two ends
			var out := path.dir3(-t, c.pts[i].x)
			_quad(st, [P[1], P[0], L[0], L[1]], [out, out, out, out], [Vector2(-h0, 0), Vector2(h0, 0), Vector2(h0, d0), Vector2(-h0, d0)], dark)
		if i == count - 1:
			var out := path.dir3(t, c.pts[i + 1].x)
			_quad(st, [P[2], P[3], L[3], L[2]], [out, out, out, out], [Vector2(h1, 0), Vector2(-h1, 0), Vector2(-h1, d1), Vector2(h1, d1)], dark)
	if c.closed:
		var poly := c.pts.slice(0, count)
		var tris := Geometry2D.triangulate_polygon(poly)
		for sgn: float in [1.0, -1.0]:
			for k in range(0, tris.size(), 3):
				var q := [poly[tris[k]], poly[tris[k + 1]], poly[tris[k + 2]]]
				if ((q[1] - q[0]).cross(q[2] - q[0]) > 0.0) == (sgn > 0.0):
					q.reverse()
				for v: Vector2 in q:
					st.set_normal(path.side(v.x) * sgn); st.set_uv(v); st.set_color(Color.BLACK)
					st.add_vertex(path.to3(v, sgn * c.half[0]))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	if c.kind in ["block", "slab"] and Scenery.indoors(w, (c.pts[0] + c.pts[2]) * 0.5):      # cut stone, inside a house
		var size := Vector2(c.pts[1].x - c.pts[0].x, c.pts[1].y - c.pts[2].y)
		m.mesh = bevel(Vector3(size.x, size.y, 9.0), 0.10)
		var mid := (c.pts[0] + c.pts[2]) * 0.5
		m.position = path.to3(mid, -2.4)
		m.rotation.y = path.yaw(mid.x)
		m.material_override = Materials.stone("rock_tile_floor", 0.42, Color(0.82, 0.82, 0.94), false, true)
	elif c.kind in ["block", "slab"]:      # weathered rock
		var size := Vector2(c.pts[1].x - c.pts[0].x, c.pts[1].y - c.pts[2].y)
		m.mesh = Land.block(size, 3.6, c.pts[0].x, _hung(c))
		var mid := Vector2((c.pts[0].x + c.pts[1].x) * 0.5, c.pts[0].y)
		m.position = path.to3(mid)
		m.rotation.y = path.yaw(mid.x)
		m.material_override = Materials.ground()
	elif c.kind == "starry": m.material_override = Gifts.starstone()
	elif c.kind == "iron":
		m.material_override = Materials.stone("metal_plate_02", 0.45, Color(0.80, 0.66, 1.05), true, true)
	else:
		m.material_override = Materials.stone("rock_tile_floor", 0.5, Color(0.80, 0.86, 1.0), true)
	add_child(m)

func _process(dt: float) -> void:
	for i in _dust.size():
		_dust[i].visible = not w.dust[i].taken
		_dust[i].rotation.y = w.time * 2.6 + w.dust[i].pos.x * 0.25
	for i in _targets.size():
		var n := _targets[i]
		var on: bool = w.targets[i].alive
		n.scale = n.scale.lerp(Vector3.ONE if on else Vector3.ONE * 0.001, 1.0 - exp(-14.0 * dt)) if on else Vector3.ONE * 0.001
		n.rotation += Vector3(0.7, 1.3, 0) * dt
	for n in _anchors:
		n.rotate_object_local(Vector3.BACK, dt * 0.8)
	for i in _blocks.size():
		var b: Dictionary = w.blocks[i]
		var n := _blocks[i]
		n.visible = b.kind != "gone"
		n.position = path.to3(b.rect.get_center() + Vector2(0, sin(b.bump * PI) * 0.35))
		n.scale = Vector3.ONE * (1.0 + sin(b.bump * PI) * 0.12)
		var look := 1 if b.kind == "brick" else (0 if b.done > 0 else 2)
		if n.get_meta("look", -1) != look:
			n.set_meta("look", look)
			var m: ShaderMaterial = n.material_override
			m.set_shader_parameter("kind", look)
	for q in _roving:
		var now := path.to3(q.planet.pos)
		q.node.position = now - q.home
		(q.node.material_override as ShaderMaterial).set_shader_parameter("globe", Vector4(now.x, now.y, now.z, q.r))
	for i in _movers.size():
		var c := w.terrain.chains[w.movers[i].chain]
		var mid := (c.pts[0] + c.pts[1]) * 0.5
		_movers[i].position = path.to3(mid - Vector2(0, 0.175))
		_movers[i].rotation.y = path.yaw(mid.x)
	for i in _medals.size():
		_medals[i].visible = not w.medals[i].taken
		_medals[i].rotation.y += dt * 2.2
	for n in _warps:
		n.rotation.y += dt * 1.5
		n.scale = Vector3.ONE * (1.0 + sin(w.time * 3.0) * 0.05)
	while _shots.size() < w.shots.size():
		_shots.append(_mesh(_shot_mesh, Vector3.ZERO))
	for i in _shots.size():
		_shots[i].visible = i < w.shots.size()
		if i < w.shots.size():
			_shots[i].position = path.to3(w.shots[i].pos)
	if _star:
		_star.position = path.to3(Vector2(w.goal_x, w.goal_bar))
		_star.rotation.y = path.yaw(w.goal_x) + sin(w.time * 2.0) * 0.6
	for i in _flags.size():
		var lit: bool = w.checkpoints[i].lit
		_flags[i].material_override = Materials.crystal(Color(0.25, 1.0, 0.65), 3.2) if lit else Materials.crystal(Color(0.45, 0.62, 0.85), 0.5)
		_flags[i].rotation.y = w.time * (2.6 if lit else 0.6)

## Drawn right after the hero, so a ride stays glued under him.
func _folk(tint: Color, caged: bool, n: int) -> void:
	var m := Moonling.new()
	add_child(m)
	m.setup(tint, caged, n)
	_moonlings.append(m)

## Whether one of this square's Moonlings is close enough to say hello to.
func met(at: Vector3) -> bool:
	return w.guests > 0 and _moonlings.any(func(m: Moonling) -> bool: return absf(m.global_position.x - at.x) < 2.2 and absf(m.global_position.y - at.y) < 5.5)      # one lives on top of the boxes

func _update_folk(dt: float) -> void:
	for i in _moonlings.size():
		if w.guests == 0:
			_moonlings[i].caged(w.captive, path.to3(w.captive.pos), hero.global_position, dt)
			continue
		var x: float = [22.0, 38.0, 61.0, 82.0, 98.0, 110.0, 126.0, 142.0][i]
		var y := w.terrain.floor_below(Vector2(x, 9.0), 30.0)
		_moonlings[i].home(path.to3(Vector2(x, y), 1.5), (path.to3(Vector2(x + 1.0, y)) - path.to3(Vector2(x, y))).normalized(), hero.global_position, dt)

func creatures(dt: float) -> void:
	_update_folk(dt)
	extras.update(dt, hero)
	marvels.update(dt)
	while _creatures.size() < w.creatures.size():
		var v: CreatureView = CreatureView.new()
		if w.creatures[_creatures.size()].kind == "ride":
			var r := RideView.new()
			r.first = hero
			r.hero = hero
			r.sim = hero.p if hero else null
			v.free()
			v = r
		add_child(v)
		_creatures.append(v)
	for i in _creatures.size():
		_creatures[i].visible = i < w.creatures.size()
		if i < w.creatures.size():
			_creatures[i].c = w.creatures[i]
			if _creatures[i] is RideView: _creatures[i].friend = friend
			_creatures[i].update(path, dt)
