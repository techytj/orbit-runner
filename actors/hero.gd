class_name Hero
extends Node3D
## The hero on screen. Poses are worked out from the movement logic every frame, so they
## always match real speed and direction. Model space: +X forward, +Y up, his left is -Z.
## Angles are in radians: x tilts sideways, y twists, z swings (positive = forward/up).

const MODEL := preload("res://art/models/hero.glb")
const TRAIL_TIME := 0.32
const STRIDE := 0.80         # how far his legs swing at a slow walk
const PACE := 10.2            # how far they turn for each metre of it, so the foot on the ground stays put

var p: PlayerSim
var path: CoursePath
var draw_pos := Vector2.ZERO
var force := ""              # hold one pose, for pictures
var sk: Skeleton3D
var _prev := Vector2.ZERO
var _prev_n := Vector2(0, 1)
var _prev_z := 0.0
var _squash := 0.0
var _squash_v := 0.0
var _spin := 0.0
var _flip := 0.0
var _turn := 0.0
var _angle := 0.0
var _phase := 0.0
var _clock := 0.0
var _still := 0.0
var _land := 0.0
var _blink := 2.0
var _pivot: Node3D
var _bone := {}
var _rest := {}              # bone -> [parent rest basis, own local rest]
var _now := {}               # bone -> current angles
var _want := {}              # bone -> wanted angles
var _hip_rest := Vector3.ZERO
var _hip_y := 0.0
var _foot_y := 0.0
var _tail_ids: Array[int] = []
var _tail_dir: Array[Vector3] = []
var _tail_len: Array[float] = []
var _tp: Array[Vector3] = []
var _tv: Array[Vector3] = []
var _trail: Array[Vector3] = []
var _trail_age: Array[float] = []
var _ribbon := ImmediateMesh.new()
var _model: Node3D
var seat := Vector3.ZERO       # set by the ride each frame
var seat_tilt := 0.0
var _hang := 0.0               # 0 free, 1 holding a rope
var _up := 0.0                 # 0 on foot, 1 in the saddle
var _light: OmniLight3D
var _moon := 1.0      # half his size as the Little Moon, half as big again as the Full Moon
var _size := 0.82
var second := false
var _born := 1.0              # 0 to 1 as he forms out of stardust
var _step_at := 0.0
signal stepped(hard: float)   # a foot touched down
var _suit: Array = []       # [material, own colour, which part]
var aura: Aura
var _change := 9.0          # seconds since a power-up took hold
## The hood and suit he wears with each power, and how much they shine.
const WEAR := {hood = [Color.WHITE, Color(0.62, 0.76, 0.92), Color(0.62, 0.05, 0.01), Color(0.09, 0.07, 0.13), Color(0.95, 0.72, 0.30)],
	suit = [Color.WHITE, Color(0.02, 0.20, 0.72), Color(0.07, 0.035, 0.03), Color(0.25, 0.04, 0.50), Color(0.34, 0.15, 0.03)]}

var _phase_t := 0.0
var _stroke := 0.0           # 1 just after a pull, back to 0
var _bubbles: GPUParticles3D
func setup(sim: PlayerSim, cp: CoursePath) -> void:
	p = sim
	path = cp
	_prev = p.pos
	_pivot = Node3D.new()
	add_child(_pivot)
	var model := MODEL.instantiate()
	model.position.y = -PlayerSim.R
	_model = model
	_pivot.add_child(model)
	sk = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i).replace(".", "_")
		_bone[n] = i
		var par := sk.get_bone_parent(i)
		var pb := sk.get_bone_global_rest(par).basis.orthonormalized() if par >= 0 else Basis.IDENTITY
		_rest[n] = [pb, sk.get_bone_rest(i).basis.orthonormalized()]
		_now[n] = Vector3.ZERO
		_want[n] = Vector3.ZERO
	var mesh: MeshInstance3D = model.find_children("*", "MeshInstance3D", true, false)[0]
	for i in mesh.mesh.get_surface_count():
		var own := mesh.mesh.surface_get_material(i) as StandardMaterial3D
		var cloth: Array = {"hood": ["rough_linen", 5.0, 0.9], "suit": ["denim_fabric", 7.0, 0.8], "glove": ["fabric_leather_02", 4.0, 0.9], "armor": ["metal_plate_02", 1.5, 0.35], "gold": ["metal_plate_02", 2.0, 0.4]}.get(own.resource_name, [])
		if not cloth.is_empty():
			Materials.dress(own, cloth[0], cloth[1], cloth[2])
		if own.resource_name in ["hood", "suit"]:
			var part := own.resource_name
			own = own.duplicate()
			if second:      # the second runner wears gold and bronze
				own.albedo_color = {"hood": Color(0.78, 0.44, 0.05), "suit": Color(0.20, 0.12, 0.07)}[part]
			mesh.set_surface_override_material(i, own)
			own.emission_enabled = true
			own.emission_energy_multiplier = 0.0
			_suit.append([own, own.albedo_color, part])
	_hip_rest = sk.get_bone_rest(_bone.hips).origin
	_foot_y = sk.get_bone_global_rest(_bone.foot_L).origin.y
	for i in 5:
		_tail_ids.append(_bone["tail%d" % (i + 1)])
	for i in 5:
		var a := sk.get_bone_global_rest(_tail_ids[i]).origin
		var b := sk.get_bone_global_rest(_tail_ids[i + 1]).origin if i < 4 else a + _tail_dir[3] * _tail_len[3]
		_tail_dir.append((b - a).normalized())
		_tail_len.append(a.distance_to(b))
	var light := OmniLight3D.new()
	light.light_color = Color(0.75, 0.85, 1.0)
	light.light_energy = 1.1
	light.omni_range = 4.5
	light.position = Vector3(0.6, 0.7, 1.5)
	add_child(light)
	_light = light
	aura = Aura.new()
	add_child(aura)
	_bubbles = Aura.bubbles()
	add_child(_bubbles)
	var r := MeshInstance3D.new()
	r.mesh = _ribbon
	r.top_level = true
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	r.material_override = m
	add_child(r)

