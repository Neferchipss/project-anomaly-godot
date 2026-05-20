extends Area3D

@export var speed := 8.5
@export var damage := 22
@export var lifetime := 5.0
@export var is_parryable := true

var direction := Vector3.FORWARD
var _age := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("parryable")


func _physics_process(delta: float) -> void:
	_age += delta
	global_position += direction.normalized() * speed * delta
	if _age >= lifetime:
		queue_free()


func setup(origin: Vector3, target: Vector3) -> void:
	global_position = origin
	direction = (target - origin).normalized()
	if direction != Vector3.ZERO:
		var up := Vector3.UP if abs(direction.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
		look_at(global_position + direction, up)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("enemy"):
		return
	if body.has_method("take_damage"):
		body.take_damage(damage, global_position, direction)
	
	queue_free()
