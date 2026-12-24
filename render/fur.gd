class_name Fur
extends RefCounted
## A stack of fur layers as one material chain.

static func coat(layers: int, sets: Dictionary) -> ShaderMaterial:
	var first: ShaderMaterial
	var last: ShaderMaterial
	for i in layers:
		var m := ShaderMaterial.new()
		m.shader = load("res://render/fur.gdshader")
		m.set_shader_parameter("shell", float(i) / (layers - 1))
		for k: String in sets:
			m.set_shader_parameter(k, sets[k])
		if last: last.next_pass = m
		else: first = m
		last = m
	return first

static func tell(m: Material, key: String, value: Variant) -> void:
	while m:
		(m as ShaderMaterial).set_shader_parameter(key, value)
		m = m.next_pass