## Call before each logic step so drawing can blend between steps.
func remember() -> void:
	_prev = p.pos
	_prev_n = p.normal
	_prev_z = p.z

func react(e: StringName) -> void:
	match e:
		&"jump", &"walljump", &"spring", &"hit", &"stomp": _squash_v = 4.5
		&"power":
			_squash_v = 8.0
			_change = 0.0
			aura.begin(p.power)
		&"jump3": _squash_v = 6.0; _flip = TAU
		&"stroke": _squash_v = 2.2; _stroke = 1.0
		&"splash": _squash_v = -3.0
		&"rope": _squash_v = 2.5
		&"land": _squash_v = -2.5; _land = 0.5
		&"land_hard", &"slam", &"smash": _squash_v = -5.5; _land = 1.0
		&"shrink": _squash_v = -3.0
		&"grow", &"fullmoon", &"fist": _squash_v = 5.0
		&"fist_ready": _squash_v = 2.0
		&"dash", &"airdash", &"boost": _squash_v = -2.0
		&"lost": _trail.clear(); _trail_age.clear(); _tp.clear(); _prev = p.pos; _flip = 0.0; _born = 0.0; _squash_v = 5.0

func state() -> String:
	if force != "":
		return force
	if p.dead_t > 0.0:
		return "gone"
	if not p.ride.is_empty() and p.mode != PlayerSim.WARP:
		return "ride"
	if p.charging:
		return "charge"
	match p.mode:
		PlayerSim.ORBIT: return "orbit"
		PlayerSim.ROPE: return "hang"
		PlayerSim.HOMING: return "strike"
		PlayerSim.WARP: return "ball"
		PlayerSim.POUND: return "ball" if p._float > 0.0 else "pound"
		PlayerSim.AIR:
			if p.wet and p.ride.is_empty(): return "swim"
			if p.gliding: return "glide"
			if p.wall_t > 0.0 and p.vel.dot(p.up) < 0.5: return "slide"
			if p.rolling and p._air_dashed and absf(p.vel.dot(p.right())) > 15.0: return "strike"
			if p.rolling or _flip > 0.4: return "ball"
			return "rise" if p.vel.dot(p.up) > 1.0 else "fall"
	if p.rolling:
		return "ball"
	if p.finished and absf(p.gs) < 1.0:
		return "victory"
	if p._was.x * p.gs < 0.0 and absf(p.gs) > 3.0:
		return "skid"
	if absf(p.gs) > 0.04:      # the gentlest push is still a walk
		return "run"
	return "idle"

# ---------------------------------------------------------------- poses

func _pair(b: String, left: Vector3, right: Vector3) -> void:
	_want[b + "_L"] = left
	_want[b + "_R"] = right

## Same pose on both sides (sideways tilt and twist are mirrored).
func _both(b: String, v: Vector3) -> void:
	_pair(b, v, Vector3(-v.x, -v.y, v.z))

