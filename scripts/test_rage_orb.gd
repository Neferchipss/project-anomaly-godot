extends StaticBody3D

@export var rage_gain := 35.0

@onready var visual: MeshInstance3D = $Visual

var player: Node
var _pulse_time := 0.0


func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	_pulse_time = maxf(_pulse_time - delta, 0.0)
	rotate_y(delta * 1.5)
	visual.scale = Vector3.ONE * lerpf(1.0, 1.35, _pulse_time / 0.14)


func take_damage(_amount: int, _hit_position: Vector3, _direction: Vector3) -> bool:
	if is_instance_valid(player) and player.has_method("add_rage"):
		player.add_rage(rage_gain)
	_pulse_time = 0.14
	return false
