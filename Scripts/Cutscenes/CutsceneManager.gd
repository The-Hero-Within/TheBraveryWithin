extends Node

var current_cutscene: Node = null

@export var skip_hold_required: float = 0.75
var skip_hold_timer: float = 0.0


func _ready() -> void:
	print("CUTSCENE MANAGER VERSION: Global Cutscene Input v1 loaded")


func _process(delta: float) -> void:
	if current_cutscene == null:
		skip_hold_timer = 0.0
		return

	if Input.is_action_pressed("ui_accept"):
		skip_hold_timer += delta

		if skip_hold_timer >= skip_hold_required:
			skip_current_cutscene()
			skip_hold_timer = 0.0
	else:
		skip_hold_timer = 0.0


func _input(event: InputEvent) -> void:
	if current_cutscene == null:
		return

	if event.is_action_pressed("ui_accept"):
		# If the player is holding Enter, _process handles skipping.
		# This tap still advances dialogue/cutscene steps normally.
		advance_current_cutscene()
		return

	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton

		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			advance_current_cutscene()


func register_cutscene(cutscene: Node) -> void:
	current_cutscene = cutscene
	skip_hold_timer = 0.0
	print("Registered cutscene: ", cutscene.name)


func unregister_cutscene(cutscene: Node) -> void:
	if current_cutscene == cutscene:
		print("Unregistered cutscene: ", cutscene.name)
		current_cutscene = null
		skip_hold_timer = 0.0


func advance_current_cutscene() -> void:
	if current_cutscene == null:
		return

	if current_cutscene.has_method("advance_cutscene"):
		current_cutscene.advance_cutscene()


func skip_current_cutscene() -> void:
	if current_cutscene == null:
		return

	if current_cutscene.has_method("skip_cutscene"):
		current_cutscene.skip_cutscene()
