class_name Voyage
extends Node3D
## Travel between worlds. Each world's square has a rocket to the next, and the next world hangs in
## the sky, locked. Every finished level shines a beam at it; the seventh breaks the lock and the
## rocket takes you there. Only pictures: the doors themselves are the sim's.

const HATCH := 3.1           # how high the way in is
const PAD_Z := -3.2
const SKY := Vector3(12.5, 6.4, -44.0)      # where the next world hangs, from the camera
const UP := Vector3(17.0, 16.0, -44.0)      # and while the camera is on the beams
const COLOURS := [Color(0.55, 0.85, 1.0), Color(0.55, 1.0, 0.80), Color(1.0, 0.82, 0.45), Color(0.85, 0.62, 1.0), Color(1.0, 0.50, 0.55), Color(0.70, 1.0, 0.45), Color(1.0, 0.66, 0.34)]
const HUES := [Color(0.45, 0.85, 1.0), Color(1.0, 0.65, 0.28), Color(0.50, 1.0, 0.42), Color(0.70, 0.42, 1.0), Color(1.0, 0.95, 0.80)]      # of what hangs in the sky
const LAST := Worlds.WORLDS - 1
signal go(level: int)
var doors := {}
var busy := false
var film := 0.0              # how much of the camera is ours
var film_at := Vector3.ZERO
var film_to := Vector3.ZERO
var hide_hero := false
var hero_at := Vector3.INF
var sound: Sfx
var shake: Callable
var say: Callable
var w: WorldSim
var path: CoursePath
var which := 0
var awake := false
var _rockets := {}           # level -> {node, plume, puff, lamp, base, pos}
var _lens: Array[Dictionary] = []
var _planet: Node3D
var _skin: ShaderMaterial
var _shield: MeshInstance3D
var _shield_mat: ShaderMaterial
var _pips: Array[MeshInstance3D] = []
var _shards: Array[MeshInstance3D] = []
var _bloom: MeshInstance3D
var _note: Label
var quiet := true      # no menu is open, so labels may show
var _zoom := 1.0
var _hit := 0.0
var _t := 0.0
var _steps: Array[Dictionary] = []
var _k := 0.0
var _want_film := 0.0
var _high := 0.0
var _lift := 0.0
var _yaw := INF
var _seat := Vector3.ZERO

func setup(world: WorldSim, p: CoursePath, home: int) -> void:
	w = world
	path = p
	which = home
	for q in w.portals:
		if q.level >= Worlds.WAY: _rockets[q.level] = _rocket(q)
		elif not Worlds.is_secret(q.level): _lenses(q)
	awake = w.portals.any(func(q: Dictionary) -> bool: return q.level == Worlds.WAY + which + 1 and q.open) if which < LAST else count() == Worlds.LEVELS
	if lit_before() < 127 and count() == Worlds.LEVELS: awake = false      # still to be shown
	_sky()

func count() -> int:
	return Worlds.finished(which)

## The beams already seen, one bit a level.
func lit_before() -> int:
	return (int(Save.data.beams) >> (which * Worlds.LEVELS)) & 127

# ---- building

