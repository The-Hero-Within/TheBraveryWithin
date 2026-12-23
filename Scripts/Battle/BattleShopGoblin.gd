extends Node2D
class_name BattleShopGoblin

## Peaceful shop goblin. 16x16 placeholder scaled like the other monster placeholders.

signal clicked

const SPRITE_PATH := "res://Assets/Characters/ShopGoblin/ShopGoblin.png"
const CLICK_TEXT := "Click Me"
const CLICK_RADIUS := 32.0

var _sprite: Sprite2D
var _label: Label


func setup() -> void:
	name = "ShopGoblin"
	_ensure_sprite()
	_ensure_label()
	visible = false


func appear_at(world_position: Vector2) -> void:
	global_position = world_position
	visible = true


func hide_goblin() -> void:
	visible = false


func contains_point(world_position: Vector2) -> bool:
	if not visible:
		return false
	if global_position.distance_to(world_position) <= CLICK_RADIUS:
		return true
	if _label != null:
		var label_rect := Rect2(global_position + _label.position, _label.size)
		if label_rect.has_point(world_position):
			return true
	return false


func click_text() -> String:
	if _label == null:
		return ""
	return _label.text


func sprite_scale() -> Vector2:
	if _sprite == null:
		return Vector2.ZERO
	return _sprite.scale


func _ensure_sprite() -> void:
	if _sprite != null:
		return
	_sprite = Sprite2D.new()
	_sprite.name = "ShopGoblinSprite"
	_sprite.texture = load(SPRITE_PATH) as Texture2D
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	var frame_size: float = 16.0
	if _sprite.texture != null:
		frame_size = float(max(_sprite.texture.get_width(), _sprite.texture.get_height()))
	var scale_factor: float = UILayoutConstants.SHERIFF_FRAME_SIZE / max(frame_size, 1.0)
	_sprite.scale = Vector2(scale_factor, scale_factor)
	add_child(_sprite)


func _ensure_label() -> void:
	if _label != null:
		return
	_label = Label.new()
	_label.name = "ClickMeLabel"
	_label.text = CLICK_TEXT
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.position = Vector2(-40.0, 34.0)
	_label.size = Vector2(80.0, 12.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.theme = Theme.new()
	var settings := LabelSettings.new()
	settings.font = ThemeDB.fallback_font
	settings.font_size = BraveryUITypography.PLACEHOLDER_FONT_SIZE
	settings.font_color = Color("#ffffff")
	settings.outline_size = 0
	_label.label_settings = settings
	_label.add_theme_font_override(&"font", ThemeDB.fallback_font)
	_label.add_theme_font_size_override(&"font_size", BraveryUITypography.PLACEHOLDER_FONT_SIZE)
	_label.add_theme_color_override(&"font_color", Color("#ffffff"))
	add_child(_label)
