extends Area3D

@export_enum("health", "rage", "clear_rage", "all") var mode := "all"

@onready var label: Label3D = $Label3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	label.text = mode.to_upper().replace("_", " ")


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if mode == "health" or mode == "all":
		body.health = 100
		body._update_hud()
	if mode == "rage" or mode == "all":
		body.add_rage(body.rage_max)
	if mode == "clear_rage":
		body._end_enraged()
