extends StaticBody3D

@export var travel := 4.0
@export var speed := 1.6
@export var rage_gain := 18.0

@onready var weak_point: Area3D = $WeakPoint

var player: Node
var _origin := Vector3.ZERO
var _time := 0.0
var _pulse_time := 0.0


func _ready() -> void:
	_origin = global_position
	player = get_tree().get_first_node_in_group("player")


func _process(delta: float) -> void:
	_time += delta
	_pulse_time = maxf(_pulse_time - delta, 0.0)
	global_position = _origin + Vector3(sin(_time * speed) * travel, sin(_time * speed * 1.7) * 0.8, 0.0)


func take_damage(_amount: int, _hit_position: Vector3, _direction: Vector3) -> bool:
	return false


func take_weak_point_damage(_amount: int, _hit_position: Vector3, _direction: Vector3, _multiplier: float, _rage_gain: float) -> bool:
	if is_instance_valid(player) and player.has_method("add_rage"):
		player.add_rage(rage_gain)
	if weak_point.has_method("pulse"):
		weak_point.pulse()
	return false