func _mesh(m: Mesh, at: Vector3, mat: Material, up: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.position = at
	n.material_override = mat
	up.add_child(n)
	return n

static func _paint(c: Color, rough: float, metal: float, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	m.clearcoat_enabled = metal < 0.5
	m.clearcoat = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

## A shape turned on a lathe: points are (radius, height), from the bottom up.
static func lathe(pts: PackedVector2Array, sides := 40) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size():
		for k in sides + 1:
			var a := TAU * k / sides
			st.set_uv(Vector2(float(k) / sides, float(i) / (pts.size() - 1)))
			st.add_vertex(Vector3(cos(a) * pts[i].x, pts[i].y, sin(a) * pts[i].x))
	for i in pts.size() - 1:
		for k in sides:
			var a := i * (sides + 1) + k
			var b := a + sides + 1
			for n: int in [a, a + 1, b, a + 1, b + 1, b]: st.add_index(n)
	st.generate_normals()
	return st.commit()

func _rocket(q: Dictionary) -> Dictionary:
	var base := Node3D.new()
	add_child(base)
	base.position = path.to3(q.pos - Vector2(0, 0.45), PAD_Z)
	base.rotation.y = path.yaw(q.pos.x)
	var stone := Materials.stone("rock_tile_floor", 0.55)
	var gold := _paint(Color(0.92, 0.66, 0.30), 0.28, 0.95)
	var disc := CylinderMesh.new()
	disc.top_radius = 2.5; disc.bottom_radius = 2.8; disc.height = 0.5; disc.radial_segments = 48
	_mesh(disc, Vector3(0, 0.05, 0), stone, base)
	var ring := TorusMesh.new()
	ring.inner_radius = 2.28; ring.outer_radius = 2.42; ring.rings = 64
	_mesh(ring, Vector3(0, 0.31, 0), gold, base)
	var r := Node3D.new()
	base.add_child(r)
	r.position.y = 0.95
	r.scale = Vector3.ONE * 1.12
	var ivory := _paint(Color(0.93, 0.93, 0.90), 0.26, 0.05)
	var navy := _paint(Color(0.07, 0.13, 0.36), 0.22, 0.25)
	var hull := PackedVector2Array()
	for i in 25:      # fat in the middle, drawn to a point
		var y := i / 24.0
		hull.append(Vector2(1.02 * pow(sin(PI * (0.17 + 0.83 * y)), 0.72) if i < 24 else 0.0, y * 4.3))
	_mesh(lathe(hull.slice(0, 18)), Vector3.ZERO, ivory, r)
	_mesh(lathe(hull.slice(17)), Vector3.ZERO, navy, r)
	for i: int in [2, 17]:
		var band := TorusMesh.new()
		band.inner_radius = hull[i].x - 0.05; band.outer_radius = hull[i].x + 0.06; band.rings = 56
		_mesh(band, Vector3(0, hull[i].y, 0), gold, r)
	# the stern is closed: a plate across the hull, a nozzle with an inside, and the hot core up in it
	var steel := _paint(Color(0.16, 0.16, 0.20), 0.35, 0.9)
	var bell := steel.duplicate() as StandardMaterial3D
	bell.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh(lathe(PackedVector2Array([Vector2(0.62, -0.42), Vector2(0.50, -0.16), Vector2(0.42, 0.06)])), Vector3.ZERO, bell, r)
	var plate := CylinderMesh.new()
	plate.top_radius = hull[0].x + 0.01; plate.bottom_radius = hull[0].x - 0.03; plate.height = 0.08; plate.radial_segments = 40
	_mesh(plate, Vector3(0, 0.02, 0), steel, r)
	var core := CylinderMesh.new()
	core.top_radius = 0.40; core.bottom_radius = 0.40; core.height = 0.04; core.radial_segments = 32
	_mesh(core, Vector3(0, -0.06, 0), CourseView.glow(Color(1.0, 0.52, 0.18), 1.6), r)
	var tip := SphereMesh.new()
	tip.radius = 0.09; tip.height = 0.18
	_mesh(tip, Vector3(0, 4.36, 0), CourseView.glow(Color(1.0, 0.80, 0.42), 3.0), r)
	# the way in: a round window with a gold rim, warm inside
	var pane := CylinderMesh.new()
	pane.top_radius = 0.44; pane.bottom_radius = 0.44; pane.height = 0.10; pane.radial_segments = 40
	var glass := _paint(Color(1.0, 0.78, 0.45) if q.open else Color(0.10, 0.14, 0.22), 0.08, 0.1, 1.5 if q.open else 0.0)
	_mesh(pane, Vector3(0, 2.05, 0.98), glass, r).rotation.x = PI / 2.0
	var rim := TorusMesh.new()
	rim.inner_radius = 0.42; rim.outer_radius = 0.56; rim.rings = 48
	_mesh(rim, Vector3(0, 2.05, 1.02), gold, r).rotation.x = PI / 2.0
	for i in 3:      # fins that are also its feet
		var a := TAU * i / 3.0 + PI / 2.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var o: Array[Vector2] = [Vector2(0.78, 1.55), Vector2(1.36, 0.75), Vector2(1.62, -0.62), Vector2(1.42, -0.62), Vector2(1.10, 0.05), Vector2(0.66, 0.20)]
		for s: float in [-1.0, 1.0]:
			for k: int in [1, 2, 3, 4]:
				var tri := [o[0], o[k], o[k + 1]] if s > 0.0 else [o[0], o[k + 1], o[k]]
				for v: Vector2 in tri: st.add_vertex(Vector3(v.x, v.y, 0.06 * s))
		for k in 6:
			var p0 := o[k]; var p1 := o[(k + 1) % 6]
			for v: Vector3 in [Vector3(p0.x, p0.y, 0.06), Vector3(p0.x, p0.y, -0.06), Vector3(p1.x, p1.y, 0.06), Vector3(p1.x, p1.y, 0.06), Vector3(p0.x, p0.y, -0.06), Vector3(p1.x, p1.y, -0.06)]: st.add_vertex(v)
		st.generate_normals()
		var fin := navy.duplicate() as StandardMaterial3D
		fin.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mesh(st.commit(), Vector3.ZERO, fin, r).rotation.y = a
	var fire := ShaderMaterial.new()
	fire.shader = load("res://render/plume.gdshader")
	fire.set_shader_parameter("noise", Materials.noise())
	var flame := _mesh(lathe(PackedVector2Array([Vector2(0.50, 0.0), Vector2(0.62, -0.7), Vector2(0.50, -1.8), Vector2(0.28, -3.1), Vector2(0.02, -4.2)])), Vector3(0, -0.36, 0), fire, r)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.scale = Vector3.ONE * 0.001
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.30)
	l.light_energy = 0.0
	l.omni_range = 16.0
	l.position = Vector3(0, -0.8, 1.2)
	r.add_child(l)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.80, 0.50)
	lamp.light_energy = 2.2 if q.open else 0.3
	lamp.omni_range = 7.0
	lamp.position = Vector3(0, 2.2, 2.6)
	base.add_child(lamp)
	var puff := _smoke()
	base.add_child(puff)
	return {node = r, base = base, flame = flame, fire = fire, glow = l, lamp = lamp, glass = glass, puff = puff, pos = q.pos, power = 0.0}

