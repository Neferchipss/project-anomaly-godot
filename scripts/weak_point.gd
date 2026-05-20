extends Area3D

@export var damage_multiplier := 1.75
@export var rage_gain := 35.0

@onready var visual: MeshInstance3D = $Visual

var _owner_enemy: Node
var _pulse_time := 0.0


func _ready() -> void:
	_owner_enemy = get_parent()


func _process(delta: float) -> void:
	_pulse_time = maxf(_pulse_time - delta, 0.0)
	if is_instance_valid(visual):
		var pulse_ratio := _pulse_time / 0.12
		visual.scale = Vector3.ONE * lerpf(1.0, 1.35, pulse_ratio)


func take_damage(amount: int, hit_position: Vector3, direction: Vector3) -> bool:
	if _owner_enemy and _owner_enemy.has_method("take_weak_point_damage"):
		return _owner_enemy.take_weak_point_damage(amount, hit_position, direction, damage_multiplier, rage_gain)
	return false


func pulse() -> void:
	_pulse_time = 0.12