func _pose(s: String) -> void:
	for b: String in _want:
		_want[b] = Vector3.ZERO
	var t := _clock
	_both("arm", Vector3(-0.42, 0, 0.05))
	_both("forearm", Vector3(-0.15, 0, 0.45))
	match s:
		"idle":
			var br := sin(t * 2.2)
			_want.spine = Vector3(0, 0, -0.03 + br * 0.025)
			_want.head = Vector3(0, sin(t * 0.7) * 0.12, -br * 0.03)
			_pair("thigh", Vector3(0.06, 0, 0.10), Vector3(-0.10, 0, -0.06))
			_pair("shin", Vector3(0, 0, -0.16), Vector3(0, 0, -0.06))
			_pair("foot", Vector3(-0.06, 0, 0.06), Vector3(0.10, -0.2, 0.12))
			_both("arm", Vector3(-0.36 + br * 0.03, 0, -0.02))
			if fmod(_still, 9.0) > 6.0:      # waiting: hands on hips, looks at you, taps a foot
				_both("arm", Vector3(0.10, 0.5, -0.35))
				_both("forearm", Vector3(-1.35, 0, 0.9))
				_want.head = Vector3(0, -0.75, 0.05)
				_want.foot_R = Vector3(0, -0.2, 0.12 + maxf(sin(t * 11.0), 0.0) * 0.45)
		"run":
			var k := clampf(absf(p.gs) / PlayerSim.RUN_TOP, 0.0, 1.0)
			var fast := clampf((absf(p.gs) - 17.0) / 7.0, 0.0, 1.0)
			var amp := lerpf(STRIDE, 1.05, k)
			var lift := maxf(k, 0.40)      # a slow step still leaves the ground
			for side in 2:
				var tag := "_L" if side == 0 else "_R"
				var m := 1.0 if side == 0 else -1.0
				var ph := _phase + PI * side
				# at a walk each foot is down for six tenths of the time and goes back as steadily as the ground
				var u := fposmod(ph - PI * 0.5, TAU) / TAU
				var off := clampf((u - 0.6) / 0.4, 0.0, 1.0)
				var run := smoothstep(0.2, 0.6, k)
				var swing := lerpf(1.0 - u / 0.3 if u < 0.6 else -cos(off * PI), sin(ph), run)
				# the knee folds while the leg comes forward and straightens to land
				var fold := lerpf(sin(off * PI), maxf(cos(ph), 0.0), run)
				_want["thigh" + tag] = Vector3(0, 0, swing * amp + 0.18 * k)
				_want["shin" + tag] = Vector3(0, 0, -0.15 - fold * 1.7 * lift - 0.35 * maxf(-swing, 0.0) * k)
				_want["foot" + tag] = Vector3(0, 0, 0.10 - 0.55 * maxf(-swing, 0.0) * k + 0.25 * maxf(swing, 0.0) * k)
				var arm := Vector3(-0.40 * m, 0, -swing * 0.95 * maxf(k, 0.30))
				var fore := Vector3(0, -0.25 * m, 0.5 + 0.95 * k + maxf(-swing, 0.0) * 0.3)
				# flat out: arms sweep back like fins
				_want["arm" + tag] = arm.lerp(Vector3(0.18 * m, 0, -1.25 + sin(t * 31.0 + side) * 0.05), fast)
				_want["forearm" + tag] = fore.lerp(Vector3(0, 0, 0.12), fast)
			_want.hips = Vector3(0, sin(_phase) * 0.16 * k, -0.08 * k - 0.10 * fast)
			_want.spine = Vector3(0, -sin(_phase) * 0.30 * k * (1.0 - fast), -0.17 * k - 0.24 * fast)
			_want.head = Vector3(0, sin(_phase) * 0.12 * k, 0.20 * k + 0.26 * fast)
		"skid":
			_want.hips = Vector3(0, 0, 0.32)
			_want.spine = Vector3(0, 0.15, 0.12)
			_want.head = Vector3(0, -0.2, -0.30)
			_pair("thigh", Vector3(0, 0, 0.55), Vector3(0, 0, 0.05))
			_pair("shin", Vector3(0, 0, -0.05), Vector3(0, 0, -0.75))
			_pair("foot", Vector3(0, 0, 0.0), Vector3(0, 0, 0.1))
			_pair("arm", Vector3(0.35, 0, 0.9), Vector3(-0.3, 0, -0.8))
		"rise":
			_want.spine = Vector3(0, 0.15, -0.05)
			_want.head = Vector3(0, 0, 0.22)
			_pair("arm", Vector3(-0.25, 0, 2.65), Vector3(-0.05, 0, -0.75))
			_pair("forearm", Vector3(0, 0, 0.25), Vector3(0, 0, 0.6))
			_pair("thigh", Vector3(0, 0, -0.35), Vector3(0, 0, 1.15))
			_pair("shin", Vector3(0, 0, -0.35), Vector3(0, 0, -1.55))
			_both("foot", Vector3(0, 0, -0.55))
		"gone":      # flung wide open, everything let go
			var w := sin(t * 23.0) * 0.12
			_want.spine = Vector3(0, 0, 0.35)
			_want.head = Vector3(0, -0.2, 0.45)
			_pair("arm", Vector3(1.15 + w, 0, 0.5), Vector3(-1.15 + w, 0, 0.5))
			_both("forearm", Vector3(0.1, 0, 0.25))
			_pair("thigh", Vector3(0.45, 0, -0.25 + w), Vector3(-0.45, 0, 0.35 - w))
			_pair("shin", Vector3(0, 0, -0.5), Vector3(0, 0, -0.85))
			_both("foot", Vector3(0, 0, -0.45))
		"fall":
			var w := sin(t * 17.0) * 0.16
			_want.spine = Vector3(0, 0, 0.06)
			_want.head = Vector3(0, 0, -0.20)
			_pair("arm", Vector3(0.95 + w, 0, 0.25), Vector3(-0.95 + w, 0, 0.25))
			_both("forearm", Vector3(0.35, 0, 0.3))
			_pair("thigh", Vector3(0, 0, 0.60), Vector3(0, 0, 0.05))
			_pair("shin", Vector3(0, 0, -0.75), Vector3(0, 0, -0.55))
			_both("foot", Vector3(0, 0, -0.15))
		"swim":      # flat out along the way he is going, arms pulling, legs kicking
			var pull := sin(clampf(_stroke, 0.0, 1.0) * PI)
			var kick := sin(t * (8.0 + 6.0 * pull)) * 0.42
			var lie := clampf(absf(p.vel.x) / 8.0, 0.0, 1.0) * (1.0 if not p._was.down else 1.35)
			_want.hips = Vector3(0, 0, -1.05 * lie)
			_want.spine = Vector3(0, sin(t * 4.0) * 0.10, 0.05)
			_want.head = Vector3(0, 0, 0.75 * lie)
			_pair("arm", Vector3(0.20 + pull * 0.9, 0, 2.5 - pull * 2.3), Vector3(-0.20 - pull * 0.9, 0, 2.5 - pull * 2.3))
			_both("forearm", Vector3(0, 0, 0.15 + 0.4 * pull))
			_pair("thigh", Vector3(0, 0, 0.15 + kick), Vector3(0, 0, 0.15 - kick))
			_pair("shin", Vector3(0, 0, -0.45 + kick * 0.5), Vector3(0, 0, -0.45 - kick * 0.5))
			_both("foot", Vector3(0, 0, -0.8))
		"hang":      # both hands on the rope, legs swinging behind the movement
			var lag := clampf(p.vel.x * p.facing * 0.05, -0.6, 0.6)
			_want.spine = Vector3(0, 0, 0.06 - lag * 0.2)
			_want.head = Vector3(0, 0, -0.12)
			_pair("arm", Vector3(0.10, 0, 2.95), Vector3(-0.10, 0, 2.85))
			_both("forearm", Vector3(0, 0, 0.12))
			_pair("thigh", Vector3(0, 0, 0.20 - lag), Vector3(0, 0, 0.55 - lag))
			_pair("shin", Vector3(0, 0, -0.50 - absf(lag) * 0.4), Vector3(0, 0, -0.85))
			_both("foot", Vector3(0, 0, -0.5))
		"glide":
			var w := sin(t * 9.0) * 0.07
			_want.hips = Vector3(w * 0.6, 0, -0.75)
			_want.spine = Vector3(0, 0, -0.12)
			_want.head = Vector3(0, 0, 0.70)
			_pair("arm", Vector3(0.95 + w, 0, 0.0), Vector3(-0.95 + w, 0, 0.0))
			_both("forearm", Vector3(0.55, 0, 0.0))
			_pair("thigh", Vector3(0, 0, -0.25 + w), Vector3(0, 0, -0.10 - w))
			_pair("shin", Vector3(0, 0, -0.30), Vector3(0, 0, -0.55))
			_both("foot", Vector3(0, 0, -0.7))
		"slide":
			_want.spine = Vector3(0, 0, 0.10)
			_want.head = Vector3(0, -0.6, 0.1)
			_pair("arm", Vector3(-0.3, 0, 2.2), Vector3(-0.3, 0, 1.1))
			_both("forearm", Vector3(0, 0, 0.35))
			_pair("thigh", Vector3(0, 0, 0.9), Vector3(0, 0, 0.25))
			_pair("shin", Vector3(0, 0, -1.4), Vector3(0, 0, -0.9))
		"strike":
			_want.hips = Vector3(0, 0, -1.30)
			_want.head = Vector3(0, 0, 1.05)
			_pair("arm", Vector3(-0.35, 0, 2.95), Vector3(-0.1, 0, -0.4))
			_pair("forearm", Vector3(0, 0, 0.05), Vector3(0, 0, 0.7))
			_pair("thigh", Vector3(0, 0, -0.10), Vector3(0, 0, 0.55))
			_pair("shin", Vector3(0, 0, -0.15), Vector3(0, 0, -1.3))
			_both("foot", Vector3(0, 0, -0.8))
		"ball", "charge":
			_want.hips = Vector3(0, 0, -0.25)
			_want.spine = Vector3(0, 0, -0.75)
			_want.head = Vector3(0, 0, -0.55)
			_both("arm", Vector3(-0.45, 0, 1.15))
			_both("forearm", Vector3(0, 0.5, 1.2))
			_both("thigh", Vector3(0, 0, 1.9))
			_both("shin", Vector3(0, 0, -2.2))
		"pound":
			_want.head = Vector3(0, 0, -0.35)
			_both("arm", Vector3(0.6, 0, -0.6))
			_both("forearm", Vector3(0, 0, 0.4))
			_both("thigh", Vector3(0, 0, 0.08))
			_both("foot", Vector3(0, 0, 0.1))
		"orbit":
			# his head points at the ring: both hands hold the light, legs trail behind
			_want.head = Vector3(0, -0.25, 0.15)
			_want.spine = Vector3(0, 0, -0.10)
			_pair("arm", Vector3(-0.35, 0, 2.95), Vector3(0.35, 0, 2.75))
			_both("forearm", Vector3(0, 0, 0.1))
			_pair("thigh", Vector3(0, 0, -0.55), Vector3(0, 0, -0.15))
			_pair("shin", Vector3(0, 0, -0.35), Vector3(0, 0, -0.95))
			_both("foot", Vector3(0, 0, -0.6))
		"ride":
			var fast := clampf(p.speed() / 14.0, 0.0, 1.0)
			var post := sin(t * 14.0) * 0.05 * fast
			var ram := 1.0 if p.ram > 0.0 else 0.0
			_want.hips = Vector3(0, 0, -0.10 - 0.18 * fast - 0.25 * ram)
			_want.spine = Vector3(0, 0, -0.12 - 0.18 * fast - 0.20 * ram + post)
			_want.head = Vector3(0, 0, 0.22 + 0.24 * fast + 0.35 * ram)
			_pair("thigh", Vector3(0.50, 0, 1.05 + 0.2 * fast), Vector3(-0.50, 0, 1.05 + 0.2 * fast))
			_pair("shin", Vector3(-0.30, 0, -1.35 - 0.35 * fast), Vector3(0.30, 0, -1.35 - 0.35 * fast))
			_both("foot", Vector3(0, 0, 0.35))
			_both("arm", Vector3(-0.30, 0, 0.95 + post))
			_both("forearm", Vector3(-0.1, 0.25, 0.35))
		"victory":
			var hop := absf(sin(t * 5.0))
			_want.head = Vector3(0, -0.55, 0.12)
			_want.spine = Vector3(0, -0.35, 0.05)
			_pair("arm", Vector3(-0.1, 0, 0.0), Vector3(-0.25, 0, 2.75 + hop * 0.25))
			_pair("forearm", Vector3(-1.35, 0, 0.9), Vector3(0, 0, 0.2))
			_pair("thigh", Vector3(0.15, 0, 0.05), Vector3(-0.15, 0, 0.0))

