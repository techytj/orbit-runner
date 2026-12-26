class_name RideView
extends CreatureView
## The moon-ram: skinned model, code-driven gallop, real fur.

var hero: Hero
var sim: PlayerSim
var first: Hero
var friend: Hero      # the second player, when there is one
var _sk: Skeleton3D
const PACE := 6.6            # how far its legs turn for each metre at a walk, so a hoof on the ground stays put
var _bn := {}
var _rs := {}
var _pose := {}
var _coat: ShaderMaterial
var _wave: MeshInstance3D
var _wave_mat: ShaderMaterial
var _tilt: Node3D
var _ph := 0.0
var _clock := 0.0
var _speed := 0.0
var _last := Vector2.ZERO
var _low := 0.0
var _foot := 0.0
var _power := 0.0
var _seat_rest := Vector3.ZERO

func _ready() -> void:
	_tilt = Node3D.new()
	add_child(_tilt)
	var m: Node3D = load("res://art/models/ride.glb").instantiate()
	m.position.y = -PlayerSim.R
	_tilt.add_child(m)
	_sk = m.find_children("*", "Skeleton3D", true, false)[0]
	for i in _sk.get_bone_count():
		var n := _sk.get_bone_name(i).replace(".", "_")
		var up := _sk.get_bone_parent(i)
		_bn[n] = i
		_rs[n] = [_sk.get_bone_global_rest(up).basis.orthonormalized() if up >= 0 else Basis(), _sk.get_bone_rest(i).basis.orthonormalized()]
		_pose[n] = Vector3.ZERO
	_foot = _sk.get_bone_global_rest(_bn.fore_c_L).origin.y
	_seat_rest = _sk.get_bone_global_rest(_bn.spine).origin
	_coat = Fur.coat(16, {})
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if "Fur" in n.name:
			n.material_override = _coat
			n.extra_cull_margin = 0.5
	var s := SphereMesh.new()
	s.radius = 0.95; s.height = 2.6
	_wave_mat = ShaderMaterial.new()
	_wave_mat.shader = load("res://render/ram.gdshader")
	_wave = MeshInstance3D.new()
	_wave.mesh = s
	_wave.material_override = _wave_mat
	_wave.rotation.z = -PI / 2.0
	_wave.position = Vector3(0.45, 0.35, 0)
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wave)

func _turn(b: String, a: Vector3) -> void:
	var pb: Basis = _rs[b][0]
	var q := Quaternion(Vector3.BACK, a.z) * Quaternion(Vector3.UP, a.y) * Quaternion(Vector3.RIGHT, a.x)
	_sk.set_bone_pose_rotation(_bn[b], (pb.inverse() * Basis(q) * pb * (_rs[b][1] as Basis)).orthonormalized().get_rotation_quaternion())

