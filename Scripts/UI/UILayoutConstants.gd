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

## Battle camera — readable cast on 640×360 (Bryson: previous 1.22/0.76 still small).
const BATTLE_CAMERA_ZOOM: Vector2 = Vector2(1.45, 1.45)
const INTRO_CAMERA_ZOOM: Vector2 = Vector2(1.30, 1.30)
const ENCOUNTER_CAMERA_ZOOM: Vector2 = BATTLE_CAMERA_ZOOM
const BATTLE_SPRITE_SCALE: float = 1.0
const BATTLE_CAMERA_Y_OFFSET: float = -14.0

## --- Battle HUD (640×360) — `ui-mockup-battle.png` ---

const HUD_SETTINGS_RECT: Rect2 = Rect2(620, 4, 16, 16)

## Turn-order holster (`UI_Holster.png` 69×144); bottom flush with bottom bar.
const HUD_TURN_COLUMN_RECT: Rect2 = Rect2(4, 212, 69, 144)

## Bottom strip (`UI_Bottom_nobuttons.png`); immediately right of holster.
const HUD_BOTTOM_BAR_RECT: Rect2 = Rect2(73, 280, 480, 76)

## Content insets inside bottom bar (align controls to art cutouts).
const BOTTOM_BAR_INNER_MARGIN: int = 6
const BOTTOM_BAR_MARGIN_LEFT: int = 10
const BOTTOM_BAR_MARGIN_TOP: int = 6
const BOTTOM_BAR_MARGIN_RIGHT: int = 8
const BOTTOM_BAR_MARGIN_BOTTOM: int = 6

## Three slots inside bottom bar (x offset from bar top-left).
const HUD_BAR_STATUS_WIDTH: int = 110
const HUD_BAR_ACTIONS_WIDTH: int = 72
const HUD_BAR_LOG_MIN_WIDTH: int = 268

const HUD_PORTRAIT_SIZE: int = 52
const HUD_STATUS_COLUMN_WIDTH: int = HUD_BAR_STATUS_WIDTH
const BAR_MIN_HEIGHT: int = 9

## Mockup: ITEMS above ATTACK; hit areas stay large for playtest.
const HUD_ACTIONS_COLUMN_SIZE: Vector2 = Vector2(72, 52)
const ACTION_BUTTON_SIZE: Vector2 = Vector2(58, 23)
const ACTION_BUTTON_HIT_SIZE: Vector2 = Vector2(120, 40)
const ACTION_VBOX_SEPARATION: int = 2

const HUD_LOG_MIN_WIDTH: int = HUD_BAR_LOG_MIN_WIDTH
const HOLSTER_INNER_MARGIN: int = 10

const BOTTOM_BAR_SIZE: Vector2 = Vector2(HUD_BOTTOM_BAR_RECT.size)
const HOLSTER_PANEL_SIZE: Vector2 = Vector2(HUD_TURN_COLUMN_RECT.size)
const PORTRAIT_FRAME_SIZE: int = HUD_PORTRAIT_SIZE
const STATUS_COLUMN_MIN_WIDTH: int = HUD_STATUS_COLUMN_WIDTH
const ACTIONS_COLUMN_MIN_WIDTH: int = HUD_BAR_ACTIONS_WIDTH