## Arms out in front when carrying, wide when spinning.
func _hold() -> void:
	if not p.carry.is_empty():
		_both("arm", Vector3(-0.35, 0, 1.45))
		_both("forearm", Vector3(-0.35, 0.3, 0.25))
	elif not p.fist.is_empty():      # flung out after it, body behind the blow
		var k := smoothstep(0.0, 0.05, p.fist.t) * (1.0 - smoothstep(0.35, 0.7, p.fist.t))
		_want.spine = (_want.spine as Vector3).lerp(Vector3(0, 0.45, -0.18), k)
		_want.arm_R = (_want.arm_R as Vector3).lerp(Vector3(0.05, 0, 1.62), k)
		_want.forearm_R = (_want.forearm_R as Vector3).lerp(Vector3(0, 0, 0.05), k)
		_want.arm_L = (_want.arm_L as Vector3).lerp(Vector3(-0.35, 0, -0.75), k)
	elif p.wind > 0.10:      # wound right back
		var k := smoothstep(0.10, PlayerSim.WIND_UP, p.wind)
		_want.spine = (_want.spine as Vector3).lerp(Vector3(0, -0.55, 0.06), k)
		_want.arm_R = (_want.arm_R as Vector3).lerp(Vector3(0.45, 0, -1.25), k)
		_want.forearm_R = (_want.forearm_R as Vector3).lerp(Vector3(0, 0, 1.9), k)
		_want.arm_L = (_want.arm_L as Vector3).lerp(Vector3(-0.15, 0, 1.15), k)
	elif p.twirl > 0.0:
		_pair("arm", Vector3(1.1, 0, 0), Vector3(-1.1, 0, 0))
		_both("forearm", Vector3(0.3, 0, 0))

