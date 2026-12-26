class_name Scenery
extends Node3D
## Everything beyond the running lane: grass, rocks, plants, ruins, islands, mountains, clouds.

var path: CoursePath
var w: WorldSim
var _rng := RandomNumberGenerator.new()
var _grass: ShaderMaterial
var _dust: GPUParticles3D
var falls: Array[Vector3] = []      # where the waterfalls are, for the ear
var _drift: Array = []      # [node, home, phase]

func setup(world: WorldSim, p: CoursePath) -> void:
	w = world
	path = p
	_rng.seed = 20261224
	biome = Themes.now.get("grow", Themes.now.get("biome", "moon"))
	_grass = Materials.grass()
	var some := 0
	for c in w.terrain.chains:
		some += 1
		CourseView.built = 0.5 + 0.3 * some / w.terrain.chains.size()
		if c.base < INF:
			_dress(c)
	for k in w.crags:
		_put(Land.island(k.pos.x, k.r, k.tall), path.to3(k.pos, k.z), 0.0, 1.0).material_override = Materials.ground()
	_far()

func follow(at: Vector3, dt: float) -> void:
	if not _grass: return      # nothing grows here
	_grass.set_shader_parameter("hero", at)
	_dust.position = at + Vector3(0, 3, 0)
	for g: Array in _wheels:
		(g[0] as Node3D).rotate_object_local(Vector3.BACK, g[1] * dt)
	for d: Array in _drift:
		d[0].position.y = d[1] + sin(w.time * 0.25 + d[2]) * 0.8

func _put(m: Mesh, at: Vector3, yaw: float, size: float, tilt := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	n.rotation = Vector3(tilt.x, yaw, tilt.z)
	n.scale = Vector3.ONE * size
	add_child(n)
	if w and w.vista != INF: _clear(n)
	return n

## On a stage, nothing tall may stand between him and the sky.
func _clear(n: MeshInstance3D) -> void:
	var lane := w.terrain.floor_below(Vector2(w.vista, 200), 400.0)
	var out := n.position - path.to3(Vector2(w.vista, lane))
	var side := path.side(w.vista)
	var deep := -out.dot(side)
	var along := out.dot(Vector3.UP.cross(side).normalized())
	var box := n.transform * n.mesh.get_aabb()
	var wide := maxf(box.size.x, box.size.z) * 0.5
	if deep < -8.0 or deep > 260.0: return
	if deep < 9.0 and absf(along) < 10.0 + wide and box.size.y > 1.3: n.hide()      # nor in the camera's way
	if absf(along) - wide < maxf(deep, 1.0) * 1.25 + 6.0 and box.end.y - lane - 1.0 > maxf(deep, 4.0) * 0.17: n.hide()

static func tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for i in 15:
		var a := r.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.20)
		var f := Vector3(cos(a * 2.3), 0, sin(a * 2.3))
		var s := Vector3(-f.z, 0, f.x) * r.randf_range(0.0055, 0.0095)
		var h := r.randf_range(0.12, 0.33)
		var lean := f * r.randf_range(0.03, 0.12)
		var mid := o + Vector3(0, h * 0.55, 0) + lean * 0.35
		var top := o + Vector3(0, h, 0) + lean
		st.set_normal(f.lerp(Vector3.UP, 0.5).normalized())
		for v: Array in [[o - s, 0.0], [o + s, 0.0], [mid + s * 0.8, 0.55], [o - s, 0.0], [mid + s * 0.8, 0.55], [mid - s * 0.8, 0.55], [mid - s * 0.8, 0.55], [mid + s * 0.8, 0.55], [top, 1.0]]:
			st.set_uv(Vector2(0.5, v[1]))
			st.add_vertex(v[0])
	return st.commit()

func _many(m: Mesh, spots: Array, mat: Material = null, shadows := false, reach := 0.0) -> void:
	if spots.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	if mat:
		n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if reach > 0.0:
		n.visibility_range_end = reach
	add_child(n)

