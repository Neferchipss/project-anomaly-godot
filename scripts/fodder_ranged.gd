extends CharacterBody3D

@export var max_health := 55
@export var move_speed := 3.2
@export var acceleration := 14.0
@export var preferred_range := 8.0
@export var minimum_range := 4.0
@export var attack_interval := 1.25
@export var gravity := 18.0
@export var projectile_scene: PackedScene
@export var death_burst_scene: PackedScene

@onready var body: MeshInstance3D = $Body
@onready var weak_point: Area3D = $WeakPoint
@onready var health_bar: Node3D = $HealthBar
@onready var health_fill: MeshInstance3D = $HealthBar/Fill
@onready var damage_label: Label3D = $DamageLabel
@onready var muzzle: Node3D = $Muzzle

var _flash_material: StandardMaterial3D
var health := 0
var player: Node3D
var _attack_cooldown := 0.4
var _hurt_flash := 0.0
var _damage_label_time := 0.0
var _base_body_scale := Vector3.ONE


func _ready() -> void:
	add_to_group("enemy")
	health = max_health
	_base_body_scale = body.scale
	player = get_tree().get_first_node_in_group("player") as Node3D
	_update_health_bar()

	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE


func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	_damage_label_time = maxf(_damage_label_time - delta, 0.0)
	body.scale = _base_body_scale * (1.08 if _hurt_flash > 0.0 else 1.0)
	body.material_overlay = _flash_material if _hurt_flash > 0.0 else null
	damage_label.visible = _damage_label_time > 0.0
	if damage_label.visible:
		damage_label.position.y = 2.0 + (0.18 * (1.0 - _damage_label_time / 0.45))

	if not is_instance_valid(player):
		return

	health_bar.look_at(Vector3(player.global_position.x, health_bar.global_position.y, player.global_position.z), Vector3.UP)
	look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)

	var to_player := player.global_position - global_position
	var planar := Vector3(to_player.x, 0.0, to_player.z)
	var distance := planar.length()
	var desired := Vector3.ZERO

	if distance < minimum_range:
		desired = -planar.normalized() * move_speed
	elif distance > preferred_range:
		desired = planar.normalized() * move_speed

	velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)

	if not is_on_floor():
		velocity.y -= gravity * delta

	move_and_slide()

	if distance <= preferred_range + 3.0 and _attack_cooldown <= 0.0:
		_fire_projectile()
		_attack_cooldown = attack_interval


func take_damage(amount: int, _hit_position: Vector3, _direction: Vector3) -> bool:
	return _apply_damage(amount, false)


func apply_blast_impulse(origin: Vector3, strength: float) -> void:
	var direction := global_position + Vector3.UP * 0.75 - origin
	if direction == Vector3.ZERO:
		direction = Vector3.UP
	direction = direction.normalized()
	direction.y = maxf(direction.y, 0.25)
	direction = direction.normalized()
	velocity += direction * strength
	var horizontal := Vector2(velocity.x, velocity.z)
	if horizontal.length() > 10.0:
		horizontal = horizontal.normalized() * 10.0
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	velocity.y = clampf(velocity.y, -18.0, 6.0)


func take_weak_point_damage(amount: int, _hit_position: Vector3, _direction: Vector3, multiplier: float, rage_gain: float) -> bool:
	if is_instance_valid(player) and player.has_method("add_rage"):
		player.add_rage(rage_gain)
	if is_instance_valid(player) and player.has_method("apply_hitstop"):
		player.apply_hitstop()
	if weak_point.has_method("pulse"):
		weak_point.pulse()
	return _apply_damage(int(round(amount * multiplier)), true)


func _apply_damage(amount: int, weak_hit: bool) -> bool:
	health -= amount
	_hurt_flash = 0.1
	_damage_label_time = 0.45
	damage_label.text = "-%d%s" % [amount, "!" if weak_hit else ""]
	_update_health_bar()
	if health <= 0:
		_start_death()
		return true
	return false


func _start_death() -> void:
	if is_instance_valid(player):
		if player.has_method("apply_hitstop"):
			player.apply_hitstop(0.07, 0.03)
		if player.has_method("add_screen_shake"):
			player.add_screen_shake(0.22, 0.10)
	if death_burst_scene:
		var burst := death_burst_scene.instantiate() as Node3D
		get_tree().current_scene.add_child(burst)
		burst.global_position = global_position + Vector3.UP * 0.8
	queue_free()


func _fire_projectile() -> void:
	if projectile_scene == null:
		return
	var projectile := projectile_scene.instantiate()
	get_tree().current_scene.add_child(projectile)
	if projectile.has_method("setup"):
		projectile.setup(muzzle.global_position, player.global_position + Vector3.UP * 0.8)


func _update_health_bar() -> void:
	var ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
	health_fill.scale.x = ratio
	health_fill.position.x = -0.5 + ratio * 0.5
	health_bar.visible = ratio < 1.0
