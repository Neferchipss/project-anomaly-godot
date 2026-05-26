extends StaticBody3D

func _ready() -> void:
	await get_tree().process_frame
	_build_trimesh_collision(self)

func _build_trimesh_collision(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.mesh:
			var col := CollisionShape3D.new()
			col.shape = child.mesh.create_trimesh_shape()
			add_child(col)
			col.global_transform = child.global_transform
		_build_trimesh_collision(child)