static func _smoke() -> GPUParticles3D:
	var g := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = 0.9; m.emission_ring_inner_radius = 0.2; m.emission_ring_height = 0.2
	m.direction = Vector3(0, 0.25, 0)
	m.radial_velocity_min = 3.0; m.radial_velocity_max = 8.0
	m.initial_velocity_min = 0.3; m.initial_velocity_max = 1.4
	m.spread = 60.0
	m.gravity = Vector3(0, 0.5, 0)
	m.damping_min = 2.0; m.damping_max = 4.0
	m.scale_min = 1.0; m.scale_max = 2.8
	m.angle_max = 360.0
	var grow := CurveTexture.new()
	var c := Curve.new()
	c.add_point(Vector2(0, 0.3)); c.add_point(Vector2(1, 1.0))
	grow.curve = c
	m.scale_curve = grow
	var fade := GradientTexture1D.new()
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.12, 0.45, 1.0])
	gr.colors = PackedColorArray([Color(1.0, 0.72, 0.42, 0.0), Color(1.0, 0.82, 0.62, 0.5), Color(0.72, 0.74, 0.82, 0.30), Color(0.6, 0.64, 0.75, 0.0)])
	fade.gradient = gr
	m.color_ramp = fade
	g.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.5
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _soft()
	mat.proximity_fade_enabled = true
	quad.material = mat
	g.draw_pass_1 = quad
	g.amount = 110
	g.lifetime = 2.2
	g.emitting = false
	g.position = Vector3(0, 0.45, 0)
	g.visibility_aabb = AABB(Vector3(-14, -3, -14), Vector3(28, 14, 28))
	return g

static func _soft() -> GradientTexture2D:
	var t := GradientTexture2D.new()
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5); t.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	t.gradient = g
	return t

## The lens on top of a level's door that its beam comes out of.
func _lenses(q: Dictionary) -> void:
	var i: int = q.level % Worlds.PER
	var done: bool = not Save.level(q.level).is_empty()
	var seen: bool = done and (lit_before() >> i) & 1 == 1
	var n := Node3D.new()
	add_child(n)
	n.position = path.to3(q.pos + Vector2(-3.7, 3.7), -2.6)
	n.rotation.y = path.yaw(q.pos.x)
	var brass := _paint(Color(0.92, 0.66, 0.30), 0.28, 0.95)
	var pole := CylinderMesh.new()
	pole.top_radius = 0.09; pole.bottom_radius = 0.17; pole.height = 4.1
	_mesh(pole, Vector3(0, -2.3, 0), _paint(Color(0.12, 0.14, 0.22), 0.35, 0.8), n)
	for h: float in [-0.45, -3.9]:
		var knob := SphereMesh.new()
		knob.radius = 0.26; knob.height = 0.30
		_mesh(knob, Vector3(0, h, 0), brass, n)
	var cup := TorusMesh.new()
	cup.inner_radius = 0.24; cup.outer_radius = 0.40; cup.rings = 32
	_mesh(cup, Vector3(0, -0.16, 0), brass, n)
	var gem := _mesh(CourseView.gem_mesh(), Vector3(0, 0.22, 0), null, n)
	gem.scale = Vector3.ONE * 0.85
	var m := ShaderMaterial.new()
	m.shader = load("res://render/beam.gdshader")
	m.set_shader_parameter("tint", COLOURS[i])
	m.set_shader_parameter("power", 1.0)
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0; tube.bottom_radius = 1.0; tube.height = 1.0
	tube.radial_segments = 20; tube.rings = 1
	tube.cap_top = false; tube.cap_bottom = false
	var beam := _mesh(tube, Vector3.ZERO, m, self)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.custom_aabb = AABB(Vector3.ONE * -200.0, Vector3.ONE * 400.0)
	var lamp := OmniLight3D.new()
	lamp.light_color = COLOURS[i]
	lamp.omni_range = 6.0
	n.add_child(lamp)
	var l := {i = i, node = n, gem = gem, beam = beam, mat = m, lamp = lamp, done = done, reach = 1.0 if seen else 0.0, heat = 0.0}
	_lens.append(l)
	_glow(l)