static func crystals(r: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var lean := Vector3(r.randf_range(-0.55, 0.55), 1.0, r.randf_range(-0.45, 0.45)).normalized()
		var foot := Vector3(lean.x * 0.7, -0.15, lean.z * 0.7)
		var h := r.randf_range(0.5, 1.7) * (1.0 - absf(lean.x) * 0.5)
		var rad := h * r.randf_range(0.10, 0.16)
		var a := lean.cross(Vector3.FORWARD).normalized()
		var b := lean.cross(a)
		for k in 6:
			var p0 := (a * cos(TAU * k / 6.0) + b * sin(TAU * k / 6.0)) * rad
			var p1 := (a * cos(TAU * (k + 1) / 6.0) + b * sin(TAU * (k + 1) / 6.0)) * rad
			var up := lean * h * 0.8
			for v: Vector3 in [foot + p0, foot + p1 * 1.1 + up, foot + p1, foot + p0, foot + p0 * 1.1 + up, foot + p1 * 1.1 + up, foot + p0 * 1.1 + up, foot + lean * h, foot + p1 * 1.1 + up]:
				st.set_smooth_group(-1)
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

var biome := "moon"
var _wheels: Array = []

## One of the level's own colours.
func _hue() -> Color:
	return Themes.now.crystals[_rng.randi() % Themes.now.crystals.size()]

func _on(line: PackedVector2Array, x: float, z: float, sink := 0.0) -> Vector3:
	return path.to3(Vector2(x, Land.height_at(line, x) + Land.swell(x, z) - sink), z)

## What grows, or was built, on the land of the later worlds.
func _grow(line: PackedVector2Array, x0: float, x1: float) -> void:
	var x := x0 + _rng.randf_range(1.0, 4.0)
	match biome:
		"dust":      # nothing grows: craters, big and small
			while x < x1 - 3.0:
				var z := _rng.randf_range(-10.0, -3.6)
				var n := _put(Voyage.lathe(PackedVector2Array([Vector2(1.5, -0.25), Vector2(1.12, 0.10), Vector2(0.95, 0.34), Vector2(0.80, 0.22), Vector2(0.55, 0.05), Vector2(0.0, 0.02)]), 36), _on(line, x, z, 0.06), _rng.randf() * TAU, _rng.randf_range(0.7, 2.6))
				n.material_override = Materials.ground(true)
				x += _rng.randf_range(4.0, 9.0)
		"ice":
			while x < x1 - 2.0:
				var z := _rng.randf_range(-12.0, -4.4)
				_put(Growth.spires(_rng.randi() % 5), _on(line, x, z, 0.3), _rng.randf() * TAU, _rng.randf_range(0.45, 0.8) * (1.7 if z < -8.0 else 1.0)).material_override = _ice()
				x += _rng.randf_range(4.0, 10.0)
		"reef":
			while x < x1 - 1.0:
				var near := _rng.randf() < 0.18
				var z := _rng.randf_range(1.9, 2.4) if near else _rng.randf_range(-10.0, -2.2)
				var s := _rng.randf_range(0.7, 1.5) * (0.42 if near else 1.6 if z < -6.0 else 1.0)
				if _rng.randf() < 0.30 and not near:
					_put(Growth.kelp(_rng.randi() % 4), _on(line, x, z), _rng.randf() * TAU, s).material_override = Growth.life(Themes.now.tip.lerp(Color(0.30, 0.80, 0.45), 0.6), 0.55, 0.12)
				else:
					_put(Growth.coral(_rng.randi() % 9), _on(line, x, z), _rng.randf() * TAU, s).material_override = Growth.life(_hue(), 0.05)
				x += _rng.randf_range(0.7, 2.1)
		"grove":      # a wood of mushrooms, and old trees with their hair down
			var ferns: Array[Mesh] = Materials.scans("fern_02") + Materials.scans("shrub_sorrel_01")
			while x < x1 - 1.0:
				var pick := _rng.randf()
				if pick < 0.42:
					var z := _rng.randf_range(-11.0, -2.6)
					_put(Growth.mushroom(_rng.randi() % 6), _on(line, x, z, 0.05), _rng.randf() * TAU, _rng.randf_range(0.35, 0.8) * (1.0 if z > -5.0 else 1.9)).material_override = Growth.cap_skin(_hue())
				elif pick < 0.52 and x1 - x0 > 8.0:
					var z := _rng.randf_range(-13.0, -6.5)
					_willow(_on(line, x, z, 0.2), _rng.randf_range(1.0, 1.7))
				else:
					var z := _rng.randf_range(1.8, 2.5) if _rng.randf() < 0.2 else _rng.randf_range(-7.0, -2.0)
					var n := _put(ferns[_rng.randi() % ferns.size()], _on(line, x, z, 0.04), _rng.randf() * TAU, _rng.randf_range(0.9, 2.0) * (0.55 if z > 0.0 else 1.0))
					n.lod_bias = 0.6
				x += _rng.randf_range(0.9, 2.6)
		"void":      # what is left of places that were here before, coming slowly apart
			while x < x1 - 2.0:
				var z := _rng.randf_range(-13.0, -4.2)
				var n := _put(Growth.ruin(_rng.randi() % 8), _on(line, x, z, _rng.randf_range(0.0, 0.3)), path.yaw(x) + _rng.randf_range(-0.6, 0.6), _rng.randf_range(0.7, 1.2) * (1.8 if z < -8.0 else 1.0), Vector3(_rng.randf_range(-0.1, 0.1), 0, _rng.randf_range(-0.14, 0.14)))
				n.material_override = _ruined()
				if _rng.randf() < 0.45:      # and one that has let go already
					var m := _put(Growth.ruin(_rng.randi() % 8), _on(line, x + 2.0, z - 3.0) + Vector3(0, _rng.randf_range(3.5, 9.0), 0), _rng.randf() * TAU, _rng.randf_range(0.5, 1.1), Vector3(_rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(-0.8, 0.8)))
					m.material_override = _ruined()
					_drift.append([m, m.position.y, _rng.randf() * TAU])
				x += _rng.randf_range(3.0, 7.0)
		"machine":
			var pipes := Materials.scans("modular_industrial_pipes_01")
			while x < x1 - 3.0:
				var z := _rng.randf_range(-13.0, -5.0)
				if _rng.randf() < 0.55:      # a wheel, half sunk in the deck, still turning
					var r := _rng.randf_range(1.6, 3.4) * (1.6 if z < -9.0 else 1.0)
					var n := _put(Growth.gear(3.0, 22, 0.7), _on(line, x, z, -r * 0.25), path.yaw(x) + _rng.randf_range(-0.4, 0.4), r / 3.0)
					n.material_override = Growth.brass() if _rng.randf() < 0.6 else Growth.steel()
					_wheels.append([n, _rng.randf_range(0.15, 0.5) * (1.0 if _rng.randf() < 0.5 else -1.0)])
				else:
					var p := _put(pipes[_rng.randi() % pipes.size()], _on(line, x, z, 0.1), path.yaw(x) + (PI / 2.0) * (_rng.randi() % 4), _rng.randf_range(1.2, 2.2))
					p.lod_bias = 0.6
				x += _rng.randf_range(3.0, 7.5)

func _ruined() -> Material:
	return Materials.stone("rock_tile_floor", 0.55, Themes.now.side.lerp(Color(0.62, 0.60, 0.72), 0.4), false, true)

## A great tree and its hair, which glows towards the ends.
func _willow(at: Vector3, size: float, up: Node3D = null) -> void:
	var i := _rng.randi() % 4
	var yaw := _rng.randf() * TAU
	var tree := _put(Growth.willow(i), at, yaw, size)
	tree.material_override = Growth.life(Color(0.36, 0.27, 0.22), 0.0, 0.0)
	var hair := _put(Growth.willow_hair(i), at, yaw, size)
	hair.material_override = Growth.strands(_hue())
	hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if up:
		for n: Node3D in [tree, hair]:
			remove_child(n)
			up.add_child(n)

## The same, on the islands behind.
func _far_growth(isle: Node3D, s: float) -> void:
	for k in 3:
		var n := MeshInstance3D.new()
		n.position = Vector3(_rng.randf_range(-4.5, 4.5), -0.3, _rng.randf_range(-4.5, 4.5))
		n.rotation.y = _rng.randf() * TAU
		n.lod_bias = 0.5
		match biome:
			"ice":
				n.mesh = Growth.spires(_rng.randi() % 5)
				n.material_override = _ice()
				n.scale = Vector3.ONE * _rng.randf_range(0.8, 1.5)
			"reef":
				n.mesh = Growth.coral(_rng.randi() % 9)
				n.material_override = Growth.life(_hue(), 0.05)
				n.scale = Vector3.ONE * _rng.randf_range(1.6, 3.2)
			"grove":
				if k == 0:
					_willow(n.position, _rng.randf_range(0.8, 1.4), isle)
					n.free()
					continue
				n.mesh = Growth.mushroom(_rng.randi() % 6)
				n.material_override = Growth.cap_skin(_hue())
				n.scale = Vector3.ONE * _rng.randf_range(0.8, 1.9)
			"void":
				n.mesh = Growth.ruin(_rng.randi() % 8)
				n.material_override = _ruined()
				n.scale = Vector3.ONE * _rng.randf_range(0.8, 1.7)
				n.rotation.x = _rng.randf_range(-0.2, 0.2)
			_:
				n.mesh = Growth.gear(3.0, 22, 0.7)
				n.material_override = Growth.brass()
				n.scale = Vector3.ONE * _rng.randf_range(0.8, 1.9)
				n.position.y = 0.6
				_wheels.append([n, _rng.randf_range(0.1, 0.4)])
		isle.add_child(n)

## Is this spot inside a built hall? Nothing grows there.
static func indoors(world: WorldSim, at: Vector2) -> bool:
	for h in world.halls:
		if h.style in ["stone", "metal"] and (h.rect as Rect2).grow(0.8).has_point(at): return true
	return false

## Grass, stones, plants and outcrops on one piece of land.
func _dress(c: Terrain.Chain) -> void:
	var line := Land.heights(c)
	Land.ends = Vector2(line[0].x, line[line.size() - 1].x)
	var x0 := line[0].x
	var x1 := line[line.size() - 1].x
	var blade := tuft()
	var halls := not w.halls.is_empty()
	var x := x0
	if biome != "moon": _grow(line, x0, x1)
	while x < x1 and not biome in ["machine", "dust"]:      # grass in 12 m patches, so off-screen patches cost nothing
		var spots := []
		var to := minf(x + 12.0, x1)
		for i in int((to - x) * 190.0):
			var px := _rng.randf_range(x, to)
			var pz := 2.65 - pow(_rng.randf(), 1.5) * 12.5
			if Land.noise(px * 0.22, 40.0, pz * 0.22) < -0.16 or halls and indoors(w, Vector2(px, Land.height_at(line, px))):      # bare patches
				continue
			var lane := 1.0 - 0.45 * smoothstep(1.5, 0.4, absf(pz))
			var size := _rng.randf_range(0.65, 1.25) * lane
			if Themes.now.moss < 0.5 and _rng.randf() < (0.95 if biome == "ice" else 0.86): continue      # scorched ground
			spots.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(size, size * _rng.randf_range(0.8, 1.3), size)), path.to3(Vector2(px, Land.height_at(line, px) + Land.swell(px, pz) - 0.02), pz)))
		for i in int((to - x) * (34.0 if biome == "moon" else 7.0)):      # long grass spilling over the lip
			var px := _rng.randf_range(x, to)
			var pz := 2.62 + Land.rim(px) + _rng.randf_range(-0.22, 0.02)
			var tip := Basis(Vector3.RIGHT, _rng.randf_range(0.5, 1.5)) * Basis(Vector3.UP, _rng.randf() * TAU)
			var size := _rng.randf_range(0.9, 1.7)
			spots.append(Transform3D(Basis(Vector3.UP, path.yaw(px)) * tip.scaled(Vector3.ONE * size), path.to3(Vector2(px, Land.height_at(line, px) + Land.swell(px, 2.62) - 0.04), pz)))
		_many(blade, spots, _grass, false, 75.0)
		x = to
	var plants := Materials.scans("fern_02")
	var blooms := Materials.scans("flower_empodium")
	var ferns := []
	var flowers := []
	for i in plants.size(): ferns.append([])
	for i in blooms.size(): flowers.append([])
	for i in int((x1 - x0) * 1.3) if biome == "moon" else 0:
		var px := _rng.randf_range(x0 + 0.6, x1 - 0.6)
		var pz := _rng.randf_range(-9.0, -2.4) if _rng.randf() < 0.86 else _rng.randf_range(2.0, 2.4)
		var s := _rng.randf_range(0.8, 1.7) * (0.45 if pz > 0.0 else 1.0)
		var at := path.to3(Vector2(px, Land.height_at(line, px) + Land.swell(px, pz) - 0.03), pz)
		ferns[_rng.randi() % ferns.size()].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), at))
	for i in int((x1 - x0) * 2.2) if biome == "moon" else 0:
		var px := _rng.randf_range(x0 + 0.4, x1 - 0.4)
		var pz := _rng.randf_range(-6.0, -1.6) if _rng.randf() < 0.75 else _rng.randf_range(1.7, 2.4)
		var at := path.to3(Vector2(px, Land.height_at(line, px) + Land.swell(px, pz) - 0.02), pz)
		flowers[_rng.randi() % flowers.size()].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(1.2, 2.2)), at))
	for i in plants.size(): _many(plants[i], ferns[i], null, true, 70.0)
	for i in blooms.size(): _many(blooms[i], flowers[i], null, false, 45.0)
	# scanned boulders behind the lane, half sunk in
	var stones: Array[Mesh] = Materials.scans("rock_moss_set_01") + Materials.scans("rock_moss_set_02")
	x = x0 + 2.0
	while x < x1 - 2.0 and biome != "machine":
		var pz := _rng.randf_range(-10.0, -3.8)
		var s := _rng.randf_range(0.7, 1.7) * (1.5 if pz < -7.0 else 1.0)
		if halls and indoors(w, Vector2(x, Land.height_at(line, x))):
			x += 3.0
			continue
		_put(stones[_rng.randi() % stones.size()], path.to3(Vector2(x, Land.height_at(line, x) + Land.swell(x, pz) - 0.25 * s), pz), _rng.randf() * TAU, s, Vector3(_rng.randf_range(-0.15, 0.15), 0, _rng.randf_range(-0.15, 0.15)))
		x += _rng.randf_range(2.6, 7.0)
	# glowing crystals
	x = x0 + _rng.randf_range(4.0, 9.0)
	while x < x1 - 3.0:
		if halls and indoors(w, Vector2(x, Land.height_at(line, x))):
			x += 3.0
			continue
		var pz := _rng.randf_range(-6.5, -3.2)
		var col: Color = Themes.now.crystals[_rng.randi() % Themes.now.crystals.size()]
		var at := path.to3(Vector2(x, Land.height_at(line, x) + Land.swell(x, pz)), pz)
		var n := _put(crystals(_rng), at, _rng.randf() * TAU, _rng.randf_range(0.6, 1.3))
		n.material_override = Materials.crystal(col)
		var l := OmniLight3D.new()
		l.light_color = col
		l.light_energy = 1.6
		l.omni_range = 5.0
		l.distance_fade_enabled = true
		l.distance_fade_begin = 45.0
		l.position = at + Vector3(0, 1.0, 0.4)
		add_child(l)
		x += Themes.now.crystal_gap * _rng.randf_range(0.7, 1.4)
	# quiver trees
	var trees: Array[Mesh] = Materials.scans("quiver_tree_01") + Materials.scans("quiver_tree_02")
	x = x0 + _rng.randf_range(2.0, 7.0)
	while x < x1 - 2.0 and biome == "moon":
		var pz := _rng.randf_range(-12.5, -5.0)
		var s := _rng.randf_range(0.85, 1.35)
		_put(trees[_rng.randi() % trees.size()], path.to3(Vector2(x, Land.height_at(line, x) + Land.swell(x, pz) - 0.1), pz), _rng.randf() * TAU, s, Vector3(_rng.randf_range(-0.07, 0.07), 0, _rng.randf_range(-0.07, 0.07)))
		x += _rng.randf_range(6.0, 15.0)
	# rock breaking through the hillside: scanned outcrops in clusters, and now and then a natural arch or spire
	var crags: Array[Mesh] = Materials.scans("namaqualand_cliff_01") + Materials.scans("rock_face_01") + Materials.scans("rock_face_02")
	x = x0 + _rng.randf_range(4.0, 10.0)
	while x < x1 - 4.0:
		var pz := _rng.randf_range(-17.0, -11.5)
		for k in _rng.randi_range(2, 4):
			var cx := clampf(x + _rng.randf_range(-4.5, 4.5), x0 + 3.0, x1 - 3.0)
			var cz := pz + _rng.randf_range(-3.0, 1.5)
			var s := _rng.randf_range(0.9, 1.9)
			_put(crags[_rng.randi() % crags.size()], path.to3(Vector2(cx, Land.height_at(line, cx) + Land.swell(cx, cz) - 0.7 * s), cz), path.yaw(cx) + _rng.randf_range(-0.55, 0.55), s, Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.16, 0.16)))
		x += _rng.randf_range(11.0, 24.0)
	x = x0 + _rng.randf_range(14.0, 26.0)
	while x < x1 - 14.0:
		var pz := _rng.randf_range(-18.5, -14.5)
		var span := _rng.randf_range(8.0, 13.0)
		var tall := _rng.randf_range(5.5, 9.0)
		var low := minf(Land.height_at(line, x - span * 0.5) + Land.swell(x - span * 0.5, pz), Land.height_at(line, x + span * 0.5) + Land.swell(x + span * 0.5, pz))
		var n := _put(Land.arch(x, span, tall, _rng.randf_range(1.2, 1.8), PI if _rng.randf() < 0.6 else 1.35), path.to3(Vector2(x, low - 1.6), pz), path.yaw(x) + _rng.randf_range(-0.35, 0.35), 1.0)
		n.material_override = Materials.ground()
		x += _rng.randf_range(34.0, 60.0)

