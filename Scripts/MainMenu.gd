extends Control

@export_file("*.tscn") var arcade_scene: String = "res://Scenes/game.tscn"


func _ready() -> void:
	%PlayButton.pressed.connect(_on_play_pressed)
	%QuitButton.pressed.connect(_on_quit_pressed)


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(arcade_scene)


func _on_quit_pressed() -> void:
	get_tree().quit()