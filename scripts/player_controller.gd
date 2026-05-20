extends CharacterBody3D

@export var move_speed := 9.0
@export var acceleration := 32.0
@export var air_acceleration := 10.0
@export var jump_velocity := 6.0
@export var gravity := 18.0
@export var mouse_sensitivity := 0.0022
@export var dash_speed := 22.0
@export var dash_duration := 0.12
@export var dash_cooldown := 0.7
@export var rage_max := 100.0
@export var enraged_duration := 1.5
@export var satchel_scene: PackedScene
@export var satchel_throw_speed := 17.0
@export var satchel_cooldown := 6.0
@export var max_blast_horizontal_speed := 28.0
@export var max_blast_up_speed := 16.0
@export var max_fall_speed := 32.0
@export var controller_look_sensitivity := 3.0
@export var aim_fov_reduction := 10.0
@export var grapple_max_range := 25.0
@export var grapple_pull_strength := 32.0
@export var grapple_max_time := 8.0
@export var grapple_strafe_accel := 14.0
@export var grapple_launch_speed := 16.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var weapon: Node = $Head/Camera3D/PrototypeWeapon
@onready var grapple_cable: MeshInstance3D = $Head/GrappleCable
@onready var grapple_hook: MeshInstance3D = $Head/GrappleHook
@onready var grapple_label: Label = $HUD/GrappleLabel
@onready var mod_label: Label = $HUD/ModLabel
@onready var health_label: Label = $HUD/HealthLabel
@onready var dash_label: Label = $HUD/DashLabel
@onready var satchel_label: Label = $HUD/SatchelLabel
@onready var rage_label: Label = $HUD/RageLabel
@onready var rage_fill: ColorRect = $HUD/RageBar/Fill
@onready var rage_overlay: ColorRect = $HUD/RageOverlay
@onready var speed_lines: ColorRect = $HUD/SpeedLines
@onready var dash_chroma: ColorRect = $HUD/DashChroma
@onready var hit_marker: Label = $HUD/HitMarker
@onready var damage_overlay: ColorRect = $HUD/DamageOverlay
@onready var debug_ui: CanvasLayer = $DebugUI
@onready var fps_label: Label = $HUD/FPSLabel
@onready var sens_slider: HSlider = $DebugUI/PanelContainer/VBoxContainer/OptionsSection/Sensitivity/Slider
@onready var fov_slider: HSlider = $DebugUI/PanelContainer/VBoxContainer/OptionsSection/FOV/Slider
@onready var vol_slider: HSlider = $DebugUI/PanelContainer/VBoxContainer/OptionsSection/Volume/Slider


var health := 100
var rage := 0.0
var is_enraged := false
var is_god_mode := false
var is_infinite_rage := false
var is_sliding := false
var _slide_time := 0.0
var _slide_direction := Vector3.ZERO
var _enraged_time := 0.0
var _next_shot_boost_available := false
var _pitch := 0.0
var _dash_time := 0.0
var _dash_cooldown_time := 0.0
var _dash_direction := Vector3.ZERO
var _dash_lean := 0.0
var _satchel_cooldown_time := 0.0
var _is_grappling := false
var _grapple_target := Vector3.ZERO
var _grapple_time := 0.0
var _hit_marker_time := 0.0
var _damage_overlay_time := 0.0
var _shake_time := 0.0
var _shake_strength := 0.0
var _weapon_kick := 0.0
var _hitstop_time := 0.0
var _base_camera_fov := 82.0
var _weapon_base_position := Vector3.ZERO


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_base_camera_fov = camera.fov
	_weapon_base_position = weapon.position
	_update_hud()

	# Connect Debug UI signals
	$DebugUI/PanelContainer/VBoxContainer/DebugSection/GodMode.toggled.connect(func(t): is_god_mode = t)
	$DebugUI/PanelContainer/VBoxContainer/DebugSection/InfRage.toggled.connect(func(t): is_infinite_rage = t)
	$DebugUI/PanelContainer/VBoxContainer/DebugSection/SpawnMelee.pressed.connect(_spawn_melee)
	$DebugUI/PanelContainer/VBoxContainer/DebugSection/SpawnRanged.pressed.connect(_spawn_ranged)
	$DebugUI/PanelContainer/VBoxContainer/DebugSection/SpawnBrute.pressed.connect(_spawn_brute)
	$DebugUI/PanelContainer/VBoxContainer/DebugSection/ResetPlayer.pressed.connect(_reset_player)

	sens_slider.value_changed.connect(func(v): mouse_sensitivity = v)
	fov_slider.value_changed.connect(func(v): camera.fov = v; _base_camera_fov = v)
	vol_slider.value_changed.connect(func(v): AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(v)))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug_menu"):
		debug_ui.visible = !debug_ui.visible
		if debug_ui.visible:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	if debug_ui.visible:
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_pitch = clamp(_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-86.0), deg_to_rad(86.0))
		head.rotation.x = _pitch
		if is_instance_valid(weapon) and weapon.has_method("apply_sway"):
			weapon.apply_sway(event.relative)

	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event.is_action_pressed("weapon_mod_next"):
		weapon.next_mod()
		_update_hud()

	if event.is_action_pressed("weapon_mod_precision"):
		weapon.select_mod(0)
		_update_hud()

	if event.is_action_pressed("weapon_mod_scatter"):
		weapon.select_mod(1)
		_update_hud()

	if event.is_action_pressed("weapon_mod_sustained"):
		weapon.select_mod(2)
		_update_hud()


