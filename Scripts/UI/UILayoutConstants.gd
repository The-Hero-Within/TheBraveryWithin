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

## Battle bottom strip (`UI_Bottom_nobuttons.png` native size).
const BOTTOM_BAR_SIZE: Vector2 = Vector2(480, 76)
const BOTTOM_BAR_INNER_MARGIN: int = 6

## Left holster column (`UI_Holster.png`).
const HOLSTER_PANEL_SIZE: Vector2 = Vector2(69, 144)
const HOLSTER_INNER_MARGIN: int = 10

const ACTION_BUTTON_SIZE: Vector2 = Vector2(58, 23)
const ACTION_VBOX_SEPARATION: int = 2
const PORTRAIT_FRAME_SIZE: int = 40
const BAR_MIN_HEIGHT: int = 8
const STATUS_COLUMN_MIN_WIDTH: int = 104
const ACTIONS_COLUMN_MIN_WIDTH: int = 64