func _glow(l: Dictionary) -> void:
	var on: bool = l.reach > 0.0 or l.heat > 0.0
	l.gem.material_override = Materials.crystal(COLOURS[l.i] if on else Color(0.22, 0.26, 0.34), 3.0 if on else 0.25)

func _sky() -> void:
	_planet = Node3D.new()
	add_child(_planet)
	var kind := which + 1
	var ball := SphereMesh.new()
	ball.radius = 3.3; ball.height = 6.6; ball.radial_segments = 64; ball.rings = 32
	_skin = ShaderMaterial.new()
	_skin.shader = load("res://render/planet.gdshader")
	_skin.set_shader_parameter("noise", Materials.noise())
	_skin.set_shader_parameter("kind", kind)
	_skin.set_shader_parameter("wake", 1.0 if awake else 0.0)
	_mesh(ball, Vector3.ZERO, _skin, _planet)
	var hue: Color = HUES[which]
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE * 17.0
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.disable_fog = true
	hm.albedo_texture = _soft()
	hm.albedo_color = Color(hue, 0.55)
	_bloom = _mesh(halo, Vector3(0, 0, -1.0), hm, _planet)
	_bloom.scale = Vector3.ONE * (1.0 if awake else 0.55)
	var cage := SphereMesh.new()
	cage.radius = 4.1; cage.height = 8.2; cage.radial_segments = 64; cage.rings = 32
	_shield_mat = ShaderMaterial.new()
	_shield_mat.shader = load("res://render/shield.gdshader")
	_shield_mat.set_shader_parameter("tint", Color(1.0, 0.36, 0.30) if which < LAST else Color(0.55, 0.50, 0.65))
	_shield = _mesh(cage, Vector3.ZERO, _shield_mat, _planet)
	_shield.visible = not awake
	for i in Worlds.LEVELS:      # one lamp on the lock for each level
		var a := PI * (0.5 - 0.13 * (i - 3))
		var g := _mesh(CourseView.gem_mesh(), Vector3(cos(a), sin(a), 0) * 5.0 + Vector3(0, 0, 0.6), null, _planet)
		g.scale = Vector3.ONE * 1.25
		_pips.append(g)
	var dark := _paint(Color(0.32, 0.36, 0.46), 0.3, 0.6)
	dark.disable_fog = true
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 46:
		var tri := PrismMesh.new()
		tri.size = Vector3(r.randf_range(0.4, 1.3), r.randf_range(0.4, 1.4), 0.10)
		var s := _mesh(tri, Vector3.ZERO, dark, _planet)
		s.set_meta("way", Vector3(r.randfn(), r.randfn(), r.randfn() + 0.4).normalized())
		s.set_meta("fast", r.randf_range(4.0, 15.0))
		s.hide()
		_shards.append(s)
	var over := CanvasLayer.new()
	add_child(over)
	_note = Label.new()
	_note.add_theme_font_override("font", Hud.font(600))
	_note.add_theme_font_size_override("font_size", 26)
	_note.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_note.add_theme_constant_override("shadow_outline_size", 7)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.modulate.a = 0.0
	over.add_child(_note)
	_refresh()

## Lamps, cracks and words follow how many beams have landed.
func _refresh() -> void:
	var n := 0
	for l in _lens:
		var on: bool = l.reach >= 1.0
		n += 1 if on else 0
		_pips[l.i].material_override = Materials.crystal(COLOURS[l.i] if on else Color(0.20, 0.22, 0.30), 3.0 if on else 0.2)
		_pips[l.i].visible = not awake
	_skin.set_shader_parameter("crack", n / float(Worlds.LEVELS))
	var name: String = Worlds.NAMES[which + 1] if which < LAST else "The first star"
	_note.text = name if awake else "%s\n%d of %d lights" % [name, n, Worlds.LEVELS]