func _physics_process(delta: float) -> void:
	_dash_cooldown_time = maxf(_dash_cooldown_time - delta, 0.0)
	_hit_marker_time = maxf(_hit_marker_time - delta, 0.0)
	_damage_overlay_time = maxf(_damage_overlay_time - delta, 0.0)
	_shake_time = maxf(_shake_time - delta, 0.0)
	_weapon_kick = move_toward(_weapon_kick, 0.0, 9.0 * delta)
	if is_enraged:
		if not is_infinite_rage:
			_enraged_time = maxf(_enraged_time - delta, 0.0)
		if _enraged_time <= 0.0:
			_end_enraged()

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var look_dir := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if look_dir.length() > 0.05:
		rotate_y(-look_dir.x * controller_look_sensitivity * delta)
		_pitch = clamp(_pitch - look_dir.y * controller_look_sensitivity * delta, deg_to_rad(-86.0), deg_to_rad(86.0))
		head.rotation.x = _pitch

	var wish_dir := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	# Sliding
	if is_on_floor() and Input.is_action_just_pressed("slide") and velocity.length() > 5.0 and not is_sliding:
		is_sliding = true
		_slide_direction = velocity.normalized()
		_slide_time = 1.2
	
	if is_sliding:
		if not Input.is_action_pressed("slide") or velocity.length() < 3.0 or not is_on_floor() or Input.is_action_just_pressed("jump"):
			is_sliding = false
		else:
			_slide_time -= delta
			velocity.x = move_toward(velocity.x, _slide_direction.x * move_speed * 1.5, acceleration * 0.25 * delta)
			velocity.z = move_toward(velocity.z, _slide_direction.z * move_speed * 1.5, acceleration * 0.25 * delta)
	
	# Camera height and FOV juice
	var target_height := 1.55 if not is_sliding else 0.85
	var target_fov := _base_camera_fov if not is_sliding else _base_camera_fov + 8.0
	head.position.y = move_toward(head.position.y, target_height, 8.0 * delta)
	camera.fov = move_toward(camera.fov, target_fov, 60.0 * delta)

	if Input.is_action_just_pressed("dash") and _dash_cooldown_time <= 0.0 and is_enraged:
		_start_dash(wish_dir)

	if Input.is_action_just_pressed("satchel"):
		_throw_satchel()

	if Input.is_action_just_pressed("grapple"):
		if _is_grappling:
			_redirect_grapple()
		else:
			_try_grapple()

	if _dash_time > 0.0:
		_dash_time -= delta
		velocity.x = _dash_direction.x * dash_speed
		velocity.z = _dash_direction.z * dash_speed
	elif _is_grappling:
		if wish_dir.length() > 0.05:
			velocity.x += wish_dir.x * grapple_strafe_accel * delta
			velocity.z += wish_dir.z * grapple_strafe_accel * delta
	elif not is_sliding:
		var target := wish_dir * move_speed
		var accel := acceleration if is_on_floor() else air_acceleration
		velocity.x = move_toward(velocity.x, target.x, accel * delta)
		velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if _is_grappling:
		_grapple_time -= delta
		var dir := (_grapple_target - global_position).normalized()
		velocity += dir * grapple_pull_strength * delta
		if not is_on_floor():
			velocity.y = maxf(velocity.y - gravity * 0.55 * delta, -max_fall_speed)
		if global_position.distance_to(_grapple_target) < 1.2 or _grapple_time <= 0.0:
			_end_grapple()
		elif Input.is_action_just_pressed("jump"):
			_end_grapple()
			velocity.y = minf(velocity.y + jump_velocity, max_blast_up_speed)
	elif is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_velocity
	else:
		velocity.y = maxf(velocity.y - gravity * delta, -max_fall_speed)

	move_and_slide()

	if Input.is_action_pressed("shoot"):
		weapon.try_fire()

	_update_feedback()


