extends Node3D

@export var lifetime := 0.38

@onready var shockwave: MeshInstance3D = $Shockwave
@onready var core: MeshInstance3D = $Core
@onready var light: OmniLight3D = $Light

var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	var ratio := clampf(_age / lifetime, 0.0, 1.0)
	var ring_scale := lerpf(0.25, 6.0, ratio)
	shockwave.scale = Vector3(ring_scale, 0.035, ring_scale)
	core.scale = Vector3.ONE * lerpf(1.0, 0.05, ratio)
	light.light_energy = lerpf(6.0, 0.0, ratio)
	if _age >= lifetime:
		queue_free()