func update(f: float, dt: float) -> void:
	_clock += dt
	dt = minf(dt, 0.05)
	draw_pos = _prev.lerp(p.pos, f) if _prev.distance_to(p.pos) < 3.0 else p.pos
	var n := _prev_n.lerp(p.normal, f).normalized()
	var s := state()
	var ground := p.mode == PlayerSim.GROUND and s != "ride"
	_still = _still + dt if s == "idle" else 0.0

	position = path.to3(draw_pos, lerpf(_prev_z, p.z, f))
	_angle = lerp_angle(_angle, Vector2(0, 1).angle_to(n), 1.0 - exp(-(26.0 if ground else 11.0) * dt))
	_turn = lerpf(_turn, 0.0 if p.facing > 0.0 else PI, 1.0 - exp(-16.0 * dt))
	var open := 0.75 if s in ["idle", "victory"] else 0.38     # how far he turns to the camera
	basis = Basis(Vector3.UP, path.yaw(draw_pos.x)) * Basis(Vector3.BACK, _angle) * Basis(Vector3.UP, _turn - open * cos(_turn))

	# whole-body stretch and spin
	_squash_v += (-_squash * 420.0 - _squash_v * 24.0) * dt
	_squash = clampf(_squash + _squash_v * dt, -0.22, 0.24)
	var shiver := sin(_clock * 70.0) * 0.02 * p.charge if s == "charge" else 0.0
	var tall := 1.0 + _squash
	var balled := s == "ball" or s == "charge"
	if s == "ball" and force == "":
		_spin -= maxf(p.speed() * 1.5, 14.0) * dt
	elif s == "charge":
		_spin -= (6.0 + 34.0 * p.charge) * dt
	else:
		_spin = lerpf(_spin - TAU * roundf(_spin / TAU), 0.0, 1.0 - exp(-14.0 * dt))
	_flip = move_toward(_flip, 0.0, 13.0 * dt) if not ground else 0.0
	var yaw_spin: float = (1.0 - p.twirl / 0.32) * TAU * ([2.0, -2.0, 3.0][clampi(p.combo - 1, 0, 2)]) if p.twirl > 0.0 else 0.0
	var rot := Basis(Vector3.UP, yaw_spin) * Basis(Vector3.BACK, _spin)
	if s == "gone": rot = Basis(Vector3.BACK, p.dead_t * 15.0) * Basis(Vector3.RIGHT, -0.35)
	# small until powered up; growing and shrinking pops between sizes
	_change += dt
	var big := 0.80 if p.power == 0 else 1.20
	if _change < 0.42 and p.power > 0: big = 0.80 if fmod(_change, 0.14) > 0.07 else 1.32      # flickers between the two as it takes hold
	_size = lerpf(_size, big, 1.0 - exp(-(40.0 if _change < 0.42 else 14.0) * dt))
	_born = minf(_born + dt / 0.25, 1.0)
	_moon = lerpf(_moon, 0.50 if p.moon < 0 else 1.42 if p.full else 1.0, 1.0 - exp(-(22.0 if p.moon >= 0 else 30.0) * dt))
	var shown := _size * _moon * lerpf(0.05, 1.0, 1.0 - pow(1.0 - _born, 3.0))
	if p.mode == PlayerSim.WARP:
		shown *= maxf(absf(p.warp_t * 2.0 - 1.0), 0.02)
	for s2: Array in _suit:
		var m: StandardMaterial3D = s2[0]
		var wear: Color = s2[1] if p.power == 0 else WEAR[s2[2]][p.power]
		m.albedo_color = m.albedo_color.lerp(wear, 1.0 - exp(-10.0 * dt))
		m.emission = Aura.TINT[p.power]
		var shine: float = [0.0, 0.05, 0.10, 0.07, 0.06][p.power] * (1.0 + 0.25 * sin(_phase_t * 5.0)) + 2.4 * maxf(1.0 - _change / 0.45, 0.0)
		m.emission_energy_multiplier = lerpf(m.emission_energy_multiplier, shine, 1.0 - exp(-16.0 * dt))
	_phase_t += dt
	_stroke = move_toward(_stroke, 0.0, dt * 2.6)
	_bubbles.emitting = p.wet and p.dead_t <= 0.0
	_bubbles.amount_ratio = 0.35 + 0.65 * _stroke
	_light.light_color = _light.light_color.lerp(Aura.TINT[p.power], 1.0 - exp(-8.0 * dt))
	_light.omni_range = 4.5 if p.power == 0 else 6.5
	aura.scale = Vector3.ONE * maxf(shown, 0.02)
	aura.position = Vector3(0, (shown - 1.0) * PlayerSim.R + 0.1, 0)
	aura.slowed = p.world.slow > 0.0
	aura.update(p.power, not p.burst and p.dead_t <= 0.0 and p.mode != PlayerSim.WARP, balled, dt)
	_light.light_energy = (1.1 if p.power == 0 else 1.3) + 6.0 * maxf(1.0 - _change / 0.5, 0.0) + (6.0 * smoothstep(0.06, 0.21, p.dead_t) if not p.burst else -1.1) + 9.0 * (1.0 - _born)
	_model.visible = not p.burst and (p.hurt_t <= 0.0 or _born < 1.0 or fmod(p.hurt_t, 0.14) < 0.09)
	var mid := Vector3(0, 0.13, 0)      # spin round his middle, not his feet
	var low := Vector3(0, -0.10, 0) if balled else Vector3.ZERO
	_up = lerpf(_up, 1.0 if s == "ride" else 0.0, 1.0 - exp(-20.0 * dt))
	if _up > 0.01:      # hips sit in the saddle, whatever his size
		low += (seat + Vector3(0, 1.10 - 0.47 * shown, 0)) * _up
		rot = Basis(Vector3.BACK, seat_tilt * _up) * rot
	_hang = lerpf(_hang, 1.0 if p.mode == PlayerSim.ROPE else 0.0, 1.0 - exp(-16.0 * dt))
	rot = Basis(Vector3.BACK, 0.30 * _hang) * rot      # he leans back from the rope, so it runs past his face to his feet
	_pivot.transform = Transform3D(rot.scaled(Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall)) * shown), (mid - rot * mid) * shown + low + Vector3(shiver, (tall * shown - 1.0) * PlayerSim.R, 0))

	# limbs
	_phase = fmod(_phase + minf(absf(p.gs) * PACE, clampf(absf(p.gs) * 2.7, 20.0, 34.0)) * dt * signf(p.gs * p.facing + 0.001), TAU)
	if ground and s == "run" and force == "":      # each foot lands once in half a turn of the legs
		var half := floorf(_phase / PI)
		if half != _step_at:
			_step_at = half
			stepped.emit(clampf(absf(p.gs) / 20.0, 0.0, 1.0))
	_pose(s)
	_hold()
	_land = move_toward(_land, 0.0, dt * 4.5)
	if ground and not balled and s != "run":
		_want.spine += Vector3(0, 0, -0.5 * _land)
		for tag in ["_L", "_R"]:
			_want["thigh" + tag] += Vector3(0, 0, 0.9 * _land)
			_want["shin" + tag] += Vector3(0, 0, -1.5 * _land)
	var quick := 1.0 - exp(-(34.0 if s in ["run", "ball", "strike"] else 17.0) * dt)
	for b: String in _now:
		if b.begins_with("tail") or b.begins_with("eye"):
			continue
		_now[b] = (_now[b] as Vector3).lerp(_want[b], quick)
		var a: Vector3 = _now[b]
		_turn_bone(b, Quaternion(Vector3.BACK, a.z) * Quaternion(Vector3.UP, a.y) * Quaternion(Vector3.RIGHT, a.x))
	_plant(ground and not balled, dt)
	_eyes(s, dt)
	_swing_tail(dt)
	_draw_trail(dt)
	_glow_fist(dt)

