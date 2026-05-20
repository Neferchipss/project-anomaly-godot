extends Node3D

@onready var anim_player: AnimationPlayer = $AnimationPlayer

func _ready() -> void:
	$CinematicActor/Head/Camera3D.current = true
	await get_tree().create_timer(0.5).timeout
	anim_player.play("Showcase_Full")

func _on_animation_player_animation_finished(anim_name: String) -> void:
	if anim_name == "Showcase_Full":
		await get_tree().process_frame
		get_tree().quit()