func _far() -> void:
	var length := w.reach() + 40.0
	var isles: Array[ArrayMesh] = []
	for i in 6:
		isles.append(Land.island(i * 13.7, 9.0, 13.0))
	var ground := Materials.ground()
	var fort := Materials.scans("modular_fort_01")
	var cliffs: Array[Mesh] = Materials.scans("rock_face_01") + Materials.scans("rock_face_02")
	var quiver: Array[Mesh] = Materials.scans("quiver_tree_01") + Materials.scans("quiver_tree_02")
	var water := ShaderMaterial.new()
	water.shader = load("res://render/fall.gdshader")
	water.render_priority = -4      # behind any pool in front of it
	water.set_shader_parameter("noise", Materials.noise())
	# floating islands in three depths
	for layer in 3:
		var x := -30.0
		while x < length:
			var z: float = -[_rng.randf_range(30, 42), _rng.randf_range(58, 82), _rng.randf_range(105, 150)][layer]
			var s: float = [_rng.randf_range(0.5, 1.0), _rng.randf_range(1.0, 2.2), _rng.randf_range(2.2, 4.5)][layer]
			var lane := w.terrain.floor_below(Vector2(x, 200), 400.0)
			if lane == -INF: lane = 0.0
			var y := lane + _rng.randf_range(-9.0, 9.0) - z * 0.03
			var n := _put(isles[_rng.randi() % isles.size()], path.to3(Vector2(x, y), z), _rng.randf() * TAU, s)
			n.material_override = ground
			_drift.append([n, n.position.y, _rng.randf() * TAU])
			if layer == 2 and _rng.randf() < 0.22:      # far off, what the halo's builders left behind
				var t := MeshInstance3D.new()
				t.mesh = fort[_rng.randi() % fort.size()]
				t.position = Vector3(_rng.randf_range(-2, 2), 0.2, _rng.randf_range(-2, 2))
				t.scale = Vector3.ONE * _rng.randf_range(0.35, 0.6)
				t.rotation.y = _rng.randf() * TAU
				n.add_child(t)
			if not biome in ["moon", "dust"] and layer < 2: _far_growth(n, s)
			for k in (0 if layer == 2 or biome != "moon" else 3):
				var tree := MeshInstance3D.new()
				tree.mesh = quiver[_rng.randi() % quiver.size()]
				tree.position = Vector3(_rng.randf_range(-4.5, 4.5), -0.3, _rng.randf_range(-4.5, 4.5))
				tree.scale = Vector3.ONE * _rng.randf_range(0.7, 1.2) / s
				tree.rotation.y = _rng.randf() * TAU
				tree.lod_bias = 0.5
				n.add_child(tree)
			for k in 2:
				var r := MeshInstance3D.new()
				r.mesh = cliffs[_rng.randi() % cliffs.size()]
				r.position = Vector3(_rng.randf_range(-5, 5), -0.6, _rng.randf_range(-5, 5))
				r.scale = Vector3.ONE * _rng.randf_range(0.7, 1.5)
				r.rotation.y = _rng.randf() * TAU
				n.add_child(r)
			if _rng.randf() < Themes.now.falls:
				var fall := MeshInstance3D.new()
				var q := QuadMesh.new()
				q.size = Vector2(2.2, 26.0)
				fall.mesh = q
				fall.material_override = water
				fall.position = path.side(x).rotated(Vector3.UP, -n.rotation.y) * 9.2 + Vector3(0, -13.0, 0)
				fall.rotation.y = path.yaw(x) - n.rotation.y
				fall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(fall)
				falls.append(n.transform * (fall.position + Vector3(0, 6.0, 0)))
			x += [_rng.randf_range(26, 48), _rng.randf_range(30, 60), _rng.randf_range(45, 90)][layer]
	if Themes.now.roof:      # a cavern: rock hangs overhead, dripping with crystal
		var x := -20.0
		while x < length:
			var floor_y := maxf(w.terrain.floor_below(Vector2(x, 30), 60.0), 0.0)
			for k in 2:
				var z: float = [_rng.randf_range(-15, -7), _rng.randf_range(-36, -22)][k]
				var s: float = [_rng.randf_range(0.7, 1.1), _rng.randf_range(1.5, 2.6)][k]
				var n := _put(isles[_rng.randi() % isles.size()], path.to3(Vector2(x + _rng.randf_range(-5, 5), floor_y + 25.0 + s * 7.0 + k * 3.0), z), _rng.randf() * TAU, s)
				n.material_override = Materials.ground(true)
				if k == 0:
					var g := MeshInstance3D.new()
					g.mesh = crystals(_rng)
					g.position = Vector3(_rng.randf_range(-3, 3), -7.0, 2.0)
					g.rotation.x = PI
					g.scale = Vector3.ONE * _rng.randf_range(1.5, 2.8)
					g.material_override = Materials.crystal(Themes.now.crystals[_rng.randi() % Themes.now.crystals.size()], 1.6)
					n.add_child(g)
			x += _rng.randf_range(12.0, 18.0)
	# broken arcs of the halo itself, and mountains, in one straight frame behind the whole course
	var a := path.to3(Vector2(0, 0))
	var axis := (path.to3(Vector2(length, 0)) - a).normalized()
	var toward := Vector3(-axis.z, 0, axis.x) * -1.0
	if toward.dot(path.side(length * 0.5)) < 0.0:
		toward = -toward
	for i in 4:
		_arc(a + axis * (length * (i + 0.3) / 3.6) - toward * _rng.randf_range(150, 230) + Vector3(0, -20, 0), axis, _rng.randf_range(60, 105), _rng.randf_range(0.15, 0.9), _rng.randf_range(1.0, 1.9))
	_mountains(a, axis, toward, length)
	var sea := w.kill_y - 9.0
	var pl := PlaneMesh.new()
	pl.size = Vector2(length + 1300.0, 1300.0)
	var m := ShaderMaterial.new()
	m.shader = load("res://render/clouds.gdshader")
	m.set_shader_parameter("noise", Materials.noise())
	m.set_shader_parameter("lit", Themes.now.cloud)
	m.set_shader_parameter("dark", Themes.now.cloud_dark)
	m.set_shader_parameter("haze", Themes.now.cloud_haze)
	m.set_shader_parameter("sun", (Themes.now.sun_dir as Vector3).normalized())
	m.render_priority = -3
	var n := _put(pl, a + axis * length * 0.5 + Vector3(0, sea + 8.0, 0), atan2(-axis.z, axis.x), 1.0)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## A piece of the shattered ring: carved stone, broken at both ends.