# ---- the shows, each a list of steps

func _step(secs: float, during: Callable = Callable(), first: Callable = Callable(), last: Callable = Callable()) -> void:
	_steps.append({secs = secs, during = during, first = first, last = last, begun = false})

## Anything to show on arriving in a world's square. True if a show has begun.
func welcome() -> bool:
	var fresh: Array[Dictionary] = []
	for l in _lens:
		if l.done and l.reach < 1.0: fresh.append(l)
	var door := _hidden()
	if not door.is_empty(): _trail(door)
	var show := not door.is_empty() and not (int(Save.data.shown) >> which) & 1
	if fresh.is_empty() and not show: return false
	if fresh.is_empty():
		_reveal(door)
		return true
	busy = true
	film = 0.0
	_want_film = 1.0
	var many := fresh.size() > 2
	for l in fresh:
		_fire(l, many)
	if count() == Worlds.LEVELS: _unlock()
	else:
		_step(1.3, func(_x: float) -> void: _look_sky())
		_step(0.1, Callable(), func() -> void: _want_film = 0.0)
	if show: _reveal(door)
	return true

## The secret level's door, if it is open and he has never been through it.
func _hidden() -> Dictionary:
	for q in w.portals:
		if q.get("hidden", false) and q.open and Save.level(q.level).is_empty(): return q
	return {}

## The camera leaves him, climbs to where nothing was, and the door burns itself into the air.
func _reveal(q: Dictionary) -> void:
	var n: Node3D = doors[q.level]
	var b := Basis(Vector3.UP, n.rotation.y)
	var at := n.position
	var tint: Color = COLOURS[which % COLOURS.size()]
	var light := OmniLight3D.new()
	light.light_color = tint; light.omni_range = 16.0; light.light_energy = 0.0
	n.get_parent().add_child(light)
	light.position = at + b * Vector3(0, 0, 2.0)
	n.scale = Vector3.ONE * 0.001
	busy = true
	film = 0.0
	_want_film = 1.0
	_high = 0.0
	var eye := func(k: float) -> void:
		film_at = at + b * Vector3(lerpf(-7.0, 1.5, smoothstep(0.0, 1.0, k)), lerpf(-3.5, 0.6, smoothstep(0.0, 1.0, k)), lerpf(18.0, 14.0, smoothstep(0.0, 1.0, k)))
		film_to = at + Vector3(0, 2.0, 0)
	_step(1.6, func(k: float) -> void:
		eye.call(k * 0.5)
		light.light_energy = k * k * 9.0)
	_step(0.8, func(k: float) -> void:      # it opens a touch too wide, then settles
		eye.call(0.5 + k * 0.2)
		n.scale = Vector3.ONE * maxf(1.0 + 1.7 * pow(k - 1.0, 3.0) + 0.7 * pow(k - 1.0, 2.0), 0.001)
		n.rotation.z = (1.0 - k) * (1.0 - k) * 2.4
		light.light_energy = 9.0 + 16.0 * (1.0 - k),
		func() -> void:
			_play(&"unlock")
			_bump(0.7)
			_puff(at + b * Vector3(0, 0, 0.6), tint))
	_step(2.6, func(k: float) -> void:
		eye.call(0.7 + k * 0.3)
		light.light_energy = lerpf(9.0, 3.0, k),
		func() -> void: say.call("Secret level open", Worlds.name(q.level)))
	_step(1.5, func(k: float) -> void:      # back down along the way up to it
		var p := _way(q, 1.0 - k)
		film_to = path.to3(p)
		film_at = film_to + b * Vector3(1.0, 1.4, 11.0))
	_step(0.1, Callable(), Callable(), func() -> void:
		_want_film = 0.0
		Save.data.shown = int(Save.data.shown) | 1 << which
		Save.store())

func _puff(at: Vector3, tint: Color) -> void:
	var g := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.BACK
	m.emission_ring_radius = 2.5; m.emission_ring_inner_radius = 2.0; m.emission_ring_height = 0.1
	m.spread = 180.0
	m.initial_velocity_min = 1.0; m.initial_velocity_max = 7.0
	m.radial_velocity_min = 1.0; m.radial_velocity_max = 5.0
	m.gravity = Vector3(0, -2.0, 0)
	m.damping_min = 1.5; m.damping_max = 3.0
	m.scale_min = 0.3; m.scale_max = 1.2
	var fade := CurveTexture.new()
	var c := Curve.new()
	c.add_point(Vector2(0, 1)); c.add_point(Vector2(1, 0))
	fade.curve = c
	m.scale_curve = fade
	g.process_material = m
	var s := SphereMesh.new()
	s.radius = 0.06; s.height = 0.12; s.radial_segments = 8; s.rings = 4
	s.material = CourseView.glow(tint, 5.0)
	g.draw_pass_1 = s
	g.amount = 260; g.lifetime = 1.8; g.one_shot = true; g.explosiveness = 0.96
	g.position = at
	add_child(g)
	g.restart()

