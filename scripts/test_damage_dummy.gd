extends StaticBody3D

@export var max_health := 250

@onready var body: MeshInstance3D = $Body
@onready var weak_point: Area3D = $WeakPoint
@onready var health_fill: MeshInstance3D = $HealthBar/Fill
@onready var damage_label: Label3D = $DamageLabel

var health := 0
var player: Node
var _label_time := 0.0
var _pulse_time := 0.0


func _ready() -> void:
	health = max_health
	player = get_tree().get_first_node_in_group("player")
	_update_health_bar()


func _process(delta: float) -> void:
	_label_time = maxf(_label_time - delta, 0.0)
	_pulse_time = maxf(_pulse_time - delta, 0.0)
	damage_label.visible = _label_time > 0.0
	body.scale = Vector3.ONE * lerpf(1.0, 1.08, _pulse_time / 0.12)


func take_damage(amount: int, _hit_position: Vector3, _direction: Vector3) -> bool:
	return _apply_damage(amount, false)


func take_weak_point_damage(amount: int, _hit_position: Vector3, _direction: Vector3, multiplier: float, rage_gain: float) -> bool:
	if is_instance_valid(player) and player.has_method("add_rage"):
		player.add_rage(rage_gain)
	if weak_point.has_method("pulse"):
		weak_point.pulse()
	return _apply_damage(int(round(amount * multiplier)), true)


func _apply_damage(amount: int, weak_hit: bool) -> bool:
	health = maxi(health - amount, 0)
	_label_time = 0.45
	_pulse_time = 0.12
	damage_label.text = "-%d%s" % [amount, "!" if weak_hit else ""]
	_update_health_bar()
	if health <= 0:
		health = max_health
		_update_health_bar()
		return true
	return false


func _update_health_bar() -> void:
	var ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
	health_fill.scale.x = ratio
	health_fill.position.x = -0.5 + ratio * 0.5
