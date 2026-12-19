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

## Battle camera (640×360). Zoom > 1 = tighter; ~1.0–1.15 target (between 1.5 and 0.65).
const BATTLE_CAMERA_ZOOM: Vector2 = Vector2(1.08, 1.08)
const INTRO_CAMERA_ZOOM: Vector2 = Vector2(1.05, 1.05)
const DIALOGUE_CAMERA_ZOOM: Vector2 = Vector2(1.08, 1.08)
const BATTLE_SPRITE_SCALE: float = 0.48
const BATTLE_CAMERA_Y_OFFSET: float = -22.0

## --- Battle HUD regions (design pixels, top-left origin) — see `ui-mockup-battle.png` ---

## Top-right gear (`settings.png`).
const HUD_SETTINGS_RECT: Rect2 = Rect2(620, 4, 16, 16)

## Left holster / turn-order column (`UI_Holster.png` 69×144); bottom aligned with bottom bar.
const HUD_TURN_COLUMN_RECT: Rect2 = Rect2(4, 212, 69, 144)

## Bottom combat strip (`UI_Bottom_nobuttons.png` 480×76); sits right of holster, flush to bottom margin.
const HUD_BOTTOM_BAR_RECT: Rect2 = Rect2(73, 280, 480, 76)

## Insets inside bottom bar content (from inner top-left of bar panel).
const BOTTOM_BAR_INNER_MARGIN: int = 6

## Portrait + bars column (left of bottom bar).
const HUD_PORTRAIT_SIZE: int = 44
const HUD_STATUS_COLUMN_WIDTH: int = 100
const BAR_MIN_HEIGHT: int = 8

## ITEMS / ATTACK column (center of bottom bar).
const HUD_ACTIONS_COLUMN_SIZE: Vector2 = Vector2(64, 52)
const ACTION_BUTTON_SIZE: Vector2 = Vector2(58, 23)
const ACTION_VBOX_SEPARATION: int = 2

## Combat log / info (right of bottom bar, expands).
const HUD_LOG_MIN_WIDTH: int = 280

## Legacy aliases (scenes / docs).
const BOTTOM_BAR_SIZE: Vector2 = Vector2(HUD_BOTTOM_BAR_RECT.size)
const HOLSTER_PANEL_SIZE: Vector2 = Vector2(HUD_TURN_COLUMN_RECT.size)
const HOLSTER_INNER_MARGIN: int = 10
const PORTRAIT_FRAME_SIZE: int = HUD_PORTRAIT_SIZE
const STATUS_COLUMN_MIN_WIDTH: int = HUD_STATUS_COLUMN_WIDTH
const ACTIONS_COLUMN_MIN_WIDTH: int = int(HUD_ACTIONS_COLUMN_SIZE.x)