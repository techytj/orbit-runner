class_name Stream
extends Node3D
## A river of starlight between two places. Set `reach` from 0 to 1 to let it flow out.

static var _strip: ArrayMesh
var _mats: Array[ShaderMaterial] = []
var _wide := 1.0

static func strip() -> ArrayMesh:
	if _strip: return _strip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 180
	for i in N + 1:
		for v: float in [0.0, 1.0]:
			st.set_uv(Vector2(float(i) / N, v)); st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(float(i) / N, v, 0))
	for i in N:
		for k: int in [0, 1, 2, 1, 3, 2]: st.add_index(i * 2 + k)
	_strip = st.commit()
	return _strip

func setup(tint: Color, wide := 1.0, stars := 120) -> void:
	_wide = wide
	for k in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://render/stream.gdshader")
		m.set_shader_parameter("noise", Materials.noise())
		m.set_shader_parameter("tint", tint.lerp(Color(0.62, 0.80, 1.0), 0.28 * k))
		m.set_shader_parameter("phase", k * TAU / 3.0)
		m.set_shader_parameter("wide", wide * [1.0, 0.72, 1.35][k])
		_put(strip(), m)
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = stars
	for i in stars: mm.set_instance_transform(i, Transform3D())
	var s := ShaderMaterial.new()
	s.shader = load("res://render/stream_star.gdshader")
	s.set_shader_parameter("tint", tint)
	s.set_shader_parameter("wide", wide)
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = s
	_far(n)
	add_child(n)
	_mats.append(s)

func _put(mesh: Mesh, m: ShaderMaterial) -> void:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = m
	_far(n)
	add_child(n)
	_mats.append(m)

func _far(n: GeometryInstance3D) -> void:
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)

## Up out of the ground, over in a long bow, and into the far world. lean keeps several apart.
func flow(from: Vector3, to: Vector3, lean: float, reach: float, power: float) -> void:
	var over := from.distance_to(to)
	var b := from + Vector3(0, over * (0.26 + 0.05 * lean), 0) + (to - from) * 0.06
	var c := to + (from - to) * 0.30 + Vector3(0, over * (0.12 + 0.07 * lean), 0)
	for m in _mats:
		m.set_shader_parameter("a", from); m.set_shader_parameter("b", b)
		m.set_shader_parameter("c", c); m.set_shader_parameter("d", to)
		m.set_shader_parameter("reach", reach); m.set_shader_parameter("power", power)
