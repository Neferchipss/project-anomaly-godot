extends Node3D

## Specialized controller for scripted player-like behavior in cinematics.

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var weapon: Node3D = $Head/Camera3D/PrototypeWeapon
@onready var grapple_cable: MeshInstance3D = $Head/GrappleCable
@onready var grapple_hook: MeshInstance3D = $Head/GrappleHook

var velocity := Vector3.ZERO
var is_enraged := false
var _enraged_glow := 0.0
var _grapple_active := false
var _grapple_target := Vector3.ZERO
var _last_position := Vector3.ZERO
var _next_shot_boost_available := false

func _ready() -> void:
	_last_position = global_position
	if grapple_cable:
		grapple_cable.visible = false
	if grapple_hook:
		grapple_hook.visible = false

func _process(delta: float) -> void:
	if delta > 0.0:
		velocity = (global_position - _last_position) / delta
		_last_position = global_position

	if _grapple_active and grapple_cable:
		_update_grapple_cable()
	
	if is_enraged:
		_enraged_glow = move_toward(_enraged_glow, 1.0, delta * 2.0)
	else:
		_enraged_glow = move_toward(_enraged_glow, 0.0, delta * 4.0)

func trigger_shoot() -> void:
	if weapon and weapon.has_method("try_fire"):
		weapon.try_fire()

func switch_mod(index: int) -> void:
	if weapon and weapon.has_method("select_mod"):
		weapon.select_mod(index)
		# Add a little procedural kick for the swap
		if weapon.has_method("apply_recoil"):
			weapon.apply_recoil(0.05)

func set_enraged(active: bool) -> void:
	is_enraged = active
	_next_shot_boost_available = active
	if active and camera:
		var tween = create_tween()
		tween.tween_property(camera, "fov", 96.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(camera, "fov", 82.0, 0.6).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)

func perform_dash(_direction: Vector3) -> void:
	# Visual-only: position is driven by the AnimationPlayer track.
	# Tweening position here would conflict with and lose to the track.
	if weapon and weapon.has_method("apply_recoil"):
		weapon.apply_recoil(0.1)
	if camera:
		var tween = create_tween()
		tween.tween_property(camera, "fov", camera.fov + 14.0, 0.07).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
		tween.tween_property(camera, "fov", 82.0, 0.35).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN)

func start_grapple(target: Vector3) -> void:
	_grapple_active = true
	_grapple_target = target
	if grapple_cable:
		grapple_cable.visible = true
	if grapple_hook:
		grapple_hook.visible = true
	
func trigger_burst(count: int, interval: float) -> void:
	for i in count:
		trigger_shoot()
		if i < count - 1:
			await get_tree().create_timer(interval).timeout

func trigger_satchel() -> void:
	var scene := load("res://scenes/satchel_charge.tscn") as PackedScene
	if scene == null:
		return
	var satchel := scene.instantiate()
	get_tree().current_scene.add_child(satchel)
	var throw_dir := -head.global_transform.basis.z
	var origin := head.global_position + throw_dir * 0.5
	if satchel.has_method("throw_from"):
		satchel.throw_from(origin, throw_dir * 14.0, self)
	if weapon and weapon.has_method("apply_recoil"):
		weapon.apply_recoil(0.06)

func stop_grapple() -> void:
	_grapple_active = false
	if grapple_cable:
		grapple_cable.visible = false
	if grapple_hook:
		grapple_hook.visible = false

func is_on_floor() -> bool:
	return global_position.y <= 0.05

func add_weapon_kick(_amount: float) -> void:
	pass

func consume_shot_multiplier() -> float:
	if is_enraged and _next_shot_boost_available:
		_next_shot_boost_available = false
		return 3.0
	return 1.0

func _update_grapple_cable() -> void:
	var start_pos = head.global_position + head.global_transform.basis * Vector3(0.2, -0.2, -0.5)
	var end_pos = _grapple_target
	var diff = end_pos - start_pos
	
	grapple_cable.global_position = start_pos + diff * 0.5
	grapple_cable.look_at(end_pos, Vector3.UP)
	grapple_cable.rotation.x += PI/2
	grapple_cable.scale.y = diff.length()
	if grapple_hook:
		grapple_hook.global_position = end_pos
