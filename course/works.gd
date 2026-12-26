class_name Works
extends Node3D
## Draws what Devices runs: magnetic iron, switches, doors, stampers, lances, caps, vents, floods,
## lamps, the sleeping eye, the echo, wheels and scales.

var w: WorldSim
var path: CoursePath
var _t := 0.0
var gasp := 0.0      # 0 breathing easily, 1 badly in need of air: the bubbles shine to show the way
var _iron: Array[ShaderMaterial] = []
var _tick: Array[Callable] = []       # each piece keeps itself up to date: called with dt and where the hero is
var _brass: ShaderMaterial
var _steel: ShaderMaterial
var _dark: ShaderMaterial
var _twin: Node3D
var _twin_sk: Skeleton3D
var _past: Array = []

func setup(world: WorldSim, p: CoursePath) -> void:
	w = world
	path = p
	_brass = Materials.stone("metal_plate_02", 0.7, Color(1.9, 1.35, 0.72), false, true)
	_steel = Materials.stone("metal_plate_02", 0.6, Color(0.62, 0.62, 0.72), false, true)
	_dark = Materials.stone("metal_plate_02", 0.5, Color(0.30, 0.30, 0.38), false, true)
	for c in w.terrain.chains:
		if c.kind == "iron": _lodestone(c)
	for s in w.switches: _switch(s)
	for g in w.gates: _gate(g)
	for n in w.nears: _near(n)
	for q in w.presses: _stamper(q)
	for q in w.lances: _lance(q)
	for c in w.caps: _cap(c)
	for v in w.vents: _vent(v)
	for l in w.lamps: _lamp(l)
	if not w.flood.is_empty(): _flood()
	if not w.eye.is_empty(): _eye()
	for h in w.halls: _hall(h)
	_wheels()
	for m in w.movers:
		if m.get("kind", "") == "scale" and w.movers.find(m) < m.other: _scale(m)
		if m.get("skin", "") == "ray": _ray(m)
		if m.get("skin", "") == "leaf": _vine(m)
	for z in w.zones:
		if z.kind == "shade": _canopy(z.rect)
	if not w.wrap.is_empty(): _seams()

func _add(m: Mesh, at: Vector3, mat: Material, up: Node3D = self) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	if mat: n.material_override = mat
	up.add_child(n)
	return n

func _group(at: Vector2, z := 0.0) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = path.to3(at, z)
	n.rotation.y = path.yaw(at.x)
	return n

static func _tube(r: float, tall: float, top := -1.0, sides := 24) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r; m.top_radius = r if top < 0.0 else top; m.height = tall
	m.radial_segments = sides; m.rings = 1
	return m