func _process(_delta: float) -> void:
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()


func take_damage(amount: int, _position: Vector3 = Vector3.ZERO, _direction: Vector3 = Vector3.ZERO) -> void:
	if is_god_mode:
		return
	health = maxi(health - amount, 0)
	_damage_overlay_time = 0.24
	add_screen_shake(0.16, 0.09)
	_update_hud()
	if health <= 0:
		global_position = Vector3(0.0, 2.0, 6.0)
		health = 100
		velocity = Vector3.ZERO
		_update_hud()


func apply_blast_impulse(origin: Vector3, strength: float) -> void:
	var direction := global_position + Vector3.UP * 0.8 - origin
	if direction == Vector3.ZERO:
		direction = Vector3.UP
	direction = direction.normalized()
	direction.y = maxf(direction.y, 0.35)
	direction = direction.normalized()

	var impulse := direction * strength
	var horizontal := Vector2(velocity.x + impulse.x, velocity.z + impulse.z)
	if horizontal.length() > max_blast_horizontal_speed:
		horizontal = horizontal.normalized() * max_blast_horizontal_speed
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	velocity.y = clampf(velocity.y + impulse.y, -max_fall_speed, max_blast_up_speed)
	add_screen_shake(0.28, 0.18)


func show_hit_marker(killed: bool = false) -> void:
	_hit_marker_time = 0.16 if not killed else 0.32
	if killed:
		hit_marker.text = "X"
		hit_marker.modulate = Color(1.0, 0.18, 0.12, 1.0)
		add_screen_shake(0.08, 0.045)
	else:
		hit_marker.text = "x"
		hit_marker.modulate = Color(0.75, 1.0, 0.72, 1.0)


func add_rage(amount: float) -> void:
	if is_enraged and not is_infinite_rage:
		return
	var gain = amount if not is_infinite_rage else rage_max
	rage = minf(rage + gain, rage_max)
	_update_hud()
	if rage >= rage_max:
		_start_enraged()


func add_screen_shake(duration: float, strength: float) -> void:
	_shake_time = maxf(_shake_time, duration)
	_shake_strength = maxf(_shake_strength, strength)


func add_weapon_kick(amount: float) -> void:
	_weapon_kick = minf(_weapon_kick + amount, 0.12)
	if is_instance_valid(weapon) and weapon.has_method("apply_recoil"):
		weapon.apply_recoil(amount)


func apply_hitstop(duration: float = 0.04, scale: float = 0.02) -> void:
	Engine.time_scale = scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0


func consume_shot_multiplier() -> float:
	if is_enraged and _next_shot_boost_available:
		_next_shot_boost_available = false
		return 3.0
	return 1.0


func _start_dash(wish_dir: Vector3) -> void:
	_dash_direction = wish_dir
	if _dash_direction == Vector3.ZERO:
		_dash_direction = -global_transform.basis.z
	_dash_direction.y = 0.0
	_dash_direction = _dash_direction.normalized()
	_dash_lean = _dash_direction.dot(camera.global_transform.basis.x)
	_dash_time = dash_duration
	_dash_cooldown_time = dash_cooldown
	add_screen_shake(0.18, 0.11)
	add_weapon_kick(0.14)


