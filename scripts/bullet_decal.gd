extends Decal

@export var lifetime := 4.0
@export var fade_time := 1.0

var _age := 0.0


func _process(delta: float) -> void:
	_age += delta
	if _age >= lifetime:
		var fade := 1.0 - (_age - lifetime) / fade_time
		modulate.a = maxf(fade, 0.0)
		if fade <= 0.0:
			queue_free()