static func _ring(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner; m.outer_radius = outer; m.rings = 40; m.ring_segments = 12
	return m

static func _ball(r: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r; m.height = r * 2.0; m.radial_segments = 40; m.rings = 20
	return m

func _fx(shader: String, sets: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://render/%s.gdshader" % shader)
	for k: String in sets: m.set_shader_parameter(k, sets[k])
	return m

func _lamp_light(up: Node3D, at: Vector3, c: Color, power: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = c; l.light_energy = power; l.omni_range = reach
	l.shadow_enabled = false
	l.distance_fade_enabled = true; l.distance_fade_begin = 45.0; l.distance_fade_length = 12.0
	up.add_child(l)
	return l

func _orb(tint: Color) -> ShaderMaterial:
	return _fx("orb", {tint = tint, noise = Materials.noise()})

func _hue(k := 0) -> Color:
	var cs: Array = Themes.now.crystals
	return cs[k % cs.size()]

# ---------------------------------------------------------------- magnetic iron

## A slab of rock with forged plates bolted under it, bound in copper, and filings standing along the pull.
func _lodestone(c: Terrain.Chain) -> void:
	var size := Vector2(c.pts[1].x - c.pts[0].x, c.pts[1].y - c.pts[2].y)
	var left := c.pts[3] if c.pts.size() > 3 else c.pts[0]
	var low := minf(c.pts[2].y, left.y)
	var mat := _fx("lodestone", {tex_d = Materials.tex("metal_plate_02", "diff"), tex_n = Materials.tex("metal_plate_02", "nor"), tex_a = Materials.tex("metal_plate_02", "arm"), noise = Materials.noise()})
	_iron.append(mat)
	var hair := _fx("filings", {})
	_iron.append(hair)
	var copper := Materials.stone("metal_plate_02", 0.8, Color(2.3, 1.15, 0.62), false, true)
	const DEEP := 3.7
	var n := maxi(roundi(size.x / 3.0), 1)
	var wide := size.x / n
	var plate := size.y * 0.52
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c.pts[0].x * 7.0)
	var spike := _tube(0.021, 0.30, 0.0, 5)
	var spots: Array[Transform3D] = []
	var bolts: Array[Transform3D] = []
	for i in n:
		var x := c.pts[0].x + (i + 0.5) * wide
		var g := _group(Vector2(x, low))
		# the plate he walks along, a heavier one behind its lip, and the rock they hang from
		_add(CourseView.bevel(Vector3(wide - 0.10, plate, DEEP), 0.11), Vector3(0, plate * 0.5, 0), mat, g)
		_add(CourseView.bevel(Vector3(wide - 0.9, plate * 0.42, DEEP + 0.22), 0.08), Vector3(0, plate * 0.60, 0), mat, g)
		_add(Land.block(Vector2(wide + 0.25, size.y - plate * 1.05 - 0.2), DEEP - 0.75, x), Vector3(0, size.y, 0), Materials.ground(), g)
		# copper straps over each joint, wound with coils on the near face
		var strap := _add(CourseView.bevel(Vector3(0.30, plate + 0.12, DEEP + 0.16), 0.06), Vector3(-wide * 0.5, plate * 0.5, 0), copper, g)
		strap.position.y = plate * 0.5 + 0.10
		for k in 3:
			var coil := _add(_ring(0.10, 0.19), Vector3(-wide * 0.5, plate * (0.30 + 0.22 * k), DEEP * 0.5 + 0.12), copper, g)
			coil.rotation.x = PI / 2.0
		for sx: float in [-0.36, 0.36]:
			for sy: float in [0.22, 0.80]:
				bolts.append(g.transform * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(sx * wide, plate * sy, DEEP * 0.5 + 0.02)))
		for q in int(wide * 26.0):      # filings along both lower edges, thicker in clumps
			var fx := rng.randf_range(-0.5, 0.5) * wide
			var near := rng.randf() < 0.62
			var fz: float = (1.0 if near else -1.0) * (DEEP * 0.5 - absf(rng.randfn(0.0, 0.10)))
			var clump := 0.35 + 0.95 * pow(0.5 + 0.5 * sin((x + fx) * 1.9 + fz), 2.0)
			var lean := Basis(Vector3.RIGHT, PI - rng.randfn(0.35, 0.25) * signf(fz)) * Basis(Vector3.BACK, rng.randfn(0.0, 0.28))
			spots.append(g.transform * Transform3D(lean.scaled(Vector3.ONE * clump), Vector3(fx, -0.10 * clump, fz)))
	_many(spike, spots, hair)
	_many(_ball(0.085), bolts, copper)
	_tick.append(func(_dt: float, hero: Vector3) -> void:
		mat.set_shader_parameter("hero", hero)
		hair.set_shader_parameter("hero", hero))

func _many(m: Mesh, spots: Array[Transform3D], mat: Material) -> void:
	if spots.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = spots.size()
	for i in spots.size(): mm.set_instance_transform(i, spots[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.visibility_range_end = 70.0
	add_child(n)

# ---------------------------------------------------------------- switches and doors

const DIAL := [Color(0.45, 0.90, 1.0), Color(1.0, 0.76, 0.34), Color(0.80, 0.52, 1.0), Color(0.48, 1.0, 0.66), Color(1.0, 0.48, 0.55)]

## What belongs together shares a colour.
func _tone(id: String) -> Color:
	return DIAL[w.dials.keys().find(id) % DIAL.size()]

func _switch(s: Dictionary) -> void:
	var c := _tone(s.id)
	var g := _group(s.pos - Vector2(0, 0.6))
	if s.kind == "key":
		var turn := Node3D.new()
		turn.position.y = 0.75
		g.add_child(turn)
		var gem := _add(CourseView.gem_mesh(), Vector3.ZERO, Materials.crystal(c, 2.4), turn)
		gem.scale = Vector3(0.62, 0.95, 0.62)
		var a := _add(_ring(0.62, 0.69), Vector3.ZERO, _brass, turn)
		var b := _add(_ring(0.74, 0.80), Vector3.ZERO, _brass, turn)
		var l := _lamp_light(turn, Vector3.ZERO, c, 1.6, 5.0)
		_tick.append(func(dt: float, _h: Vector3) -> void:
			turn.visible = turn.scale.x > 0.03
			if s.on: turn.scale *= exp(-9.0 * dt)
			else: turn.scale = Vector3.ONE
			a.rotation += Vector3(1.1, 0.4, 0) * dt
			b.rotation += Vector3(-0.5, 0, 1.3) * dt
			gem.rotation.y += dt * 1.8
			turn.position.y = 0.75 + sin(_t * 1.9 + s.pos.x) * 0.10
			l.light_energy = 1.6 * turn.scale.x)
		return
	if s.kind == "bell":
		_bell(s, g, c)
		return
	# a socketed lens on a turned pedestal
	var foot := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.62, 0.10), Vector2(0.50, 0.17), Vector2(0.24, 0.26), Vector2(0.19, 0.42), Vector2(0.22, 0.62), Vector2(0.40, 0.76), Vector2(0.44, 0.84), Vector2(0.38, 0.90), Vector2(0.0, 0.90)])
	_add(Voyage.lathe(foot), Vector3(0, 0, -0.35), _dark, g)
	_add(_ring(0.37, 0.47), Vector3(0, 0.88, -0.35), _brass, g)
	var orb := _orb(c)
	var ball := _add(_ball(0.36), Vector3(0, 1.10, -0.35), orb, g)
	var l := _lamp_light(g, Vector3(0, 1.2, 0.3), c, 0.6, 5.0)
	var claws: Array[MeshInstance3D] = []
	for k in 3:
		var claw := _add(CourseView.bevel(Vector3(0.09, 0.42, 0.09), 0.03), Vector3(0, 1.02, -0.35) + Vector3(cos(TAU * k / 3.0 + 0.5), 0, sin(TAU * k / 3.0 + 0.5)) * 0.40, _brass, g)
		claws.append(claw)
	_tick.append(func(dt: float, _h: Vector3) -> void:
		var on: float = (1.0 if s.left > 0.0 else 0.12) if s.kind == "timer" else 0.45 + 0.55 * float(int(w.dials.get(s.id, 0)) == maxi(s.get("to", 1), 1))
		if s.near: on = 1.3
		orb.set_shader_parameter("lit", on)
		orb.set_shader_parameter("left", s.left / s.hold if s.kind == "timer" and s.left > 0.0 else 1.0)
		l.light_energy = lerpf(l.light_energy, on * 2.2, 1.0 - exp(-10.0 * dt))
		ball.scale = Vector3.ONE * lerpf(ball.scale.x, 0.90 if s.near else 1.0, 1.0 - exp(-16.0 * dt)))

func _bell(s: Dictionary, g: Node3D, c: Color) -> void:
	var size: float = 1.25 - 0.13 * s.n      # the lower the note, the bigger the bell
	for x: float in [-0.95, 0.95]: _add(_tube(0.09, 3.1, 0.06), Vector3(x, 1.55, -0.7), _dark, g)
	_add(CourseView.bevel(Vector3(2.3, 0.18, 0.22), 0.05), Vector3(0, 3.1, -0.7), _brass, g)
	var swing := Node3D.new()
	swing.position = Vector3(0, 3.0, -0.7)
	g.add_child(swing)
	var out := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.16, -0.02), Vector2(0.34, -0.12), Vector2(0.42, -0.34), Vector2(0.47, -0.72), Vector2(0.60, -1.02), Vector2(0.80, -1.20), Vector2(0.82, -1.27), Vector2(0.72, -1.25), Vector2(0.42, -0.98), Vector2(0.30, -0.3), Vector2(0.0, -0.2)])
	var shell := _add(Voyage.lathe(out), Vector3.ZERO, Materials.stone("metal_plate_02", 0.9, Color(1.5, 1.5, 1.25).lerp(c * 2.0, 0.35), false, true), swing)
	shell.scale = Vector3.ONE * size
	var orb := _orb(c)
	_add(_ball(0.19 * size), Vector3(0, -1.22 * size, 0), orb, swing)
	for k in s.n + 1:      # its place in the tune, counted in lights along the beam
		_add(_ball(0.075), Vector3((k - s.n * 0.5) * 0.28, 3.32, -0.62), orb, g)
	var l := _lamp_light(g, Vector3(0, 1.7, 0.2), c, 0.3, 6.0)
	_tick.append(func(_dt: float, _h: Vector3) -> void:
		var since: float = w.time - s.rung
		var ring := exp(-since * 1.1) if since >= 0.0 else 0.0
		swing.rotation.z = sin(since * 7.5) * 0.42 * ring
		var done: bool = int(w.dials.get(s.id, 0)) > s.n
		orb.set_shader_parameter("lit", ring * 1.6 + (0.9 if done else 0.10))
		l.light_energy = ring * 5.0 + (1.0 if done else 0.25))