## From the ground to the hidden door, by the ledges.
func _way(q: Dictionary, k: float) -> Vector2:
	var o: Vector2 = q.pos
	var pts: Array = [o + Vector2(-13.5, -8.0), o + Vector2(-9.0, -1.4), o + Vector2(-6.5, -2.6), o + Vector2(-3.5, 2.2), o + Vector2(0, 1.2)]
	return Devices.along(pts, k * Devices.length(pts))

var _motes: Array[MeshInstance3D] = []

## Until he has been in, small lights run up the ledges to it, and a shaft of light stands over it.
func _trail(q: Dictionary) -> void:
	if not _motes.is_empty(): return
	var tint: Color = COLOURS[which % COLOURS.size()]
	for i in 16:
		var n := _mesh(CourseView.gem_mesh(), path.to3(_way(q, i / 15.0), 0.2), CourseView.glow(tint, 3.0), self)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_motes.append(n)
	var shaft := CylinderMesh.new()
	shaft.bottom_radius = 2.3; shaft.top_radius = 3.4; shaft.height = 44.0; shaft.cap_top = false; shaft.cap_bottom = false; shaft.radial_segments = 40
	var m := ShaderMaterial.new()
	m.shader = load("res://render/beam.gdshader")
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("power", 0.16)
	_mesh(shaft, path.to3(q.pos + Vector2(0, 24.0), -2.6), m, self)

func _fire(l: Dictionary, quickly: bool) -> void:
	_step(0.55 if quickly else 0.9, func(x: float) -> void:
			l.heat = x
			_look_lens(l, 0.0),
		func() -> void:
			l.heat = 0.01
			_glow(l)
			_play(&"charge"))
	_step(0.40, func(x: float) -> void:
			l.reach = minf(x, 0.999)
			_look_lens(l, x),
		func() -> void: _play(&"laser"),
		func() -> void:
			l.reach = 1.0
			l.heat = 0.0
			_hit = 1.0
			Save.data.beams = int(Save.data.beams) | 1 << (which * Worlds.LEVELS + l.i)
			Save.store()
			_play(&"moonstone")
			_bump(0.45)
			_refresh())
	_step(0.35 if quickly else 1.0, func(_x: float) -> void: _look_lens(l, 1.0))

## All five: the lock gives way.
func _unlock() -> void:
	_step(1.7, func(x: float) -> void:
			for l in _lens: l.heat = x * 1.6
			_hit = maxf(_hit, x * (0.6 + 0.4 * sin(_t * 30.0)))
			_zoom = 1.0 + x * 0.35
			_bump(0.15 + x * 0.35)
			_look_sky(),
		func() -> void: _play(&"boss_warn"))
	_step(2.6, func(x: float) -> void:
			var out := 1.0 - pow(1.0 - x, 3.0)
			_shield_mat.set_shader_parameter("burst", smoothstep(0.0, 0.35, x))
			_skin.set_shader_parameter("wake", smoothstep(0.0, 0.5, x))
			_bloom.scale = Vector3.ONE * (1.0 + 2.6 * sin(PI * minf(x * 1.6, 1.0)))
			for l in _lens: l.heat = 1.6 * (1.0 - x)
			for s in _shards:
				s.position = s.get_meta("way") * (3.8 + s.get_meta("fast") * out)
				s.rotation = s.get_meta("way") * (x * 14.0)
				s.scale = Vector3.ONE * (1.0 - smoothstep(0.55, 1.0, x))
			_look_sky(),
		func() -> void:
			awake = true
			_refresh()
			for s in _shards: s.show()
			_play(&"unlock")
			_bump(1.0)
			if say.is_valid(): say.call(Worlds.NAMES[which + 1] if which < LAST else "The first star is alight", "World %d is open" % (which + 2) if which < LAST else "Every level of every world is finished"),
		func() -> void:
			_shield.hide()
			_zoom = 1.0
			for s in _shards: s.hide())
	if which == LAST:
		_step(0.6, Callable(), func() -> void: _want_film = 0.0)
		return
	var level := Worlds.WAY + which + 1
	var r: Dictionary = _rockets[level]
	_step(1.3, func(x: float) -> void:
			r.lamp.light_energy = 0.3 + 1.9 * x
			_look_rocket(r),
		func() -> void:
			r.glass.albedo_color = Color(1.0, 0.78, 0.45)
			r.glass.emission_enabled = true
			r.glass.emission = Color(1.0, 0.78, 0.45)
			r.glass.emission_energy_multiplier = 1.5
			_seat = r.base.global_position + r.base.global_basis * Vector3(-3.4, 0.5, 3.0)
			hero_at = _seat
			_play(&"power"))
	_board(level)