func update(path: CoursePath, dt: float) -> void:
	if friend and not friend.p.ride.is_empty() and is_same(friend.p.ride, c):
		hero = friend; sim = friend.p
	elif first:
		hero = first; sim = first.p
	_clock += dt
	dt = minf(dt, 0.05)
	var ridden: bool = c.state == "held" and hero != null and is_same(sim.ride, c)
	var ground := true
	var vy := 0.0
	var fast: float
	if ridden:
		fast = sim.speed()
		ground = sim.mode == PlayerSim.GROUND
		vy = sim.vel.dot(sim.up) if not ground else 0.0
		transform = Transform3D(hero.global_basis.orthonormalized(), hero.global_position)
		visible = hero._model.visible
	else:
		visible = c.alive
		fast = minf(absf(c.pos.x - _last.x) / maxf(dt, 0.001), 14.0)      # its legs go as fast as it really does
		position = position.lerp(path.to3(c.pos), 1.0 - exp(-40.0 * dt)) if position.distance_to(path.to3(c.pos)) < 3.0 else path.to3(c.pos)
		_yaw = lerp_angle(_yaw, path.yaw(c.pos.x) + (-0.42 if c.dir > 0.0 else PI + 0.42), 1.0 - exp(-12.0 * dt))
		rotation = Vector3(0, _yaw, 0)
	_last = c.pos
	_speed = lerpf(_speed, fast, 1.0 - exp(-12.0 * dt))
	var ram := ridden and sim.ram > 0.0
	_power = move_toward(_power, 1.0 if ram else 0.0, dt * (12.0 if ram else 3.5))
	Fur.tell(_coat, "power", _power)
	Fur.tell(_coat, "drag", Vector3(-clampf(_speed / 14.0, 0.0, 1.3), clampf(-vy * 0.03, -0.3, 0.6), 0))
	_wave_mat.set_shader_parameter("power", _power)
	_wave.visible = _power > 0.01
	_ph = fmod(_ph + minf(_speed * PACE, maxf(_speed * lerpf(2.4, 1.55, smoothstep(6.5, 9.5, _speed)), 11.0)) * dt, TAU)

	var w := {}
	for b: String in _pose: w[b] = Vector3.ZERO
	var k := clampf(_speed / 6.0, 0.0, 1.0)
	var run := smoothstep(6.5, 9.5, _speed)
	var go := smoothstep(0.03, 0.25, _speed)      # however slow, it steps
	var trot := smoothstep(2.0, 5.0, _speed)
	var br := sin(_clock * 1.9)
	if ground:
		for i in 4:
			var hind := i < 2
			var tag: String = "_L" if i % 2 == 0 else "_R"
			var off := lerpf([0.0, PI, PI, 0.0][i], [0.0, 0.75, 2.75, 3.50][i], run)      # trot, then gallop
			var a := _ph - off
			var amp := (0.42 + 0.34 * run) * go
			# at a walk each hoof is down for six tenths of the time and goes back as steadily as the ground
			var u := fposmod(a - PI * 0.5, TAU) / TAU
			var up := clampf((u - 0.6) / 0.4, 0.0, 1.0)
			var lift := lerpf(sin(up * PI) * 0.55, maxf(cos(a), 0.0) * k, trot) * go
			var sw := lerpf(1.0 - u / 0.3 if u < 0.6 else -cos(up * PI), sin(a), trot) * amp
			if hind:
				w["hind_a" + tag] = Vector3(0, 0, sw + 0.10 * run + lift * 0.35)
				w["hind_k" + tag] = Vector3(0, 0, -lift * 0.95 - 0.15 * run * maxf(-sin(a), 0.0))
				w["hind_b" + tag] = Vector3(0, 0, lift * 0.75)
				w["hind_c" + tag] = Vector3(0, 0, -lift * 0.9 - maxf(-sin(a), 0.0) * 0.4 * k)
			else:
				w["fore_a" + tag] = Vector3(0, 0, sw + lift * 0.45)
				w["fore_b" + tag] = Vector3(0, 0, -lift * 1.65)
				w["fore_c" + tag] = Vector3(0, 0, -lift * 0.8)
		var roll := sin(_ph - 1.2) * run
		w.rump = Vector3(0, 0, -roll * 0.16)
		w.chest = Vector3(0, 0, roll * 0.07)
		w.neck = Vector3(0, 0, -0.20 * run - roll * 0.14 + br * 0.015 * (1.0 - k) + sin(_ph * 2.0) * 0.05 * k * (1.0 - run))
		w.head = Vector3(0, 0, 0.16 * run + roll * 0.08)
		if go < 0.1:      # waiting: looks about, paws the ground
			w.head = Vector3(0, sin(_clock * 0.6) * 0.35 - 0.25, sin(_clock * 0.9) * 0.05)
			w.neck.y = sin(_clock * 0.6) * 0.15
			var paw := maxf(sin(_clock * 6.0), 0.0) if fmod(_clock, 7.0) > 5.6 else 0.0
			w.fore_a_R = Vector3(0, 0, paw * 0.55)
			w.fore_b_R = Vector3(0, 0, -paw * 1.1)
	else:
		var up := smoothstep(-6.0, 8.0, vy)
		for tag: String in ["_L", "_R"]:
			var s := 0.12 if tag == "_L" else -0.12
			w["fore_a" + tag] = Vector3(0, 0, lerpf(0.55, 0.95, up) + s)
			w["fore_b" + tag] = Vector3(0, 0, lerpf(-0.45, -1.75, up))
			w["fore_c" + tag] = Vector3(0, 0, -0.5 * up)
			w["hind_a" + tag] = Vector3(0, 0, lerpf(0.35, -0.65, up) - s)
			w["hind_k" + tag] = Vector3(0, 0, lerpf(-0.45, -0.25, up))
			w["hind_b" + tag] = Vector3(0, 0, lerpf(0.30, 0.10, up))
			w["hind_c" + tag] = Vector3(0, 0, -0.5)
		w.neck = Vector3(0, 0, lerpf(-0.10, 0.14, up))
		w.head = Vector3(0, 0, lerpf(0.10, 0.05, up))
	if _power > 0.0:      # head down, horns first
		w.neck = (w.neck as Vector3).lerp(Vector3(0, 0, -0.62), _power)
		w.head = (w.head as Vector3).lerp(Vector3(0, 0, -0.55), _power)
	w.tail1 = Vector3(0, sin(_clock * 2.3) * 0.25 * (1.0 - k), -0.15 - 0.10 * k + sin(_ph) * 0.12 * k)
	w.tail2 = Vector3(0, sin(_clock * 2.3 - 0.8) * 0.3 * (1.0 - k), -0.55 * k + sin(_ph - 0.9) * 0.15 * k)
	var ear := 0.35 * k + (0.35 if fmod(_clock, 4.3) < 0.12 else 0.0)
	w.ear_L = Vector3(0, ear, 0); w.ear_R = Vector3(0, -ear, 0)
	var quick := 1.0 - exp(-(30.0 if go > 0.1 else 10.0) * dt)
	for b: String in _pose:
		_pose[b] = (_pose[b] as Vector3).lerp(w[b], quick)
		_turn(b, _pose[b])
	# keep the lowest hoof on the ground, with a float phase at a gallop
	var drop := 0.0
	if ground:
		var low := INF
		for b: String in ["fore_c_L", "fore_c_R", "hind_c_L", "hind_c_R"]:
			low = minf(low, _sk.get_bone_global_pose(_bn[b]).origin.y)
		drop = _foot - low + maxf(sin(_ph - 0.4), 0.0) * 0.09 * run
	_low = lerpf(_low, clampf(drop, -0.3, 0.3), 1.0 - exp(-28.0 * dt))
	var pitch := (sin(_ph - 0.5) * 0.075 * run if ground else clampf(vy * 0.022, -0.22, 0.30))
	_tilt.rotation.z = lerpf(_tilt.rotation.z, pitch, 1.0 - exp(-18.0 * dt))
	_tilt.position.y = _low
	if ridden:
		hero.seat = Vector3(-0.10, _low, 0) + Vector3(-_tilt.rotation.z * 0.55, 0, 0)
		hero.seat_tilt = _tilt.rotation.z