func _gate(g: Dictionary) -> void:
	var c := w.terrain.chains[g.chain]
	var tone := _tone(g.id)
	if g.span:
		var wide := c.pts[1].x - c.pts[0].x
		var n := _group(c.pts[0] + Vector2(wide * 0.5, -0.18))
		var m := _fx("pulse", {tint = tone, on = 0.0, soon = 0.15})
		var deck := _add(CourseView.bevel(Vector3(wide, 0.36, 3.0), 0.09), Vector3.ZERO, m, n)
		var k := [0.0]
		_tick.append(func(dt: float, _h: Vector3) -> void:
			k[0] = move_toward(k[0], 1.0 if g.on else 0.0, dt * 2.2)
			m.set_shader_parameter("on", k[0])
			deck.scale = Vector3(lerpf(0.86, 1.0, smoothstep(0.0, 1.0, k[0])), 1, 1))
		return
	var size := Vector2(c.pts[1].x - c.pts[0].x, c.pts[1].y - c.pts[2].y)
	var at := Vector2(c.pts[0].x + size.x * 0.5, c.pts[2].y)
	var n := _group(at)
	var wide := size.x >= size.y
	var slide := Node3D.new()
	n.add_child(slide)
	# a stone shutter in a metal frame, sealed with a lens
	_add(CourseView.bevel(Vector3(size.x, size.y, 3.0), 0.10), Vector3(0, size.y * 0.5, 0), Materials.stone("rock_tile_floor", 0.6, Color(0.62, 0.66, 0.80), false, true), slide)
	var bands := maxi(int((size.x if wide else size.y) / 1.6), 2)
	for i in bands:
		var k := (i + 0.5) / bands
		var bar := Vector3(0.20, size.y + 0.08, 3.16) if wide else Vector3(size.x + 0.14, 0.20, 3.16)
		_add(CourseView.bevel(bar, 0.05), Vector3((k - 0.5) * size.x, size.y * 0.5, 0) if wide else Vector3(0, k * size.y, 0), _dark, slide)
	var orb := _orb(tone)
	var seal := Node3D.new()
	seal.position = Vector3(0, size.y * 0.5 if wide else minf(size.y * 0.5, 1.9), 1.62)
	slide.add_child(seal)
	_add(_ball(0.30), Vector3.ZERO, orb, seal)
	var rim := _add(_ring(0.34, 0.50), Vector3.ZERO, _brass, seal)
	rim.rotation.x = PI / 2.0
	var pips: Array[ShaderMaterial] = []
	for i in g.need if g.need > 1 else 0:
		var pm := _orb(tone)
		var a: float = PI / 2.0 + TAU * i / g.need
		_add(_ball(0.10), Vector3(cos(a), sin(a), 0) * 0.68, pm, seal)
		pips.append(pm)
	var k2 := [0.0]
	_tick.append(func(dt: float, _h: Vector3) -> void:
		k2[0] = move_toward(k2[0], 1.0 if g.on else 0.0, dt * (1.6 if g.on else 3.5))
		var e := smoothstep(0.0, 1.0, k2[0])
		if wide: slide.position = Vector3(0, 0, -3.4 * e)
		else: slide.position = Vector3(0, -(size.y + 0.3) * e, 0)
		slide.visible = e < 0.99
		orb.set_shader_parameter("lit", 0.25 + e)
		for i in pips.size(): pips[i].set_shader_parameter("lit", 1.4 if int(w.dials.get(g.id, 0)) > i else 0.03))

# ---------------------------------------------------------------- stampers, lances, caps

func _stamper(q: Dictionary) -> void:
	var n := _group(q.pos)
	var head := Node3D.new()
	n.add_child(head)
	var warn := _orb(Color(1.0, 0.36, 0.16))
	var deep := 3.1
	_add(CourseView.bevel(Vector3(q.w, q.h * 0.55, deep), 0.14), Vector3(0, q.h * 0.36, 0), _steel, head)
	_add(CourseView.bevel(Vector3(q.w * 0.78, q.h * 0.40, deep * 0.8), 0.12), Vector3(0, q.h * 0.78, 0), _dark, head)
	_add(CourseView.bevel(Vector3(q.w + 0.16, 0.22, deep + 0.16), 0.05), Vector3(0, q.h * 0.58, 0), _brass, head)
	var top: float = float(q.get("top", q.pos.y + q.h + 15.8)) - q.pos.y      # the pole ends at what it hangs from, however far down the head is
	var pole := _add(_tube(Devices.POLE, 1.0), Vector3.ZERO, _brass, n)
	_add(_tube(0.52, 0.5), Vector3(0, q.h * 1.02, 0), _dark, head)
	var strip := _add(CourseView.bevel(Vector3(q.w - 0.4, 0.13, deep + 0.06), 0.03), Vector3(0, q.h * 0.30, 0), warn, head)
	strip.position.z = 0.0
	var teeth: Array[Transform3D] = []
	var count := maxi(int(q.w / 0.52), 2)
	for i in count:
		for z: float in [-1.0, -0.33, 0.33, 1.0]:
			teeth.append(Transform3D(Basis(Vector3.RIGHT, PI), Vector3((i + 0.5) / count * q.w - q.w * 0.5, 0.04, z * 1.15)))
	for t in teeth: _add(_tube(0.24, 0.46, 0.0, 4), t.origin, _dark, head).basis = t.basis
	_tick.append(func(_dt: float, _h: Vector3) -> void:
		var s := Devices.press(w, q)
		head.position = Vector3(sin(_t * 80.0) * 0.03 * s.y * float(s.x == 0.0), -s.x, 0)
		var from: float = q.h - 0.2 - s.x
		pole.position.y = (top + from) * 0.5
		pole.scale.y = maxf(top - from, 0.01)
		warn.set_shader_parameter("lit", 0.08 + s.y * 1.6))

func _lance(q: Dictionary) -> void:
	var n := _group(q.pos)
	var c := _hue(1).lerp(Color(1.0, 0.45, 0.35), 0.35)
	var hub := Node3D.new()
	n.add_child(hub)
	var orb := _orb(c)
	_add(_ball(0.42), Vector3.ZERO, orb, hub)
	for k in 2: _add(_ring(0.50, 0.66), Vector3(0, 0, (k - 0.5) * 0.5), _dark, hub).rotation.x = PI / 2.0
	_add(_ring(0.66, 0.74), Vector3.ZERO, _brass, hub).rotation.x = PI / 2.0
	var l := _lamp_light(n, Vector3(0, 0, 1.0), c, 2.0, 8.0)
	var arms: Array[Array] = []
	for a in int(q.arms):
		var arm := Node3D.new()
		n.add_child(arm)
		_add(_tube(0.24, 0.55, 0.15), Vector3(0, 0.62, 0), _brass, arm)
		var core := _tube(0.13, 1.0, -1.0, 20); core.cap_top = false; core.cap_bottom = false; core.rings = 1
		var haze := _tube(0.34, 1.0, -1.0, 20); haze.cap_top = false; haze.cap_bottom = false
		var m1 := _fx("beam", {tint = c, power = 2.4})
		var m2 := _fx("beam", {tint = c, power = 0.45})
		var b1 := _add(core, Vector3.ZERO, m1, arm)
		var b2 := _add(haze, Vector3.ZERO, m2, arm)
		var tip := _add(_ball(0.22), Vector3.ZERO, orb, arm)
		for b: MeshInstance3D in [b1, b2, tip]: b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arms.append([arm, b1, b2, tip])
	_tick.append(func(dt: float, _h: Vector3) -> void:
		hub.rotation.z += dt * 0.7
		var on := Devices.lance_on(w, q)
		var next: float = 1.0
		if q.secs > 0.0 and not on: next = clampf(1.0 - (q.secs - fposmod(w.time - q.lag, q.secs)) / 0.7, 0.0, 1.0) * 0.14
		orb.set_shader_parameter("lit", 0.3 + next)
		l.light_energy = 2.0 * next
		for a in arms.size():
			var got := Devices.reach(w, q, a)
			(arms[a][0] as Node3D).rotation.z = (got[0] as Vector2).angle() - PI / 2.0
			var far: float = got[1]
			for k in [1, 2]:
				arms[a][k].scale = Vector3(1, maxf(far - 0.7, 0.01), 1) if k == 1 else Vector3(1, maxf(far - 0.7, 0.01), 1)
				arms[a][k].position.y = 0.7 + (far - 0.7) * 0.5
				arms[a][k].visible = next > 0.02
				(arms[a][k].material_override as ShaderMaterial).set_shader_parameter("power", (2.4 if k == 1 else 0.45) * next)
			arms[a][3].position.y = far
			arms[a][3].visible = on)

