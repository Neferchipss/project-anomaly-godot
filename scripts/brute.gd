extends CharacterBody3D

@export var max_health := 150
@export var walk_speed := 3.5
@export var charge_speed := 12.0
@export var acceleration := 12.0
@export var charge_threshold := 9.0
@export var preferred_range := 16.0
@export var attack_interval := 2.8
@export var projectile_scene: PackedScene
@export var death_burst_scene: PackedScene
@export var charge_cooldown := 5.0
@export var melee_damage := 35

@onready var body_meshes: Node3D = $Visuals
@onready var health_bar: Node3D = $HealthBar
@onready var health_fill: MeshInstance3D = $HealthBar/Fill
@onready var damage_label: Label3D = $DamageLabel
@onready var muzzle: Node3D = $Visuals/HumanTorso/GunArm/Muzzle
@onready var charge_fx: OmniLight3D = $Visuals/HumanTorso/GunArm/Muzzle/ChargeFX

enum State { IDLE, RANGED, CHARGE, WINDUP }

var health := 0
var player: Node3D
var _current_state := State.IDLE
var _attack_cooldown := 1.0
var _charge_cooldown := 0.0
var _windup_time := 0.0
var _hurt_flash := 0.0
var _damage_label_time := 0.0
var _base_visual_scale := Vector3.ONE
var _flash_material: StandardMaterial3D


func _ready() -> void:
	add_to_group("enemy")
	health = max_health
	_base_visual_scale = body_meshes.scale
	player = get_tree().get_first_node_in_group("player") as Node3D
	_update_health_bar()
	
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.albedo_color = Color.WHITE
	
	charge_fx.visible = false


func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(_attack_cooldown - delta, 0.0)
	_charge_cooldown = maxf(_charge_cooldown - delta, 0.0)
	_hurt_flash = maxf(_hurt_flash - delta, 0.0)
	_damage_label_time = maxf(_damage_label_time - delta, 0.0)
	
	_apply_visual_feedback()
	
	if not is_instance_valid(player):
		return

	var to_player := player.global_position - global_position
	var distance := to_player.length()
	
	match _current_state:
		State.IDLE:
			_current_state = State.RANGED
			
		State.RANGED:
			_handle_ranged_state(to_player, distance, delta)
			
		State.CHARGE:
			_handle_charge_state(to_player, distance, delta)
			
		State.WINDUP:
			_handle_windup_state(delta)

	if not is_on_floor():
		velocity.y -= 18.0 * delta

	move_and_slide()


func _handle_ranged_state(to_player: Vector3, distance: float, delta: float) -> void:
	if distance < charge_threshold and _charge_cooldown <= 0.0:
		_current_state = State.CHARGE
		return
	
	var desired_dir := Vector3.ZERO
	if distance > preferred_range:
		desired_dir = to_player.normalized()
	elif distance < preferred_range - 2.0:
		desired_dir = -to_player.normalized()
	
	velocity.x = move_toward(velocity.x, desired_dir.x * walk_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired_dir.z * walk_speed, acceleration * delta)
	
	look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
	
	if _attack_cooldown <= 0.0:
		_start_windup()


func _handle_charge_state(to_player: Vector3, distance: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, to_player.normalized().x * charge_speed, acceleration * 2.0 * delta)
	velocity.z = move_toward(velocity.z, to_player.normalized().z * charge_speed, acceleration * 2.0 * delta)
	
	look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
	
	if distance < 2.5:
		if player.has_method("take_damage"):
			player.take_damage(melee_damage)
		_current_state = State.RANGED
		_charge_cooldown = charge_cooldown
		_attack_cooldown = 1.0
	elif distance > charge_threshold + 6.0:
		_current_state = State.RANGED
		_charge_cooldown = 2.0


func _start_windup() -> void:
	_current_state = State.WINDUP
	_windup_time = 1.0
	charge_fx.visible = true
	velocity = Vector3.ZERO


func _handle_windup_state(delta: float) -> void:
	_windup_time -= delta
	charge_fx.light_energy = (1.0 - _windup_time) * 5.0
	
	look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)
	
	if _windup_time <= 0.0:
		_fire_projectile()
		_current_state = State.RANGED
		_attack_cooldown = attack_interval
		charge_fx.visible = false


func _fire_projectile() -> void:
	if projectile_scene == null:
		return
	var proj := projectile_scene.instantiate()
	get_tree().current_scene.add_child(proj)
	if proj.has_method("setup"):
		proj.setup(muzzle.global_position, player.global_position + Vector3.UP * 0.8)


func take_damage(amount: int, _hit_position: Vector3, _direction: Vector3) -> bool:
	return _apply_damage(amount, false)


func take_weak_point_damage(amount: int, _hit_position: Vector3, _direction: Vector3, multiplier: float, rage_gain: float) -> bool:
	if is_instance_valid(player) and player.has_method("add_rage"):
		player.add_rage(rage_gain)
	if is_instance_valid(player) and player.has_method("apply_hitstop"):
		player.apply_hitstop(0.06, 0.015)
	return _apply_damage(int(round(amount * multiplier)), true)


func apply_blast_impulse(origin: Vector3, strength: float) -> void:
	var direction := global_position + Vector3.UP * 1.2 - origin
	direction = direction.normalized()
	velocity += direction * strength * 0.6


func _apply_damage(amount: int, weak_hit: bool) -> bool:
	health -= amount
	_hurt_flash = 0.12
	_damage_label_time = 0.45
	damage_label.text = "-%d%s" % [amount, "!!" if weak_hit else ""]
	damage_label.visible = true
	_update_health_bar()
	
	if health <= 0:
		_start_death()
		return true
	return false


func _start_death() -> void:
	if is_instance_valid(player):
		if player.has_method("apply_hitstop"):
			player.apply_hitstop(0.10, 0.015)
		if player.has_method("add_screen_shake"):
			player.add_screen_shake(0.30, 0.14)
	if death_burst_scene:
		var burst := death_burst_scene.instantiate() as Node3D
		get_tree().current_scene.add_child(burst)
		burst.global_position = global_position + Vector3.UP * 1.2
		burst.scale = Vector3.ONE * 2.2
	queue_free()


func _apply_visual_feedback() -> void:
	body_meshes.scale = _base_visual_scale * (1.06 if _hurt_flash > 0.0 else 1.0)
	for child in body_meshes.get_children():
		if child is MeshInstance3D:
			child.material_overlay = _flash_material if _hurt_flash > 0.0 else null
		for subchild in child.get_children():
			if subchild is MeshInstance3D:
				subchild.material_overlay = _flash_material if _hurt_flash > 0.0 else null

	if damage_label.visible:
		damage_label.position.y = 2.8 + (0.25 * (1.0 - _damage_label_time / 0.45))
		damage_label.visible = _damage_label_time > 0.0
	
	if is_instance_valid(player):
		health_bar.look_at(Vector3(player.global_position.x, health_bar.global_position.y, player.global_position.z), Vector3.UP)


func _update_health_bar() -> void:
	var ratio := clampf(float(health) / float(max_health), 0.0, 1.0)
	health_fill.scale.x = ratio
	health_fill.position.x = -0.5 + ratio * 0.5
	health_bar.visible = ratio < 1.0
