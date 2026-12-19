extends Node
class_name ArcadeRunCoordinator

## Tracks arcade run state and connects battle outcomes to GameOverUI.
## Parent must be a BattleController (the Game root in game.tscn).

@export_file("*.tscn") var arcade_entry_scene: String = "res://Scenes/game.tscn"
@export_file("*.tscn") var main_menu_scene: String = "res://Scenes/MainMenu.tscn"

var waves_cleared: int = 0

var _battle: BattleController
var _game_over_ui: GameOverUI


func _ready() -> void:
	_battle = get_parent() as BattleController
	if _battle == null:
		push_error("ArcadeRunCoordinator must be a child of BattleController.")
		return

	_game_over_ui = get_parent().get_node_or_null("GameOverUI") as GameOverUI
	if _game_over_ui == null:
		push_warning("ArcadeRunCoordinator: GameOverUI sibling not found.")

	call_deferred("_bind_battle")


func _bind_battle() -> void:
	if _battle == null:
		return
	if not _battle.battle_lost.is_connected(_on_battle_lost):
		_battle.battle_lost.connect(_on_battle_lost)
	if not _battle.wave_won.is_connected(_on_wave_won):
		_battle.wave_won.connect(_on_wave_won)
	if _battle.battle_ui != null:
		_battle.battle_ui.set_flee_enabled(false)
	if _game_over_ui != null:
		if not _game_over_ui.retry_pressed.is_connected(reload_arcade_run):
			_game_over_ui.retry_pressed.connect(reload_arcade_run)
		if not _game_over_ui.main_menu_pressed.is_connected(go_to_main_menu):
			_game_over_ui.main_menu_pressed.connect(go_to_main_menu)


func _on_wave_won(wave_number: int, _total_waves: int) -> void:
	waves_cleared = wave_number


func _on_battle_lost() -> void:
	if _game_over_ui != null:
		_game_over_ui.show_game_over(waves_cleared)


func reload_arcade_run() -> void:
	get_tree().change_scene_to_file(arcade_entry_scene)


func go_to_main_menu() -> void:
	get_tree().change_scene_to_file(main_menu_scene)