func _cap(c: Dictionary) -> void:
	var g := _group(c.pos)
	g.rotation.z = -atan2(c.lean, 24.0)
	var tint := _hue(int(absf(c.pos.x) * 0.37))
	var r: float = c.w * 0.5 + 0.35
	var stem := PackedVector2Array([Vector2(0.0, -2.3), Vector2(r * 0.42, -2.3), Vector2(r * 0.30, -1.7), Vector2(r * 0.22, -0.9), Vector2(r * 0.26, -0.45), Vector2(0.0, -0.45)])
	var skin := _fx("cap", {tint = Color(0.93, 0.86, 0.78), glow = tint, noise = Materials.noise(), cells = Materials.cells()})
	_add(Voyage.lathe(stem), Vector3.ZERO, skin, g)
	var skirt := PackedVector2Array([Vector2(r * 0.25, -0.72), Vector2(r * 0.46, -0.92), Vector2(r * 0.50, -0.98), Vector2(r * 0.27, -0.66)])
	skirt.reverse()
	_add(Voyage.lathe(skirt), Vector3.ZERO, skin, g)
	var top := PackedVector2Array([Vector2(0.0, 0.10), Vector2(r * 0.35, 0.08), Vector2(r * 0.68, -0.02), Vector2(r * 0.92, -0.24), Vector2(r, -0.50), Vector2(r * 0.97, -0.62), Vector2(r * 0.80, -0.52), Vector2(r * 0.40, -0.42), Vector2(0.0, -0.42)])
	var m := _fx("cap", {tint = tint, glow = tint.lerp(Color(1, 0.8, 0.5), 0.5), noise = Materials.noise(), cells = Materials.cells()})
	top.reverse()
	var hat := _add(Voyage.lathe(top, 56), Vector3.ZERO, m, g)
	var l := _lamp_light(g, Vector3(0, -0.9, 0.6), tint, 0.7, 4.5)
	_tick.append(func(_dt: float, _h: Vector3) -> void:
		var k: float = c.t
		var give := sin(k * PI * 3.0) * k
		hat.scale = Vector3(1.0 + give * 0.16, 1.0 - give * 0.42, 1.0 + give * 0.16)
		m.set_shader_parameter("hit", k)
		l.light_energy = 0.7 + k * 4.0)

# ---------------------------------------------------------------- air, floods and light

func _vent(v: Dictionary) -> void:
	var g := _group(v.pos - Vector2(0, v.r * 0.7))
	var lip := PackedVector2Array([Vector2(0.95, -0.15), Vector2(0.86, 0.22), Vector2(0.62, 0.52), Vector2(0.50, 0.55), Vector2(0.44, 0.30), Vector2(0.40, -0.1)])
	_add(Voyage.lathe(lip), Vector3.ZERO, Materials.stone("rock_boulder_dry", 0.8, _hue(0).lerp(Color.WHITE, 0.4), false, true), g)
	var skin := StandardMaterial3D.new()
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.albedo_color = Color(0.80, 0.97, 1.0, 0.16)
	skin.roughness = 0.03; skin.metallic_specular = 1.0
	skin.rim_enabled = true; skin.rim = 1.0
	skin.emission_enabled = true; skin.emission = Color(0.10, 0.22, 0.25)
	var dome := _add(_ball(v.r), Vector3(0, v.r * 0.7, 0), skin, g)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamp_light(g, Vector3(0, v.r, 0.8), Color(0.70, 0.95, 1.0), 1.4, 6.0)
	var lamp: OmniLight3D = g.find_children("*", "OmniLight3D", true, false)[-1]
	_tick.append(func(_dt: float, _h: Vector3) -> void:
		var call_out := gasp * (0.75 + 0.25 * sin(_t * 5.0))
		skin.albedo_color.a = 0.16 + 0.10 * call_out
		skin.emission = Color(0.10, 0.22, 0.25).lerp(Color(0.30, 0.85, 1.05), call_out)
		lamp.light_energy = 1.4 + 3.5 * call_out
		lamp.omni_range = 6.0 + 4.0 * gasp
		dome.scale = Vector3(1.0 + sin(_t * 2.1 + v.pos.x) * 0.035, 1.0 + sin(_t * 2.1 + v.pos.x + 1.6) * 0.045, 1.0))

func _flood() -> void:
	var f := w.flood
	var melt: bool = f.kind == "melt"
	var sets := {noise = Materials.noise(), deep = Color(0.02, 0.10, 0.16) if melt else Color(0.03, 0.01, 0.05), hot = Color(0.35, 0.95, 1.0) if melt else Color(0.85, 0.22, 0.60) if f.kind == "shadow" else Color(1.0, 0.42, 0.10), foam = Color(0.92, 1.0, 1.0) if melt else Color(1.0, 0.86, 0.60)}
	var body := Node3D.new()
	add_child(body)
	for flat in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := maxi(int((f.x1 - f.x0) / 0.6), 2)
		var rows: Array[float] = [0.0, 0.4, 1.0, 2.0, 4.0, 9.0, 26.0]
		if flat: rows = [2.95, 1.5, 0.0, -2.0, -5.0, -9.0, -14.0]
		for i in n + 1:
			var x: float = f.x0 + (f.x1 - f.x0) * i / n
			for r in rows:
				st.set_normal(Vector3.UP if flat else path.side(x))
				st.set_uv(Vector2(x, r))
				st.add_vertex(path.to3(Vector2(x, 0.0 if flat else -r), r if flat else 2.95))
		var m := rows.size()
		for i in n:
			for k in m - 1:
				var a := i * m + k
				for q: int in [a, a + 1, a + m, a + 1, a + m + 1, a + m]: st.add_index(q)
		var mat := _fx("flood", sets)
		mat.set_shader_parameter("top", flat == 1)
		mat.render_priority = 1 - flat
		var sheet := _add(st.commit(), Vector3.ZERO, mat, body)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.extra_cull_margin = 60.0
	var glow := _lamp_light(body, Vector3.ZERO, sets.hot, 5.0, 14.0)
	_tick.append(func(_dt: float, hero: Vector3) -> void:
		body.position.y = f.y
		glow.global_position = Vector3(hero.x, f.y + 1.0, hero.z + 1.5))