func _throw_satchel() -> void:
	if satchel_scene == null:
		return
	var satchel := satchel_scene.instantiate()
	get_tree().current_scene.add_child(satchel)
	var origin := camera.global_position + (-camera.global_transform.basis.z * 0.75)
	var direction := -camera.global_transform.basis.z
	if satchel.has_method("throw_from"):
		satchel.throw_from(origin, direction * satchel_throw_speed, self)
	add_weapon_kick(0.06)


func _try_grapple() -> void:
	var space := get_world_3d().direct_space_state
	var params := PhysicsRayQueryParameters3D.create(
		camera.global_position,
		camera.global_position + (-camera.global_transform.basis.z * grapple_max_range)
	)
	params.exclude = [self]
	var result := space.intersect_ray(params)
	if result.is_empty():
		return
	_is_grappling = true
	_grapple_target = result.position
	_grapple_time = grapple_max_time
	add_weapon_kick(0.08)
	add_screen_shake(0.12, 0.07)
	_update_hud()


func _end_grapple() -> void:
	_is_grappling = false
	_update_hud()


func _redirect_grapple() -> void:
	var space := get_world_3d().direct_space_state
	var params := PhysicsRayQueryParameters3D.create(
		camera.global_position,
		camera.global_position + (-camera.global_transform.basis.z * grapple_max_range)
	)
	params.exclude = [self]
	var result := space.intersect_ray(params)
	if result.is_empty():
		_end_grapple()
		return
	var dir_old := (_grapple_target - global_position).normalized()
	var dir_new := ((result.position as Vector3) - global_position).normalized()
	var bisector := (dir_old + dir_new).normalized()
	var launch_speed := maxf(velocity.length(), grapple_launch_speed)
	velocity = bisector * launch_speed
	_grapple_target = result.position
	_grapple_time = grapple_max_time
	add_weapon_kick(0.1)
	add_screen_shake(0.14, 0.08)
	_update_hud()


func _update_grapple_visual() -> void:
	if not _is_grappling:
		grapple_cable.visible = false
		grapple_hook.visible = false
		return
	grapple_cable.visible = true
	grapple_hook.visible = true
	var start := camera.global_position + camera.global_transform.basis * Vector3(0.15, -0.15, -0.4)
	var diff := _grapple_target - start
	grapple_cable.global_position = start + diff * 0.5
	grapple_cable.look_at(_grapple_target, Vector3.UP)
	grapple_cable.rotation.x += PI / 2.0
	grapple_cable.scale.y = diff.length()
	grapple_hook.global_position = _grapple_target


func _start_enraged() -> void:
	is_enraged = true
	_enraged_time = enraged_duration
	_next_shot_boost_available = true
	rage = rage_max
	add_screen_shake(0.22, 0.08)
	_update_hud()


func _end_enraged() -> void:
	is_enraged = false
	_enraged_time = 0.0
	_next_shot_boost_available = false
	rage = 0.0
	_update_hud()


func _spawn_melee() -> void:
	var scene = load("res://scenes/fodder_melee.tscn")
	if scene:
		var enemy = scene.instantiate()
		get_tree().current_scene.add_child(enemy)
		enemy.global_position = global_position - global_transform.basis.z * 4.0 + Vector3.UP * 0.1


func _spawn_ranged() -> void:
	var scene = load("res://scenes/fodder_ranged.tscn")
	if scene:
		var enemy = scene.instantiate()
		get_tree().current_scene.add_child(enemy)
		enemy.global_position = global_position - global_transform.basis.z * 4.0 + Vector3.UP * 0.1


func _spawn_brute() -> void:
	var scene = load("res://scenes/brute.tscn")
	if scene:
		var enemy = scene.instantiate()
		get_tree().current_scene.add_child(enemy)
		enemy.global_position = global_position - global_transform.basis.z * 6.0 + Vector3.UP * 0.1


func _reset_player() -> void:
	global_position = Vector3(0.0, 1.1, 7.0)
	velocity = Vector3.ZERO
	_pitch = 0.0
	rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO


func _update_hud() -> void:
	if is_instance_valid(mod_label) and is_instance_valid(weapon):
		mod_label.text = "Mod: %s  [R]\n%s" % [weapon.current_mod_name(), weapon.current_mod_stats()]
	if is_instance_valid(health_label):
		health_label.text = "HP: %d" % health
	if is_instance_valid(satchel_label):
		satchel_label.text = "Satchel: READY [Q]"
		satchel_label.modulate = Color(0.55, 0.9, 1.0, 1.0)
	if is_instance_valid(grapple_label):
		if _is_grappling:
			grapple_label.text = "Grapple: ACTIVE"
			grapple_label.modulate = Color(0.2, 1.0, 0.9, 1.0)
		else:
			grapple_label.text = "Grapple: READY [E]"
			grapple_label.modulate = Color(0.55, 0.9, 1.0, 1.0)
	if is_instance_valid(rage_label):
		if is_enraged:
			rage_label.text = "RAGE: ENRAGED %.1fs" % _enraged_time
		else:
			rage_label.text = "RAGE: %d%%" % int((rage / rage_max) * 100.0)
	if is_instance_valid(rage_fill):
		var ratio := 1.0 if is_enraged else clampf(rage / rage_max, 0.0, 1.0)
		rage_fill.scale.x = ratio


func _update_feedback() -> void:
	var dash_intensity := clampf(_dash_time / dash_duration, 0.0, 1.0)
	_apply_camera_feedback()
	_update_grapple_visual()
	if is_instance_valid(speed_lines):
		speed_lines.material.set_shader_parameter("intensity", dash_intensity)
	if is_instance_valid(dash_chroma):
		dash_chroma.material.set_shader_parameter("intensity", dash_intensity)

	if is_instance_valid(hit_marker):
		hit_marker.visible = _hit_marker_time > 0.0
		hit_marker.scale = Vector2.ONE * lerpf(1.45, 0.9, 1.0 - (_hit_marker_time / 0.32))

	if is_instance_valid(damage_overlay):
		damage_overlay.visible = _damage_overlay_time > 0.0
		damage_overlay.modulate.a = minf(_damage_overlay_time / 0.18, 1.0) * 0.42

	if is_instance_valid(dash_label):
		if not is_enraged:
			dash_label.text = "Dash: RAGE ONLY"
			dash_label.modulate = Color(0.7, 0.72, 0.78, 1.0)
		elif _dash_cooldown_time <= 0.0:
			dash_label.text = "Dash: READY"
			dash_label.modulate = Color(0.55, 1.0, 0.72, 1.0)
		else:
			dash_label.text = "Dash: %.1fs" % _dash_cooldown_time
			dash_label.modulate = Color(1.0, 0.72, 0.38, 1.0)

	if is_instance_valid(rage_overlay):
		rage_overlay.visible = is_enraged
		rage_overlay.modulate.a = 0.12 + sin(Time.get_ticks_msec() * 0.018) * 0.04

	if is_instance_valid(rage_label):
		if is_enraged:
			rage_label.text = "RAGE: ENRAGED %.1fs" % _enraged_time
		else:
			rage_label.text = "RAGE: %d%%" % int((rage / rage_max) * 100.0)


func _apply_camera_feedback() -> void:
	var shake := Vector3.ZERO
	if _shake_time > 0.0:
		var shake_ratio := clampf(_shake_time / 0.28, 0.0, 1.0)
		shake = Vector3(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength),
			0.0
		) * shake_ratio
	else:
		_shake_strength = 0.0

	camera.position = shake
	var dash_t := clampf(_dash_time / dash_duration, 0.0, 1.0)
	var lean_angle := -_dash_lean * 0.065 * dash_t
	var shake_roll := randf_range(-_shake_strength, _shake_strength) * 0.45 if _shake_time > 0.0 else 0.0
	camera.rotation.z = lean_angle + shake_roll
	var aim_offset := -aim_fov_reduction if Input.is_action_pressed("aim") else 0.0
	var grapple_fov := 6.0 if _is_grappling else 0.0
	var dash_fov := 14.0 * dash_t
	camera.fov = lerpf(camera.fov, _base_camera_fov + aim_offset + (5.0 if is_enraged else 0.0) + (_weapon_kick * 42.0) + grapple_fov + dash_fov, 0.18)
	weapon.position = _weapon_base_position + Vector3(
		-_dash_lean * 0.045 * dash_t,
		-_weapon_kick * 0.25,
		_weapon_kick
	)