func _arc(at: Vector3, axis: Vector3, r: float, from: float, sweep: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var g := []
	var out := axis.cross(Vector3.UP)
	for i in 41:
		var t := from + sweep * i / 40.0
		var dir := axis * cos(t) + Vector3.UP * sin(t)
		var wear := 1.0 - 0.5 * pow(absf(i / 20.0 - 1.0), 6.0) + Land.noise(i * 0.35, r, 0.0) * 0.25
		var row := PackedVector3Array()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, -0.4), Vector2(0.7, -0.3), Vector2(0.7, 0.5), Vector2(1, 0.6), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
			row.append(dir * (r + c.y * 4.5 * wear) + out * c.x * 6.0 * wear)
		g.append(row)
	Land._grid(st, g, true)
	st.generate_normals()
	var n := _put(st.commit(), at, 0.0, 1.0)
	n.material_override = Materials.stone("rock_tile_floor", 0.07, Color(0.62, 0.68, 0.86))

func _mountains(a: Vector3, axis: Vector3, toward: Vector3, length: float) -> void:
	for layer in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(0)
		var g := []
		var far := 210.0 + layer * 110.0
		for i in 150:
			var x := -260.0 + (length + 520.0) * i / 149.0
			var row := PackedVector3Array()
			for j in 26:
				var z := far + (12 - j) * 7.0
				var ridge := 1.0 - absf(Land.noise(x * 0.0085, 60.0 + layer * 9.0, z * 0.0085)) * 2.6
				var y := (ridge * 46.0 + Land.noise(x * 0.04, 70.0, z * 0.04) * 16.0) * (1.0 + layer * 0.45) - (1.0 - smoothstep(0.0, 8.0, minf(j, 25.0 - j))) * 90.0
				row.append(a + axis * x - toward * z + Vector3(0, y - 42.0, 0))
			g.append(row)
		Land._grid(st, g, true)
		st.generate_normals()
		var n := _put(st.commit(), Vector3.ZERO, 0.0, 1.0)
		var m: ShaderMaterial = Materials.ground().duplicate()
		m.set_shader_parameter("side_scale", 0.028)
		m.set_shader_parameter("top_scale", 0.03)
		n.material_override = m

