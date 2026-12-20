extends Control

@export_file("*.tscn") var arcade_scene: String = "res://Scenes/game.tscn"


func _ready() -> void:
	%PlayButton.disabled = true
	%PlayButton.pressed.connect(_on_play_pressed)
	%ArcadeButton.pressed.connect(_on_arcade_pressed)
	%YoutubeButton.pressed.connect(_on_youtube_pressed)
	%DiscordButton.pressed.connect(_on_discord_pressed)
	%SettingsButton.pressed.connect(_on_settings_pressed)


func _on_play_pressed() -> void:
	# Campaign / PLAY is not wired yet; keep greyed art + disabled flag.
	%ComingSoonLabel.visible = true


func _on_arcade_pressed() -> void:
	get_tree().change_scene_to_file(arcade_scene)


func _on_youtube_pressed() -> void:
	OS.shell_open("https://www.youtube.com/@TheHeroWithinofficial")


func _on_discord_pressed() -> void:
	push_warning("MainMenu: Discord link not configured yet.")


func _on_settings_pressed() -> void:
	push_warning("MainMenu: Settings not implemented yet.")