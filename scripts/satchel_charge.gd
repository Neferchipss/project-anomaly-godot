extends Area3D

@export var fuse_time := 2.0
@export var fall_gravity := 22.0
@export var shockwave_radius := 5.8
@export var player_blast_strength := 22.0
@export var enemy_blast_strength := 13.0
@export var enemy_damage := 45
@export var explosion_scene: PackedScene

@onready var body: MeshInstance3D = $Body
@onready var radius_preview: MeshInstance3D = $RadiusPreview
@onready var light: OmniLight3D = $Light

var velocity := Vector3.ZERO
var thrower: Node
var _age := 0.0
var _stuck := false
var _last_position := Vector3.ZERO


func throw_from(origin: Vector3, initial_velocity: Vector3, owner_node: Node) -> void:
	global_position = origin
	_last_position = origin
	velocity = initial_velocity
	thrower = owner_node


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	radius_preview.scale = Vector3.ONE * shockwave_radius
	radius_preview.visible = false


func _physics_process(delta: float) -> void:
	_age += delta
	var warning := _age > fuse_time - 0.5
	radius_preview.visible = warning
	var warning_pulse := absf(sin(_age * 28.0)) if warning else 0.0
	light.light_energy = 0.75 + warning_pulse * 1.25
	body.scale = Vector3.ONE * (1.0 + warning_pulse * 0.22)

	if not _stuck:
		velocity.y -= fall_gravity * delta
		_last_position = global_position
		global_position += velocity * delta
		_check_stick()

	if _age >= fuse_time:
		_detonate()


func _check_stick() -> void:
	var query := PhysicsRayQueryParameters3D.create(_last_position, global_position)
	query.exclude = [self]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	_stuck = true
	global_position = hit.position + hit.normal * 0.05
	velocity = Vector3.ZERO
	if hit.normal != Vector3.ZERO:
		var up := Vector3.UP if abs(hit.normal.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
		look_at(global_position + hit.normal, up)


func _on_body_entered(body_node: Node3D) -> void:
	if body_node == thrower:
		return
	_stuck = true
	velocity = Vector3.ZERO


func _detonate() -> void:
	_spawn_explosion()
	if thrower and thrower.has_method("add_screen_shake"):
		thrower.add_screen_shake(0.34, 0.22)

	var targets := get_tree().get_nodes_in_group("enemy")
	if thrower:
		targets.append(thrower)

	for target in targets:
		if not is_instance_valid(target):
			continue
		var target_node := target as Node3D
		if target_node == null:
			continue
		var distance := target_node.global_position.distance_to(global_position)
		if distance > shockwave_radius:
			continue
		var falloff := 1.0 - clampf(distance / shockwave_radius, 0.0, 1.0)
		var strength := lerpf(0.35, 1.0, falloff)
		if target.has_method("apply_blast_impulse"):
			var base_strength := player_blast_strength if target == thrower else enemy_blast_strength
			target.apply_blast_impulse(global_position, base_strength * strength)
		if target != thrower and target.has_method("take_damage"):
			target.take_damage(int(round(enemy_damage * strength)), global_position, Vector3.ZERO)

	queue_free()


func _spawn_explosion() -> void:
	if explosion_scene == null:
		return
	var explosion := explosion_scene.instantiate() as Node3D
	get_tree().current_scene.add_child(explosion)
	explosion.global_position = global_position