## Light gathers in his fist while he winds up, and flares when it is ready.
var _spark: MeshInstance3D
var _spark_light: OmniLight3D
func _glow_fist(dt: float) -> void:
	if _spark == null:
		_spark = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 1.5
		_spark.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://render/gather.gdshader")
		_spark.material_override = m
		_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_spark)
		_spark_light = OmniLight3D.new()
		_spark_light.light_color = Color(0.45, 0.75, 1.0); _spark_light.omni_range = 3.5
		add_child(_spark_light)
	var k := smoothstep(0.08, PlayerSim.WIND_UP, p.wind) if p.fist.is_empty() else 0.0
	_spark.visible = k > 0.01
	_spark_light.light_energy = 3.0 * k
	if not _spark.visible: return
	_spark.global_position = sk.global_transform * sk.get_bone_global_pose(_bone.forearm_R) * Vector3(0, 0.16, 0)
	_spark_light.global_position = _spark.global_position
	(_spark.material_override as ShaderMaterial).set_shader_parameter("full", k)
	(_spark.material_override as ShaderMaterial).set_shader_parameter("ready", 1.0 if p.wind >= PlayerSim.WIND_UP else 0.0)

## Where his fists want the rope to be.
func grip() -> Vector3:
	return sk.global_transform * Vector3(0.225, 0.715, 0.0)