func _lamp(l: Dictionary) -> void:
	var g := _group(l.pos)
	var warm := Color(1.0, 0.80, 0.50)
	var o := _lamp_light(g, Vector3(0, 0.2, 0.8), warm, 5.5, l.r * 2.1)
	o.omni_attenuation = 0.8
	o.shadow_enabled = l.has("pts")
	if not l.has("pts"):
		var glass := _orb(warm)
		glass.set_shader_parameter("lit", 1.3)
		_add(_ball(0.34), Vector3(0, 0, -0.8), glass, g)
		for k in 2: _add(_ring(0.30, 0.42), Vector3(0, 0.30 - 0.60 * k, -0.8), _brass, g)
		_add(_tube(0.03, 30.0), Vector3(0, 15.4, -0.8), _dark, g)
		for k in 4:
			var a := TAU * k / 4.0 + 0.4
			_add(_tube(0.03, 0.62), Vector3(cos(a) * 0.37, 0, -0.8 + sin(a) * 0.37), _brass, g)
		_tick.append(func(_dt: float, _h: Vector3) -> void: o.light_energy = 5.5 + sin(_t * 7.0 + l.pos.x) * 0.25)
		return
	# the moth: a lit body and two pairs of slow wings
	var fly := Node3D.new()
	g.add_child(fly)
	var fur := _orb(warm)
	fur.set_shader_parameter("lit", 1.1)
	var body := _ball(0.22)
	_add(body, Vector3.ZERO, fur, fly).scale = Vector3(1.9, 0.85, 0.85)
	_add(_ball(0.17), Vector3(0.42, 0.06, 0), fur, fly)
	var wings: Array[Node3D] = []
	var leaf := _fx("cap", {tint = Color(1.0, 0.62, 0.30), glow = Color(1.0, 0.85, 0.55), noise = Materials.noise(), cells = Materials.cells(), hit = 0.35})
	for side: float in [-1.0, 1.0]:
		for k in 2:
			var hinge := Node3D.new()
			hinge.position = Vector3(0.10 - 0.28 * k, 0.05, 0)
			fly.add_child(hinge)
			_add(_wing(side, 1.0 - 0.28 * k, k), Vector3.ZERO, leaf, hinge)
			hinge.set_meta("side", side)
			hinge.set_meta("k", k)
			wings.append(hinge)
	var was := [l.pos]
	_tick.append(func(dt: float, _h: Vector3) -> void:
		var at: Vector2 = l.pos
		g.position = path.to3(at + Vector2(0, sin(_t * 2.4) * 0.22), 0.0)
		g.rotation.y = path.yaw(at.x)
		var go: Vector2 = (at - was[0]) / maxf(dt, 0.001)
		was[0] = at
		fly.rotation.y = lerp_angle(fly.rotation.y, 0.35 if go.x >= -0.05 else PI - 0.35, 1.0 - exp(-4.0 * dt))
		var beat := sin(_t * (17.0 if go.length() > 0.5 else 9.0))
		for h in wings: h.rotation.x = float(h.get_meta("side")) * -(0.25 + 0.75 * sin(_t * (17.0 if go.length() > 0.5 else 9.0) - 0.4 * float(h.get_meta("k"))))
		o.light_energy = 6.0 + beat * 0.3)

static func _wing(side: float, size: float, kind: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 22
	for i in N + 1:
		var a := PI * i / N
		var r := size * (0.85 + 0.35 * sin(a * (2.0 + kind)) + 0.10 * sin(a * 7.0))
		for k in 5:
			var q := k / 4.0
			st.set_uv(Vector2(float(i) / N, q))
			st.add_vertex(Vector3(cos(a) * r * 0.75 * q, 0.10 * sin(q * PI) * size, side * (0.12 + sin(a) * r * 1.15 * q)))
	for i in N:
		for k in 4:
			var a := i * 5 + k
			for q: int in [a, a + 1, a + 5, a + 1, a + 6, a + 5]: st.add_index(q)
	st.generate_normals()
	return st.commit()

# ---------------------------------------------------------------- the sleeper, the echo

func _eye() -> void:
	var e := w.eye
	var g := _group(e.pos, -13.0)
	var m := _fx("eye", {noise = Materials.noise(), hide_d = Materials.tex("rock_boulder_dry", "diff"), hide_n = Materials.tex("rock_boulder_dry", "nor"), skin = (Themes.now.side as Color) * 0.5})
	var r: float = e.get("r", 5.0)
	_add(_ball(r), Vector3.ZERO, m, g).scale = Vector3(1.25, 0.9, 0.55)
	var spot := SpotLight3D.new()
	spot.light_color = Color(1.0, 0.62, 0.25)
	spot.spot_range = 60.0; spot.spot_angle = 17.0; spot.light_volumetric_fog_energy = 6.0
	spot.shadow_enabled = true
	g.add_child(spot)
	spot.position = Vector3(0, 0, r * 0.6)
	var look := [Vector2.ZERO]
	_tick.append(func(dt: float, hero: Vector3) -> void:
		var s := Devices.eye(w)
		var lid := 1.0 if s <= 0.0 else (0.92 + 0.08 * cos(s * 22.0) if s <= 1.0 else 0.0)
		m.set_shader_parameter("lid", lerpf(m.get_shader_parameter("lid") if m.get_shader_parameter("lid") != null else 1.0, lid, 1.0 - exp(-14.0 * dt)))
		var to := g.to_local(hero)
		look[0] = (look[0] as Vector2).lerp(Vector2(to.x, to.y).limit_length(26.0) / 26.0, 1.0 - exp(-5.0 * dt))
		m.set_shader_parameter("look", look[0])
		spot.light_energy = lerpf(spot.light_energy, 26.0 if s >= 2.0 else 0.0, 1.0 - exp(-12.0 * dt))
		if spot.global_position.distance_to(hero) > 0.1: spot.look_at(hero, Vector3.UP))

## Follow him with a copy of his own body, a little late.
func follow(hero: Hero, dt: float) -> void:
	if w.echo.is_empty(): return
	if _twin == null:
		_twin = Hero.MODEL.instantiate()
		add_child(_twin)
		var m := _fx("shade_self", {noise = Materials.noise()})
		for n: MeshInstance3D in _twin.find_children("*", "MeshInstance3D", true, false):
			n.material_override = m
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for i in n.mesh.get_surface_count(): n.set_surface_override_material(i, m)
		_twin_sk = _twin.find_children("*", "Skeleton3D", true, false)[0]
		_lamp_light(_twin, Vector3(0, 0.6, 0.6), Color(1.0, 0.25, 0.45), 1.6, 5.0)
	var pose := PackedFloat32Array()
	for i in hero.sk.get_bone_count():
		var q := hero.sk.get_bone_pose_rotation(i)
		pose.append_array([q.x, q.y, q.z, q.w])
	var trail: PackedVector2Array = w.echo.trail
	if trail.size() < 4: _past.clear()
	_past.append([w.time, hero._model.global_transform, pose])
	while _past.size() > 2 and w.time - _past[1][0] >= w.echo.delay: _past.pop_front()
	var ready: bool = w.time - _past[0][0] >= w.echo.delay - 0.05
	_twin.visible = ready
	if not ready: return
	_twin.global_transform = _past[0][1]
	var old: PackedFloat32Array = _past[0][2]
	for i in _twin_sk.get_bone_count(): _twin_sk.set_bone_pose_rotation(i, Quaternion(old[i * 4], old[i * 4 + 1], old[i * 4 + 2], old[i * 4 + 3]))

# ---------------------------------------------------------------- wheels and scales

## Seats that share a middle hang from one wheel.
func _wheels() -> void:
	var hubs := {}
	for m in w.movers:
		if m.get("kind", "") == "round":
			var key := "%.1f %.1f %.1f" % [m.a.x, m.a.y, m.r]
			if not hubs.has(key): hubs[key] = []
			hubs[key].append(m)
	for key: String in hubs:
		var seats: Array = hubs[key]
		var m0: Dictionary = seats[0]
		var g := _group(m0.a, -2.1)
		for z: float in [0.0, 0.55]:
			_add(_ring(m0.r - 0.20, m0.r + 0.06), Vector3(0, 0, z), _brass if z == 0.0 else _dark, g).rotation.x = PI / 2.0
		_add(_ring(m0.r * 0.42, m0.r * 0.42 + 0.20), Vector3(0, 0, 0.3), _brass, g).rotation.x = PI / 2.0
		_add(_tube(0.62, 1.7), Vector3(0, 0, 0.4), _dark, g).rotation.x = PI / 2.0
		var orb := _orb(_hue(0))
		orb.set_shader_parameter("lit", 0.9)
		_add(_ball(0.44), Vector3(0, 0, 1.25), orb, g)
		var spokes: Array[Node3D] = []
		for m: Dictionary in seats:
			var arm := Node3D.new()
			g.add_child(arm)
			_add(CourseView.bevel(Vector3(0.24, m.r, 0.30), 0.06), Vector3(0, m.r * 0.5, 0.28), _steel, arm)
			var pin := _add(_tube(0.16, 2.2), Vector3(0, m.r, 1.1), _brass, arm)
			pin.rotation.x = PI / 2.0
			spokes.append(arm)
		_tick.append(func(_dt: float, _h: Vector3) -> void:
			for i in spokes.size(): spokes[i].rotation.z = TAU * (w.time / seats[i].secs + seats[i].lag) - PI / 2.0)

func _scale(m: Dictionary) -> void:
	var o: Dictionary = w.movers[m.other]
	var high: float = maxf(m.a.y, o.a.y) + m.most + 7.0
	var mid: Vector2 = (m.a + o.a) * 0.5
	var g := _group(Vector2(mid.x, high), -0.2)
	var half: float = absf(o.a.x - m.a.x) * 0.5
	var beam := Node3D.new()
	g.add_child(beam)
	_add(CourseView.bevel(Vector3(half * 2.0 + 0.8, 0.34, 0.42), 0.08), Vector3.ZERO, _brass, beam)
	for x: float in [-half, half]: _add(_ring(0.30, 0.48), Vector3(x, 0, 0), _dark, beam).rotation.x = PI / 2.0
	var orb := _orb(_hue(1))
	_add(_ball(0.42), Vector3(0, 0.1, 0.35), orb, g)
	_add(_tube(0.20, 12.0), Vector3(0, 6.0, -0.4), _dark, g)
	var chains: Array = []
	for q: Dictionary in [m, o]:
		var side := -1.0 if q.a.x < mid.x else 1.0
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				chains.append([_add(_tube(0.045, 1.0, -1.0, 8), Vector3.ZERO, _steel, self), q, side, x, z])
	_tick.append(func(_dt: float, _h: Vector3) -> void:
		var tip: float = clampf((o.off - m.off) / (half * 2.0 + 0.01), -0.4, 0.4) * (1.0 if o.a.x > m.a.x else -1.0)
		beam.rotation.z = tip
		orb.set_shader_parameter("lit", 0.25 + absf(tip) * 3.0)
		for c: Array in chains:
			var q: Dictionary = c[1]
			var top: Vector3 = g.global_transform * Vector3(cos(tip) * c[2] * half, sin(tip) * c[2] * half, 0)
			var pan: Vector2 = q.a + Vector2(c[3] * (q.half - 0.25), q.off)
			var low := path.to3(pan, c[4] * 1.05)
			var d := low - top
			var n: MeshInstance3D = c[0]
			n.global_position = (low + top) * 0.5
			n.global_basis = Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1)))

