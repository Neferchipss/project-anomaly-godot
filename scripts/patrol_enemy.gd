extends CharacterBody3D

enum EnemyType { MELEE, RANGED }
enum State { PATROL, CHASE, ATTACK }

@export var enemy_type := EnemyType.MELEE
@export var max_health := 60
@export var move_speed := 4.0
@export var acceleration := 16.0
@export var patrol_speed := 2.0
@export var patrol_radius := 7.0
@export var patrol_wait_time := 2.5
@export var detection_range := 15.0
@export var attack_range := 1.8
@export var preferred_range := 8.0
@export var attack_damage := 12
@export var attack_interval := 0.9
@export var gravity := 18.0
@export var projectile_scene: PackedScene
@export var death_burst_scene: PackedScene

@onready var body: MeshInstance3D = $Body
@onready var weak_point: Area3D = $WeakPoint
@onready var health_bar: Node3D = $HealthBar
@onready var health_fill: MeshInstance3D = $HealthBar/Fill
@onready var damage_label: Label3D = $DamageLabel

var _flash_material: StandardMaterial3D
var health := 0
var player: Node3D
var _state := State.PATROL
var _patrol_origin := Vector3.ZERO
var _patrol_target := Vector3.ZERO
var _patrol_wait := 0.0
var _attack_cooldown := 0.0
var _hurt_flash := 0.0
var _damage_label_time := 0.0
var _base_body_scale := Vector3.ONE


func _ready() -> void:
	add_to_group("enemy")
	health = max_health
	_base_body_scale = body.scale
	player = get_tree().get_first_node_in_group("player") as Node3D
	_patrol_origin = global_position
	_patrol_target = _pick_patrol_point()
	_patrol_wait = patrol_wait_time
	_update_health_bar()
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE


func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	_damage_label_time = maxf(_damage_label_time - delta, 0.0)
	body.scale = _base_body_scale * (1.09 if _hurt_flash > 0.0 else 1.0)
	body.material_overlay = _flash_material if _hurt_flash > 0.0 else null
	damage_label.visible = _damage_label_time > 0.0
	if damage_label.visible:
		damage_label.position.y = 2.15 + (0.18 * (1.0 - _damage_label_time / 0.45))
	if not is_on_floor():
		velocity.y -= gravity * delta
	if is_instance_valid(player):
		health_bar.look_at(Vector3(player.global_position.x, health_bar.global_position.y, player.global_position.z), Vector3.UP)

	var player_valid := is_instance_valid(player)
	var planar_dist := 999.0
	if player_valid:
		var to_p := player.global_position - global_position
		planar_dist = Vector2(to_p.x, to_p.z).length()

	match _state:
		State.PATROL:
			_do_patrol(delta)
			if player_valid and planar_dist < detection_range:
				_state = State.CHASE
		State.CHASE:
			if not player_valid or planar_dist > detection_range * 1.5:
				_state = State.PATROL
				_patrol_target = _pick_patrol_point()
			elif _in_attack_range(planar_dist):
				_state = State.ATTACK
				_attack_cooldown = 0.2
			else:
				_move_toward(player.global_position, move_speed, delta)
		State.ATTACK:
			if not player_valid:
				_state = State.PATROL
			elif not _in_attack_range(planar_dist):
				_state = State.CHASE
			else:
				_look_at_player()
				velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
				velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
				if _attack_cooldown <= 0.0:
					_do_attack()
					_attack_cooldown = attack_interval
	move_and_slide()


func _in_attack_range(dist: float) -> bool:
	return dist <= attack_range if enemy_type == EnemyType.MELEE else dist <= preferred_range + 3.0


func _do_patrol(delta: float) -> void:
	var diff := _patrol_target - global_position
	var planar := Vector2(diff.x, diff.z)
	if planar.length() < 0.6:
		velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
		velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)
		_patrol_wait -= delta
		if _patrol_wait <= 0.0:
			_patrol_target = _pick_patrol_point()
			_patrol_wait = patrol_wait_time
	else:
		_move_toward(_patrol_target, patrol_speed, delta)


func _pick_patrol_point() -> Vector3:
	var angle := randf() * TAU
	var radius := randf_range(2.0, patrol_radius)
	return _patrol_origin + Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)


func _move_toward(target: Vector3, speed: float, delta: float) -> void:
	var dir := target - global_position
	dir.y = 0.0
	if dir != Vector3.ZERO:
		dir = dir.normalized()
	velocity.x = move_toward(velocity.x, dir.x * speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, acceleration * delta)
	if dir != Vector3.ZERO:
		look_at(global_position + dir, Vector3.UP)


func _look_at_player() -> void:
	if is_instance_valid(player):
		var dir := player.global_position - global_position
		dir.y = 0.0
		if dir != Vector3.ZERO:
			look_at(global_position + dir.normalized(), Vector3.UP)


func _do_attack() -> void:
	if enemy_type == EnemyType.MELEE:
		if is_instance_valid(player) and player.has_method("take_damage"):
			player.take_damage(attack_damage)
	else:
		_fire_projectile()


func _fire_projectile() -> void:
	if projectile_scene == null or not is_instance_valid(player):
		return
	var muzzle_node := get_node_or_null("Muzzle") as Node3D
	var origin: Vector3 = muzzle_node.global_position if is_instance_valid(muzzle_node) else global_position + Vector3.UP * 1.3
	var proj := projectile_scene.instantiate()
	get_tree().current_scene.add_child(proj)
	if proj.has_method("setup"):
		proj.setup(origin, player.global_position + Vector3.UP * 0.8)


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
	_hurt_flash = 0.08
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


func _update_health_bar() -> void:
	var ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
	health_fill.scale.x = ratio
	health_fill.position.x = -0.5 + ratio * 0.5
	health_bar.visible = ratio < 1.0
