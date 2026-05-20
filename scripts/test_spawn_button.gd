extends StaticBody3D

@export var spawn_scene: PackedScene
@export var spawn_offset := Vector3.ZERO
@export var cooldown := 0.6

@onready var visual: MeshInstance3D = $Visual

var _cooldown_time := 0.0
var _pulse_time := 0.0


func _process(delta: float) -> void:
	_cooldown_time = maxf(_cooldown_time - delta, 0.0)
	_pulse_time = maxf(_pulse_time - delta, 0.0)
	visual.scale = Vector3.ONE * lerpf(1.0, 1.18, _pulse_time / 0.12)


func take_damage(_amount: int, _hit_position: Vector3, _direction: Vector3) -> bool:
	if _cooldown_time > 0.0 or spawn_scene == null:
		return false
	var spawned := spawn_scene.instantiate() as Node3D
	get_tree().current_scene.add_child(spawned)
	spawned.global_position = global_position + spawn_offset
	_cooldown_time = cooldown
	_pulse_time = 0.12
	return false