func update(dt: float, hero: Vector3, magnet: bool) -> void:
	_swim(dt)
	_t += dt
	for m in _iron: m.set_shader_parameter("awake", 1.0 if magnet else 0.35)
	for f in _tick: f.call(dt, hero)

# ---------------------------------------------------------------- insides

const WALL := {"cave": ["rock_face_03", Color(0.42, 0.46, 0.56)], "ice": ["rock_face_03", Color(0.62, 0.84, 1.12)], "stone": ["rock_tile_floor", Color(0.50, 0.52, 0.62)], "metal": ["metal_plate_02", Color(0.62, 0.52, 0.42)],
	"bark": ["rock_boulder_dry", Color(0.34, 0.26, 0.22)], "void": ["rock_face_03", Color(0.20, 0.16, 0.30)]}

## A wall with depth behind a room. Natural ones bulge and fold; built ones have pillars, ledges and lit windows.
func _hall(h: Dictionary) -> void:
	var r: Rect2 = h.rect
	var look: Array = WALL[h.style]
	var built: bool = h.style in ["stone", "metal"]
	var mat := Materials.stone(look[0], 0.32 if not built else 0.5, look[1], false, false)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var step := 0.9 if not built else 2.0
	if not built: r.size.y += 12.0      # a natural wall runs on up and ends in a broken rim
	var nx := maxi(int(r.size.x / step), 2)
	var ny := maxi(int(r.size.y / step), 2)
	for j in ny + 1:
		for i in nx + 1:
			var p := r.position + Vector2(r.size.x * i / nx, r.size.y * j / ny)
			var out := 0.0
			if not built:
				out = Land.noise(p.x * 0.16, p.y * 0.12, 3.0) * 2.6 + Land.noise(p.x * 0.5, p.y * 0.42, 9.0) * 0.8
				if h.style == "bark": out = sin(p.x * 1.3 + Land.noise(p.x * 0.1, p.y * 0.08, 1.0) * 6.0) * 0.9 + Land.noise(p.x * 0.6, p.y * 0.12, 5.0) * 1.1
				var rim := minf(minf(p.x - r.position.x, r.end.x - p.x), 6.0) / 6.0
				out -= (1.0 - rim) * 1.5
				var up := smoothstep(r.end.y - 12.0, r.end.y, p.y)
				p.y -= up * (4.0 + Land.noise(p.x * 0.22, 7.0, 2.0) * 9.0 + Land.noise(p.x * 0.8, 3.0, 2.0) * 1.6)
				out -= up * 5.0
			st.add_vertex(path.to3(p, h.z - 1.2 + out))
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for q: int in [a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2]: st.add_index(q)
	st.generate_normals()
	_add(st.commit(), Vector3.ZERO, mat)
	if not built: return
	var trim: Material = _brass if h.style == "metal" else Materials.stone("rock_tile_floor", 0.7, Color(0.72, 0.74, 0.86), false, true)
	var floor_y := r.position.y
	_add(CourseView.bevel(Vector3(r.size.x, 0.16, 9.0), 0.05), path.to3(Vector2(r.get_center().x, floor_y - 0.055), -2.2), trim)      # paving
	var bays := maxi(roundi(r.size.x / 7.5), 1)
	var warm := _orb(Color(1.0, 0.72, 0.38))
	warm.set_shader_parameter("lit", 0.55)
	for i in bays + 1:
		var x := r.position.x + r.size.x * i / bays
		var g := _group(Vector2(x, r.position.y), h.z - 0.7)
		_add(CourseView.bevel(Vector3(0.95, r.size.y, 0.95), 0.12), Vector3(0, r.size.y * 0.5, 0), mat if h.style == "stone" else _dark, g)
		for y: float in [0.25, r.size.y - 0.35]: _add(CourseView.bevel(Vector3(1.35, 0.5, 1.3), 0.12), Vector3(0, y, 0), trim, g)
		if i == bays: continue
		var bay := _group(Vector2(x + r.size.x * 0.5 / bays, r.position.y + r.size.y * 0.60), h.z - 1.05)
		var rad := minf(r.size.x / bays * 0.22, r.size.y * 0.2)
		var rose := _add(_ring(rad * 0.86, rad * 1.10), Vector3.ZERO, trim, bay)
		rose.rotation.x = PI / 2.0
		if i % 2 == 0:
			_add(_tube(rad * 0.9, 0.12, -1.0, 40), Vector3(0, 0, -0.05), warm, bay).rotation.x = PI / 2.0
			for k in 4: _add(CourseView.bevel(Vector3(rad * 1.9, 0.10, 0.14), 0.03), Vector3(0, 0, 0.08), _dark, bay).rotation.z = k * PI / 4.0
			_lamp_light(bay, Vector3(0, 0, 2.4), Color(1.0, 0.74, 0.44), 3.4, 15.0)
		else:
			for k in 6:
				var blade := _add(CourseView.bevel(Vector3(rad * 0.9, 0.14, 0.12), 0.04), Vector3(cos(k * TAU / 6.0), sin(k * TAU / 6.0), 0.05) * rad * 0.45, trim, bay)
				blade.rotation.z = k * TAU / 6.0
			_add(_ball(rad * 0.2), Vector3.ZERO, trim, bay)