## Where his feet hold it.
func clamp_at() -> Vector3:
	return sk.global_transform * Vector3(0.20, 0.19, 0.0)

## Arms and legs reach for the rope itself, wherever it has got to.
func clasp(rope: RopeView) -> void:
	if _hang < 0.02: return
	var to := sk.global_transform.affine_inverse()
	var size := sk.global_basis.y.length()
	for k in 2:
		var tag: String = ["_L", "_R"][k]
		var side := -1.0 if k == 0 else 1.0
		_reach("arm" + tag, "forearm" + tag, "hand" + tag, to * rope.point(side * 0.052 * size) + Vector3(-0.030, 0, side * 0.012), Vector3(-0.1, -0.6, side), _hang)
		_reach("thigh" + tag, "shin" + tag, "foot" + tag, to * rope.point((0.50 + side * 0.03) * size) + Vector3(-0.02, 0, side * 0.060), Vector3(1, 0.2, side * 0.5), _hang * 0.9)

## Two bones and a target: the joint between them bends towards `pole`.
func _reach(a: String, b: String, c: String, target: Vector3, pole: Vector3, much: float) -> void:
	var pa := sk.get_bone_global_pose(_bone[a])
	var pb := sk.get_bone_global_pose(_bone[b])
	var pc := sk.get_bone_global_pose(_bone[c])
	target = pc.origin.lerp(target, much)
	var one := pa.origin.distance_to(pb.origin)
	var two := pb.origin.distance_to(pc.origin)
	var way := target - pa.origin
	var far := clampf(way.length(), absf(one - two) + 0.01, one + two - 0.002)
	way = way.normalized()
	var x := (one * one - two * two + far * far) / (2.0 * far)
	var out := (pole - way * pole.dot(way)).normalized()
	var joint := pa.origin + way * x + out * sqrt(maxf(one * one - x * x, 0.0))
	pa.basis = Basis(Quaternion((pb.origin - pa.origin).normalized(), (joint - pa.origin).normalized())) * pa.basis
	sk.set_bone_global_pose(_bone[a], pa)
	pb = sk.get_bone_global_pose(_bone[b])
	pc = sk.get_bone_global_pose(_bone[c])
	pb.basis = Basis(Quaternion((pc.origin - pb.origin).normalized(), (pa.origin + way * far - pb.origin).normalized())) * pb.basis
	sk.set_bone_global_pose(_bone[b], pb)

## Turn a bone by a rotation given in model axes, on top of its rest pose.
func _turn_bone(b: String, q: Quaternion) -> void:
	var r: Array = _rest[b]
	var pb: Basis = r[0]
	sk.set_bone_pose_rotation(_bone[b], (pb.inverse() * Basis(q) * pb * (r[1] as Basis)).orthonormalized().get_rotation_quaternion())

## Raise or lower the hips so the lower foot is exactly on the ground.
func _plant(on: bool, dt: float) -> void:
	sk.set_bone_pose_position(_bone.hips, _hip_rest + Vector3(0, _hip_y, 0))
	var drop := 0.0
	if on:
		var low := minf(sk.get_bone_global_pose(_bone.foot_L).origin.y, sk.get_bone_global_pose(_bone.foot_R).origin.y)
		drop = _hip_y + _foot_y - low
		if absf(p.gs) > 8.0:
			drop += absf(sin(_phase)) * 0.045      # a little air in every stride
	_hip_y = lerpf(_hip_y, clampf(drop, -0.28, 0.12), 1.0 - exp(-30.0 * dt))
	sk.set_bone_pose_position(_bone.hips, _hip_rest + Vector3(0, _hip_y, 0))