## Climb in, light the engine, go.
func launch(level: int, from: Vector3) -> void:
	busy = true
	_want_film = 1.0
	_seat = from
	hero_at = from
	_board(level)

func _board(level: int) -> void:
	var r: Dictionary = _rockets[level]
	_step(0.75, func(x: float) -> void:
			hero_at = _seat.lerp(_door(r), x) + Vector3.UP * sin(PI * x) * 1.6
			_look_rocket(r),
		func() -> void: _play(&"jump"),
		func() -> void:
			hide_hero = true
			_play(&"grab"))
	_step(1.15, func(x: float) -> void:
			r.power = 0.45 * x
			r.node.position.x = sin(_t * 71.0) * 0.03 * x
			r.node.rotation.z = sin(_t * 47.0) * 0.008 * x
			_bump(0.15 + 0.25 * x)
			_look_rocket(r),
		func() -> void:
			r.puff.emitting = true
			_play(&"launch"))
	_step(1.5, func(x: float) -> void:
			r.power = 0.45 + 0.55 * minf(x * 4.0, 1.0)
			r.node.position.y = 0.95 + 26.0 * x * x
			_bump(0.55 * (1.0 - x * 0.6))
			_look_rocket(r),
		Callable(), func() -> void:
			r.puff.emitting = false
			go.emit(level))
	_step(3.0, func(x: float) -> void:
			r.node.position.y = 26.95 + 90.0 * x
			_look_rocket(r))

## Coming down beside the rocket that leads back to `level`.
func arrive(level: int) -> void:
	if not _rockets.has(level): return
	busy = true
	film = 1.0
	_want_film = 1.0
	hide_hero = true
	var r: Dictionary = _rockets[level]
	_seat = r.base.global_position + r.base.global_basis * Vector3(3.0, 0.0, 0.0)
	hero_at = _door(r)
	r.node.position.y = 24.0
	_look_rocket(r)
	film_at = _rocket_eye(r)
	_step(2.5, func(x: float) -> void:
			var left := 1.0 - x
			r.node.position.y = 0.95 + 24.0 * left * left * left
			r.power = 0.95 - 0.35 * x
			r.puff.emitting = x > 0.45
			if x > 0.45: _bump(0.30)
			_look_rocket(r),
		func() -> void: _play(&"touchdown"),
		func() -> void:
			r.puff.emitting = false
			r.power = 0.0
			_bump(0.6))
	_step(0.45, func(_x: float) -> void: _look_rocket(r))
	_step(0.7, func(x: float) -> void:
			hero_at = _door(r).lerp(_ground, x) + Vector3.UP * sin(PI * x) * 1.3
			_look_rocket(r),
		func() -> void:
			hide_hero = false
			_want_film = 0.0
			_play(&"jump"),
		func() -> void: _play(&"land"))

var _ground := Vector3.ZERO      # where the hero will stand when the show is over

func _door(r: Dictionary) -> Vector3:
	return r.base.global_position + r.base.global_basis * Vector3(0, HATCH, 1.3)

# ---- where to look from

func _rocket_eye(r: Dictionary) -> Vector3:
	return r.base.global_position + r.base.global_basis * Vector3(-1.5, 3.2, 14.5)

func _look_rocket(r: Dictionary) -> void:
	_high = 0.0
	film_at = _rocket_eye(r)
	film_to = r.base.global_position + r.base.global_basis * Vector3(0, r.node.position.y + 1.9, 0)

func _look_lens(l: Dictionary, x: float) -> void:
	var b := Basis(Vector3.UP, path.yaw(path_x(l)))
	_high = 1.0
	film_at = l.node.global_position + b * Vector3(3.0, -1.0, 13.0)
	film_to = l.node.global_position + b * Vector3(4.0 + x, 2.2 + 1.2 * x, 0)

func _look_sky() -> void:
	var l: Dictionary = _lens[4]
	var b := Basis(Vector3.UP, path.yaw(path_x(l)))
	film_at = l.node.global_position + b * Vector3(-3.0, 1.0, 13.0)
	_high = 1.0
	film_to = film_at + b * Vector3(UP.x * 0.90, UP.y * 0.90, UP.z)