# ---------------------------------------------------------------- the ray

var _rays: Array[Dictionary] = []

## A great ray, its back just where the platform is. Nose towards +x.
func _ray(m: Dictionary) -> void:
	var half: float = m.half
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	const NX := 44
	const NZ := 40
	var nose := half + 0.45      # he can stand on all of it, so no more than that is drawn
	var rear := -half - 0.15
	for side: float in [1.0, -1.0]:      # his back, then his belly
		for i in NX + 1:
			var u := float(i) / NX
			var x := lerpf(rear, nose, u)
			var span := 6.4 * pow(sin(PI * pow(clampf(u, 0.001, 0.999), 0.80)), 0.72) * (1.0 - 0.25 * u) + 0.12
			for j in NZ + 1:
				var v := float(j) / NZ * 2.0 - 1.0
				var z := v * span
				var sweep := -pow(absf(v), 2.0) * 1.9 * (1.0 - u * 0.4)      # the wing tips trail
				var body := exp(-pow(z / 1.9, 2.0)) * sin(PI * clampf(u * 0.96 + 0.02, 0.0, 1.0))
				var thick := 0.10 * (1.0 - absf(v)) + body * (0.10 if side > 0.0 else 0.95)
				var y := side * thick - (0.10 if side > 0.0 else 0.0)
				st.set_uv(Vector2(u, absf(v)))
				st.add_vertex(Vector3(x + sweep, y, z))
	var row := NZ + 1
	for s in 2:
		var o := s * (NX + 1) * row
		for i in NX:
			for j in NZ:
				var a := o + i * row + j
				var q := [a, a + 1, a + row, a + 1, a + row + 1, a + row]
				if s == 0: q.reverse()
				for k: int in q: st.add_index(k)
	st.generate_normals()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://render/ray.gdshader")
	mat.set_shader_parameter("noise", Materials.noise())
	var g := Node3D.new()
	add_child(g)
	_add(st.commit(), Vector3.ZERO, mat, g)
	var tail := SurfaceTool.new()      # long and thin
	tail.begin(Mesh.PRIMITIVE_TRIANGLES)
	tail.set_smooth_group(0)
	for i in 31:
		var k := i / 30.0
		for j in 9:
			var a := TAU * j / 8.0
			var r := lerpf(0.30, 0.02, sqrt(k))
			tail.set_uv(Vector2(k, 0.0))
			tail.add_vertex(Vector3(rear + 0.7 - k * 8.5, -0.14 + sin(a) * r, cos(a) * r))
	for i in 30:
		for j in 8:
			var a := i * 9 + j
			for k: int in [a, a + 9, a + 1, a + 1, a + 9, a + 10]: tail.add_index(k)
	tail.generate_normals()
	_add(tail.commit(), Vector3.ZERO, mat, g)
	for z: float in [1.0, -1.0]:      # eyes on the sides of the head, and the two horns that guide the water in
		var eye := _add(_ball(0.17), Vector3(half + 0.35, 0.02, z * 1.32), Materials.crystal(Color(0.9, 1.0, 1.0), 0.8), g)
		eye.scale = Vector3(1.2, 0.9, 0.8)
		_add(_ball(0.095), Vector3(half + 0.42, 0.04, z * 1.45), _dark, g)
		var horn := _add(_tube(0.24, 1.7, 0.05, 14), Vector3(nose + 0.35, -0.22, z * 0.85), mat, g)
		horn.rotation = Vector3(0, z * 0.22, -PI / 2.0 - 0.12)
	_lamp_light(g, Vector3(0, -1.6, 2.2), Color(0.35, 0.9, 1.0), 1.1, 7.0)
	var start := 0.0      # it waits facing the way it will go
	for q: Vector2 in m.pts:
		if absf(q.x - m.pts[0].x) > 6.0: start = 0.0 if q.x > m.pts[0].x else PI; break
	_rays.append({m = m, node = g, was = Vector2.INF, tilt = 0.0, face = start, start = start})

func _swim(dt: float) -> void:
	for r in _rays:
		var c := w.terrain.chains[r.m.chain]
		var at := (c.pts[0] + c.pts[1]) * 0.5
		var n: Node3D = r.node
		n.position = path.to3(at)
		var way: Vector2 = c.vel
		if way.length() > 0.5:
			r.tilt = lerpf(r.tilt, clampf(way.y / maxf(absf(way.x), 2.0), -0.5, 0.5) * 0.22 * signf(way.x), 1.0 - exp(-3.0 * dt))
			if absf(way.x) > 0.3: r.face = lerpf(r.face, 0.0 if way.x > 0.0 else PI, 1.0 - exp(-3.5 * dt))
		elif at.distance_to(r.m.pts[0]) < 0.5: r.face = lerpf(r.face, r.start, 1.0 - exp(-2.0 * dt))
		n.rotation = Vector3(0, path.yaw(at.x) + r.face, r.tilt)

# ---------------------------------------------------------------- ground that gathers

