extends Node3D

@export var lifetime := 0.18

@onready var spark: MeshInstance3D = $Spark
@onready var light: OmniLight3D = $Light

var _age := 0.0
var _start_scale := Vector3.ONE


func _ready() -> void:
	_start_scale = spark.scale


func _process(delta: float) -> void:
	_age += delta
	var ratio := clampf(_age / lifetime, 0.0, 1.0)
	spark.scale = _start_scale * lerpf(1.0, 0.15, ratio)
	light.light_energy = lerpf(1.4, 0.0, ratio)
	if _age >= lifetime:
		queue_free()