func path_x(l: Dictionary) -> float:
	for q in w.portals:
		if q.level == which * Worlds.PER + l.i: return q.pos.x
	return 0.0

## The far world's name and progress, kept under it and always sharp.
func label(cam: Camera3D, on: bool) -> void:
	var at := _planet.global_position - cam.global_basis.y * 5.7 * _zoom
	var seen := on and not cam.is_position_behind(at) and (film < 0.05 or _steps.is_empty() or not hide_hero)
	_note.visible = quiet
	_note.modulate.a = move_toward(_note.modulate.a, 0.95 if seen else 0.0, get_process_delta_time() * 3.0)
	if seen: _note.position = cam.unproject_position(at) - Vector2(_note.size.x * 0.5, 0)

func _play(n: StringName) -> void:
	if sound: sound.play(n)

func _bump(a: float) -> void:
	if shake.is_valid(): shake.call(a)

## Hurry through the lights; the flight itself is short enough.
func skip() -> void:
	if film > 0.5 and _steps.size() > 0 and _steps[0].secs < 2.9: _k = maxf(_k, _steps[0].secs - 0.02)

func update(dt: float, cam: Camera3D, x: float, ground: Vector3) -> void:
	_t += dt
	_ground = ground
	_hit = move_toward(_hit, 0.0, dt * 1.8)
	for i in _motes.size():
		var lit := pow(0.5 + 0.5 * cos(_t * 3.4 - i * 0.55), 6.0)
		_motes[i].scale = Vector3.ONE * (0.10 + 0.22 * lit)
		_motes[i].rotation.y = _t * 2.0 + i
	if busy:
		if _steps.is_empty():
			if film <= 0.02:
				busy = false
				hero_at = Vector3.INF
				film = 0.0
		else:
			var s: Dictionary = _steps[0]
			if not s.begun:
				s.begun = true
				_k = 0.0
				if s.first.is_valid(): s.first.call()
			_k += dt
			if s.during.is_valid(): s.during.call(clampf(_k / s.secs, 0.0, 1.0))
			if _k >= s.secs:
				_steps.pop_front()
				if s.last.is_valid(): s.last.call()
	film = move_toward(film, _want_film, dt * 1.5)
	for r: Dictionary in _rockets.values():
		r.flame.scale = Vector3(1, 1.0 + 0.12 * sin(_t * 50.0), 1) * maxf(r.power, 0.001)
		r.flame.visible = r.power > 0.01
		r.fire.set_shader_parameter("power", 0.6 + r.power)
		r.glow.light_energy = r.power * 9.0
	# the far world keeps its place in the sky as you walk, like anything very far off
	var facing := path.yaw(x)
	if film > 0.0 and film_at != Vector3.ZERO:
		var out := film_to - film_at
		facing = lerp_angle(facing, atan2(-out.x, -out.z) + (atan2(UP.x, -UP.z) * 0.6 if _high > 0.5 else 0.0), smoothstep(0.0, 1.0, film))
	_yaw = facing if _yaw == INF else lerp_angle(_yaw, facing, 1.0 - exp(-7.0 * dt))
	_lift = lerpf(_lift, _high * film, 1.0 - exp(-7.0 * dt))
	var b := Basis(Vector3.UP, _yaw)
	_planet.global_position = cam.global_position + b * SKY.lerp(UP, _lift)
	_planet.global_basis = b.scaled(Vector3.ONE * _zoom)
	_planet.get_child(0).rotation.y = _t * 0.05
	_shield.rotation = Vector3(0.2, -_t * 0.08, 0.1)
	_shield_mat.set_shader_parameter("hit", _hit)
	var far := _planet.global_position
	for l in _lens:
		l.beam.visible = l.reach > 0.0
		l.lamp.light_energy = (1.6 if l.reach > 0.0 else 0.0) + l.heat * 5.0
		l.gem.rotation.y = _t * 1.3
		if l.reach <= 0.0: continue
		var a: Vector3 = l.gem.global_position
		var to: Vector3 = a.lerp(far + (a - far).normalized() * 3.3, l.reach)
		var d := to - a
		var up := d.normalized()
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		var fat: float = 0.10 * (1.0 + l.heat * 1.4)
		l.beam.global_transform = Transform3D(Basis(side * fat, d, side.cross(up) * fat), (a + to) * 0.5)
		l.mat.set_shader_parameter("power", 1.1 + l.heat)
