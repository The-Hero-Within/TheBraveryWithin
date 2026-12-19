class_name UILayoutConstants
extends RefCounted

## Base viewport (`project.godot` display/window/size).
const DESIGN_SIZE: Vector2 = Vector2(640, 360)

const SCREEN_MARGIN: int = 4

const MENU_FOOTER_MARGIN: Vector2 = Vector2(8, 8)
const MENU_VBOX_SEPARATION: int = 8
const MENU_BUTTON_PLAY_SIZE: Vector2 = Vector2(132, 46)
const MENU_BUTTON_ARCADE_SIZE: Vector2 = Vector2(132, 40)
const MENU_FOOTER_ICON_SEPARATION: int = 6

## Single battle zoom for intro walk + combat (no punch on fight start).
const BATTLE_CAMERA_ZOOM: Vector2 = Vector2(1.45, 1.45)
const INTRO_CAMERA_ZOOM: Vector2 = BATTLE_CAMERA_ZOOM
const ENCOUNTER_CAMERA_ZOOM: Vector2 = BATTLE_CAMERA_ZOOM
const BATTLE_CAMERA_OFFSET: Vector2 = Vector2(40, -35)
const BATTLE_CAMERA_Y_OFFSET: float = BATTLE_CAMERA_OFFSET.y
const BATTLE_SPRITE_SCALE: float = 1.0

## Battle HUD — Bryson ref `media/bryson-battle-ui-reference.jpg` + mockup PNG.
const HUD_SETTINGS_RECT: Rect2 = Rect2(620, 4, 16, 16)

## Turn holster (69×144), bottom aligned with bottom bar strip.
const HUD_BOTTOM_BAR_HEIGHT: int = 76
const HUD_BOTTOM_BAR_Y: int = DESIGN_SIZE.y - SCREEN_MARGIN - HUD_BOTTOM_BAR_HEIGHT
const HUD_TURN_COLUMN_RECT: Rect2 = Rect2(
	SCREEN_MARGIN,
	HUD_BOTTOM_BAR_Y + HUD_BOTTOM_BAR_HEIGHT - 144,
	69,
	144
)

## Bottom bar art stretched to right margin (photo: log panel reaches screen edge).
const HUD_BOTTOM_BAR_X: int = int(HUD_TURN_COLUMN_RECT.position.x + HUD_TURN_COLUMN_RECT.size.x)
const HUD_BOTTOM_BAR_WIDTH: int = int(DESIGN_SIZE.x - SCREEN_MARGIN - HUD_BOTTOM_BAR_X)
const HUD_BOTTOM_BAR_RECT: Rect2 = Rect2(
	HUD_BOTTOM_BAR_X,
	HUD_BOTTOM_BAR_Y,
	HUD_BOTTOM_BAR_WIDTH,
	HUD_BOTTOM_BAR_HEIGHT
)

const BOTTOM_BAR_MARGIN_LEFT: int = 12
const BOTTOM_BAR_MARGIN_TOP: int = 8
const BOTTOM_BAR_MARGIN_RIGHT: int = 10
const BOTTOM_BAR_MARGIN_BOTTOM: int = 6

const HUD_BAR_STATUS_WIDTH: int = 108
const HUD_BAR_ACTIONS_WIDTH: int = 68
const HUD_BAR_LOG_MIN_WIDTH: int = int(HUD_BOTTOM_BAR_WIDTH) - HUD_BAR_STATUS_WIDTH - HUD_BAR_ACTIONS_WIDTH - 36

const HUD_PORTRAIT_SIZE: int = 48
const HUD_STATUS_COLUMN_WIDTH: int = HUD_BAR_STATUS_WIDTH
const BAR_MIN_HEIGHT: int = 9

const HUD_ACTIONS_COLUMN_SIZE: Vector2 = Vector2(68, 50)
const ACTION_BUTTON_SIZE: Vector2 = Vector2(58, 23)
const ACTION_BUTTON_HIT_SIZE: Vector2 = Vector2(120, 40)
const ACTION_VBOX_SEPARATION: int = 2

const HUD_LOG_MIN_WIDTH: int = HUD_BAR_LOG_MIN_WIDTH
const HOLSTER_INNER_MARGIN: int = 8
const TURN_ORDER_PORTRAIT_SIZE: int = 22

const BOTTOM_BAR_SIZE: Vector2 = Vector2(HUD_BOTTOM_BAR_RECT.size)
const HOLSTER_PANEL_SIZE: Vector2 = Vector2(HUD_TURN_COLUMN_RECT.size)
const PORTRAIT_FRAME_SIZE: int = HUD_PORTRAIT_SIZE
const STATUS_COLUMN_MIN_WIDTH: int = HUD_STATUS_COLUMN_WIDTH
const ACTIONS_COLUMN_MIN_WIDTH: int = HUD_BAR_ACTIONS_WIDTH