## Glowing specks drifting in the air around you.
## Floating motes. Particles have to be made on the main thread, so this runs once the level is in place.
func motes() -> void:
	_dust = GPUParticles3D.new()
	_dust.amount = 150
	_dust.lifetime = 7.0
	_dust.preprocess = 7.0
	_dust.local_coords = false
	_dust.visibility_aabb = AABB(Vector3(-40, -20, -30), Vector3(80, 40, 60))
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(26, 9, 9)
	m.gravity = Vector3.ZERO
	m.initial_velocity_min = 0.1; m.initial_velocity_max = 0.6
	m.spread = 180.0
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	m.scale_min = 0.4; m.scale_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.3, Color.WHITE); g.add_point(0.7, Color.WHITE)
	var t := GradientTexture1D.new()
	t.gradient = g
	m.color_ramp = t
	_dust.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.09
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.disable_fog = true
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.vertex_color_use_as_albedo = true
	s.albedo_texture = Bursts._soft()
	s.albedo_color = Themes.now.motes * 1.6
	q.material = s
	_dust.draw_pass_1 = q
	add_child(_dust)

## Ice, or glass in the level's own colours where the spires aren't ice.
func _ice() -> Material:
	return Materials.crystal(_hue(), 0.45) if Themes.now.has("grow") else Growth.ice()
