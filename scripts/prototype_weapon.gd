extends Node3D

@export var camera_path: NodePath
@export var hit_mask := 1
@export var impact_scene: PackedScene
@export var decal_scene: PackedScene

@onready var camera: Camera3D = get_node(camera_path)
@onready var muzzle_flash: MeshInstance3D = $MuzzleFlash
@onready var player: Node = owner
@onready var barrel_precision: MeshInstance3D = $BarrelPrecision
@onready var barrel_scatter: MeshInstance3D = $BarrelScatter
@onready var barrel_sustained: MeshInstance3D = $BarrelSustained
@onready var mod_indicator: MeshInstance3D = $ModIndicator

class WeaponSpring:
	var target := Vector3.ZERO
	var position := Vector3.ZERO
	var velocity := Vector3.ZERO
	var stiffness := 180.0
	var damping := 15.0

	func update(delta: float) -> Vector3:
		var force = (target - position) * stiffness
		velocity += force * delta
		velocity *= clampf(1.0 - damping * delta, 0.0, 1.0)
		position += velocity * delta
		return position

var _sway_spring := WeaponSpring.new()
var _recoil_spring := WeaponSpring.new()
var _bob_time := 0.0
var _base_position := Vector3.ZERO
var _base_rotation := Vector3.ZERO

var mods := [
	{
		"name": "Precision",
		"damage": 28,
		"range": 80.0,
		"fire_interval": 0.28,
		"pellets": 1,
		"spread": 0.002
	},
	{
		"name": "Scatter",
		"damage": 12,
		"range": 35.0,
		"fire_interval": 0.75,
		"pellets": 8,
		"spread": 0.08
	},
	{
		"name": "Sustained",
		"damage": 9,
		"range": 60.0,
		"fire_interval": 0.085,
		"pellets": 1,
		"spread": 0.018
	}
]

var _mod_index := 0
var _cooldown := 0.0
var _flash_time := 0.0


func _ready() -> void:
	_base_position = position
	_base_rotation = rotation
	_recoil_spring.stiffness = 240.0
	_recoil_spring.damping = 22.0
	_update_visuals()


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_flash_time = maxf(_flash_time - delta, 0.0)
	muzzle_flash.visible = _flash_time > 0.0

	# Sway and Bob
	var sway_pos := _sway_spring.update(delta)
	var recoil_rot := _recoil_spring.update(delta)

	var p_vel := Vector3.ZERO
	if player:
		p_vel = player.velocity
	
	var horizontal_vel := Vector2(p_vel.x, p_vel.z).length()
	var bob_offset := Vector3.ZERO
	if horizontal_vel > 0.1 and player and player.is_on_floor():
		_bob_time += delta * horizontal_vel * 1.4
		bob_offset.x = sin(_bob_time * 0.5) * 0.015
		bob_offset.y = abs(sin(_bob_time)) * 0.012
	else:
		_bob_time = move_toward(_bob_time, 0.0, delta * 5.0)

	position = _base_position + sway_pos + bob_offset
	rotation.x = _base_rotation.x + recoil_rot.x
	rotation.y = _base_rotation.y + sway_pos.x * 0.5
	rotation.z = _base_rotation.z + sway_pos.x * 1.5


func apply_sway(amount: Vector2) -> void:
	_sway_spring.velocity += Vector3(amount.x, amount.y, 0.0) * 0.012


func apply_recoil(amount: float) -> void:
	_recoil_spring.velocity.x -= amount * 4.5
	_recoil_spring.velocity.z += randf_range(-amount, amount) * 2.0


func try_fire() -> void:
	if _cooldown > 0.0:
		return

	var mod: Dictionary = mods[_mod_index]
	_cooldown = float(mod["fire_interval"])
	_flash_time = 0.045
	if player and player.has_method("add_weapon_kick"):
		player.add_weapon_kick(0.035 if int(mod["pellets"]) <= 1 else 0.075)
	var shot_multiplier := 1.0
	if player and player.has_method("consume_shot_multiplier"):
		shot_multiplier = player.consume_shot_multiplier()

	for pellet in int(mod["pellets"]):
		_fire_ray(mod, shot_multiplier)


func next_mod() -> void:
	_mod_index = (_mod_index + 1) % mods.size()
	_update_visuals()


func select_mod(index: int) -> void:
	_mod_index = clampi(index, 0, mods.size() - 1)
	_update_visuals()


func _update_visuals() -> void:
	if not is_node_ready():
		await ready
	
	barrel_precision.visible = _mod_index == 0
	barrel_scatter.visible = _mod_index == 1
	barrel_sustained.visible = _mod_index == 2
	
	var indicator_mat = mod_indicator.get_surface_override_material(0)
	if not indicator_mat:
		indicator_mat = mod_indicator.mesh.surface_get_material(0).duplicate()
		mod_indicator.set_surface_override_material(0, indicator_mat)
	
	match _mod_index:
		0: # Precision
			indicator_mat.albedo_color = Color(0.0, 0.8, 1.0)
			muzzle_flash.position.z = -0.95
		1: # Scatter
			indicator_mat.albedo_color = Color(1.0, 0.4, 0.1)
			muzzle_flash.position.z = -0.6
		2: # Sustained
			indicator_mat.albedo_color = Color(0.2, 1.0, 0.4)
			muzzle_flash.position.z = -0.8


func current_mod_name() -> String:
	return str(mods[_mod_index]["name"])


func current_mod_stats() -> String:
	var mod: Dictionary = mods[_mod_index]
	return "DMG %d  ROF %.2fs  RNG %dm" % [
		int(mod["damage"]),
		float(mod["fire_interval"]),
		int(mod["range"])
	]


func _fire_ray(mod: Dictionary, shot_multiplier: float) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var center := viewport_size * 0.5
	var spread := Vector2(
		randf_range(-float(mod["spread"]), float(mod["spread"])),
		randf_range(-float(mod["spread"]), float(mod["spread"]))
	) * viewport_size
	var origin := camera.project_ray_origin(center + spread)
	var direction := camera.project_ray_normal(center + spread)
	var ray_end: Vector3 = origin + direction * float(mod["range"])

	var query := PhysicsRayQueryParameters3D.create(origin, ray_end, hit_mask)
	query.collide_with_areas = true
	query.collide_with_bodies = true

	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return

	_spawn_impact(hit.position, hit.normal)

	var target := hit.collider as Node
	if target == null:
		return

	if target.has_method("take_damage"):
		var killed: bool = target.take_damage(int(round(int(mod["damage"]) * shot_multiplier)), hit.position, direction)
		_report_hit(killed)
	elif target.get_parent() and target.get_parent().has_method("take_damage"):
		var killed: bool = target.get_parent().take_damage(int(round(int(mod["damage"]) * shot_multiplier)), hit.position, direction)
		_report_hit(killed)


func _report_hit(killed: bool) -> void:
	if player and player.has_method("show_hit_marker"):
		player.show_hit_marker(killed)


func _spawn_impact(hit_position: Vector3, normal: Vector3) -> void:
	if impact_scene:
		var impact := impact_scene.instantiate() as Node3D
		get_tree().current_scene.add_child(impact)
		impact.global_position = hit_position + normal * 0.025
		if normal != Vector3.ZERO:
			var up := Vector3.UP if abs(normal.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
			impact.look_at(impact.global_position + normal, up)

	if decal_scene:
		var decal := decal_scene.instantiate() as Node3D
		get_tree().current_scene.add_child(decal)
		decal.global_position = hit_position
		if normal != Vector3.ZERO:
			var up := Vector3.UP if abs(normal.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
			decal.look_at(decal.global_position + normal, up)