## Broken slabs that hang scattered below, and fly together into a floor.
func _near(q: Dictionary) -> void:
	var c := w.terrain.chains[q.chain]
	var wide := c.pts[1].x - c.pts[0].x
	var g := _group(q.mid)
	var rock := Materials.stone("rock_tile_floor", 0.6, Color(0.46, 0.42, 0.62), false, true)
	var seam := _orb(Color(0.62, 0.42, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(q.mid.x * 31.0 + q.mid.y * 7.0)
	var bits := []
	var n := maxi(int(wide / 0.95), 2)
	for i in n:
		for j in 3:
			var size := Vector3(wide / n - 0.04, rng.randf_range(0.42, 0.95), 1.0)
			var at := Vector3(-wide * 0.5 + (i + 0.5) * wide / n, -size.y * 0.5, (j - 1) * 1.04)
			var b := _add(CourseView.bevel(size, 0.07), at, rock, g)
			var away := Vector3(rng.randf_range(-3.6, 3.6), rng.randf_range(-6.0, -1.4), rng.randf_range(-4.5, 1.0))
			bits.append([b, at, at + away, Vector3(rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5), rng.randf_range(-2.5, 2.5)), rng.randf() * 0.35])
	var glow := _add(CourseView.bevel(Vector3(wide * 0.94, 0.10, 2.7), 0.04), Vector3(0, -0.30, 0), seam, g)
	var l := _lamp_light(g, Vector3(0, 0.6, 1.6), Color(0.62, 0.45, 1.0), 0.0, 6.0)
	var k := [0.0]
	_tick.append(func(dt: float, _h: Vector3) -> void:
		if k[0] == 0.0 and not q.on and w.watch_at.distance_to(q.mid) > 40.0: return
		k[0] = move_toward(k[0], 1.0 if q.on else 0.0, dt * (4.2 if q.on else 1.7))
		for b: Array in bits:
			var e := smoothstep(b[4], minf(b[4] + 0.65, 1.0), k[0])
			var drift := Vector3(0, sin(w.time * 0.8 + b[4] * 20.0) * 0.18, 0) * (1.0 - e)
			b[0].position = (b[2] as Vector3).lerp(b[1], e) + drift
			b[0].rotation = b[3] * (1.0 - e)
			b[0].scale = Vector3.ONE * lerpf(0.62, 1.0, e)
		glow.scale = Vector3(k[0], 1, k[0]) + Vector3.ONE * 0.001
		l.light_energy = 1.4 * k[0] + 2.4 * k[0] * (1.0 - k[0]) * 4.0)

# ---------------------------------------------------------------- the grove, and the folded room

## A leaf seen from its stalk: long along +X, curling down at the sides and the tip.
static func leaf_mesh(long: float, wide: float, droop := 0.25) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 22
	const NZ := 12
	for i in NX + 1:
		var u := float(i) / NX
		var half := wide * 0.5 * pow(sin(PI * pow(clampf(u, 0.002, 0.998), 0.72)), 0.75) + 0.02
		for j in NZ + 1:
			var v := float(j) / NZ * 2.0 - 1.0
			st.set_uv(Vector2(u, absf(v)))
			st.add_vertex(Vector3((u - 0.5) * long, -droop * v * v * 0.8 - droop * pow(u, 3.0) + 0.05 * absf(sin(u * 28.0)) * absf(v), v * half))
	for i in NX:
		for j in NZ:
			var a := i * (NZ + 1) + j
			for k: int in [a, a + NZ + 1, a + 1, a + 1, a + NZ + 1, a + NZ + 2]: st.add_index(k)
	st.generate_normals()
	return st.commit()

## The vine he rides: it grows out of the wood behind, a broad leaf at its tip.
func _vine(m: Dictionary) -> void:
	var pts: Array = m.pts
	var long := Devices.length(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := int(long * 3.0)
	const SIDES := 10
	var line := PackedVector3Array()
	for i in n + 1:
		var s := long * i / n
		var p := (Devices.along(pts, maxf(s - 0.9, 0.0)) + Devices.along(pts, s) * 2.0 + Devices.along(pts, minf(s + 0.9, long))) / 4.0
		line.append(path.to3(p - Vector2(0, 0.42), -0.15 + sin(s * 0.55) * 0.35))
	for i in n + 1:
		var d := (line[mini(i + 1, n)] - line[maxi(i - 1, 0)]).normalized()
		var u := d.cross(Vector3.BACK).normalized()
		var v := d.cross(u)
		for k in SIDES + 1:
			var a := TAU * k / SIDES
			var out := u * cos(a) + v * sin(a)
			st.set_normal(out); st.set_tangent(Plane(d, 1.0)); st.set_uv(Vector2(float(k) / SIDES, long * i / n))
			st.add_vertex(line[i] + out * 0.34)
	for i in n:
		for k in SIDES:
			var a := i * (SIDES + 1) + k
			for q: int in [a, a + 1, a + SIDES + 1, a + 1, a + SIDES + 2, a + SIDES + 1]: st.add_index(q)
	var tint := _hue(0)
	var stem := _fx("vine", {noise = Materials.noise(), young = tint})
	_add(st.commit(), Vector3.ZERO, stem)
	var skin := _fx("leaf", {tint = tint, noise = Materials.noise(), glow = 0.35})
	var side: Array = []      # small leaves that open as it passes
	var little := leaf_mesh(1.3, 0.62, 0.3)
	for i in int(long / 1.5):
		var s := 1.0 + i * 1.5
		var at := line[clampi(int(s / long * n), 0, n)]
		var g := _add(little, at, skin)
		g.rotation = Vector3(0.3, PI * (i % 2) + (i * 0.7 - floorf(i * 0.7)) - 0.5, 0.35)
		g.scale = Vector3.ONE * 0.001
		side.append([g, s])
	var pad := _group(Devices.spot(w, m))
	var half: float = m.half
	for q: Array in [[0.0, 1.0, 0.0], [0.5, 0.62, -0.10], [-0.5, 0.62, -0.10]]:
		var l := _add(leaf_mesh(half * 2.0 + 0.5, 3.1 * q[1], 0.16), Vector3(0.1, q[2] + 0.03, q[0] * 1.2), skin, pad)
		l.rotation.y = q[0] * 0.7
	_lamp_light(pad, Vector3(0, -0.6, 0.8), tint, 1.4, 6.0)
	_tick.append(func(dt: float, _h: Vector3) -> void:
		var at := Devices.spot(w, m)
		pad.position = path.to3(at)
		pad.rotation = Vector3(0, path.yaw(at.x), sin(w.time * 1.3) * 0.02)
		stem.set_shader_parameter("grown", m.s + 0.3)
		for l: Array in side:
			var want := smoothstep(0.6, 3.0, m.s - l[1])
			l[0].scale = Vector3.ONE * maxf(lerpf(l[0].scale.x, want, 1.0 - exp(-5.0 * dt)), 0.001))

## Somewhere to hide from an eye: a mushroom broad enough to stand under.
func _canopy(r: Rect2) -> void:
	var g := _group(Vector2(r.get_center().x, r.position.y))
	var tint := _hue(1)
	var shape := Growth.mushroom(0)
	var box := shape.get_aabb()
	var high := minf(r.size.y, 4.4) + 1.0
	var n := _add(shape, Vector3(0, 0.0, -1.7), Growth.cap_skin(tint), g)
	n.scale = Vector3((r.size.x + 1.6) / box.size.x, high / box.end.y, 5.2 / box.size.z)
	n.position.x = -box.get_center().x * n.scale.x
	var l := _lamp_light(g, Vector3(0, high - 1.8, 0.6), tint, 1.2, 5.5)
	l.omni_attenuation = 1.3

## The four seams of a room that wraps round, until it comes unfolded.
func _seams() -> void:
	var r: Rect2 = w.wrap.rect
	var all: Array[ShaderMaterial] = []
	for k in 4:
		var flat := k < 2      # floor and ceiling, then the sides
		var long := r.size.x if flat else r.size.y
		var mat := _fx("fold", {tint = _hue(k / 2), size = Vector2(long, 3.4), noise = Materials.noise()})
		all.append(mat)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 16
		for i in n:
			for q: Vector2 in [Vector2(i, 0), Vector2(i + 1, 0), Vector2(i + 1, 1), Vector2(i, 0), Vector2(i + 1, 1), Vector2(i, 1)]:
				var a := q.x / n * long
				var b := q.y * 3.4
				var p: Vector2 = [Vector2(a, b), Vector2(a, r.size.y - b), Vector2(b, a), Vector2(r.size.x - b, a)][k]
				st.set_uv(Vector2(q.x / n, q.y))
				st.add_vertex(path.to3(r.position + p, 0.0))
		_add(st.commit(), Vector3.ZERO, mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var on := [1.0]
	_tick.append(func(dt: float, _h: Vector3) -> void:
		on[0] = move_toward(on[0], 0.0 if int(w.dials.get(w.wrap.id, 0)) >= w.wrap.need else 1.0, dt * 0.8)
		for m in all: m.set_shader_parameter("on", on[0]))
