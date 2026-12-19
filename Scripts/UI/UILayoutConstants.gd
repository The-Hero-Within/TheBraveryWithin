class_name UILayoutConstants
extends RefCounted

## Base viewport (`project.godot` display/window/size).
const DESIGN_SIZE: Vector2 = Vector2(640, 360)

## Outer safe margin from viewport edges (battle HUD).
const SCREEN_MARGIN: int = 4

## Main menu footer inset from bottom-right.
const MENU_FOOTER_MARGIN: Vector2 = Vector2(8, 8)

const MENU_VBOX_SEPARATION: int = 8
const MENU_BUTTON_PLAY_SIZE: Vector2 = Vector2(132, 46)
const MENU_BUTTON_ARCADE_SIZE: Vector2 = Vector2(132, 40)
const MENU_FOOTER_ICON_SEPARATION: int = 6

## Battle camera — larger on-screen cast than 1.08/0.48 pass; between旧 1.5 tight and 0.65 wide.
const BATTLE_CAMERA_ZOOM: Vector2 = Vector2(1.22, 1.22)
const INTRO_CAMERA_ZOOM: Vector2 = Vector2(1.10, 1.10)
const ENCOUNTER_CAMERA_ZOOM: Vector2 = BATTLE_CAMERA_ZOOM
const BATTLE_SPRITE_SCALE: float = 0.76
const BATTLE_CAMERA_Y_OFFSET: float = -20.0

## --- Battle HUD regions (640×360 design pixels) — `ui-mockup-battle.png` ---

const HUD_SETTINGS_RECT: Rect2 = Rect2(620, 4, 16, 16)
const HUD_TURN_COLUMN_RECT: Rect2 = Rect2(4, 212, 69, 144)
const HUD_BOTTOM_BAR_RECT: Rect2 = Rect2(73, 280, 480, 76)

const BOTTOM_BAR_INNER_MARGIN: int = 6
const HUD_PORTRAIT_SIZE: int = 44
const HUD_STATUS_COLUMN_WIDTH: int = 100
const BAR_MIN_HEIGHT: int = 8

const HUD_ACTIONS_COLUMN_SIZE: Vector2 = Vector2(128, 88)
const ACTION_BUTTON_SIZE: Vector2 = Vector2(120, 40)
const ACTION_VBOX_SEPARATION: int = 4
const HUD_LOG_MIN_WIDTH: int = 200

const BOTTOM_BAR_SIZE: Vector2 = Vector2(HUD_BOTTOM_BAR_RECT.size)
const HOLSTER_PANEL_SIZE: Vector2 = Vector2(HUD_TURN_COLUMN_RECT.size)
const HOLSTER_INNER_MARGIN: int = 10
const PORTRAIT_FRAME_SIZE: int = HUD_PORTRAIT_SIZE
const STATUS_COLUMN_MIN_WIDTH: int = HUD_STATUS_COLUMN_WIDTH
const ACTIONS_COLUMN_MIN_WIDTH: int = int(HUD_ACTIONS_COLUMN_SIZE.x)