extends Control

@export_file("*.tscn") var arcade_scene: String = "res://Scenes/game.tscn"
## The story opens in the jailhouse.
@export_file("*.tscn") var story_scene: String = "res://Scenes/Jail.tscn"


func _ready() -> void:
	%PlayButton.pressed.connect(_on_play_pressed)
	%ArcadeButton.pressed.connect(_on_arcade_pressed)
	%YoutubeButton.pressed.connect(_on_youtube_pressed)
	%DiscordButton.pressed.connect(_on_discord_pressed)
	%SettingsButton.pressed.connect(_on_settings_pressed)


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file(story_scene)


func _on_arcade_pressed() -> void:
	get_tree().change_scene_to_file(arcade_scene)


func _on_youtube_pressed() -> void:
	OS.shell_open("https://www.youtube.com/@TheHeroWithinofficial")


func _on_discord_pressed() -> void:
	OS.shell_open("https://discord.gg/JzEzdNaZm")


func _on_settings_pressed() -> void:
	var settings_menu: SettingsMenu = get_node_or_null("SettingsMenu") as SettingsMenu
	if settings_menu != null:
		settings_menu.show_menu()
		return
	push_warning("MainMenu: Settings not implemented yet.")