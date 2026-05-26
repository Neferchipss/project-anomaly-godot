extends Node3D

@export var color: Color = Color(1.0, 0.60, 0.15)
@export var particle_count := 60
@export var lifetime := 0.4

var _light: OmniLight3D
var _age := 0.0

func _ready() -> void:
	var particles := GPUParticles3D.new()
	add_child(particles)

	var proc_mat := ParticleProcessMaterial.new()
	proc_mat.direction = Vector3(0, 1, 0)
	proc_mat.spread = 180.0
	proc_mat.initial_velocity_min = 5.0
	proc_mat.initial_velocity_max = 14.0
	proc_mat.gravity = Vector3(0, -9.8, 0)
	proc_mat.scale_min = 0.45
	proc_mat.scale_max = 1.1
	proc_mat.color = color
	particles.process_material = proc_mat

	var sphere := SphereMesh.new()
	sphere.radius = 0.12
	sphere.height = 0.24
	var mesh_mat := StandardMaterial3D.new()
	mesh_mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mesh_mat.albedo_color = color
	mesh_mat.emission_enabled = true
	mesh_mat.emission = color
	mesh_mat.emission_energy_multiplier = 8.0
	sphere.surface_set_material(0, mesh_mat)
	particles.draw_pass_1 = sphere

	particles.amount = particle_count
	particles.lifetime = lifetime
	particles.one_shot = true
	particles.emitting = true

	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = 14.0
	_light.omni_range = 8.0
	add_child(_light)


func _process(delta: float) -> void:
	_age += delta
	_light.light_energy = maxf(0.0, lerpf(14.0, 0.0, _age / (lifetime * 0.35)))
	if _age >= lifetime + 0.3:
		queue_free()
