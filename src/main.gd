extends Node

func _ready() -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 3, 6)
	add_child(cam)
	cam.look_at(Vector3.ZERO)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	add_child(m)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, 30, 0)
	add_child(l)
	print("hello zappolino ", Engine.get_version_info().string)
