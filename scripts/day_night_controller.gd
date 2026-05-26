extends Node3D

@export var sun: DirectionalLight3D
@export var world_environment: WorldEnvironment
@export var night_lights_container: Node3D
@export var sky_day: PhysicalSkyMaterial
@export var sky_night: ProceduralSkyMaterial

const CINEMATIC_FOV := 65.0
const LETTERBOX_AR  := 2.39

var _is_day := true
var _player: Node


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if is_instance_valid(_player):
		_player.is_god_mode = true
		_player.is_infinite_rage = true
		_setup_camera()
		_hide_hud()
	_setup_lens_effect()
	_setup_letterbox()
	_apply_day()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_day_night"):
		_is_day = !_is_day
		if _is_day:
			_apply_day()
		else:
			_apply_night()
	if Input.is_action_just_pressed("weapon_mod_next") and is_instance_valid(_player):
		_player.add_rage(_player.rage_max)


func _setup_camera() -> void:
	var camera := _player.get_node_or_null("Head/Camera3D") as Camera3D
	if camera == null:
		return
	camera.fov = CINEMATIC_FOV
	_player.set("_base_camera_fov", CINEMATIC_FOV)
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 28.0
	attrs.dof_blur_far_transition = 14.0
	attrs.dof_blur_amount = 0.08
	camera.attributes = attrs


func _hide_hud() -> void:
	var hud := _player.get_node_or_null("HUD")
	if is_instance_valid(hud):
		hud.visible = false
	var debug_ui := _player.get_node_or_null("DebugUI")
	if is_instance_valid(debug_ui):
		debug_ui.visible = false


func _setup_lens_effect() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 12
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/cinematic_lens.gdshader")
	rect.material = mat
	root.add_child(rect)


func _setup_letterbox() -> void:
	await get_tree().process_frame
	var layer := CanvasLayer.new()
	layer.layer = 13
	add_child(layer)
	var vp := get_viewport().get_visible_rect().size
	var bar_h := maxf(0.0, (vp.y - vp.x / LETTERBOX_AR) * 0.5)
	for i in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.size = Vector2(vp.x, bar_h)
		bar.position = Vector2(0.0, vp.y - bar_h if i == 1 else 0.0)
		layer.add_child(bar)


func _apply_day() -> void:
	if sun:
		sun.visible = true
		sun.light_energy = 2.0
		sun.light_color = Color(1.0, 0.95, 0.82)
	if world_environment and world_environment.environment:
		if sky_day:
			world_environment.environment.sky.sky_material = sky_day
		world_environment.environment.ambient_light_energy = 0.5
	if night_lights_container:
		night_lights_container.visible = false


func _apply_night() -> void:
	if sun:
		sun.visible = false
	if world_environment and world_environment.environment:
		if sky_night:
			world_environment.environment.sky.sky_material = sky_night
		world_environment.environment.ambient_light_energy = 0.08
	if night_lights_container:
		night_lights_container.visible = true