func _eyes(s: String, dt: float) -> void:
	_blink -= dt
	if _blink < -0.13:
		_blink = randf_range(1.6, 4.5)
	var open := 1.0
	if _blink < 0.0:
		open = 0.08
	elif s in ["strike", "pound", "charge"]:
		open = 0.62
	elif s in ["fall", "skid"]:
		open = 1.14
	for e in ["eye_L", "eye_R"]:
		var c := sk.get_bone_pose_scale(_bone[e])
		sk.set_bone_pose_scale(_bone[e], Vector3(1, lerpf(c.y, open, 1.0 - exp(-45.0 * dt)), 1))

## The hood's tail is a chain of springs in the world, so it streams, whips and settles.
func _swing_tail(dt: float) -> void:
	var world := sk.global_transform
	world.basis = world.basis.orthonormalized()
	var head := sk.get_bone_global_pose(_bone.head)
	var head_rest := sk.get_bone_global_rest(_bone.head)
	var turn := (head.basis.orthonormalized() * head_rest.basis.orthonormalized().inverse()).orthonormalized()
	var root := world * (head * (head_rest.affine_inverse() * sk.get_bone_global_rest(_tail_ids[0]).origin))
	if _tp.is_empty() or _tp[0].distance_to(root) > 3.0:
		_tp.clear(); _tv.clear()
		var at := root
		for i in 6:
			_tp.append(at); _tv.append(Vector3.ZERO)
			if i < 5: at += world.basis * turn * _tail_dir[i] * _tail_len[i]
	var from := _tp[0]
	var steps := maxi(ceili(dt / 0.004), 1)
	var h := dt / steps
	var flutter := path.side(p.pos.x) * sin(_clock * 16.0) * clampf(p.speed() / 20.0, 0.0, 1.0) * 7.0
	var a := world.basis * turn
	for k in steps:
		_tp[0] = from.lerp(root, float(k + 1) / steps)   # glide the root along, or fast moves crack the whip
		for i in 5:
			var goal := _tp[i] + a * _tail_dir[i] * _tail_len[i]
			var acc := (goal - _tp[i + 1]) * (300.0 - 40.0 * i) - _tv[i + 1] * 26.0 + Vector3(0, -5.0, 0) + flutter * (i / 4.0)
			_tv[i + 1] += acc * h
			var q := _tp[i + 1] + _tv[i + 1] * h
			q = _tp[i] + (q - _tp[i]).normalized() * _tail_len[i]
			_tv[i + 1] = ((q - _tp[i + 1]) / h).limit_length(60.0)
			_tp[i + 1] = q
	var frame := turn
	for i in 5:
		var d := (frame.inverse() * (world.basis.inverse() * (_tp[i + 1] - _tp[i]))).normalized()
		var axis := _tail_dir[i].cross(d)
		var q := Quaternion.IDENTITY
		if axis.length() > 0.0005:
			q = Quaternion(axis.normalized(), minf(_tail_dir[i].angle_to(d), 1.1))
		_turn_bone("tail%d" % (i + 1), q)
		frame = (frame * Basis(q)).orthonormalized()

## A soft ribbon of light from the star on his tail, smoothed so it never shows corners.
func _draw_trail(dt: float) -> void:
	_trail_age.push_front(0.0)
	_trail.push_front(_tp[5])
	for i in _trail_age.size():
		_trail_age[i] += dt
	while _trail.size() > 2 and _trail_age[-1] > TRAIL_TIME:
		_trail.pop_back(); _trail_age.pop_back()
	_ribbon.clear_surfaces()
	var power := clampf((p.speed() - 9.0) / 16.0, 0.0, 1.0)
	if _trail.size() < 4 or power <= 0.01:
		return
	var pts: Array[Vector3] = []
	var fade: Array[float] = []
	for i in _trail.size() - 1:
		var a := _trail[maxi(i - 1, 0)]
		var d := _trail[mini(i + 2, _trail.size() - 1)]
		var cuts := clampi(ceili(_trail[i].distance_to(_trail[i + 1]) / 0.12), 1, 8)
		for c in cuts:
			var t := float(c) / cuts
			pts.append(_trail[i].cubic_interpolate(_trail[i + 1], a, d, t))
			fade.append(clampf(1.0 - lerpf(_trail_age[i], _trail_age[i + 1], t) / TRAIL_TIME, 0.0, 1.0))
	# two strips that are bright in the middle and vanish at the edges
	for half: float in [1.0, -1.0]:
		_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var k := fade[i]
			var along := pts[maxi(i - 1, 0)] - pts[mini(i + 1, pts.size() - 1)]
			var side := along.cross(path.side(p.pos.x)).normalized() * 0.12 * k * half
			var c := Color(0.12, 0.30, 1.0).lerp(Color(1.0, 0.62, 0.22), k * k)
			c.a = k * k * power * 0.85
			_ribbon.surface_set_color(c)
			_ribbon.surface_add_vertex(pts[i])
			c.a = 0.0
			_ribbon.surface_set_color(c)
			_ribbon.surface_add_vertex(pts[i] + side)
		_ribbon.surface_end()
