class_name CoursePath
extends RefCounted
## Wraps the flat gameplay space onto a course that turns through the 3D world.
## Only the heading changes, so distances and heights stay exact.

const PAD := 200.0
var _pos: PackedVector3Array
var _yaw: PackedFloat32Array

func _init(bends: Array[Dictionary], length: float) -> void:
	var p := Vector3(-PAD, 0, 0)
	for i in int(length + PAD * 2.0):
		var x := i - PAD + 0.5
		var yaw := 0.0
		for b in bends:
			yaw += b.turn * smoothstep(b.x0, b.x1, x)
		_pos.append(p)
		_yaw.append(yaw)
		p += Vector3(cos(yaw), 0, -sin(yaw))

func yaw(x: float) -> float:
	var f := clampf(x + PAD, 0.0, _yaw.size() - 2.0)
	return lerpf(_yaw[int(f)], _yaw[int(f) + 1], f - int(f))

func to3(p: Vector2, z := 0.0) -> Vector3:
	var f := clampf(p.x + PAD, 0.0, _pos.size() - 2.0)
	var i := int(f)
	var a := _pos[i].lerp(_pos[i + 1], f - i)
	return a + Vector3(0, p.y, 0) + side(p.x) * z

## Towards the camera.
func side(x: float) -> Vector3:
	var a := yaw(x)
	return Vector3(sin(a), 0, cos(a))

func dir3(d: Vector2, x: float) -> Vector3:
	var a := yaw(x)
	return Vector3(cos(a) * d.x, d.y, -sin(a) * d.x)
